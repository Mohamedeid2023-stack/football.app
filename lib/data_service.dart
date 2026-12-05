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
///   3. ESPN summary endpoint (per-match scorers, stats, lineups),
///      ESPN apis/v2 standings and ESPN statistics (top scorers).
///      All three were verified working at build time (5 Dec 2026);
///      a league the endpoint does not cover returns null and the UI
///      shows an honest "not available" state.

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
  final Map<String, MatchDetailData> _detailCache = {};
  final Map<String, (List<StandingEntry>, DateTime)> _standingsCache = {};
  final Map<String, (List<ScorerEntry>, DateTime)> _scorersCache = {};

  String? _espnSlugFor(String leagueKey) {
    for (final c in kCompetitions) {
      if (c.key == leagueKey) return c.espnSlug;
    }
    return null;
  }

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
            homeEspnId: f.homeEspnId,
            awayEspnId: f.awayEspnId,
            homeEn: f.homeEn,
            awayEn: f.awayEn,
            espnEventId: f.espnEventId,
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

  /// Per-match depth (scorers, stats, lineups) from the ESPN summary
  /// endpoint. Returns null when the match never surfaced on ESPN or
  /// the endpoint does not provide the data — the UI then shows an
  /// honest "not available" state.
  Future<MatchDetailData?> fetchMatchDetail(FootballMatch match) async {
    final eventId = match.espnEventId;
    final slug = _espnSlugFor(match.leagueKey);
    if (eventId == null || slug == null) return null;
    final key = '${match.leagueKey}:$eventId';
    final cached = _detailCache[key];
    if (cached != null) return cached;
    try {
      final uri = Uri.parse(
        'https://site.api.espn.com/apis/site/v2/sports/soccer/$slug/summary?event=$eventId',
      );
      final res = await http.get(uri).timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return null;
      final json = jsonDecode(res.body) as Map<String, dynamic>;
      final data = MatchDetailData.fromEspnSummary(
        json,
        match.homeEspnId,
        match.awayEspnId,
      );
      _detailCache[key] = data;
      return data;
    } catch (_) {
      return null;
    }
  }

  /// League standings from the ESPN apis/v2 standings endpoint
  /// (verified working 5 Dec 2026 for eng.1). Returns null when the
  /// league has no standings feed (e.g. some leagues answer 404).
  Future<List<StandingEntry>?> fetchStandings(String leagueKey) async {
    final slug = _espnSlugFor(leagueKey);
    if (slug == null) return null;
    final now = DateTime.now();
    final cached = _standingsCache[leagueKey];
    if (cached != null && now.difference(cached.$2).inMinutes < 30) {
      return cached.$1;
    }
    try {
      final uri = Uri.parse(
        'https://site.api.espn.com/apis/v2/sports/soccer/$slug/standings',
      );
      final res = await http.get(uri).timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return null;
      final json = jsonDecode(res.body) as Map<String, dynamic>;
      final children = json['children'] as List? ?? const [];
      if (children.isEmpty) return null;
      final standings = (children.first as Map)['standings'] as Map?;
      final entries = standings?['entries'] as List? ?? const [];
      final out = entries
          .map((e) => StandingEntry.fromEspnJson(e as Map<String, dynamic>))
          .where((e) => e.team.isNotEmpty)
          .toList();
      if (out.isEmpty) return null;
      _standingsCache[leagueKey] = (out, now);
      return out;
    } catch (_) {
      return null;
    }
  }

  /// Top scorers from the ESPN statistics endpoint (verified working
  /// 5 Dec 2026 for eng.1 — goals category, 50 leaders). Returns null
  /// when the league has no statistics feed (egy.1 answers 400).
  Future<List<ScorerEntry>?> fetchTopScorers(String leagueKey) async {
    final slug = _espnSlugFor(leagueKey);
    if (slug == null) return null;
    final now = DateTime.now();
    final cached = _scorersCache[leagueKey];
    if (cached != null && now.difference(cached.$2).inMinutes < 30) {
      return cached.$1;
    }
    try {
      final uri = Uri.parse(
        'https://site.api.espn.com/apis/site/v2/sports/soccer/$slug/statistics',
      );
      final res = await http.get(uri).timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return null;
      final json = jsonDecode(res.body) as Map<String, dynamic>;
      final stats = json['stats'] as List? ?? const [];
      Map<String, dynamic>? goalsCategory;
      for (final c in stats) {
        final m = c as Map<String, dynamic>;
        final leaders = m['leaders'] as List? ?? const [];
        if (leaders.isEmpty) continue;
        final first = leaders.first as Map<String, dynamic>;
        final fstats = first['statistics'] as List? ?? const [];
        if (fstats.any((s) => (s as Map)['name'] == 'totalGoals')) {
          goalsCategory = m;
          break;
        }
      }
      goalsCategory ??=
          stats.isNotEmpty ? stats.first as Map<String, dynamic> : null;
      if (goalsCategory == null) return null;
      final leaders = goalsCategory['leaders'] as List? ?? const [];
      final out = <ScorerEntry>[];
      for (var i = 0; i < leaders.length && i < 10; i++) {
        out.add(ScorerEntry.fromEspnLeader(
          leaders[i] as Map<String, dynamic>,
          i + 1,
        ));
      }
      final filtered = out.where((e) => e.player.isNotEmpty).toList();
      if (filtered.isEmpty) return null;
      _scorersCache[leagueKey] = (filtered, now);
      return filtered;
    } catch (_) {
      return null;
    }
  }
}
