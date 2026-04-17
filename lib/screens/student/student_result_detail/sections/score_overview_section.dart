// ══════════════════════════════════════════════════════════════
// FILE   : score_overview_section.dart
// SECTION: Score Overview
// Fungsi : Menampilkan kartu nilai, grade, dan persentase siswa
// State  : StudentResultDetailState via studentResultDetailProvider
// Methods: StudentResultDetailNotifier.getScoreColor()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../../../../utils/score_helper.dart';
import '../student_result_detail_notifier.dart';

class ScoreOverviewSection extends ConsumerWidget {
  final String resultId;
  const ScoreOverviewSection({super.key, required this.resultId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(studentResultDetailProvider(resultId));
    // Guard: section ini hanya dirender ketika result sudah ada (parent sudah check)
    // Defensive null check untuk safety jika dipanggil di luar konteks yang diharapkan
    final result = state.result;
    if (result == null) return const SizedBox.shrink();
    final isSmallScreen = MediaQuery.of(context).size.width < 400;

    final bool? passed = result['passed'] as bool?;
    final percentage = result['percentage'];
    final grade = result['grade'] as String? ?? '-';
    final scoreColor = StudentResultDetailNotifier.getScoreColor(passed);

    return Card(
      elevation: AppTheme.elevationMd,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(isSmallScreen ? 16.0 : AppTheme.spacingXl),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          gradient: LinearGradient(
            colors: [
              scoreColor.withValues(alpha: 0.1),
              scoreColor.withValues(alpha: 0.05),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          children: [
            Text(
              'Nilai Anda',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.8),
                fontSize: isSmallScreen ? 16 : 18,
              ),
            ),
            SizedBox(height: isSmallScreen ? 8.0 : AppTheme.spacingMd),
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: isSmallScreen ? 12.0 : AppTheme.spacingLg,
                vertical: isSmallScreen ? 6.0 : AppTheme.spacingSm,
              ),
              decoration: BoxDecoration(
                color: scoreColor,
                borderRadius: BorderRadius.circular(AppTheme.radiusLg),
              ),
              child: Text(
                '${ScoreHelper.formatScore(percentage)}  $grade',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: AppTheme.pureWhite,
                  fontWeight: FontWeight.bold,
                  fontSize: isSmallScreen ? 14 : 16,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
