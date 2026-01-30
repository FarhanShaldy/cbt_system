import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/auth_provider.dart';
import '../../providers/admin_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/admin_bottom_navigation.dart';
import '../../widgets/responsive_layout_wrapper.dart';

class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {

  @override
  Widget build(BuildContext context) {
    final authProvider = ref.watch(authProviderProvider);
    final adminStats = ref.watch(adminProvider);
    final recentActivities = ref.watch(recentActivitiesProvider);

    // Mobile layout with bottom navigation
    final mobileLayout = Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard Admin'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.read(adminProvider.notifier).refreshStatistics();
              ref.refresh(recentActivitiesProvider);
            },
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
        child: _buildDashboardContent(authProvider, adminStats, recentActivities),
      ),
      bottomNavigationBar: AdminBottomNavigation(currentIndex: 0),
    );

    // Web layout without bottom navigation (sidebar handles navigation)
    final webLayout = Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard Admin'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.read(adminProvider.notifier).refreshStatistics();
              ref.refresh(recentActivitiesProvider);
            },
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
        child: _buildDashboardContent(authProvider, adminStats, recentActivities),
      ),
    );

    return ResponsiveLayoutWrapper(
      mobileChild: mobileLayout,
      webChild: webLayout,
    );
  }

  Widget _buildDashboardContent(
    Object authProvider,
    Object adminStats,
    Object recentActivities,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Welcome section
        Card(
          elevation: AppTheme.elevationSm,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppTheme.spacingLg),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              gradient: LinearGradient(
                colors: [
                  AppTheme.primaryBlue,
                  AppTheme.primaryBlue.withValues(alpha: 0.8),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Selamat Datang,',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: AppTheme.pureWhite.withValues(alpha: 0.9),
                  ),
                ),
                const SizedBox(height: AppTheme.spacingSm),
                Text(
                  (authProvider as dynamic).displayName,
                  style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                    color: AppTheme.pureWhite,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: AppTheme.spacingSm),
                Text(
                  'Administrator',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppTheme.pureWhite.withValues(alpha: 0.8),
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

        (adminStats as AsyncData).when(
          loading: () => _buildStatsGrid('...', '...', '...', '...'),
          error: (error, stack) => _buildStatsGrid('Error', 'Error', 'Error', 'Error'),
          data: (stats) => _buildStatsGrid(
            '${stats.totalStudents}',
            '${stats.totalTeachers}',
            '${stats.totalClasses}',
            '${stats.totalExams}',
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

        // First row: 2 management cards
        Row(
          children: [
            Expanded(
              child: _buildManagementCard(
                context,
                'Manajemen User',
                Icons.people,
                AppTheme.primaryBlue,
                () => context.go('/admin/users'),
              ),
            ),
            const SizedBox(width: AppTheme.spacingMd),
            Expanded(
              child: _buildManagementCard(
                context,
                'Manajemen Kelas',
                Icons.class_outlined,
                AppTheme.materialGreen,
                () => context.go('/admin/classes'),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTheme.spacingMd),
        // Second row: 1 management card
        Row(
          children: [
            Expanded(
              child: _buildManagementCard(
                context,
                'Semua Ujian',
                Icons.quiz,
                AppTheme.accentYellowOrange,
                () => context.go('/admin/exams'),
              ),
            ),
            const SizedBox(width: AppTheme.spacingMd),
            const Expanded(child: SizedBox()), // Empty placeholder for alignment
          ],
        ),

        const SizedBox(height: AppTheme.spacingXl),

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
                (recentActivities as AsyncData).when(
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
                            color = AppTheme.primaryBlue;
                            break;
                          case 'exam_completed':
                            icon = Icons.check_circle;
                            color = AppTheme.materialGreen;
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
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: AppTheme.elevationSm,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingMd),
        child: Column(
          children: [
            Icon(
              icon,
              size: 32,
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
            const SizedBox(height: AppTheme.spacingSm),
            Text(
              title,
              style: const TextStyle(
                color: AppTheme.navyDarkGray,
                fontSize: 12,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsGrid(
    String students,
    String teachers,
    String classes,
    String exams,
  ) {
    return Column(
      children: [
        // First row: 2 stats
        Row(
          children: [
            Expanded(
              child: _buildStatCard('Total Siswa', students, Icons.people, AppTheme.primaryBlue),
            ),
            const SizedBox(width: AppTheme.spacingMd),
            Expanded(
              child: _buildStatCard('Total Guru', teachers, Icons.school, AppTheme.materialGreen),
            ),
          ],
        ),
        const SizedBox(height: AppTheme.spacingMd),
        // Second row: 2 stats
        Row(
          children: [
            Expanded(
              child: _buildStatCard('Total Kelas', classes, Icons.class_outlined, AppTheme.accentYellowOrange),
            ),
            const SizedBox(width: AppTheme.spacingMd),
            Expanded(
              child: _buildStatCard('Total Ujian', exams, Icons.quiz, AppTheme.navyDarkGray),
            ),
          ],
        ),
      ],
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
                size: 40,
                color: color,
              ),
              const SizedBox(height: AppTheme.spacingMd),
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

  }