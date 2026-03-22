// ══════════════════════════════════════════════════════════════
// FILE   : recent_activities_section.dart
// SECTION: Recent Activities
// Fungsi : Menampilkan daftar aktivitas terkini (max 5 item)
//          atau pesan kosong jika belum ada aktivitas
// State  : DashboardState via dashboardProvider
// Methods: _buildActivityItem(), _getActivityIcon(), _getActivityColor()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../dashboard_notifier.dart';
import '../../../../theme/app_theme.dart';

class RecentActivitiesSection extends ConsumerWidget {
  const RecentActivitiesSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activities = ref.watch(dashboardProvider).recentActivities;
    final isSmallScreen = MediaQuery.of(context).size.width < 400;
    final displayedActivities = activities.take(5).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Aktivitas Terkini',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.w600,
            fontSize: isSmallScreen ? 16 : 18,
          ),
        ),
        SizedBox(height: isSmallScreen ? 8.0 : AppTheme.spacingMd),
        SizedBox(
          width: double.infinity,
          child: Card(
            elevation: AppTheme.elevationSm,
            color: Theme.of(context).colorScheme.surfaceContainer,
            child: activities.isEmpty
                ? Padding(
                    padding: EdgeInsets.all(isSmallScreen ? 16.0 : AppTheme.spacingLg),
                    child: Column(
                      children: [
                        Icon(
                          Icons.history,
                          size: isSmallScreen ? 36 : 48,
                          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
                        ),
                        SizedBox(height: isSmallScreen ? 12.0 : AppTheme.spacingMd),
                        Text(
                          'Belum Ada Aktivitas',
                          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                            fontSize: isSmallScreen ? 14 : 16,
                          ),
                        ),
                        SizedBox(height: isSmallScreen ? 6.0 : AppTheme.spacingSm),
                        Text(
                          'Aktivitas siswa akan muncul di sini',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                            fontSize: isSmallScreen ? 12 : 14,
                          ),
                        ),
                      ],
                    ),
                  )
                : Padding(
                    padding: EdgeInsets.all(isSmallScreen ? 12.0 : AppTheme.spacingLg),
                    child: Column(
                      children: displayedActivities.asMap().entries.map((entry) {
                        final index = entry.key;
                        final activity = entry.value;
                        final total = displayedActivities.length;
                        return Column(
                          children: [
                            _buildActivityItem(
                              context,
                              activity['title'],
                              '${activity['subtitle']} - ${activity['timeAgo']}',
                              _getActivityIcon(activity['type']),
                              _getActivityColor(activity['color']),
                              isSmallScreen,
                            ),
                            if (index < total - 1) const Divider(height: 1),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
          ),
        ),
        // Tombol "Lihat Semua" — NOTE: route '/teacher/activities' belum ada di app_router.dart
        // Perlu dibuat di sprint mendatang atau tombol dihilangkan jika route tidak direncanakan
        if (activities.length > 5)
          Padding(
            padding: EdgeInsets.only(top: isSmallScreen ? 8.0 : AppTheme.spacingMd),
            child: TextButton(
              onPressed: () => context.go('/teacher/activities'),
              style: TextButton.styleFrom(
                textStyle: TextStyle(fontSize: isSmallScreen ? 12 : 14),
              ),
              child: const Text('Lihat Semua Aktivitas'),
            ),
          ),
      ],
    );
  }

  Widget _buildActivityItem(
    BuildContext context,
    String title,
    String subtitle,
    IconData icon,
    Color color,
    bool isSmallScreen,
  ) {
    return ListTile(
      contentPadding: EdgeInsets.symmetric(
        horizontal: isSmallScreen ? 8.0 : 16.0,
        vertical: isSmallScreen ? 4.0 : 8.0,
      ),
      leading: Icon(icon, color: color, size: isSmallScreen ? 18 : 24),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.w500,
          color: Theme.of(context).colorScheme.onSurface,
          fontSize: isSmallScreen ? 12 : 14,
        ),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          fontSize: isSmallScreen ? 10 : 12,
        ),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  IconData _getActivityIcon(String activityType) {
    switch (activityType) {
      case 'exam_started':
        return Icons.play_circle_filled;
      case 'exam_completed':
        return Icons.check_circle;
      case 'error':
        return Icons.error_outline;
      default:
        return Icons.info_outline;
    }
  }

  Color _getActivityColor(String colorName) {
    switch (colorName) {
      case 'green':
        return AppTheme.materialGreen;
      case 'orange':
        return AppTheme.materialOrange;
      case 'blue':
        return AppTheme.primaryBlue;
      case 'red':
        return AppTheme.materialRed;
      default:
        return AppTheme.primaryBlue;
    }
  }
}
