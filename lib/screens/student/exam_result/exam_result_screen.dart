// ══════════════════════════════════════════════════════════════
// FILE   : exam_result_screen.dart
// Fungsi : Entry point halaman Hasil Ujian
//          Hanya berisi Scaffold, AppBar, dan routing ke sections
// Provider: examResultProvider(examId)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../theme/app_theme.dart';
import 'exam_result_notifier.dart';
import 'sections/score_card_section.dart';
import 'sections/stats_section.dart';

class ExamResultScreen extends ConsumerWidget {
  final String examId;

  const ExamResultScreen({super.key, required this.examId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examResultProvider(examId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Hasil Ujian'),
        actions: [
          IconButton(
            icon: const Icon(Icons.home_outlined),
            onPressed: () => context.go('/student/exams'),
            tooltip: 'Beranda',
          ),
        ],
      ),
      body: state.isLoading
          ? const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryBlue),
              ),
            )
          : state.examResult == null
              ? _buildNoResultState(context)
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(AppTheme.spacingLg),
                  child: Column(
                    children: [
                      ScoreCardSection(examId: examId),
                      const SizedBox(height: AppTheme.spacingLg),
                      StatsSection(examId: examId),
                    ],
                  ),
                ),
    );
  }

  // Empty/no-result state — blueprint rule 10: tetap sebagai private method di screen
  Widget _buildNoResultState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.quiz_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
            ),
            const SizedBox(height: AppTheme.spacingMd),
            Text(
              'Hasil Tidak Tersedia',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppTheme.spacingSm),
            Text(
              'Hasil ujian belum tersedia. Silakan periksa kembali nanti.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTheme.spacingLg),
            ElevatedButton.icon(
              onPressed: () => context.go('/student/exams'),
              icon: const Icon(Icons.home),
              label: const Text('Kembali ke Beranda'),
            ),
          ],
        ),
      ),
    );
  }
}
