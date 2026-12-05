import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'data_service.dart';
import 'match_detail.dart';
import 'models.dart';
import 'widgets.dart';

void main() {
  runApp(const FootballApp());
}

class FootballApp extends StatelessWidget {
  const FootballApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'نتائج وتحليلات وتوقعات',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: AppColors.bg,
        primaryColor: AppColors.deepGreen,
        fontFamily: 'Cairo',
        colorScheme: const ColorScheme.dark(
          primary: AppColors.lime,
          secondary: AppColors.lime,
          surface: AppColors.card,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.deepGreen,
          foregroundColor: Colors.white,
          centerTitle: true,
        ),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: AppColors.deepGreen,
          selectedItemColor: AppColors.lime,
          unselectedItemColor: AppColors.textMuted,
          type: BottomNavigationBarType.fixed,
        ),
        cardTheme: CardThemeData(
          color: AppColors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: AppColors.cardBorder),
          ),
        ),
      ),
      home: const HomeShell(),
    );
  }
}

const List<String> _tabTitles = <String>[
  'نتائج وتحليلات وتوقعات',
  'النتائج والمباريات',
  'المركز المباشر',
  'أقوى التوقعات',
];

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final FootballRepository _repo = FootballRepository();
  SeedData? _seed;
  List<FootballMatch> _matches = const [];
  bool _loading = true;
  String? _error;
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool forceEspn = false}) async {
    try {
      final seed = await _repo.loadSeed();
      if (!mounted) return;
      setState(() {
        _seed = seed;
        _matches = seed.matches;
        _loading = false;
      });
      final fresh = await _repo.fetchEspn(force: forceEspn);
      if (!mounted) return;
      setState(() {
        _matches = FootballRepository.merge(seed.matches, fresh);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'تعذر تحميل البيانات';
      });
    }
  }

  void _openMatch(FootballMatch match) {
    final seed = _seed;
    if (seed == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MatchDetailScreen(
          match: match,
          analyses: seed.analyses,
          broadcaster: broadcasterFor(match.leagueKey, seed.broadcasters),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_tabTitles[_tab])),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.lime),
            )
          : _error != null
              ? Center(child: Text(_error!))
              : _buildTab(),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _tab,
        onTap: (i) => setState(() => _tab = i),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'الرئيسية',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.list_alt),
            label: 'النتائج',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.live_tv),
            label: 'مباشر',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.analytics),
            label: 'التوقعات',
          ),
        ],
      ),
    );
  }

  Widget _buildTab() {
    switch (_tab) {
      case 1:
        return ResultsTab(matches: _matches, onOpen: _openMatch);
      case 2:
        return LiveTab(
          matches: _matches,
          onRefresh: () => _load(forceEspn: true),
          onOpen: _openMatch,
        );
      case 3:
        return PredictionsTab(matches: _matches, onOpen: _openMatch);
      case 0:
      default:
        return HomeTab(matches: _matches, onOpen: _openMatch);
    }
  }
}

class HomeTab extends StatelessWidget {
  const HomeTab({super.key, required this.matches, required this.onOpen});

  final List<FootballMatch> matches;
  final void Function(FootballMatch) onOpen;

  @override
  Widget build(BuildContext context) {
    final live = matches.where((m) => m.isLive).toList();
    final withPrediction = matches.where((m) => m.prediction != null).toList()
      ..sort(
        (a, b) =>
            b.prediction!.confidence.compareTo(a.prediction!.confidence),
      );
    final featured = withPrediction.take(3).toList();
    final now = DateTime.now();
    final today = matches.where((m) {
      if (m.startsAt == null) return false;
      final d = m.startsAt!.toLocal();
      return d.year == now.year && d.month == now.month && d.day == now.day;
    }).toList();
    final todayList = today.isEmpty
        ? matches.where((m) => m.isFinished).take(8).toList()
        : today;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _heroHeader(),
          SectionHeader(title: 'مباشر الآن', count: live.length),
          if (live.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text(
                'لا توجد مباريات مباشرة الآن — تابع مباريات اليوم بالأسفل.',
                style: TextStyle(color: AppColors.textMuted),
              ),
            )
          else
            SizedBox(
              height: 132,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                itemCount: live.length,
                itemBuilder: (context, i) => _liveStripCard(live[i]),
              ),
            ),
          SectionHeader(title: 'أقوى التوقعات', count: featured.length),
          for (final m in featured) MatchCard(match: m, onTap: () => onOpen(m)),
          SectionHeader(
            title: today.isEmpty ? 'أحدث النتائج' : 'مباريات اليوم',
            count: todayList.length,
          ),
          for (final m in todayList)
            MatchCard(match: m, onTap: () => onOpen(m)),
          const SizedBox(height: 16),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'المصدر: بيانات الموقع + ESPN. التوقعات تقديرات ذكاء اصطناعي '
              'وليست نصائح مراهنة.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: AppColors.textMuted),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _heroHeader() {
    return Stack(
      children: [
        Container(
          height: 210,
          width: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF0B3D2E),
                Color(0xFF0A2E22),
                Color(0xFF14532D),
              ],
            ),
          ),
        ),
        Container(
          height: 210,
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(-0.7, -0.6),
              radius: 0.9,
              colors: [Color(0x33A3E635), Colors.transparent],
            ),
          ),
        ),
        Container(
          height: 210,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.transparent,
                AppColors.bg.withValues(alpha: 0.35),
                AppColors.bg,
              ],
            ),
          ),
        ),
        const PositionedDirectional(
          start: 16,
          bottom: 16,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'نتائج • تحليلات • توقعات',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'كل الدوريات العالمية والمنتخبات — أول بأول',
                style: TextStyle(fontSize: 13, color: AppColors.lime),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _liveStripCard(FootballMatch m) {
    return Container(
      width: 250,
      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.liveRed.withValues(alpha: 0.6)),
      ),
      child: InkWell(
        onTap: () => onOpen(m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.circle,
                  size: 8,
                  color: AppColors.liveRed,
                ),
                const SizedBox(width: 6),
                Text(
                  m.statusLabel,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.liveRed,
                  ),
                ),
                const Spacer(),
                Text(
                  competitionName(m.leagueKey),
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              m.home,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            Text(
              m.away,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            const Spacer(),
            Text(
              m.scoreText,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.lime,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ResultsTab extends StatefulWidget {
  const ResultsTab({super.key, required this.matches, required this.onOpen});

  final List<FootballMatch> matches;
  final void Function(FootballMatch) onOpen;

  @override
  State<ResultsTab> createState() => _ResultsTabState();
}

class _ResultsTabState extends State<ResultsTab> {
  String _query = '';
  String _league = 'all';

  @override
  Widget build(BuildContext context) {
    final filtered = widget.matches.where((m) {
      if (_league != 'all' && m.leagueKey != _league) return false;
      if (_query.isEmpty) return true;
      final q = _query.trim().toLowerCase();
      return m.home.toLowerCase().contains(q) ||
          m.away.toLowerCase().contains(q) ||
          competitionName(m.leagueKey).contains(_query.trim());
    }).toList();

    final groups = <String, List<FootballMatch>>{};
    for (final m in filtered) {
      groups.putIfAbsent(m.leagueKey, () => []).add(m);
    }
    final orderedKeys = kCompetitions
        .map((c) => c.key)
        .where(groups.containsKey)
        .toList();

    final rows = <_ResultsRow>[];
    for (final key in orderedKeys) {
      rows.add(_ResultsRow.header(key, groups[key]!.length));
      for (final m in groups[key]!) {
        rows.add(_ResultsRow.match(m));
      }
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          child: TextField(
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              hintText: 'ابحث عن فريق أو بطولة...',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: AppColors.card,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.cardBorder),
              ),
            ),
          ),
        ),
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            children: [
              _chip('all', 'الكل'),
              for (final c in kCompetitions) _chip(c.key, c.nameAr),
            ],
          ),
        ),
        Expanded(
          child: rows.isEmpty
              ? const Center(
                  child: Text(
                    'لا توجد نتائج مطابقة',
                    style: TextStyle(color: AppColors.textMuted),
                  ),
                )
              : ListView.builder(
                  itemCount: rows.length,
                  itemBuilder: (context, i) {
                    final row = rows[i];
                    if (row.isHeader) {
                      return SectionHeader(
                        title: competitionName(row.leagueKey!),
                        count: row.count,
                      );
                    }
                    final m = row.match!;
                    return MatchCard(
                      match: m,
                      onTap: () => widget.onOpen(m),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _chip(String key, String label) {
    final selected = _league == key;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => setState(() => _league = key),
        selectedColor: AppColors.lime,
        backgroundColor: AppColors.card,
        labelStyle: TextStyle(
          color: selected ? Colors.black : Colors.white,
          fontWeight: selected ? FontWeight.bold : FontWeight.normal,
        ),
        side: const BorderSide(color: AppColors.cardBorder),
      ),
    );
  }
}

class _ResultsRow {
  _ResultsRow.header(this.leagueKey, this.count) : match = null;
  _ResultsRow.match(this.match)
      : leagueKey = null,
        count = null;

  final String? leagueKey;
  final int? count;
  final FootballMatch? match;

  bool get isHeader => match == null;
}

class LiveTab extends StatefulWidget {
  const LiveTab({
    super.key,
    required this.matches,
    required this.onRefresh,
    required this.onOpen,
  });

  final List<FootballMatch> matches;
  final Future<void> Function() onRefresh;
  final void Function(FootballMatch) onOpen;

  @override
  State<LiveTab> createState() => _LiveTabState();
}

class _LiveTabState extends State<LiveTab> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(
      const Duration(seconds: 60),
      (_) => widget.onRefresh(),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final live = widget.matches.where((m) => m.isLive).toList();
    return RefreshIndicator(
      onRefresh: widget.onRefresh,
      color: AppColors.lime,
      child: live.isEmpty
          ? ListView(
              children: const [
                SizedBox(height: 120),
                Center(
                  child: Text(
                    'لا توجد مباريات مباشرة الآن.\nاسحب للتحديث.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textMuted, height: 1.8),
                  ),
                ),
              ],
            )
          : ListView.builder(
              itemCount: live.length,
              itemBuilder: (context, i) {
                final m = live[i];
                return MatchCard(match: m, onTap: () => widget.onOpen(m));
              },
            ),
    );
  }
}

class PredictionsTab extends StatelessWidget {
  const PredictionsTab({super.key, required this.matches, required this.onOpen});

  final List<FootballMatch> matches;
  final void Function(FootballMatch) onOpen;

  @override
  Widget build(BuildContext context) {
    final preds = matches.where((m) => m.prediction != null).toList()
      ..sort(
        (a, b) =>
            b.prediction!.confidence.compareTo(a.prediction!.confidence),
      );
    return ListView.builder(
      itemCount: preds.length + 1,
      itemBuilder: (context, i) {
        if (i == 0) {
          return const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Text(
              'أقوى التوقعات مرتبة حسب ثقة النموذج. '
              'كل توقع تقدير ذكاء اصطناعي وليس نصيحة مراهنة.',
              style: TextStyle(color: AppColors.textMuted, height: 1.7),
            ),
          );
        }
        final m = preds[i - 1];
        final p = m.prediction!;
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          child: InkWell(
            onTap: () => onOpen(m),
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    competitionName(m.leagueKey),
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${m.home} × ${m.away}',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.deepGreen,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'المتوقع: ${p.predictedScore ?? '—'}',
                          style: const TextStyle(
                            color: AppColors.lime,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${p.favoriteLabel} ${p.confidence}%',
                        style: const TextStyle(color: Colors.white),
                      ),
                    ],
                  ),
                  if (p.reason != null && p.reason!.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      p.reason!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                        height: 1.6,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
