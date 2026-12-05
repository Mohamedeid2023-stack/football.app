import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:url_launcher/url_launcher.dart';

import 'data_service.dart';
import 'favorites.dart';
import 'l10n.dart';
import 'match_detail.dart';
import 'models.dart';
import 'news_service.dart';
import 'widgets.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final appLocale = AppLocale();
  final favorites = FavoritesStore();
  await Future.wait([appLocale.load(), favorites.load()]);
  runApp(FootballApp(appLocale: appLocale, favorites: favorites));
}

ThemeData _buildTheme(Brightness brightness) {
  final p = brightness == Brightness.dark ? Palette.dark : Palette.light;
  return ThemeData(
    brightness: brightness,
    scaffoldBackgroundColor: p.bg,
    primaryColor: p.deepGreen,
    fontFamily: 'Cairo',
    colorScheme: ColorScheme(
      brightness: brightness,
      primary: p.accent,
      onPrimary: brightness == Brightness.dark ? Colors.black : Colors.white,
      secondary: p.accent,
      onSecondary: Colors.white,
      surface: p.card,
      onSurface: p.text,
      error: p.liveRed,
      onError: Colors.white,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: p.deepGreen,
      foregroundColor: Colors.white,
      centerTitle: true,
    ),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: p.deepGreen,
      selectedItemColor: AppColors.lime,
      unselectedItemColor: Colors.white60,
      type: BottomNavigationBarType.fixed,
    ),
    cardTheme: CardThemeData(
      color: p.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: p.cardBorder),
      ),
    ),
  );
}

class FootballApp extends StatelessWidget {
  const FootballApp({
    super.key,
    required this.appLocale,
    required this.favorites,
  });

  final AppLocale appLocale;
  final FavoritesStore favorites;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appLocale,
      builder: (context, _) {
        return MaterialApp(
          title: L10n.t('appTitle', appLocale.isArabic),
          debugShowCheckedModeBanner: false,
          locale: appLocale.locale,
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: _buildTheme(Brightness.light),
          darkTheme: _buildTheme(Brightness.dark),
          themeMode: appLocale.themeMode,
          home: HomeShell(appLocale: appLocale, favorites: favorites),
        );
      },
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.appLocale,
    required this.favorites,
  });

  final AppLocale appLocale;
  final FavoritesStore favorites;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final FootballRepository _repo = FootballRepository();
  final NewsRepository _newsRepo = NewsRepository();
  SeedData? _seed;
  List<FootballMatch> _matches = const [];
  bool _loading = true;
  String? _error;
  int _tab = 0;

  bool get _ar => widget.appLocale.isArabic;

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
        _error = L10n.t('loadError', _ar);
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
          repo: _repo,
          isArabic: _ar,
          favorites: widget.favorites,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final titles = <String>[
      L10n.t('appTitle', _ar),
      L10n.t('results', _ar),
      L10n.t('live', _ar),
      L10n.t('predictions', _ar),
      L10n.t('news', _ar),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_tab]),
        actions: [
          LanguageMenuButton(appLocale: widget.appLocale),
          ThemeToggleButton(appLocale: widget.appLocale),
        ],
      ),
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
        items: [
          BottomNavigationBarItem(
            icon: const Icon(Icons.home),
            label: L10n.t('home', _ar),
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.list_alt),
            label: L10n.t('results', _ar),
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.live_tv),
            label: L10n.t('live', _ar),
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.analytics),
            label: L10n.t('predictions', _ar),
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.article_outlined),
            label: L10n.t('news', _ar),
          ),
        ],
      ),
    );
  }

  Widget _buildTab() {
    switch (_tab) {
      case 1:
        return ResultsTab(
          matches: _matches,
          repo: _repo,
          favorites: widget.favorites,
          isArabic: _ar,
          onOpen: _openMatch,
        );
      case 2:
        return LiveTab(
          matches: _matches,
          isArabic: _ar,
          onRefresh: () => _load(forceEspn: true),
          onOpen: _openMatch,
        );
      case 3:
        return PredictionsTab(
          matches: _matches,
          isArabic: _ar,
          onOpen: _openMatch,
        );
      case 4:
        return NewsTab(
          repo: _newsRepo,
          favorites: widget.favorites,
          isArabic: _ar,
        );
      case 0:
      default:
        return HomeTab(
          matches: _matches,
          isArabic: _ar,
          favorites: widget.favorites,
          onOpen: _openMatch,
        );
    }
  }
}

/// Globe menu that switches the app language (Arabic/English).
/// Persists the choice via [AppLocale].
class LanguageMenuButton extends StatelessWidget {
  const LanguageMenuButton({super.key, required this.appLocale});

  final AppLocale appLocale;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.language),
      tooltip: L10n.t('language', appLocale.isArabic),
      onSelected: (code) => appLocale.setLanguage(code),
      itemBuilder: (_) => const [
        PopupMenuItem(value: 'ar', child: Text('العربية')),
        PopupMenuItem(value: 'en', child: Text('English')),
      ],
    );
  }
}

/// Toggles the dark/light theme (persisted via [AppLocale]).
class ThemeToggleButton extends StatelessWidget {
  const ThemeToggleButton({super.key, required this.appLocale});

  final AppLocale appLocale;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(appLocale.isDark ? Icons.light_mode : Icons.dark_mode),
      tooltip: appLocale.isDark
          ? L10n.t('lightTheme', appLocale.isArabic)
          : L10n.t('darkTheme', appLocale.isArabic),
      onPressed: () => appLocale.toggleTheme(),
    );
  }
}

class HomeTab extends StatelessWidget {
  const HomeTab({
    super.key,
    required this.matches,
    required this.isArabic,
    required this.favorites,
    required this.onOpen,
  });

  final List<FootballMatch> matches;
  final bool isArabic;
  final FavoritesStore favorites;
  final void Function(FootballMatch) onOpen;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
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
    final followed = favorites.hasFavorites
        ? favorites.followedMatches(matches)
        : const <FootballMatch>[];

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _heroHeader(p),
          if (followed.isNotEmpty) ...[
            SectionHeader(
              title: L10n.t('followedMatches', isArabic),
              count: followed.length,
            ),
            for (final m in followed.take(5))
              MatchCard(
                match: m,
                isArabic: isArabic,
                onTap: () => onOpen(m),
              ),
          ],
          SectionHeader(
            title: L10n.t('liveNow', isArabic),
            count: live.length,
          ),
          if (live.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text(
                L10n.t('noLiveNow', isArabic),
                style: TextStyle(color: p.muted),
              ),
            )
          else
            SizedBox(
              height: 150,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                itemCount: live.length,
                itemBuilder: (context, i) => _liveStripCard(live[i], p),
              ),
            ),
          SectionHeader(
            title: L10n.t('topPredictions', isArabic),
            count: featured.length,
          ),
          for (final m in featured)
            MatchCard(
              match: m,
              isArabic: isArabic,
              onTap: () => onOpen(m),
            ),
          SectionHeader(
            title: today.isEmpty
                ? L10n.t('latestResults', isArabic)
                : L10n.t('todaysMatches', isArabic),
            count: todayList.length,
          ),
          for (final m in todayList)
            MatchCard(
              match: m,
              isArabic: isArabic,
              onTap: () => onOpen(m),
            ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              L10n.t('sourceNote', isArabic),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: p.muted),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _heroHeader(Palette p) {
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
                p.bg.withValues(alpha: 0.35),
                p.bg,
              ],
            ),
          ),
        ),
        PositionedDirectional(
          start: 16,
          bottom: 16,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                L10n.t('heroTitle', isArabic),
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                L10n.t('heroSubtitle', isArabic),
                style: const TextStyle(fontSize: 13, color: AppColors.lime),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _liveStripCard(FootballMatch m, Palette p) {
    return Container(
      width: 250,
      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.liveRed.withValues(alpha: 0.6)),
      ),
      child: InkWell(
        onTap: () => onOpen(m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const PulsingDot(color: AppColors.liveRed, size: 8),
                const SizedBox(width: 6),
                Text(
                  m.minute != null
                      ? "${L10n.t('liveLabel', isArabic)} • ${m.minute}'"
                      : L10n.t('liveLabel', isArabic),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.liveRed,
                  ),
                ),
                const Spacer(),
                Text(
                  competitionName(m.leagueKey, english: !isArabic),
                  style: TextStyle(fontSize: 11, color: p.muted),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                TeamLogo(
                  espnId: m.homeEspnId,
                  name: m.displayHome(isArabic),
                  size: 22,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    m.displayHome(isArabic),
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: p.text,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                TeamLogo(
                  espnId: m.awayEspnId,
                  name: m.displayAway(isArabic),
                  size: 22,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    m.displayAway(isArabic),
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: p.text,
                    ),
                  ),
                ),
              ],
            ),
            const Spacer(),
            Text(
              m.scoreText,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: p.accent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ResultsTab extends StatefulWidget {
  const ResultsTab({
    super.key,
    required this.matches,
    required this.repo,
    required this.favorites,
    required this.isArabic,
    required this.onOpen,
  });

  final List<FootballMatch> matches;
  final FootballRepository repo;
  final FavoritesStore favorites;
  final bool isArabic;
  final void Function(FootballMatch) onOpen;

  @override
  State<ResultsTab> createState() => _ResultsTabState();
}

class _ResultsTabState extends State<ResultsTab> {
  String _query = '';
  String _league = 'all';
  bool _favOnly = false;
  bool _standingsView = false;
  String _standingsLeague = 'england';
  List<StandingEntry>? _standings;
  List<ScorerEntry>? _scorers;
  bool _standingsLoading = false;

  bool get _ar => widget.isArabic;

  List<Competition> get _espnLeagues =>
      kCompetitions.where((c) => c.espnSlug != null).toList();

  Future<void> _loadStandings() async {
    setState(() {
      _standingsLoading = true;
      _standings = null;
      _scorers = null;
    });
    final results = await Future.wait([
      widget.repo.fetchStandings(_standingsLeague),
      widget.repo.fetchTopScorers(_standingsLeague),
    ]);
    if (!mounted) return;
    setState(() {
      _standingsLoading = false;
      _standings = results[0] as List<StandingEntry>?;
      _scorers = results[1] as List<ScorerEntry>?;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final filtered = widget.matches.where((m) {
      if (_favOnly && !widget.favorites.isMatchFollowed(m)) return false;
      if (_league != 'all' && m.leagueKey != _league) return false;
      if (_query.isEmpty) return true;
      final q = _query.trim().toLowerCase();
      return m.displayHome(_ar).toLowerCase().contains(q) ||
          m.displayAway(_ar).toLowerCase().contains(q) ||
          m.home.toLowerCase().contains(q) ||
          m.away.toLowerCase().contains(q) ||
          competitionName(m.leagueKey, english: !_ar)
              .toLowerCase()
              .contains(q);
    }).toList();

    final groups = <String, List<FootballMatch>>{};
    for (final m in filtered) {
      groups.putIfAbsent(m.leagueKey, () => []).add(m);
    }
    final orderedKeys =
        kCompetitions.map((c) => c.key).where(groups.containsKey).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          child: TextField(
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              hintText: L10n.t('searchHint', _ar),
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: p.card,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: p.cardBorder),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: SegmentedButton<bool>(
            segments: [
              ButtonSegment<bool>(
                value: false,
                label: Text(L10n.t('matchesTab', _ar)),
                icon: const Icon(Icons.sports_soccer, size: 18),
              ),
              ButtonSegment<bool>(
                value: true,
                label: Text(L10n.t('standings', _ar)),
                icon: const Icon(Icons.table_chart, size: 18),
              ),
            ],
            selected: {_standingsView},
            onSelectionChanged: (selected) {
              final toStandings = selected.first;
              setState(() => _standingsView = toStandings);
              if (toStandings) _loadStandings();
            },
          ),
        ),
        if (!_standingsView)
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              children: [
                _chip('all', L10n.t('all', _ar)),
                if (widget.favorites.hasFavorites)
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                    child: ChoiceChip(
                      label: Text('★ ${L10n.t('favoritesOnly', _ar)}'),
                      selected: _favOnly,
                      onSelected: (_) =>
                          setState(() => _favOnly = !_favOnly),
                      selectedColor: Colors.amber,
                      backgroundColor: p.card,
                      labelStyle: TextStyle(
                        color: _favOnly ? Colors.black : p.text,
                        fontWeight:
                            _favOnly ? FontWeight.bold : FontWeight.normal,
                      ),
                      side: BorderSide(color: p.cardBorder),
                    ),
                  ),
                for (final c in kCompetitions)
                  _chip(
                    c.key,
                    competitionName(c.key, english: !_ar),
                  ),
              ],
            ),
          )
        else
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              children: [
                for (final c in _espnLeagues)
                  _standingsChip(
                    c.key,
                    competitionName(c.key, english: !_ar),
                  ),
              ],
            ),
          ),
        Expanded(
          child: _standingsView
              ? _standingsBody(p)
              : _matchesBody(p, filtered, orderedKeys, groups),
        ),
      ],
    );
  }

  Widget _standingsBody(Palette p) {
    if (_standingsLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_standings == null)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                L10n.t('notAvailableStandings', _ar),
                style: TextStyle(color: p.muted, height: 1.7),
              ),
            )
          else ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: p.cardBorder),
              ),
              child: StandingsTable(
                entries: _standings!,
                isArabic: _ar,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              L10n.t('standingsSource', _ar),
              style: TextStyle(fontSize: 11, color: p.muted),
            ),
            SectionHeader(
              title: L10n.t('topScorers', _ar),
              count: _scorers?.length,
            ),
            if (_scorers == null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  L10n.t('notAvailableScorers', _ar),
                  style: TextStyle(color: p.muted, height: 1.7),
                ),
              )
            else
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: p.cardBorder),
                ),
                child: ScorersList(scorers: _scorers!, isArabic: _ar),
              ),
            const SizedBox(height: 16),
          ],
        ],
      ),
    );
  }

  Widget _matchesBody(
    Palette p,
    List<FootballMatch> filtered,
    List<String> orderedKeys,
    Map<String, List<FootballMatch>> groups,
  ) {
    if (filtered.isEmpty) {
      return Center(
        child: Text(
          _favOnly
              ? L10n.t('noFavoriteMatches', _ar)
              : L10n.t('noResults', _ar),
          style: TextStyle(color: p.muted),
        ),
      );
    }
    final rows = <_ResultsRow>[];
    for (final key in orderedKeys) {
      rows.add(_ResultsRow.header(key, groups[key]!.length));
      for (final m in groups[key]!) {
        rows.add(_ResultsRow.match(m));
      }
    }
    return ListView.builder(
      itemCount: rows.length,
      itemBuilder: (context, i) {
        final row = rows[i];
        if (row.isHeader) {
          return SectionHeader(
            title: competitionName(row.leagueKey!, english: !_ar),
            count: row.count,
          );
        }
        final m = row.match!;
        return MatchCard(
          match: m,
          isArabic: _ar,
          onTap: () => widget.onOpen(m),
        );
      },
    );
  }

  Widget _chip(String key, String label) {
    final p = Palette.of(context);
    final selected = _league == key;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => setState(() => _league = key),
        selectedColor: p.accent,
        backgroundColor: p.card,
        labelStyle: TextStyle(
          color: selected
              ? (Theme.of(context).brightness == Brightness.dark
                  ? Colors.black
                  : Colors.white)
              : p.text,
          fontWeight: selected ? FontWeight.bold : FontWeight.normal,
        ),
        side: BorderSide(color: p.cardBorder),
      ),
    );
  }

  Widget _standingsChip(String key, String label) {
    final p = Palette.of(context);
    final selected = _standingsLeague == key;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) {
          setState(() => _standingsLeague = key);
          _loadStandings();
        },
        selectedColor: p.accent,
        backgroundColor: p.card,
        labelStyle: TextStyle(
          color: selected
              ? (Theme.of(context).brightness == Brightness.dark
                  ? Colors.black
                  : Colors.white)
              : p.text,
          fontWeight: selected ? FontWeight.bold : FontWeight.normal,
        ),
        side: BorderSide(color: p.cardBorder),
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
    required this.isArabic,
    required this.onRefresh,
    required this.onOpen,
  });

  final List<FootballMatch> matches;
  final bool isArabic;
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
    final p = Palette.of(context);
    final live = widget.matches.where((m) => m.isLive).toList();
    return RefreshIndicator(
      onRefresh: widget.onRefresh,
      color: p.accent,
      child: live.isEmpty
          ? ListView(
              children: [
                const SizedBox(height: 120),
                Center(
                  child: Text(
                    L10n.t('noLivePull', widget.isArabic),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: p.muted, height: 1.8),
                  ),
                ),
              ],
            )
          : ListView.builder(
              itemCount: live.length,
              itemBuilder: (context, i) {
                final m = live[i];
                return MatchCard(
                  match: m,
                  isArabic: widget.isArabic,
                  onTap: () => widget.onOpen(m),
                );
              },
            ),
    );
  }
}

class PredictionsTab extends StatelessWidget {
  const PredictionsTab({
    super.key,
    required this.matches,
    required this.isArabic,
    required this.onOpen,
  });

  final List<FootballMatch> matches;
  final bool isArabic;
  final void Function(FootballMatch) onOpen;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final preds = matches.where((m) => m.prediction != null).toList()
      ..sort(
        (a, b) =>
            b.prediction!.confidence.compareTo(a.prediction!.confidence),
      );
    return ListView.builder(
      itemCount: preds.length + 1,
      itemBuilder: (context, i) {
        if (i == 0) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Text(
              L10n.t('predictionsIntro', isArabic),
              style: TextStyle(color: p.muted, height: 1.7),
            ),
          );
        }
        final m = preds[i - 1];
        final pr = m.prediction!;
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
                    competitionName(m.leagueKey, english: !isArabic),
                    style: TextStyle(fontSize: 11, color: p.muted),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${m.displayHome(isArabic)} × ${m.displayAway(isArabic)}',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: p.text,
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
                          color: p.deepGreen,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          "${L10n.t('expectedScore', isArabic)}: ${pr.predictedScore ?? '—'}",
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${pr.favoriteLabelFor(isArabic)} ${pr.confidence}%',
                        style: TextStyle(color: p.text),
                      ),
                    ],
                  ),
                  if (pr.reason != null && pr.reason!.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      pr.reason!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: p.muted,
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

class NewsTab extends StatefulWidget {
  const NewsTab({
    super.key,
    required this.repo,
    required this.favorites,
    required this.isArabic,
  });

  final NewsRepository repo;
  final FavoritesStore favorites;
  final bool isArabic;

  @override
  State<NewsTab> createState() => _NewsTabState();
}

class _NewsTabState extends State<NewsTab> {
  List<NewsItem> _items = const [];
  bool _loading = true;
  String? _error;
  String _source = 'all';
  Timer? _timer;

  bool get _ar => widget.isArabic;

  @override
  void initState() {
    super.initState();
    _load(initial: true);
    _timer = Timer.periodic(
      const Duration(minutes: 15),
      (_) => _load(),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load({bool initial = false, bool force = false}) async {
    if (initial) {
      final cached = await widget.repo.loadCached();
      if (!mounted) return;
      if (cached.isNotEmpty) {
        setState(() {
          _items = cached;
          _loading = false;
        });
      }
    }
    try {
      final items = await widget.repo.fetchAll(force: force);
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
        _error = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        if (_items.isEmpty) _error = L10n.t('loadError', _ar);
      });
    }
  }

  List<NewsItem> get _visible {
    if (_source == 'followed') {
      return _items
          .where((i) => widget.favorites.headlineMentionsFollowed(i.title))
          .toList();
    }
    if (_source == 'all') return _items;
    return _items.where((i) => i.sourceId == _source).toList();
  }

  Future<void> _open(NewsItem item) async {
    final uri = Uri.tryParse(item.link);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final visible = _visible;
    return Column(
      children: [
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            children: [
              _sourceChip('all', L10n.t('allNews', _ar)),
              if (widget.favorites.hasFavorites)
                _sourceChip('followed', L10n.t('followedNews', _ar)),
              for (final f in kNewsFeeds)
                _sourceChip(f.id, f.name(_ar)),
            ],
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _error!,
                            style: TextStyle(color: p.muted),
                          ),
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: () => _load(force: true),
                            child: Text(L10n.t('retry', _ar)),
                          ),
                        ],
                      ),
                    )
                  : visible.isEmpty
                      ? RefreshIndicator(
                          onRefresh: () => _load(force: true),
                          color: p.accent,
                          child: ListView(
                            children: [
                              const SizedBox(height: 120),
                              Center(
                                child: Text(
                                  L10n.t('noNews', _ar),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: p.muted,
                                    height: 1.8,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: () => _load(force: true),
                          color: p.accent,
                          child: ListView.builder(
                            itemCount: visible.length,
                            itemBuilder: (context, i) {
                              final item = visible[i];
                              return NewsCard(
                                item: item,
                                isArabic: _ar,
                                onTap: () => _open(item),
                              );
                            },
                          ),
                        ),
        ),
      ],
    );
  }

  Widget _sourceChip(String id, String label) {
    final p = Palette.of(context);
    final selected = _source == id;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => setState(() => _source = id),
        selectedColor: p.accent,
        backgroundColor: p.card,
        labelStyle: TextStyle(
          color: selected
              ? (Theme.of(context).brightness == Brightness.dark
                  ? Colors.black
                  : Colors.white)
              : p.text,
          fontWeight: selected ? FontWeight.bold : FontWeight.normal,
        ),
        side: BorderSide(color: p.cardBorder),
      ),
    );
  }
}
