// ══════════════════════════════════════════════════════════════
// FILE   : stats_section.dart
// SECTION: Statistik Ujian (khusus Admin)
// Fungsi : Menampilkan stat cards: total peserta, selesai,
//          tingkat penyelesaian, rata-rata persentase
// State  : AdminExamDetailState via adminExamDetailProvider(examId)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../exam_detail_notifier.dart';

class StatsSection extends ConsumerWidget {
  final String examId;
  const StatsSection({super.key, required this.examId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats =
        ref.watch(adminExamDetailProvider(examId)).examStats;

    return Card(
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Statistik Ujian',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: AppTheme.spacingMd),
            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    context,
                    title: 'Total Peserta',
                    value: '${stats['totalSessions'] ?? 0}',
                    icon: Icons.people,
                    color: AppTheme.primaryBlue,
                  ),
                ),
                const SizedBox(width: AppTheme.spacingMd),
                Expanded(
                  child: _buildStatCard(
                    context,
                    title: 'Selesai',
                    value: '${stats['completedSessions'] ?? 0}',
                    icon: Icons.check_circle,
                    color: AppTheme.materialGreen,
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
                    title: 'Tingkat Penyelesaian',
                    value:
                        '${((stats['completionRate'] ?? 0.0) as double).toStringAsFixed(1)}%',
                    icon: Icons.percent,
                    color: AppTheme.accentYellowOrange,
                  ),
                ),
                const SizedBox(width: AppTheme.spacingMd),
                Expanded(
                  child: _buildStatCard(
                    context,
                    title: 'Rata-rata Nilai',
                    value:
                        '${((stats['averagePercentage'] ?? 0.0) as double).toStringAsFixed(1)}%',
                    icon: Icons.assessment,
                    color: AppTheme.materialPurple,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(
    BuildContext context, {
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: AppTheme.spacingSm),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
