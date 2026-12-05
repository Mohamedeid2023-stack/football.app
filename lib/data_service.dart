import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import 'models.dart';

/// Data flow:
///   1. Bundled seed (assets/data/seed.json) — real matches, predictions,
///      analyses and broadcaster info copied from the website board.
///      The app always works offline with this data.
///   2. ESPN public scoreboard JSON (site.api.espn.com, no API key) for
///      the major leagues. Fresh results overlay the seed; when the device
///      is offline or a competition has no feed, the seed is used as-is.
///      Scores are never invented: anything unparsable is dropped.

class SeedData {
  const SeedData({
    required this.matches,
    required this.analyses,
    required this.broadcasters,
  });

  factory SeedData.fromJson(Map<String, dynamic> json) {
    final matches = (json['matches'] as List? ?? [])
        .map((e) => FootballMatch.fromSeedJson(e as Map<String, dynamic>))
        .toList();
    final analyses = (json['analyses'] as List? ?? [])
        .map((e) => AnalysisItem.fromSeedJson(e as Map<String, dynamic>))
        .toList();
    final broadcasters = (json['broadcasting'] as List? ?? [])
        .map((e) => Broadcaster.fromSeedJson(e as Map<String, dynamic>))
        .toList();
    return SeedData(
      matches: matches,
      analyses: analyses,
      broadcasters: broadcasters,
    );
  }

  final List<FootballMatch> matches;
  final List<AnalysisItem> analyses;
  final List<Broadcaster> broadcasters;
}

/// Hardcoded broadcaster fallbacks for leagues the seed does not cover.
const Map<String, Broadcaster> kBroadcasterFallback = <String, Broadcaster>{
  'saudi': Broadcaster(
    leagueKey: 'saudi',
    network: 'ثمانية',
    platform: 'منصة ثمانية',
    note: 'الناقل الرسمي للدوري السعودي',
  ),
  'usa': Broadcaster(
    leagueKey: 'usa',
    network: 'Apple TV',
    platform: 'Apple TV',
    note: 'الدوري الأمريكي على Apple TV',
  ),
};

/// Broadcaster info for a league: seed first, hardcoded fallback second,
/// null when unverified (the UI shows an explicit "not verified" state).
Broadcaster? broadcasterFor(String leagueKey, List<Broadcaster> seed) {
  for (final b in seed) {
    if (b.leagueKey == leagueKey) return b;
  }
  return kBroadcasterFallback[leagueKey];
}

class FootballRepository {
  SeedData? _seed;
  DateTime? _espnFetchedAt;
  List<FootballMatch> _espnMatches = const [];

  Future<SeedData> loadSeed() async {
    final cached = _seed;
    if (cached != null) return cached;
    final raw = await rootBundle.loadString('assets/data/seed.json');
    final data = SeedData.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    _seed = data;
    return data;
  }

  /// Fetches ESPN scoreboards for the mapped leagues. Never throws:
  /// any failure yields an empty list and the caller falls back to seed.
  /// Results are cached for 5 minutes unless [force] is true.
  Future<List<FootballMatch>> fetchEspn({bool force = false}) async {
    final now = DateTime.now();
    if (!force &&
        _espnFetchedAt != null &&
        now.difference(_espnFetchedAt!).inMinutes < 5) {
      return _espnMatches;
    }
    final leagues =
        kCompetitions.where((c) => c.espnSlug != null).toList();
    final results = await Future.wait(leagues.map(_fetchLeague));
    final merged = <FootballMatch>[];
    for (final list in results) {
      merged.addAll(list);
    }
    _espnFetchedAt = now;
    _espnMatches = merged;
    return merged;
  }

  Future<List<FootballMatch>> _fetchLeague(Competition competition) async {
    final slug = competition.espnSlug;
    if (slug == null) return const [];
    try {
      final uri = Uri.parse(
        'https://site.api.espn.com/apis/site/v2/sports/soccer/$slug/scoreboard',
      );
      final res = await http.get(uri).timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return const [];
      final json = jsonDecode(res.body) as Map<String, dynamic>;
      final events = json['events'] as List? ?? const [];
      final out = <FootballMatch>[];
      for (final e in events) {
        final m = FootballMatch.fromEspnJson(
          e as Map<String, dynamic>,
          competition.key,
        );
        if (m != null) out.add(m);
      }
      return out;
    } catch (_) {
      return const [];
    }
  }

  /// Merges fresh ESPN matches over the seed. A fresh match replaces a
  /// seed match when league + normalized teams match; otherwise it is
  /// added. The seed id and prediction are kept on replacement.
  static List<FootballMatch> merge(
    List<FootballMatch> seed,
    List<FootballMatch> fresh,
  ) {
    final result = List<FootballMatch>.from(seed);
    for (final f in fresh) {
      var replaced = false;
      for (var i = 0; i < result.length; i++) {
        final s = result[i];
        if (s.leagueKey == f.leagueKey && _sameTeams(s, f)) {
          result[i] = FootballMatch(
            id: s.id,
            leagueKey: s.leagueKey,
            home: s.home,
            away: s.away,
            homeScore: f.homeScore,
            awayScore: f.awayScore,
            matchday: s.matchday,
            status: f.status,
            startsAt: f.startsAt ?? s.startsAt,
            minute: f.minute,
            prediction: s.prediction,
            myPick: s.myPick,
            source: 'espn',
          );
          replaced = true;
          break;
        }
      }
      if (!replaced) result.add(f);
    }
    return result;
  }

  static String _norm(String s) {
    final v = s
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\u0600-\u06ff]'), '');
    const aliases = <String, String>{
      'mancity': 'manchestercity',
      'manunited': 'manchesterunited',
      'brightonhovealbion': 'brighton',
      'tottenhamhotspur': 'tottenham',
      'newcastleunited': 'newcastle',
      'wolverhamptonwanderers': 'wolverhampton',
      'westhamunited': 'westham',
    };
    return aliases[v] ?? v;
  }

  static bool _sameTeams(FootballMatch a, FootballMatch b) {
    bool team(String x, String y) {
      final nx = _norm(x);
      final ny = _norm(y);
      if (nx == ny) return true;
      if (nx.length > 5 && ny.length > 5) {
        return nx.startsWith(ny) || ny.startsWith(nx);
      }
      return false;
    }

    return team(a.home, b.home) && team(a.away, b.away);
  }
}

/// Formats a kickoff time for display (device local time, Cairo for Nora).
String formatKickoff(DateTime? startsAt) {
  if (startsAt == null) return 'الموعد غير منشور';
  final local = startsAt.toLocal();
  final hh = local.hour.toString().padLeft(2, '0');
  final mm = local.minute.toString().padLeft(2, '0');
  return '${local.day}/${local.month} • $hh:$mm';
}
