// ══════════════════════════════════════════════════════════════
// FILE   : quick_stats_section.dart
// SECTION: Quick Stats
// Fungsi : 4 stat card — Ujian Aktif, Akan Datang, Dikerjakan, Rata-rata Nilai
// State  : DashboardState via dashboardProvider
// Methods: getAverageScoreColor()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../dashboard_notifier.dart';

class QuickStatsSection extends ConsumerWidget {
  const QuickStatsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(dashboardProvider);
    final notifier = ref.read(dashboardProvider.notifier);

    final activeExams = state.availableExams
        .where((e) => e['status']?.toLowerCase() == 'active')
        .length;
    final upcomingExams = state.availableExams
        .where((e) => e['status']?.toLowerCase() == 'scheduled')
        .length;
    final examsTaken =
        state.studentProgress?['exams_taken']?.toString() ?? '0';
    final totalExams =
        state.studentProgress?['total_exams_in_class']?.toString() ?? '0';
    final averageScore =
        state.studentProgress?['average_score']?.toString() ?? '0';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Statistik Cepat',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: AppTheme.spacingMd),
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                context,
                'Ujian Aktif',
                activeExams.toString(),
                Icons.play_circle_outline,
                AppTheme.materialGreen,
              ),
            ),
            const SizedBox(width: AppTheme.spacingMd),
            Expanded(
              child: _buildStatCard(
                context,
                'Akan Datang',
                upcomingExams.toString(),
                Icons.schedule,
                AppTheme.accentYellowOrange,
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
                'Dikerjakan',
                '$examsTaken/$totalExams',
                Icons.assignment_turned_in,
                Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(width: AppTheme.spacingMd),
            Expanded(
              child: _buildStatCard(
                context,
                'Rata-rata Nilai',
                averageScore,
                Icons.assessment_outlined,
                notifier.getAverageScoreColor(),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard(BuildContext context, String title, String value,
      IconData icon, Color color) {
    return Card(
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingMd),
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
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
