import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/auth_provider.dart';
import '../../theme/app_theme.dart';

class TeacherDashboardScreen extends ConsumerWidget {
  const TeacherDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authProvider = ref.watch(authProviderProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard Guru'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outline),
            onPressed: () => context.go('/teacher/profile'),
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
                      'Selamat Datang,',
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

            // Quick actions
            Text(
              'Aksi Cepat',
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
                _buildQuickActionCard(
                  context,
                  'Buat Ujian',
                  Icons.add_circle,
                  AppTheme.primaryBlue,
                  () => context.go('/teacher/exams/create'),
                ),
                _buildQuickActionCard(
                  context,
                  'Bank Soal',
                  Icons.quiz,
                  AppTheme.materialGreen,
                  () => context.go('/teacher/questions'),
                ),
                _buildQuickActionCard(
                  context,
                  'Monitoring',
                  Icons.monitor_heart,
                  AppTheme.accentYellowOrange,
                  () => context.go('/teacher/monitor'),
                ),
                _buildQuickActionCard(
                  context,
                  'Hasil Ujian',
                  Icons.assessment,
                  AppTheme.navyDarkGray,
                  () => context.go('/teacher/results'),
                ),
              ],
            ),

            const SizedBox(height: AppTheme.spacingXl),

            // Recent activities
            Text(
              'Aktivitas Terkini',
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
                    _buildActivityItem(
                      'Ujian Matematika Kelas 10A',
                      'Dibuat 2 jam yang lalu',
                      Icons.quiz_outlined,
                      AppTheme.primaryBlue,
                    ),
                    const Divider(),
                    _buildActivityItem(
                      '15 siswa sedang mengerjakan ujian',
                      'Sedang berlangsung',
                      Icons.people_outline,
                      AppTheme.materialGreen,
                    ),
                    const Divider(),
                    _buildActivityItem(
                      'Hasil ujian Fisika sudah tersedia',
                      '1 hari yang lalu',
                      Icons.assessment_outlined,
                      AppTheme.accentYellowOrange,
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

  Widget _buildQuickActionCard(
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
          icon: Icon(Icons.quiz_outlined),
          label: 'Ujian',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.assessment_outlined),
          label: 'Hasil',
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
      case 1: // Exams
        // Will be implemented when navigation is available
        break;
      case 2: // Results
        // Will be implemented when navigation is available
        break;
      case 3: // Profile
        // Will be implemented when navigation is available
        break;
    }
  }
}