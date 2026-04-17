// ══════════════════════════════════════════════════════════════
// FILE   : performance_analysis_section.dart
// SECTION: Performance Analysis
// Fungsi : Menampilkan analisis performa: kartu benar/salah, progress bar, persentase
// State  : StudentResultDetailState via studentResultDetailProvider
// Methods: (private) _buildPerformanceCard()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../student_result_detail_notifier.dart';

class PerformanceAnalysisSection extends ConsumerWidget {
  final String resultId;
  const PerformanceAnalysisSection({super.key, required this.resultId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(studentResultDetailProvider(resultId));
    // Guard: section ini hanya dirender ketika result sudah ada (parent sudah check)
    // Defensive null check untuk safety jika dipanggil di luar konteks yang diharapkan
    final result = state.result;
    if (result == null) return const SizedBox.shrink();
    final isSmallScreen = MediaQuery.of(context).size.width < 400;

    final correct = result['correct_answers'] ?? 0;
    final wrong = result['wrong_answers'] ?? 0;
    final percentage = (result['percentage'] ?? 0).toDouble();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Analisis Performa',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.w600,
            fontSize: isSmallScreen ? 16 : 18,
          ),
        ),
        SizedBox(height: isSmallScreen ? 8.0 : AppTheme.spacingMd),
        Card(
          elevation: AppTheme.elevationSm,
          color: Theme.of(context).colorScheme.surfaceContainer,
          child: Padding(
            padding: EdgeInsets.all(isSmallScreen ? 12.0 : AppTheme.spacingLg),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _buildPerformanceCard(
                        context,
                        'Jawaban Benar',
                        correct.toString(),
                        Icons.check_circle,
                        AppTheme.materialGreen,
                        isSmallScreen,
                      ),
                    ),
                    SizedBox(width: isSmallScreen ? 8.0 : AppTheme.spacingMd),
                    Expanded(
                      child: _buildPerformanceCard(
                        context,
                        'Jawaban Salah',
                        wrong.toString(),
                        Icons.cancel,
                        AppTheme.materialRed,
                        isSmallScreen,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: isSmallScreen ? 8.0 : AppTheme.spacingMd),
                Container(
                  width: double.infinity,
                  height: isSmallScreen ? 6 : 8,
                  decoration: BoxDecoration(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: percentage / 100,
                    child: Container(
                      decoration: BoxDecoration(
                        // Catatan: ini tingkat keberhasilan per soal (bukan skor ujian),
                        // tidak ada field `passed` di level ini — threshold numerik disengaja.
                        color: percentage >= 70
                            ? AppTheme.materialGreen
                            : percentage >= 50
                                ? AppTheme.accentYellowOrange
                                : AppTheme.materialRed,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ),
                SizedBox(height: isSmallScreen ? 4.0 : AppTheme.spacingSm),
                Text(
                  'Tingkat Keberhasilan: ${percentage.toStringAsFixed(1)}%',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.w500,
                    fontSize: isSmallScreen ? 11 : 14,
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

  Widget _buildPerformanceCard(
    BuildContext context,
    String title,
    String value,
    IconData icon,
    Color color,
    bool isSmallScreen,
  ) {
    return Card(
      elevation: 0,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: EdgeInsets.all(isSmallScreen ? 8.0 : AppTheme.spacingMd),
        child: Column(
          children: [
            Icon(icon, size: isSmallScreen ? 24 : 32, color: color),
            SizedBox(height: isSmallScreen ? 4.0 : AppTheme.spacingSm),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: isSmallScreen ? 16 : 18,
              ),
            ),
            SizedBox(height: isSmallScreen ? 2.0 : AppTheme.spacingXs),
            Text(
              title,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: isSmallScreen ? 9 : 12,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
