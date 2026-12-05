import 'package:flutter/material.dart';

import 'data_service.dart';
import 'models.dart';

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

class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.count});

  final String title;
  final int? count;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 20,
            decoration: BoxDecoration(
              color: AppColors.lime,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          if (count != null) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.deepGreen,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '$count',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.lime,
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
  const StatusChip({super.key, required this.match});

  final FootballMatch match;

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color fg;
    final String label;
    if (match.isLive) {
      bg = AppColors.liveRed;
      fg = Colors.white;
      label = match.statusLabel;
    } else if (match.isFinished) {
      bg = AppColors.deepGreen;
      fg = Colors.white;
      label = 'انتهت';
    } else {
      bg = Colors.transparent;
      fg = AppColors.lime;
      label = formatKickoff(match.startsAt);
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: match.isUpcoming
            ? Border.all(color: AppColors.lime.withValues(alpha: 0.5))
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (match.isLive)
            Container(
              width: 7,
              height: 7,
              margin: const EdgeInsetsDirectional.only(end: 5),
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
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
  const MatchCard({super.key, required this.match, required this.onTap});

  final FootballMatch match;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.card,
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.cardBorder),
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
                  Expanded(
                    child: Text(
                      competitionName(match.leagueKey),
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                  if (match.matchday != null && match.matchday!.isNotEmpty)
                    Text(
                      'الجولة ${match.matchday}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                  const SizedBox(width: 8),
                  StatusChip(match: match),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      match.home,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 76,
                    child: Text(
                      match.hasScore
                          ? match.scoreText
                          : (match.isLive ? match.scoreText : 'VS'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: match.isLive
                            ? AppColors.lime
                            : Colors.white,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      match.away,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
              if (match.prediction != null) ...[
                const SizedBox(height: 6),
                Text(
                  'التوقع: ${match.prediction!.predictedScore ?? ''} • ${match.prediction!.favoriteLabel}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.lime,
                  ),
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
  const PredictionBars({super.key, required this.prediction});

  final Prediction prediction;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _bar('فوز صاحب الأرض', prediction.homeWin, AppColors.lime),
        const SizedBox(height: 8),
        _bar('تعادل', prediction.draw, Colors.white70),
        const SizedBox(height: 8),
        _bar('فوز الضيف', prediction.awayWin, AppColors.liveRed),
        if (prediction.predictedScore != null) ...[
          const SizedBox(height: 12),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.deepGreen,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              'النتيجة المتوقعة: ${prediction.predictedScore}',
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
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textMuted,
              height: 1.6,
            ),
          ),
        ],
        const SizedBox(height: 10),
        const Text(
          'توقع بالذكاء الاصطناعي — تقدير وليس نصيحة مراهنة.',
          style: TextStyle(fontSize: 11, color: AppColors.textMuted),
        ),
      ],
    );
  }

  Widget _bar(String label, int value, Color color) {
    return Row(
      children: [
        SizedBox(
          width: 110,
          child: Text(
            label,
            style: const TextStyle(fontSize: 12, color: Colors.white),
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: value / 100,
              minHeight: 10,
              backgroundColor: Colors.white10,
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
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }
}
