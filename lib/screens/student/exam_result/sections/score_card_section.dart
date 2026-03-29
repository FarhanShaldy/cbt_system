// ══════════════════════════════════════════════════════════════
// FILE   : score_card_section.dart
// SECTION: Score Card
// Fungsi : Menampilkan lingkaran skor besar + pesan motivasi
// State  : ExamResultState via examResultProvider(examId)
// Methods: (read-only)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../exam_result_notifier.dart';

class ScoreCardSection extends ConsumerWidget {
  // examId diperlukan untuk watch family provider — bukan state data
  final String examId;

  const ScoreCardSection({super.key, required this.examId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examResultProvider(examId));
    // Safe: ExamResultScreen selalu guard state.examResult == null sebelum render section ini
    final examResult = state.examResult!;

    final double score = (examResult['percentage'] ?? 0).toDouble();
    final scoreColor = ExamResultNotifier.getScoreColor(score);

    return Card(
      elevation: AppTheme.elevationMd,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
      ),
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingXl),
        child: Column(
          children: [
            Text(
              'Nilai Anda',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppTheme.spacingLg),
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: scoreColor,
                borderRadius: BorderRadius.circular(60),
                boxShadow: [
                  BoxShadow(
                    color: scoreColor.withValues(alpha: 0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  score % 1 == 0 ? score.toInt().toString() : score.toStringAsFixed(1),
                  style: const TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.pureWhite,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppTheme.spacingLg),
            Text(
              ExamResultNotifier.getScoreMessage(score),
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
