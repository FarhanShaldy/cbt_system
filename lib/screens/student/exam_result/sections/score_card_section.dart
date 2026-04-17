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
import '../../../../utils/score_helper.dart';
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

    final bool? passed = examResult['passed'] as bool?;
    final scoreColor = ExamResultNotifier.getScoreColor(passed);

    return Column(
      children: [
        // Banner merah jika sesi dihentikan paksa
        if (state.terminatedByProctor)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
            padding: const EdgeInsets.all(AppTheme.spacingMd),
            decoration: BoxDecoration(
              color: Colors.red.shade700,
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            ),
            child: const Row(
              children: [
                Icon(Icons.block, color: Colors.white),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Sesi ujian Anda telah dihentikan oleh pengawas karena terdeteksi kecurangan.',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        // Card nilai yang sudah ada
        Card(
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
                      ScoreHelper.formatScore(examResult['percentage']),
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
                  state.terminatedByProctor
                      ? 'Sesi dihentikan oleh pengawas.'
                      : ExamResultNotifier.getScoreMessage(passed),
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: state.terminatedByProctor
                        ? Colors.red.shade700
                        : Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
