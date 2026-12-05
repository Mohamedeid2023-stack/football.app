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

  bool get isLive => status == 'live';
  bool get isFinished => status == 'finished';
  bool get isUpcoming => status == 'upcoming';
  bool get hasScore => homeScore != null && awayScore != null;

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
  const Competition(this.key, this.nameAr, [this.espnSlug]);

  final String key;
  final String nameAr;

  /// ESPN scoreboard slug, or null when the competition has no ESPN feed
  /// and the app must rely on the bundled seed only.
  final String? espnSlug;
}

/// The 24 competitions covered by the website, in display order.
const List<Competition> kCompetitions = <Competition>[
  Competition('egypt', 'الدوري المصري الممتاز', 'egy.1'),
  Competition('england', 'الدوري الإنجليزي الممتاز', 'eng.1'),
  Competition('spain', 'الدوري الإسباني', 'esp.1'),
  Competition('italy', 'الدوري الإيطالي', 'ita.1'),
  Competition('germany', 'الدوري الألماني', 'ger.1'),
  Competition('france', 'الدوري الفرنسي', 'fra.1'),
  Competition('champions', 'دوري أبطال أوروبا', 'uefa.champions'),
  Competition('europa', 'الدوري الأوروبي', 'uefa.europa'),
  Competition('caf', 'دوري أبطال أفريقيا'),
  Competition('afcon', 'كأس الأمم الأفريقية'),
  Competition('worldcup', 'كأس العالم'),
  Competition('euro', 'كأس الأمم الأوروبية'),
  Competition('copa', 'كوبا أمريكا'),
  Competition('asia_nat', 'كأس آسيا'),
  Competition('netherlands', 'الدوري الهولندي', 'ned.1'),
  Competition('portugal', 'الدوري البرتغالي', 'por.1'),
  Competition('turkey', 'الدوري التركي', 'tur.1'),
  Competition('belgium', 'الدوري البلجيكي', 'bel.1'),
  Competition('scotland', 'الدوري الاسكتلندي', 'sco.1'),
  Competition('saudi', 'الدوري السعودي', 'sau.1'),
  Competition('usa', 'الدوري الأمريكي', 'usa.1'),
  Competition('brazil', 'الدوري البرازيلي', 'bra.1'),
  Competition('argentina', 'الدوري الأرجنتيني', 'arg.1'),
  Competition('intl', 'مباريات ودية دولية'),
];

String competitionName(String key) {
  for (final c in kCompetitions) {
    if (c.key == key) return c.nameAr;
  }
  return key;
}
