import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/auth_provider.dart';
import '../../providers/admin_provider.dart';
import '../../theme/app_theme.dart';

class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authProvider = ref.watch(authProviderProvider);
    final adminStats = ref.watch(adminProvider);
    final recentActivities = ref.watch(recentActivitiesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard Admin'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.read(adminProvider.notifier).refreshStatistics(),
            tooltip: 'Refresh Data',
          ),
          IconButton(
            icon: const Icon(Icons.person_outline),
            onPressed: () => context.go('/admin/profile'),
            tooltip: 'Profile',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Welcome section
            Card(
              elevation: AppTheme.elevationSm,
              child: Padding(
                padding: const EdgeInsets.all(AppTheme.spacingLg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Selamat Datang, Administrator',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: AppTheme.navyDarkGray.withValues(alpha: 0.7),
                      ),
                    ),
                    Text(
                      authProvider.displayName,
                      style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                        color: AppTheme.primaryBlue,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: AppTheme.spacingLg),

            // System statistics
            Text(
              'Statistik Sistem',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: AppTheme.navyDarkGray,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppTheme.spacingMd),

            adminStats.when(
              loading: () => GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                mainAxisSpacing: AppTheme.spacingMd,
                crossAxisSpacing: AppTheme.spacingMd,
                childAspectRatio: 1.2,
                children: [
                  _buildStatCard('Total Siswa', '...', Icons.people, AppTheme.primaryBlue),
                  _buildStatCard('Total Guru', '...', Icons.school, AppTheme.materialGreen),
                  _buildStatCard('Total Kelas', '...', Icons.class_outlined, AppTheme.accentYellowOrange),
                  _buildStatCard('Total Ujian', '...', Icons.quiz, AppTheme.navyDarkGray),
                ],
              ),
              error: (error, stack) => GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                mainAxisSpacing: AppTheme.spacingMd,
                crossAxisSpacing: AppTheme.spacingMd,
                childAspectRatio: 1.2,
                children: [
                  _buildStatCard('Total Siswa', 'Error', Icons.people, AppTheme.primaryBlue),
                  _buildStatCard('Total Guru', 'Error', Icons.school, AppTheme.materialGreen),
                  _buildStatCard('Total Kelas', 'Error', Icons.class_outlined, AppTheme.accentYellowOrange),
                  _buildStatCard('Total Ujian', 'Error', Icons.quiz, AppTheme.navyDarkGray),
                ],
              ),
              data: (stats) => GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                mainAxisSpacing: AppTheme.spacingMd,
                crossAxisSpacing: AppTheme.spacingMd,
                childAspectRatio: 1.2,
                children: [
                  _buildStatCard('Total Siswa', '${stats.totalStudents}', Icons.people, AppTheme.primaryBlue),
                  _buildStatCard('Total Guru', '${stats.totalTeachers}', Icons.school, AppTheme.materialGreen),
                  _buildStatCard('Total Kelas', '${stats.totalClasses}', Icons.class_outlined, AppTheme.accentYellowOrange),
                  _buildStatCard('Total Ujian', '${stats.totalExams}', Icons.quiz, AppTheme.navyDarkGray),
                ],
              ),
            ),

            const SizedBox(height: AppTheme.spacingXl),

            // Management sections
            Text(
              'Pengelolaan Sistem',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: AppTheme.navyDarkGray,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppTheme.spacingMd),

            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              mainAxisSpacing: AppTheme.spacingMd,
              crossAxisSpacing: AppTheme.spacingMd,
              childAspectRatio: 1.2,
              children: [
                _buildManagementCard(
                  context,
                  'Manajemen User',
                  Icons.people,
                  AppTheme.primaryBlue,
                  () => context.go('/admin/users'),
                ),
                _buildManagementCard(
                  context,
                  'Manajemen Kelas',
                  Icons.class_outlined,
                  AppTheme.materialGreen,
                  () => context.go('/admin/classes'),
                ),
                _buildManagementCard(
                  context,
                  'Semua Ujian',
                  Icons.quiz,
                  AppTheme.accentYellowOrange,
                  () => context.go('/admin/exams'),
                ),
                _buildManagementCard(
                  context,
                  'Pengaturan',
                  Icons.settings,
                  AppTheme.navyDarkGray,
                  () => context.go('/admin/settings'),
                ),
              ],
            ),

            const SizedBox(height: AppTheme.spacingXl),

            // Recent activities
            Text(
              'Aktivitas Sistem Terkini',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: AppTheme.navyDarkGray,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppTheme.spacingMd),

            Card(
              elevation: AppTheme.elevationSm,
              child: Padding(
                padding: const EdgeInsets.all(AppTheme.spacingLg),
                child: Column(
                  children: [
                    recentActivities.when(
                      loading: () => const CircularProgressIndicator(),
                      error: (error, stack) => Text(
                        'Tidak dapat memuat aktivitas terkini',
                        style: TextStyle(
                          color: AppTheme.navyDarkGray.withValues(alpha: 0.7),
                        ),
                      ),
                      data: (activities) {
                        if (activities.isEmpty) {
                          return Text(
                            'Belum ada aktivitas terkini',
                            style: TextStyle(
                              color: AppTheme.navyDarkGray.withValues(alpha: 0.7),
                            ),
                          );
                        }

                        return Column(
                          children: activities.asMap().entries.map((entry) {
                            final index = entry.key;
                            final activity = entry.value;

                            // Determine icon and color based on activity type
                            IconData icon;
                            Color color;
                            String activityType = activity['type']?.toString() ?? '';

                            switch (activityType) {
                              case 'exam_created':
                                icon = Icons.quiz_outlined;
                                color = AppTheme.primaryBlue;
                                break;
                              case 'exam_started':
                                icon = Icons.play_circle_filled;
                                color = AppTheme.materialGreen;
                                break;
                              case 'exam_completed':
                                icon = Icons.check_circle;
                                color = AppTheme.accentYellowOrange;
                                break;
                              case 'user_registered':
                                icon = Icons.person_add;
                                color = Colors.purple;
                                break;
                              case 'error':
                                icon = Icons.error_outline;
                                color = Colors.red;
                                break;
                              default:
                                icon = Icons.info_outline;
                                color = AppTheme.primaryBlue;
                            }

                            return Column(
                              children: [
                                _buildActivityItem(
                                  activity['title'],
                                  '${activity['subtitle']} - ${activity['timeAgo']}',
                                  icon,
                                  color,
                                ),
                                if (index < activities.length - 1) const Divider(),
                              ],
                            );
                          }).toList(),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNavigationBar(),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: AppTheme.elevationSm,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 40,
              color: color,
            ),
            const SizedBox(height: AppTheme.spacingSm),
            Text(
              value,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 24,
              ),
            ),
            const SizedBox(height: AppTheme.spacingXs),
            Text(
              title,
              style: const TextStyle(
                color: AppTheme.navyDarkGray,
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildManagementCard(
    BuildContext context,
    String title,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return Card(
      elevation: AppTheme.elevationSm,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacingLg),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 48,
                color: color,
              ),
              const SizedBox(height: AppTheme.spacingSm),
              Text(
                title,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppTheme.navyDarkGray,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActivityItem(
    String title,
    String subtitle,
    IconData icon,
    Color color,
  ) {
    return ListTile(
      leading: Icon(
        icon,
        color: color,
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.w500,
          color: AppTheme.navyDarkGray,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(
          color: AppTheme.navyDarkGray.withValues(alpha: 0.7),
        ),
      ),
    );
  }

  Widget _buildBottomNavigationBar() {
    return BottomNavigationBar(
      currentIndex: 0,
      onTap: (index) {
        _handleNavigation(index);
      },
      items: const [
        BottomNavigationBarItem(
          icon: Icon(Icons.dashboard_outlined),
          label: 'Dashboard',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.people_outline),
          label: 'User',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.quiz_outlined),
          label: 'Ujian',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.person_outline),
          label: 'Profile',
        ),
      ],
    );
  }

  void _handleNavigation(int index) {
    switch (index) {
      case 0: // Dashboard
        // Already on this page
        break;
      case 1: // Users
        // Will be implemented when navigation is available
        break;
      case 2: // Exams
        // Will be implemented when navigation is available
        break;
      case 3: // Profile
        // Will be implemented when navigation is available
        break;
    }
  }
}