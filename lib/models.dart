/// Data models for the football results app.
///
/// The bundled seed file (assets/data/seed.json) uses short keys to stay
/// small. Mapping:
///   match: id, l=league, h=home, a=away, hs, as, md=matchday,
///          st=status, sa=startsAt, min=minute, pr=prediction, pk=myPick
///   prediction: home_win, draw, away_win, predicted_score, reason
///   analysis: id, m=matchId, k=kind (pre/post), b=body
///   broadcaster: l, n=network, p=platform, u=url, c=channels, t=note, r=region
library;

/// AI prediction for one match. Always shown as an estimate, never as
/// betting advice.
class Prediction {
  const Prediction({
    required this.homeWin,
    required this.draw,
    required this.awayWin,
    this.predictedScore,
    this.reason,
  });

  factory Prediction.fromJson(Map<String, dynamic> json) {
    int asInt(Object? value) {
      if (value is int) return value;
      return int.tryParse(value.toString()) ?? 0;
    }

    return Prediction(
      homeWin: asInt(json['home_win']),
      draw: asInt(json['draw']),
      awayWin: asInt(json['away_win']),
      predictedScore: json['predicted_score'] as String?,
      reason: json['reason'] as String?,
    );
  }

  final int homeWin;
  final int draw;
  final int awayWin;
  final String? predictedScore;
  final String? reason;

  /// Confidence of the strongest outcome (0-100).
  int get confidence => homeWin > awayWin ? homeWin : awayWin;

  bool get favorsHome => homeWin >= awayWin;

  String get favoriteLabel => favorsHome ? 'فوز صاحب الأرض' : 'فوز الضيف';

  String favoriteLabelFor(bool isArabic) =>
      isArabic ? favoriteLabel : (favorsHome ? 'Home win' : 'Away win');
}

class FootballMatch {
  const FootballMatch({
    required this.id,
    required this.leagueKey,
    required this.home,
    required this.away,
    this.homeScore,
    this.awayScore,
    this.matchday,
    this.status = 'upcoming',
    this.startsAt,
    this.minute,
    this.prediction,
    this.myPick,
    this.source = 'seed',
    this.homeEspnId,
    this.awayEspnId,
    this.homeEn,
    this.awayEn,
    this.espnEventId,
  });

  factory FootballMatch.fromSeedJson(Map<String, dynamic> json) {
    return FootballMatch(
      id: json['id'] as int,
      leagueKey: json['l'] as String,
      home: json['h'] as String,
      away: json['a'] as String,
      homeScore: json['hs'] as int?,
      awayScore: json['as'] as int?,
      matchday: json['md'] as String?,
      status: json['st'] as String? ?? 'upcoming',
      startsAt:
          json['sa'] == null ? null : DateTime.tryParse(json['sa'] as String),
      minute: json['min'] as int?,
      prediction: json['pr'] == null
          ? null
          : Prediction.fromJson(json['pr'] as Map<String, dynamic>),
      myPick: json['pk'] as String?,
    );
  }

  /// Parses one ESPN scoreboard event. Returns null when the event is
  /// unusable (missing teams, unknown state, ...). Defensive by design:
  /// ESPN may change its payload, and we must never invent a score.
  static FootballMatch? fromEspnJson(
    Map<String, dynamic> event,
    String leagueKey,
  ) {
    try {
      final competitions = event['competitions'] as List?;
      if (competitions == null || competitions.isEmpty) return null;
      final comp = competitions.first as Map<String, dynamic>;
      final competitors = comp['competitors'] as List?;
      if (competitors == null || competitors.length < 2) return null;

      Map<String, dynamic>? home;
      Map<String, dynamic>? away;
      for (final c in competitors) {
        final m = c as Map<String, dynamic>;
        if (m['homeAway'] == 'home') home = m;
        if (m['homeAway'] == 'away') away = m;
      }
      if (home == null || away == null) return null;

      final homeTeam = (home['team'] as Map?)?['displayName'] as String?;
      final awayTeam = (away['team'] as Map?)?['displayName'] as String?;
      if (homeTeam == null || awayTeam == null) return null;

      int? teamId(Map<String, dynamic> c) {
        final raw = (c['team'] as Map?)?['id'];
        if (raw is int) return raw;
        return raw == null ? null : int.tryParse(raw.toString());
      }

      final status = comp['status'] as Map?;
      final state = (status?['type'] as Map?)?['state'] as String? ?? 'pre';
      final detail = (status?['type'] as Map?)?['detail'] as String?;
      final clock = status?['displayClock'] as String?;

      final String matchStatus;
      if (state == 'in') {
        matchStatus = 'live';
      } else if (state == 'post') {
        matchStatus = 'finished';
      } else {
        matchStatus = 'upcoming';
      }

      int? score(Map<String, dynamic> c) {
        final raw = c['score'];
        if (raw == null) return null;
        if (raw is int) return raw;
        return int.tryParse(raw.toString());
      }

      int? minute;
      final clockText = clock ?? detail ?? '';
      final minMatch = RegExp(r'(\d+)').firstMatch(clockText);
      if (matchStatus == 'live' && minMatch != null) {
        minute = int.tryParse(minMatch.group(1)!);
      }

      final idRaw = event['id'];
      final id = idRaw is int
          ? idRaw
          : int.tryParse(idRaw.toString()) ?? 0;
      final dateRaw = event['date'] as String?;
      return FootballMatch(
        id: 1000000 + id,
        leagueKey: leagueKey,
        home: homeTeam,
        away: awayTeam,
        homeScore: score(home),
        awayScore: score(away),
        status: matchStatus,
        startsAt: dateRaw == null ? null : DateTime.tryParse(dateRaw),
        minute: minute,
        source: 'espn',
        homeEspnId: teamId(home),
        awayEspnId: teamId(away),
        homeEn: homeTeam,
        awayEn: awayTeam,
        espnEventId: id,
      );
    } catch (_) {
      return null;
    }
  }

  final int id;
  final String leagueKey;
  final String home;
  final String away;
  final int? homeScore;
  final int? awayScore;
  final String? matchday;
  final String status; // finished | live | upcoming
  final DateTime? startsAt;
  final int? minute;
  final Prediction? prediction;
  final String? myPick;
  final String source; // 'seed' or 'espn'

  /// ESPN team ids (for logos) and English display names, when known.
  /// Seed matches may carry Arabic names only; English names come from
  /// the ESPN overlay and are never invented.
  final int? homeEspnId;
  final int? awayEspnId;
  final String? homeEn;
  final String? awayEn;

  /// ESPN event id for the live summary endpoint (null for seed-only
  /// matches that never surfaced on ESPN).
  final int? espnEventId;

  bool get isLive => status == 'live';
  bool get isFinished => status == 'finished';
  bool get isUpcoming => status == 'upcoming';
  bool get hasScore => homeScore != null && awayScore != null;

  /// Display name in the requested language. English falls back to the
  /// stored (Arabic) name when no English name is known — never invented.
  String displayHome(bool english) =>
      english && homeEn != null && homeEn!.isNotEmpty ? homeEn! : home;
  String displayAway(bool english) =>
      english && awayEn != null && awayEn!.isNotEmpty ? awayEn! : away;

  String get scoreText => hasScore ? '$homeScore - $awayScore' : '—';

  String get statusLabel {
    if (isLive) return minute != null ? "مباشر • $minute'" : 'مباشر';
    if (isFinished) return 'انتهت';
    return 'لم تبدأ';
  }
}

class AnalysisItem {
  const AnalysisItem({
    required this.id,
    required this.matchId,
    required this.kind,
    required this.body,
  });

  factory AnalysisItem.fromSeedJson(Map<String, dynamic> json) {
    return AnalysisItem(
      id: json['id'] as int,
      matchId: json['m'] as int,
      kind: json['k'] as String,
      body: json['b'] as String,
    );
  }

  final int id;
  final int matchId;
  final String kind; // pre | post
  final String body;

  bool get isPreMatch => kind == 'pre';
}

class Broadcaster {
  const Broadcaster({
    required this.leagueKey,
    required this.network,
    required this.platform,
    this.url,
    this.channels,
    this.note,
    this.region,
  });

  factory Broadcaster.fromSeedJson(Map<String, dynamic> json) {
    return Broadcaster(
      leagueKey: json['l'] as String,
      network: json['n'] as String,
      platform: json['p'] as String,
      url: json['u'] as String?,
      channels: json['c'] as String?,
      note: json['t'] as String?,
      region: json['r'] as String?,
    );
  }

  final String leagueKey;
  final String network;
  final String platform;
  final String? url;
  final String? channels;
  final String? note;
  final String? region;
}

class Competition {
  const Competition(this.key, this.nameAr, [this.espnSlug, this.nameEn]);

  final String key;
  final String nameAr;

  /// ESPN scoreboard slug, or null when the competition has no ESPN feed
  /// and the app must rely on the bundled seed only.
  final String? espnSlug;

  /// English name for the bilingual UI (static map, never translated
  /// on the fly).
  final String? nameEn;
}

/// The 24 competitions covered by the website, in display order.
const List<Competition> kCompetitions = <Competition>[
  Competition('egypt', 'الدوري المصري الممتاز', 'egy.1',
      'Egyptian Premier League'),
  Competition('england', 'الدوري الإنجليزي الممتاز', 'eng.1',
      'English Premier League'),
  Competition('spain', 'الدوري الإسباني', 'esp.1', 'La Liga'),
  Competition('italy', 'الدوري الإيطالي', 'ita.1', 'Serie A'),
  Competition('germany', 'الدوري الألماني', 'ger.1', 'Bundesliga'),
  Competition('france', 'الدوري الفرنسي', 'fra.1', 'Ligue 1'),
  Competition(
      'champions', 'دوري أبطال أوروبا', 'uefa.champions', 'UEFA Champions League'),
  Competition(
      'europa', 'الدوري الأوروبي', 'uefa.europa', 'UEFA Europa League'),
  Competition('caf', 'دوري أبطال أفريقيا', null, 'CAF Champions League'),
  Competition('afcon', 'كأس الأمم الأفريقية', null, 'Africa Cup of Nations'),
  Competition('worldcup', 'كأس العالم', null, 'FIFA World Cup'),
  Competition('euro', 'كأس الأمم الأوروبية', null, 'UEFA Euro'),
  Competition('copa', 'كوبا أمريكا', null, 'Copa América'),
  Competition('asia_nat', 'كأس آسيا', null, 'AFC Asian Cup'),
  Competition('netherlands', 'الدوري الهولندي', 'ned.1', 'Eredivisie'),
  Competition('portugal', 'الدوري البرتغالي', 'por.1', 'Primeira Liga'),
  Competition('turkey', 'الدوري التركي', 'tur.1', 'Süper Lig'),
  Competition('belgium', 'الدوري البلجيكي', 'bel.1', 'Belgian Pro League'),
  Competition('scotland', 'الدوري الاسكتلندي', 'sco.1',
      'Scottish Premiership'),
  Competition('saudi', 'الدوري السعودي', 'sau.1', 'Saudi Pro League'),
  Competition('usa', 'الدوري الأمريكي', 'usa.1', 'Major League Soccer'),
  Competition('brazil', 'الدوري البرازيلي', 'bra.1', 'Brasileirão'),
  Competition('argentina', 'الدوري الأرجنتيني', 'arg.1',
      'Argentine Primera División'),
  Competition('intl', 'مباريات ودية دولية', null, 'International Friendlies'),
];

String competitionName(String key, {bool english = false}) {
  for (final c in kCompetitions) {
    if (c.key == key) {
      if (english && c.nameEn != null) return c.nameEn!;
      return c.nameAr;
    }
  }
  return key;
}

/// One row of a league standings table (ESPN apis/v2 standings).
class StandingEntry {
  const StandingEntry({
    required this.rank,
    required this.team,
    this.espnId,
    required this.played,
    required this.won,
    required this.drawn,
    required this.lost,
    required this.goalsFor,
    required this.goalsAgainst,
    required this.points,
  });

  factory StandingEntry.fromEspnJson(Map<String, dynamic> json) {
    final team = json['team'] as Map? ?? const {};
    int stat(String name) {
      final stats = json['stats'] as List? ?? const [];
      for (final s in stats) {
        final m = s as Map<String, dynamic>;
        if (m['name'] == name) {
          final v = m['value'];
          if (v is num) return v.toInt();
          return int.tryParse(v.toString()) ?? 0;
        }
      }
      return 0;
    }

    int? teamId() {
      final raw = team['id'];
      if (raw is int) return raw;
      return raw == null ? null : int.tryParse(raw.toString());
    }

    return StandingEntry(
      rank: stat('rank'),
      team: team['displayName'] as String? ?? '',
      espnId: teamId(),
      played: stat('gamesPlayed'),
      won: stat('wins'),
      drawn: stat('ties'),
      lost: stat('losses'),
      goalsFor: stat('pointsFor'),
      goalsAgainst: stat('pointsAgainst'),
      points: stat('points'),
    );
  }

  final int rank;
  final String team;
  final int? espnId;
  final int played;
  final int won;
  final int drawn;
  final int lost;
  final int goalsFor;
  final int goalsAgainst;
  final int points;

  int get goalDifference => goalsFor - goalsAgainst;
}

/// One row of a top-scorers list (ESPN statistics endpoint).
class ScorerEntry {
  const ScorerEntry({
    required this.rank,
    required this.player,
    required this.team,
    this.teamEspnId,
    required this.goals,
    required this.assists,
    required this.matches,
  });

  factory ScorerEntry.fromEspnLeader(Map<String, dynamic> json, int rank) {
    final athlete = json['athlete'] as Map? ?? const {};
    final team = json['team'] as Map? ?? const {};
    int statValue(String name) {
      final stats = json['statistics'] as List? ?? const [];
      for (final s in stats) {
        final m = s as Map<String, dynamic>;
        if (m['name'] == name) {
          final v = m['value'];
          if (v is num) return v.toInt();
          return int.tryParse(v.toString()) ?? 0;
        }
      }
      return 0;
    }

    int? teamId() {
      final raw = team['id'];
      if (raw is int) return raw;
      return raw == null ? null : int.tryParse(raw.toString());
    }

    final goals = (json['value'] is num)
        ? (json['value'] as num).toInt()
        : int.tryParse(json['value'].toString()) ?? 0;
    return ScorerEntry(
      rank: rank,
      player: athlete['displayName'] as String? ?? '',
      team: team['displayName'] as String? ?? '',
      teamEspnId: teamId(),
      goals: goals,
      assists: statValue('goalAssists'),
      matches: statValue('appearances'),
    );
  }

  final int rank;
  final String player;
  final String team;
  final int? teamEspnId;
  final int goals;
  final int assists;
  final int matches;
}

/// One goal in a match, from the ESPN summary endpoint.
class MatchScorer {
  const MatchScorer({
    required this.minute,
    required this.player,
    required this.isHome,
    this.isPenalty = false,
    this.isOwnGoal = false,
  });

  final String minute;
  final String player;
  final bool isHome;
  final bool isPenalty;
  final bool isOwnGoal;
}

/// One comparative stat row (possession, shots, ...) for a match.
class MatchStatRow {
  const MatchStatRow({
    required this.key,
    required this.homeDisplay,
    required this.awayDisplay,
    required this.homeValue,
    required this.awayValue,
  });

  final String key; // possession | shots | shotsOnTarget | corners
  final String homeDisplay;
  final String awayDisplay;
  final double homeValue;
  final double awayValue;
}

/// One player in a lineup.
class LineupPlayer {
  const LineupPlayer({
    required this.name,
    this.jersey,
    required this.starter,
    this.position,
  });

  final String name;
  final String? jersey;
  final bool starter;
  final String? position;
}

/// One team's lineup for a match.
class LineupTeam {
  const LineupTeam({
    required this.teamName,
    this.formation,
    required this.starters,
    required this.subs,
  });

  final String teamName;
  final String? formation;
  final List<LineupPlayer> starters;
  final List<LineupPlayer> subs;
}

/// Full match depth from the ESPN summary endpoint. Any section may be
/// empty when the endpoint does not provide it — the UI then shows an
/// honest "not available" state and never invents data.
class MatchDetailData {
  const MatchDetailData({
    required this.scorers,
    required this.stats,
    required this.lineups,
  });

  factory MatchDetailData.fromEspnSummary(
    Map<String, dynamic> json,
    int? homeEspnId,
    int? awayEspnId,
  ) {
    // Scorers live in header.competitions[0].details (scoringPlay only).
    final scorers = <MatchScorer>[];
    try {
      final header = json['header'] as Map?;
      final comps = header?['competitions'] as List?;
      if (comps != null && comps.isNotEmpty) {
        final details = (comps.first as Map)['details'] as List? ?? const [];
        for (final d in details) {
          final m = d as Map<String, dynamic>;
          if (m['scoringPlay'] != true) continue;
          final team = m['team'] as Map?;
          final teamIdRaw = team?['id'];
          final teamId = teamIdRaw is int
              ? teamIdRaw
              : int.tryParse(teamIdRaw.toString());
          final participants = m['participants'] as List? ?? const [];
          final athlete = participants.isNotEmpty
              ? (participants.first as Map)['athlete'] as Map?
              : null;
          final clock = m['clock'] as Map?;
          scorers.add(MatchScorer(
            minute: clock?['displayValue'] as String? ?? '',
            player: athlete?['displayName'] as String? ?? '',
            isHome: teamId != null && teamId == homeEspnId,
            isPenalty: m['penaltyKick'] == true,
            isOwnGoal: m['ownGoal'] == true,
          ));
        }
      }
    } catch (_) {
      // Defensive: keep whatever was parsed so far.
    }

    // Comparative stats live in boxscore.teams[].statistics.
    const wanted = <String>{
      'possessionPct',
      'totalShots',
      'shotsOnTarget',
      'wonCorners',
    };
    final stats = <MatchStatRow>[];
    try {
      final box = json['boxscore'] as Map?;
      final teams = box?['teams'] as List? ?? const [];
      Map<String, dynamic>? homeTeam;
      Map<String, dynamic>? awayTeam;
      for (final t in teams) {
        final m = t as Map<String, dynamic>;
        if (m['homeAway'] == 'home') homeTeam = m;
        if (m['homeAway'] == 'away') awayTeam = m;
      }

      Map<String, Map<String, dynamic>> statMap(
        Map<String, dynamic>? team,
      ) {
        final out = <String, Map<String, dynamic>>{};
        final list = team?['statistics'] as List? ?? const [];
        for (final s in list) {
          final m = s as Map<String, dynamic>;
          final name = m['name'] as String?;
          if (name != null) out[name] = m;
        }
        return out;
      }

      final homeStats = statMap(homeTeam);
      final awayStats = statMap(awayTeam);
      double numValue(Map<String, dynamic>? stat) {
        if (stat == null) return 0;
        final v = stat['value'];
        if (v is num) return v.toDouble();
        return double.tryParse(v.toString()) ?? 0;
      }

      for (final key in wanted) {
        final h = homeStats[key];
        final a = awayStats[key];
        if (h == null && a == null) continue;
        stats.add(MatchStatRow(
          key: key,
          homeDisplay: h?['displayValue'] as String? ?? '—',
          awayDisplay: a?['displayValue'] as String? ?? '—',
          homeValue: numValue(h),
          awayValue: numValue(a),
        ));
      }
    } catch (_) {
      // Keep whatever was parsed so far.
    }

    // Lineups live in rosters[].
    final lineups = <LineupTeam>[];
    try {
      final rosters = json['rosters'] as List? ?? const [];
      for (final r in rosters) {
        final m = r as Map<String, dynamic>;
        final team = m['team'] as Map?;
        final roster = m['roster'] as List? ?? const [];
        final starters = <LineupPlayer>[];
        final subs = <LineupPlayer>[];
        for (final p in roster) {
          final pm = p as Map<String, dynamic>;
          final athlete = pm['athlete'] as Map?;
          final pos = pm['position'] as Map?;
          final player = LineupPlayer(
            name: athlete?['displayName'] as String? ?? '',
            jersey: pm['jersey'] as String?,
            starter: pm['starter'] == true,
            position: pos?['abbreviation'] as String?,
          );
          if (player.name.isEmpty) continue;
          if (player.starter) {
            starters.add(player);
          } else {
            subs.add(player);
          }
        }
        lineups.add(LineupTeam(
          teamName: team?['displayName'] as String? ?? '',
          formation: m['formation'] as String?,
          starters: starters,
          subs: subs,
        ));
      }
    } catch (_) {
      // Keep whatever was parsed so far.
    }

    return MatchDetailData(
      scorers: scorers,
      stats: stats,
      lineups: lineups,
    );
  }

  final List<MatchScorer> scorers;
  final List<MatchStatRow> stats;
  final List<LineupTeam> lineups;

  bool get hasScorers => scorers.isNotEmpty;
  bool get hasStats => stats.isNotEmpty;
  bool get hasLineups => lineups.any((l) => l.starters.isNotEmpty);
}
