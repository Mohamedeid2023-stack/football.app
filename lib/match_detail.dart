import 'package:flutter/material.dart';

import 'data_service.dart';
import 'models.dart';
import 'widgets.dart';

/// Match detail: score, status, AI prediction, analysis and broadcaster.
class MatchDetailScreen extends StatelessWidget {
  const MatchDetailScreen({
    super.key,
    required this.match,
    required this.analyses,
    required this.broadcaster,
  });

  final FootballMatch match;
  final List<AnalysisItem> analyses;
  final Broadcaster? broadcaster;

  @override
  Widget build(BuildContext context) {
    final matchAnalyses =
        analyses.where((a) => a.matchId == match.id).toList();
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: Text(competitionName(match.leagueKey)),
        backgroundColor: AppColors.deepGreen,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _scoreCard(),
            const SizedBox(height: 16),
            if (match.prediction != null) ...[
              _sectionCard(
                title: 'توقع الذكاء الاصطناعي',
                child: PredictionBars(prediction: match.prediction!),
              ),
              const SizedBox(height: 16),
            ],
            if (matchAnalyses.isNotEmpty) ...[
              _sectionCard(
                title: 'التحليل',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final a in matchAnalyses) ...[
                      Text(
                        a.isPreMatch
                            ? 'تحليل ما قبل المباراة'
                            : 'تحليل ما بعد المباراة',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppColors.lime,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        a.body,
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.8,
                          color: Colors.white,
                        ),
                      ),
                      if (a != matchAnalyses.last)
                        const Divider(
                          color: AppColors.cardBorder,
                          height: 24,
                        ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            _sectionCard(
              title: 'أين تشاهد المباراة؟',
              child: broadcaster == null
                  ? const Text(
                      'لم نتحقق بعد من القناة الناقلة لهذه البطولة.',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textMuted,
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          broadcaster!.network,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          broadcaster!.platform,
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.lime,
                          ),
                        ),
                        if (broadcaster!.channels != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            broadcaster!.channels!,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                        if (broadcaster!.note != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            broadcaster!.note!,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textMuted,
                              height: 1.6,
                            ),
                          ),
                        ],
                      ],
                    ),
            ),
            const SizedBox(height: 16),
            const Text(
              'المصدر: بيانات الموقع + ESPN. النتائج المعروضة من مصدر فعلي، '
              'وأي توقع هو تقدير ذكاء اصطناعي وليس نصيحة مراهنة.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _scoreCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (match.matchday != null && match.matchday!.isNotEmpty)
                Text(
                  'الجولة ${match.matchday}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                )
              else
                const SizedBox.shrink(),
              StatusChip(match: match),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(
                  match.home,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
              Text(
                match.scoreText,
                style: const TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.bold,
                  color: AppColors.lime,
                ),
              ),
              Expanded(
                child: Text(
                  match.away,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'انطلاق المباراة: ${formatKickoff(match.startsAt)}',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionCard({required String title, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
