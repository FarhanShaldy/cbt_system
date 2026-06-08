// ══════════════════════════════════════════════════════════════
// FILE   : statistics_section.dart
// SECTION: Statistics Overview
// Fungsi : Menampilkan 4 stat cards (Total Ujian, Siswa Aktif,
//          Rata-rata Nilai, Tingkat Kelulusan) dalam 2 row
// State  : DashboardState via dashboardProvider
// Methods: _buildStatCard()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../dashboard_notifier.dart';
import '../../../../theme/app_theme.dart';
import 'package:go_router/go_router.dart';


class StatisticsSection extends ConsumerWidget {
  const StatisticsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // dashboardStats dijamin non-null di sini karena StatisticsSection
    // hanya dirender setelah guard di dashboard_screen.dart:
    // `if (state.dashboardStats == null) return _buildEmptyState()`
    // JANGAN pindahkan section ini ke luar guard tersebut.
    final stats = ref.watch(dashboardProvider).dashboardStats!;
    final isSmallScreen = MediaQuery.of(context).size.width < 400;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Statistik Overview',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.w600,
            fontSize: isSmallScreen ? 16 : 18,
          ),
        ),
        SizedBox(height: isSmallScreen ? 8.0 : AppTheme.spacingMd),
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                context,
                'Total Ujian',
                '${stats['total_exams']}',
                Icons.quiz_outlined,
                AppTheme.primaryBlue,
                isSmallScreen,
                () => context.push('/teacher/exams'),
              ),
            ),
            SizedBox(width: isSmallScreen ? 8.0 : AppTheme.spacingMd),
            Expanded(
              child: _buildStatCard(
                context,
                'Siswa Aktif',
                '${stats['active_sessions']}',
                Icons.people_outline,
                AppTheme.materialGreen,
                isSmallScreen,
                null, // No onTap for this card
              ),
            ),
          ],
        ),
        SizedBox(height: isSmallScreen ? 8.0 : AppTheme.spacingMd),
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                context,
                'Rata-rata Nilai',
                '${stats['overall_average_score']}',
                Icons.assessment_outlined,
                (double.tryParse(stats['overall_average_score']?.toString() ?? '') ?? 0) >= 70
                    ? AppTheme.materialGreen
                    : AppTheme.materialRed,
                isSmallScreen,
                () => context.push('/teacher/subjects/'),

              ),
            ),
            SizedBox(width: isSmallScreen ? 8.0 : AppTheme.spacingMd),
            Expanded(
              child: _buildStatCard(
                context,
                'Tingkat Kelulusan',
                '${stats['completion_rate']}%',
                Icons.trending_up,
                (double.tryParse(stats['completion_rate']?.toString() ?? '') ?? 0) >= 70
                    ? AppTheme.materialGreen
                    : AppTheme.materialRed,
                isSmallScreen,
                () => context.push('/teacher/subjects/'),


              ),
            ),
          ],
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
    bool isSmallScreen,
    VoidCallback? onTap,
  ) {
    return Card(
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      child: Padding(
        padding: EdgeInsets.all(isSmallScreen ? AppTheme.spacingSm : AppTheme.spacingMd),
        child: Column(
          children: [
            Icon(icon, size: isSmallScreen ? 28 : 32, color: color),
            SizedBox(height: isSmallScreen ? AppTheme.spacingXs : AppTheme.spacingSm),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: isSmallScreen ? 20 : 24,
              ),
            ),
            SizedBox(height: isSmallScreen ? AppTheme.spacingXs : AppTheme.spacingSm),
            Text(
              title,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: isSmallScreen ? 11 : 12,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
      )
    );
  }
}
