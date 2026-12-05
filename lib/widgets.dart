import 'package:flutter/material.dart';

import 'l10n.dart';
import 'models.dart';
import 'news_service.dart';

/// Shared colors: dark green + lime, matching the website.
class AppColors {
  static const Color bg = Color(0xFF06110C);
  static const Color card = Color(0xFF0F241B);
  static const Color cardBorder = Color(0xFF1E4030);
  static const Color deepGreen = Color(0xFF0B3D2E);
  static const Color lime = Color(0xFFC6F135);
  static const Color textMuted = Color(0xFF9DB8A6);
  static const Color liveRed = Color(0xFFE5484D);
}

/// Light theme palette (same brand, readable on white).
class AppColorsLight {
  static const Color bg = Color(0xFFF2F5F1);
  static const Color card = Color(0xFFFFFFFF);
  static const Color cardBorder = Color(0xFFDCE5DB);
  static const Color deepGreen = Color(0xFF0B3D2E);
  static const Color lime = Color(0xFF1E9E50);
  static const Color textMuted = Color(0xFF5F7268);
  static const Color liveRed = Color(0xFFE5484D);
}

/// Theme-aware palette resolved from the current brightness.
class Palette {
  const Palette({
    required this.bg,
    required this.card,
    required this.cardBorder,
    required this.deepGreen,
    required this.accent,
    required this.text,
    required this.muted,
    required this.liveRed,
  });

  static const Palette dark = Palette(
    bg: AppColors.bg,
    card: AppColors.card,
    cardBorder: AppColors.cardBorder,
    deepGreen: AppColors.deepGreen,
    accent: AppColors.lime,
    text: Colors.white,
    muted: AppColors.textMuted,
    liveRed: AppColors.liveRed,
  );

  static const Palette light = Palette(
    bg: AppColorsLight.bg,
    card: AppColorsLight.card,
    cardBorder: AppColorsLight.cardBorder,
    deepGreen: AppColorsLight.deepGreen,
    accent: AppColorsLight.lime,
    text: Color(0xFF10231A),
    muted: AppColorsLight.textMuted,
    liveRed: AppColorsLight.liveRed,
  );

  static Palette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;

  final Color bg;
  final Color card;
  final Color cardBorder;
  final Color deepGreen;
  final Color accent;
  final Color text;
  final Color muted;
  final Color liveRed;
}

String initialsFor(String name) {
  final words =
      name.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  if (words.length >= 2) {
    return (words[0][0] + words[1][0]).toUpperCase();
  }
  if (words.isEmpty) return '?';
  final w = words.first;
  return w.length >= 2 ? w.substring(0, 2).toUpperCase() : w.toUpperCase();
}

const List<Color> _avatarColors = <Color>[
  Color(0xFF0B3D2E),
  Color(0xFF144992),
  Color(0xFF7A1F2B),
  Color(0xFF5B4A8A),
  Color(0xFF8A6D1B),
  Color(0xFF1F6B6B),
  Color(0xFF6B3A1F),
  Color(0xFF2E5AAC),
];

/// Team logo from the ESPN CDN when the ESPN team id is known,
/// otherwise a colored circle with the team initials.
class TeamLogo extends StatelessWidget {
  const TeamLogo({
    super.key,
    this.espnId,
    required this.name,
    this.size = 30,
  });

  final int? espnId;
  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: _avatarColors[name.hashCode.abs() % _avatarColors.length],
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        initialsFor(name),
        style: TextStyle(
          fontSize: size * 0.32,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    );
    if (espnId == null) return fallback;
    return SizedBox(
      width: size,
      height: size,
      child: ClipOval(
        child: Image.network(
          'https://a.espncdn.com/i/teamlogos/soccer/500/$espnId.png',
          width: size,
          height: size,
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => fallback,
        ),
      ),
    );
  }
}

/// Small circle with league initials (leagues have no reliable logo id).
class LeagueAvatar extends StatelessWidget {
  const LeagueAvatar({super.key, required this.name, this.size = 26});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.deepGreen,
        shape: BoxShape.circle,
        border: Border.all(color: Palette.of(context).cardBorder),
      ),
      alignment: Alignment.center,
      child: Text(
        initialsFor(name),
        style: TextStyle(
          fontSize: size * 0.3,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    );
  }
}

/// Pulsing dot for live matches (like 365Scores / SofaScore).
class PulsingDot extends StatefulWidget {
  const PulsingDot({
    super.key,
    this.color = Colors.white,
    this.size = 8,
  });

  final Color color;
  final double size;

  @override
  State<PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<PulsingDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 1, end: 0.25).animate(_controller),
      child: Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          color: widget.color,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.count});

  final String title;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 20,
            decoration: BoxDecoration(
              color: p.accent,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: p.text,
            ),
          ),
          if (count != null) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: p.deepGreen,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '$count',
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.match, this.isArabic = true});

  final FootballMatch match;
  final bool isArabic;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final Color bg;
    final Color fg;
    final String label;
    if (match.isLive) {
      bg = p.liveRed;
      fg = Colors.white;
      label = match.minute != null
          ? "${L10n.t('liveLabel', isArabic)} • ${match.minute}'"
          : L10n.t('liveLabel', isArabic);
    } else if (match.isFinished) {
      bg = p.deepGreen;
      fg = Colors.white;
      label = L10n.t('finished', isArabic);
    } else {
      bg = Colors.transparent;
      fg = p.accent;
      label = formatKickoffText(match.startsAt, isArabic);
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: match.isUpcoming
            ? Border.all(color: p.accent.withValues(alpha: 0.5))
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (match.isLive)
            const Padding(
              padding: EdgeInsetsDirectional.only(end: 5),
              child: PulsingDot(size: 7),
            ),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

class MatchCard extends StatelessWidget {
  const MatchCard({
    super.key,
    required this.match,
    required this.onTap,
    this.isArabic = true,
  });

  final FootballMatch match;
  final VoidCallback onTap;
  final bool isArabic;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Card(
      color: p.card,
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: p.cardBorder),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Column(
            children: [
              Row(
                children: [
                  LeagueAvatar(
                    name: competitionName(match.leagueKey,
                        english: !isArabic),
                    size: 22,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      competitionName(match.leagueKey,
                          english: !isArabic),
                      style: TextStyle(fontSize: 11, color: p.muted),
                    ),
                  ),
                  if (match.matchday != null && match.matchday!.isNotEmpty)
                    Text(
                      "${L10n.t('round', isArabic)} ${match.matchday}",
                      style: TextStyle(fontSize: 11, color: p.muted),
                    ),
                  const SizedBox(width: 8),
                  StatusChip(match: match, isArabic: isArabic),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  TeamLogo(
                    espnId: match.homeEspnId,
                    name: match.displayHome(isArabic),
                    size: 30,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      match.displayHome(isArabic),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: p.text,
                      ),
                    ),
                  ),
                  Container(
                    width: 64,
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    decoration: BoxDecoration(
                      color: match.isLive
                          ? p.liveRed.withValues(alpha: 0.12)
                          : p.deepGreen.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      match.hasScore
                          ? match.scoreText
                          : (match.isLive ? match.scoreText : 'VS'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        color: match.isLive ? p.liveRed : p.text,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      match.displayAway(isArabic),
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: p.text,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TeamLogo(
                    espnId: match.awayEspnId,
                    name: match.displayAway(isArabic),
                    size: 30,
                  ),
                ],
              ),
              if (match.prediction != null) ...[
                const SizedBox(height: 8),
                Text(
                  "${L10n.t('predictionLabel', isArabic)}: ${match.prediction!.predictedScore ?? ''} • ${match.prediction!.favoriteLabelFor(isArabic)}",
                  style: TextStyle(fontSize: 11, color: p.accent),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Win/draw/loss percentage bars for an AI prediction.
class PredictionBars extends StatelessWidget {
  const PredictionBars({
    super.key,
    required this.prediction,
    this.isArabic = true,
  });

  final Prediction prediction;
  final bool isArabic;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Column(
      children: [
        _bar(context, L10n.t('homeWin', isArabic), prediction.homeWin,
            p.accent),
        const SizedBox(height: 8),
        _bar(context, L10n.t('draw', isArabic), prediction.draw,
            p.muted),
        const SizedBox(height: 8),
        _bar(context, L10n.t('awayWin', isArabic), prediction.awayWin,
            p.liveRed),
        if (prediction.predictedScore != null) ...[
          const SizedBox(height: 12),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: p.deepGreen,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              "${L10n.t('predictedScoreLabel', isArabic)}: ${prediction.predictedScore}",
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ],
        if (prediction.reason != null && prediction.reason!.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(
            prediction.reason!,
            style: TextStyle(
              fontSize: 13,
              color: p.muted,
              height: 1.6,
            ),
          ),
        ],
        const SizedBox(height: 10),
        Text(
          L10n.t('aiDisclaimer', isArabic),
          style: TextStyle(fontSize: 11, color: p.muted),
        ),
      ],
    );
  }

  Widget _bar(
    BuildContext context,
    String label,
    int value,
    Color color,
  ) {
    final p = Palette.of(context);
    return Row(
      children: [
        SizedBox(
          width: 110,
          child: Text(
            label,
            style: TextStyle(fontSize: 12, color: p.text),
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: value / 100,
              minHeight: 10,
              backgroundColor: p.text.withValues(alpha: 0.08),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 38,
          child: Text(
            '$value%',
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: p.text,
            ),
          ),
        ),
      ],
    );
  }
}

/// League standings table (ESPN data).
class StandingsTable extends StatelessWidget {
  const StandingsTable({
    super.key,
    required this.entries,
    this.isArabic = true,
  });

  final List<StandingEntry> entries;
  final bool isArabic;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final headerStyle = TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.bold,
      color: p.muted,
    );
    Widget cell(String text, {bool bold = false, double width = 30}) {
      return SizedBox(
        width: width,
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            fontWeight: bold ? FontWeight.bold : FontWeight.normal,
            color: p.text,
          ),
        ),
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: Row(
            children: [
              SizedBox(width: 24, child: Text('#', style: headerStyle)),
              Expanded(child: Text(L10n.t('team', isArabic), style: headerStyle)),
              cell(L10n.t('played', isArabic)),
              cell(L10n.t('won', isArabic)),
              cell(L10n.t('drawn', isArabic)),
              cell(L10n.t('lost', isArabic)),
              cell(L10n.t('gd', isArabic)),
              cell(L10n.t('points', isArabic), bold: true),
            ],
          ),
        ),
        const Divider(height: 1),
        for (final e in entries)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 7),
            child: Row(
              children: [
                SizedBox(
                  width: 24,
                  child: Text(
                    '${e.rank}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: e.rank <= 4 ? p.accent : p.muted,
                    ),
                  ),
                ),
                TeamLogo(espnId: e.espnId, name: e.team, size: 22),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    e.team,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, color: p.text),
                  ),
                ),
                cell('${e.played}'),
                cell('${e.won}'),
                cell('${e.drawn}'),
                cell('${e.lost}'),
                cell(e.goalDifference > 0 ? '+${e.goalDifference}' : '${e.goalDifference}'),
                cell('${e.points}', bold: true),
              ],
            ),
          ),
      ],
    );
  }
}

/// Top scorers list (ESPN statistics endpoint).
class ScorersList extends StatelessWidget {
  const ScorersList({
    super.key,
    required this.scorers,
    this.isArabic = true,
  });

  final List<ScorerEntry> scorers;
  final bool isArabic;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Column(
      children: [
        for (final s in scorers)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Row(
              children: [
                SizedBox(
                  width: 24,
                  child: Text(
                    '${s.rank}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: p.accent,
                    ),
                  ),
                ),
                TeamLogo(espnId: s.teamEspnId, name: s.team, size: 24),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.player,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: p.text,
                        ),
                      ),
                      Text(
                        s.team,
                        style: TextStyle(fontSize: 11, color: p.muted),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${s.goals}',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: p.text,
                      ),
                    ),
                    Text(
                      L10n.t('goals', isArabic),
                      style: TextStyle(fontSize: 10, color: p.muted),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Comparative stat bars for a match (possession, shots, ...).
class MatchStatBars extends StatelessWidget {
  const MatchStatBars({
    super.key,
    required this.stats,
    this.isArabic = true,
  });

  final List<MatchStatRow> stats;
  final bool isArabic;

  String _label(String key) {
    switch (key) {
      case 'possessionPct':
        return L10n.t('possession', isArabic);
      case 'totalShots':
        return L10n.t('shots', isArabic);
      case 'shotsOnTarget':
        return L10n.t('shotsOnTarget', isArabic);
      case 'wonCorners':
        return L10n.t('corners', isArabic);
      default:
        return key;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Column(
      children: [
        for (final s in stats) ...[
          Row(
            children: [
              SizedBox(
                width: 52,
                child: Text(
                  s.homeDisplay,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: p.text,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  _label(s.key),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: p.muted),
                ),
              ),
              SizedBox(
                width: 52,
                child: Text(
                  s.awayDisplay,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: p.text,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Builder(
            builder: (_) {
              final total = s.homeValue + s.awayValue;
              final homeShare = total <= 0 ? 0.5 : s.homeValue / total;
              return Row(
                children: [
                  Expanded(
                    flex: (homeShare * 100).round().clamp(1, 99),
                    child: Container(
                      height: 6,
                      decoration: BoxDecoration(
                        color: p.accent,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                  Expanded(
                    flex: ((1 - homeShare) * 100).round().clamp(1, 99),
                    child: Container(
                      height: 6,
                      decoration: BoxDecoration(
                        color: p.text.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

/// One news headline card.
class NewsCard extends StatelessWidget {
  const NewsCard({
    super.key,
    required this.item,
    required this.onTap,
    this.isArabic = true,
  });

  final NewsItem item;
  final VoidCallback onTap;
  final bool isArabic;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Card(
      color: p.card,
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: p.cardBorder),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: item.imageUrl != null
                    ? Image.network(
                        item.imageUrl!,
                        width: 84,
                        height: 84,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) =>
                            _newsPlaceholder(p),
                      )
                    : _newsPlaceholder(p),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        height: 1.5,
                        color: p.text,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${item.sourceName(isArabic)} • ${item.publishedAt == null ? '' : relativeTime(item.publishedAt!, isArabic)}',
                      style: TextStyle(fontSize: 11, color: p.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _newsPlaceholder(Palette p) {
    return Container(
      width: 84,
      height: 84,
      color: p.deepGreen,
      alignment: Alignment.center,
      child: const Icon(
        Icons.article_outlined,
        color: Colors.white70,
        size: 30,
      ),
    );
  }
}
