// ══════════════════════════════════════════════════════════════
// FILE   : stats_section.dart
// SECTION: Statistics + Action
// Fungsi : 4 stat cards (benar/salah/total/persentase) + tombol kembali
// State  : ExamResultState via examResultProvider(examId)
// Methods: (read-only)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../theme/app_theme.dart';
import '../exam_result_notifier.dart';

class StatsSection extends ConsumerWidget {
  // examId diperlukan untuk watch family provider — bukan state data
  final String examId;

  const StatsSection({super.key, required this.examId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examResultProvider(examId));
    // Safe: ExamResultScreen selalu guard state.examResult == null sebelum render section ini
    final examResult = state.examResult!;

    final double score = (examResult['percentage'] ?? 0).toDouble();
    final int totalQuestions = examResult['total_questions'] ?? 0;
    final int correctAnswers = examResult['correct_answers'] ?? 0;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                context,
                'Jawaban Benar',
                '$correctAnswers',
                Icons.check_circle,
                AppTheme.materialGreen,
              ),
            ),
            const SizedBox(width: AppTheme.spacingMd),
            Expanded(
              child: _buildStatCard(
                context,
                'Jawaban Salah',
                '${totalQuestions - correctAnswers}',
                Icons.cancel,
                AppTheme.materialRed,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTheme.spacingMd),
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                context,
                'Total Soal',
                '$totalQuestions',
                Icons.quiz,
                AppTheme.primaryBlue,
              ),
            ),
            const SizedBox(width: AppTheme.spacingMd),
            Expanded(
              child: _buildStatCard(
                context,
                'Persentase',
                '${score.toStringAsFixed(1)}%',
                Icons.percent,
                AppTheme.accentYellowOrange,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTheme.spacingXl),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () => context.go('/student/exams'),
            icon: const Icon(Icons.home),
            label: const Text('Kembali ke Daftar Ujian'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryBlue,
              foregroundColor: AppTheme.pureWhite,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(
    BuildContext context,
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Card(
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          children: [
            Icon(icon, size: 32, color: color),
            const SizedBox(height: AppTheme.spacingSm),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: AppTheme.spacingXs),
            Text(
              title,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.8),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
