// ══════════════════════════════════════════════════════════════
// FILE   : statistics_section.dart
// SECTION: Statistics
// Fungsi : Menampilkan 4 stat cards (Total Siswa, Total Guru,
//          Total Kelas, Total Ujian) dalam 2 baris
// State  : AdminDashboardState via adminDashboardProvider
// Methods: _buildStatCard()
// Note   : statistics dijamin non-null karena section ini hanya
//          dirender setelah guard di dashboard_screen.dart
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../dashboard_notifier.dart';
import '../../../../theme/app_theme.dart';

class StatisticsSection extends ConsumerWidget {
  const StatisticsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(adminDashboardProvider).statistics!;
    final isSmallScreen = MediaQuery.of(context).size.width < 400;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Statistik Sistem',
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
                context, 'Total Siswa', '${stats['totalStudents']}',
                Icons.people, AppTheme.primaryBlue, isSmallScreen,
              ),
            ),
            SizedBox(width: isSmallScreen ? 8.0 : AppTheme.spacingMd),
            Expanded(
              child: _buildStatCard(
                context, 'Total Guru', '${stats['totalTeachers']}',
                Icons.school, AppTheme.materialGreen, isSmallScreen,
              ),
            ),
          ],
        ),
        SizedBox(height: isSmallScreen ? 8.0 : AppTheme.spacingMd),
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                context, 'Total Kelas', '${stats['totalClasses']}',
                Icons.class_outlined, AppTheme.accentYellowOrange, isSmallScreen,
              ),
            ),
            SizedBox(width: isSmallScreen ? 8.0 : AppTheme.spacingMd),
            Expanded(
              child: _buildStatCard(
                context, 'Total Ujian', '${stats['totalExams']}',
                Icons.quiz, AppTheme.navyDarkGray, isSmallScreen,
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
  ) {
    return Card(
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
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
    );
  }
}
