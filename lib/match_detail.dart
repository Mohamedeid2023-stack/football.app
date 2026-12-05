import 'package:flutter/material.dart';

import 'data_service.dart';
import 'favorites.dart';
import 'l10n.dart';
import 'models.dart';
import 'widgets.dart';

/// Match detail: score, favorite stars, AI prediction, analysis,
/// broadcaster, and — when ESPN provides it — scorers, stats and lineups.
/// Sections the endpoint does not provide show an honest "not available"
/// state instead of invented data.
class MatchDetailScreen extends StatefulWidget {
  const MatchDetailScreen({
    super.key,
    required this.match,
    required this.analyses,
    required this.broadcaster,
    required this.repo,
    required this.isArabic,
    required this.favorites,
  });

  final FootballMatch match;
  final List<AnalysisItem> analyses;
  final Broadcaster? broadcaster;
  final FootballRepository repo;
  final bool isArabic;
  final FavoritesStore favorites;

  @override
  State<MatchDetailScreen> createState() => _MatchDetailScreenState();
}

class _MatchDetailScreenState extends State<MatchDetailScreen> {
  MatchDetailData? _detail;
  bool _loadingDetail = false;
  bool _detailUnavailable = false;

  bool get _ar => widget.isArabic;

  @override
  void initState() {
    super.initState();
    if (widget.match.espnEventId != null) {
      _loadingDetail = true;
      widget.repo.fetchMatchDetail(widget.match).then((data) {
        if (!mounted) return;
        setState(() {
          _loadingDetail = false;
          if (data == null) {
            _detailUnavailable = true;
          } else {
            _detail = data;
          }
        });
      });
    } else {
      _detailUnavailable = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final match = widget.match;
    final matchAnalyses =
        widget.analyses.where((a) => a.matchId == match.id).toList();
    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        title: Text(competitionName(match.leagueKey, english: !_ar)),
        backgroundColor: p.deepGreen,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _scoreCard(p),
            const SizedBox(height: 16),
            if (_loadingDetail)
              _sectionCard(
                p,
                title: L10n.t('scorers', _ar),
                child: const Center(
                  child: Padding(
                    padding: EdgeInsets.all(12),
                    child: CircularProgressIndicator(),
                  ),
                ),
              )
            else if (_detail != null) ...[
              if (_detail!.hasScorers) ...[
                _sectionCard(
                  p,
                  title: L10n.t('scorers', _ar),
                  child: _scorersList(p),
                ),
                const SizedBox(height: 16),
              ],
              if (_detail!.hasStats) ...[
                _sectionCard(
                  p,
                  title: L10n.t('stats', _ar),
                  child: MatchStatBars(
                    stats: _detail!.stats,
                    isArabic: _ar,
                  ),
                ),
                const SizedBox(height: 16),
              ],
              if (_detail!.hasLineups) ...[
                _sectionCard(
                  p,
                  title: L10n.t('lineups', _ar),
                  child: _lineupsList(p),
                ),
                const SizedBox(height: 16),
              ],
              if (!_detail!.hasScorers &&
                  !_detail!.hasStats &&
                  !_detail!.hasLineups)
                _unavailableCard(p),
              if (!_detail!.hasScorers &&
                  !_detail!.hasStats &&
                  !_detail!.hasLineups)
                const SizedBox(height: 16),
            ] else if (_detailUnavailable) ...[
              _unavailableCard(p),
              const SizedBox(height: 16),
            ],
            if (match.prediction != null) ...[
              _sectionCard(
                p,
                title: L10n.t('aiPrediction', _ar),
                child: PredictionBars(
                  prediction: match.prediction!,
                  isArabic: _ar,
                ),
              ),
              const SizedBox(height: 16),
            ],
            if (matchAnalyses.isNotEmpty) ...[
              _sectionCard(
                p,
                title: L10n.t('analysis', _ar),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final a in matchAnalyses) ...[
                      Text(
                        a.isPreMatch
                            ? L10n.t('preAnalysis', _ar)
                            : L10n.t('postAnalysis', _ar),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: p.accent,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        a.body,
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.8,
                          color: p.text,
                        ),
                      ),
                      if (a != matchAnalyses.last)
                        Divider(color: p.cardBorder, height: 24),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            _sectionCard(
              p,
              title: L10n.t('watchWhere', _ar),
              child: widget.broadcaster == null
                  ? Text(
                      L10n.t('notVerifiedBroadcaster', _ar),
                      style: TextStyle(fontSize: 13, color: p.muted),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.broadcaster!.network,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: p.text,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          widget.broadcaster!.platform,
                          style: TextStyle(fontSize: 14, color: p.accent),
                        ),
                        if (widget.broadcaster!.channels != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            widget.broadcaster!.channels!,
                            style: TextStyle(fontSize: 13, color: p.muted),
                          ),
                        ],
                        if (widget.broadcaster!.note != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            widget.broadcaster!.note!,
                            style: TextStyle(
                              fontSize: 13,
                              color: p.muted,
                              height: 1.6,
                            ),
                          ),
                        ],
                      ],
                    ),
            ),
            const SizedBox(height: 16),
            Text(
              L10n.t('sourceNoteDetail', _ar),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: p.muted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _unavailableCard(Palette p) {
    return _sectionCard(
      p,
      title: L10n.t('scorers', _ar),
      child: Text(
        L10n.t('notAvailableDetail', _ar),
        style: TextStyle(fontSize: 13, color: p.muted, height: 1.7),
      ),
    );
  }

  Widget _scorersList(Palette p) {
    final detail = _detail!;
    final match = widget.match;
    return Column(
      children: [
        for (final s in detail.scorers)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              children: [
                SizedBox(
                  width: 44,
                  child: Text(
                    s.minute,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: p.accent,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    s.player,
                    style: TextStyle(fontSize: 14, color: p.text),
                  ),
                ),
                if (s.isPenalty)
                  Text(
                    L10n.t('penalty', _ar),
                    style: TextStyle(fontSize: 11, color: p.muted),
                  ),
                if (s.isOwnGoal)
                  Text(
                    L10n.t('ownGoal', _ar),
                    style: TextStyle(fontSize: 11, color: p.muted),
                  ),
                const SizedBox(width: 8),
                TeamLogo(
                  espnId: s.isHome ? match.homeEspnId : match.awayEspnId,
                  name: s.isHome
                      ? match.displayHome(_ar)
                      : match.displayAway(_ar),
                  size: 22,
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _lineupsList(Palette p) {
    final detail = _detail!;
    return Column(
      children: [
        for (final team in detail.lineups) ...[
          Row(
            children: [
              Expanded(
                child: Text(
                  team.teamName,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: p.text,
                  ),
                ),
              ),
              if (team.formation != null)
                Text(
                  team.formation!,
                  style: TextStyle(fontSize: 12, color: p.muted),
                ),
            ],
          ),
          const SizedBox(height: 6),
          for (final player in team.starters)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  SizedBox(
                    width: 30,
                    child: Text(
                      player.jersey ?? '',
                      style: TextStyle(fontSize: 12, color: p.muted),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      player.name,
                      style: TextStyle(fontSize: 13, color: p.text),
                    ),
                  ),
                  if (player.position != null)
                    Text(
                      player.position!,
                      style: TextStyle(fontSize: 11, color: p.muted),
                    ),
                ],
              ),
            ),
          if (team.subs.isNotEmpty)
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text(
                L10n.t('substitutes', _ar),
                style: TextStyle(fontSize: 13, color: p.accent),
              ),
              children: [
                for (final player in team.subs)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 30,
                          child: Text(
                            player.jersey ?? '',
                            style:
                                TextStyle(fontSize: 12, color: p.muted),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            player.name,
                            style:
                                TextStyle(fontSize: 13, color: p.text),
                          ),
                        ),
                        if (player.position != null)
                          Text(
                            player.position!,
                            style:
                                TextStyle(fontSize: 11, color: p.muted),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          if (team != detail.lineups.last) const SizedBox(height: 14),
        ],
      ],
    );
  }

  Widget _scoreCard(Palette p) {
    final match = widget.match;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.cardBorder),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (match.matchday != null && match.matchday!.isNotEmpty)
                Text(
                  "${L10n.t('round', _ar)} ${match.matchday}",
                  style: TextStyle(fontSize: 12, color: p.muted),
                )
              else
                const SizedBox.shrink(),
              StatusChip(match: match, isArabic: _ar),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  children: [
                    TeamLogo(
                      espnId: match.homeEspnId,
                      name: match.displayHome(_ar),
                      size: 52,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      match.displayHome(_ar),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: p.text,
                      ),
                    ),
                    ListenableBuilder(
                      listenable: widget.favorites,
                      builder: (_, _) {
                        final followed = widget.favorites
                            .isTeamFollowed(match, true);
                        return IconButton(
                          icon: Icon(
                            followed ? Icons.star : Icons.star_border,
                            color:
                                followed ? Colors.amber : p.muted,
                          ),
                          tooltip: followed
                              ? L10n.t('favorites', _ar)
                              : L10n.t('favorites', _ar),
                          onPressed: () =>
                              widget.favorites.toggleTeam(match, true),
                        );
                      },
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  match.scoreText,
                  style: TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.bold,
                    color: p.accent,
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  children: [
                    TeamLogo(
                      espnId: match.awayEspnId,
                      name: match.displayAway(_ar),
                      size: 52,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      match.displayAway(_ar),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: p.text,
                      ),
                    ),
                    ListenableBuilder(
                      listenable: widget.favorites,
                      builder: (_, _) {
                        final followed = widget.favorites
                            .isTeamFollowed(match, false);
                        return IconButton(
                          icon: Icon(
                            followed ? Icons.star : Icons.star_border,
                            color:
                                followed ? Colors.amber : p.muted,
                          ),
                          onPressed: () =>
                              widget.favorites.toggleTeam(match, false),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            "${L10n.t('kickoff', _ar)}: ${formatKickoffText(match.startsAt, _ar)}",
            style: TextStyle(fontSize: 12, color: p.muted),
          ),
        ],
      ),
    );
  }

  Widget _sectionCard(Palette p,
      {required String title, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: p.text,
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
