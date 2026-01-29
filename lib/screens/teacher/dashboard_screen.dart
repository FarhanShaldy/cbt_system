import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/auth_provider.dart';
import '../../services/exam_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/responsive_layout_wrapper.dart';

class TeacherDashboardScreen extends ConsumerStatefulWidget {
  const TeacherDashboardScreen({super.key});

  @override
  ConsumerState<TeacherDashboardScreen> createState() => _TeacherDashboardScreenState();
}

class _TeacherDashboardScreenState extends ConsumerState<TeacherDashboardScreen> {
  Map<String, dynamic>? _dashboardStats;
  List<Map<String, dynamic>> _recentActivities = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final stats = await ExamService.getTeacherDashboardStats();
      final activities = await ExamService.getTeacherSystemActivities();

      setState(() {
        _dashboardStats = stats;
        _recentActivities = activities;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _refreshData() async {
    await _loadDashboardData();
  }

  @override
  Widget build(BuildContext context) {
    // Mobile layout with bottom navigation
    final mobileLayout = Scaffold(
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
      body: RefreshIndicator(
        onRefresh: _refreshData,
        child: _buildBody(),
      ),
      bottomNavigationBar: _buildBottomNavigationBar(),
    );

    // Web layout without bottom navigation (sidebar handles navigation)
    final webLayout = Scaffold(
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
      body: RefreshIndicator(
        onRefresh: _refreshData,
        child: _buildBody(),
      ),
    );

    return ResponsiveLayoutWrapper(
      mobileChild: mobileLayout,
      webChild: webLayout,
    );
  }

  Widget _buildBody() {
    final authProvider = ref.watch(authProviderProvider);

    // Responsive design: Detect small screens
    final Size screenSize = MediaQuery.of(context).size;
    final bool isSmallScreen = screenSize.width < 400;

    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryBlue),
        ),
      );
    }

    if (_errorMessage != null) {
      return _buildErrorState();
    }

    if (_dashboardStats == null) {
      return _buildEmptyState();
    }

    return SingleChildScrollView(
      padding: EdgeInsets.all(isSmallScreen ? 12.0 : AppTheme.spacingLg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Welcome section
          Card( 
            elevation: AppTheme.elevationSm,
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.all(isSmallScreen ? 16.0 : AppTheme.spacingLg),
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
                      fontSize: isSmallScreen ? 14 : 16,
                    ),
                  ),
                  Text(
                    authProvider.displayName,
                    style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                      color: AppTheme.pureWhite,
                      fontWeight: FontWeight.bold,
                      fontSize: isSmallScreen ? 20 : 24,
                    ),
                  ),
                  SizedBox(height: isSmallScreen ? 4 : AppTheme.spacingSm),
                  Text(
                    'Guru',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppTheme.pureWhite.withValues(alpha: 0.8),
                      fontSize: isSmallScreen ? 12 : 14,
                    ),
                  ),
                ],
              ),
            ),
          ),

          SizedBox(height: isSmallScreen ? 12.0 : AppTheme.spacingLg),

          // Statistics overview
          _buildStatisticsOverview(isSmallScreen),

          SizedBox(height: isSmallScreen ? 12.0 : AppTheme.spacingLg),

          // Quick actions
          _buildQuickActions(isSmallScreen),

          SizedBox(height: isSmallScreen ? 16.0 : AppTheme.spacingXl),

          // Recent activities
          _buildRecentActivities(isSmallScreen),
        ],
      ),
    );
  }

  Widget _buildStatisticsOverview(bool isSmallScreen) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Statistik Overview',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            color: AppTheme.navyDarkGray,
            fontWeight: FontWeight.w600,
            fontSize: isSmallScreen ? 16 : 18,
          ),
        ),
        SizedBox(height: isSmallScreen ? 8.0 : AppTheme.spacingMd),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          mainAxisSpacing: isSmallScreen ? 8.0 : AppTheme.spacingMd,
          crossAxisSpacing: isSmallScreen ? 8.0 : AppTheme.spacingMd,
          childAspectRatio: isSmallScreen ? 1.3 : 1.6,
          children: [
            _buildStatCard(
              'Total Ujian',
              '${_dashboardStats!['total_exams']}',
              Icons.quiz_outlined,
              AppTheme.primaryBlue,
              isSmallScreen,
            ),
            _buildStatCard(
              'Siswa Aktif',
              '${_dashboardStats!['active_sessions']}',
              Icons.people_outline,
              AppTheme.materialGreen,
              isSmallScreen,
            ),
            _buildStatCard(
              'Rata-rata Nilai',
              '${_dashboardStats!['overall_average_score']}',
              Icons.assessment_outlined,
              AppTheme.accentYellowOrange,
              isSmallScreen,
            ),
            _buildStatCard(
              'Tingkat Kelulusan',
              '${_dashboardStats!['completion_rate']}%',
              Icons.trending_up,
              _dashboardStats!['completion_rate'] != null &&
                      double.tryParse(_dashboardStats!['completion_rate'].toString())! >= 70
                  ? AppTheme.materialGreen
                  : AppTheme.materialRed,
              isSmallScreen,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color, bool isSmallScreen) {
    return Card(
      elevation: AppTheme.elevationSm,
      child: Padding(
        padding: EdgeInsets.all(isSmallScreen ? 6.0 : AppTheme.spacingSm),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: isSmallScreen ? 22 : 28,
              color: color,
            ),
            SizedBox(height: isSmallScreen ? 2 : 4),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: isSmallScreen ? 18 : 20,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: isSmallScreen ? 1 : 2),
            Text(
              title,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppTheme.navyDarkGray.withValues(alpha: 0.7),
                fontSize: isSmallScreen ? 9 : 11,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActions(bool isSmallScreen) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Aksi Cepat',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            color: AppTheme.navyDarkGray,
            fontWeight: FontWeight.w600,
            fontSize: isSmallScreen ? 16 : 18,
          ),
        ),
        SizedBox(height: isSmallScreen ? 8.0 : AppTheme.spacingMd),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          mainAxisSpacing: isSmallScreen ? 8.0 : AppTheme.spacingMd,
          crossAxisSpacing: isSmallScreen ? 8.0 : AppTheme.spacingMd,
          childAspectRatio: isSmallScreen ? 1.0 : 1.2,
          children: [
            _buildQuickActionCard(
              context,
              'Buat Ujian',
              Icons.add_circle,
              AppTheme.primaryBlue,
              () => context.go('/teacher/exams/create'),
              isSmallScreen,
            ),
            // _buildQuickActionCard(
            //   context,
            //   'Bank Soal',
            //   Icons.quiz,
            //   AppTheme.materialGreen,
            //   () => context.go('/teacher/questions'),
            //   isSmallScreen,
            // ),
            _buildQuickActionCard(
              context,
              'Monitoring',
              Icons.monitor_heart,
              AppTheme.accentYellowOrange,
              () => context.go('/teacher/exams'),
              isSmallScreen,
            ),
              // _buildQuickActionCard(
              //   context,
              //   'Hasil Ujian',
              //   Icons.assessment,
              //   AppTheme.navyDarkGray,
              //   () => context.go('/teacher/results'),
              //   isSmallScreen,
              // ),
          ],
        ),
      ],
    );
  }

  Widget _buildRecentActivities(bool isSmallScreen) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Aktivitas Terkini',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            color: AppTheme.navyDarkGray,
            fontWeight: FontWeight.w600,
            fontSize: isSmallScreen ? 16 : 18,
          ),
        ),
        SizedBox(height: isSmallScreen ? 8.0 : AppTheme.spacingMd),
        Card(
          elevation: AppTheme.elevationSm,
          child: _recentActivities.isEmpty
              ? Padding(
                  padding: EdgeInsets.all(isSmallScreen ? 16.0 : AppTheme.spacingLg),
                  child: Column(
                    children: [
                      Icon(
                        Icons.history,
                        size: isSmallScreen ? 36 : 48,
                        color: AppTheme.navyDarkGray.withValues(alpha: 0.5),
                      ),
                      SizedBox(height: isSmallScreen ? 12.0 : AppTheme.spacingMd),
                      Text(
                        'Belum Ada Aktivitas',
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: AppTheme.navyDarkGray.withValues(alpha: 0.7),
                          fontSize: isSmallScreen ? 14 : 16,
                        ),
                      ),
                      SizedBox(height: isSmallScreen ? 6.0 : AppTheme.spacingSm),
                      Text(
                        'Aktivitas siswa akan muncul di sini',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppTheme.navyDarkGray.withValues(alpha: 0.5),
                          fontSize: isSmallScreen ? 12 : 14,
                        ),
                      ),
                    ],
                  ),
                )
              : Padding(
                  padding: EdgeInsets.all(isSmallScreen ? 12.0 : AppTheme.spacingLg),
                  child: Column(
                    children: _recentActivities.take(5).map((activity) {
                      return Column(
                        children: [
                          _buildActivityItem(
                            activity['title'],
                            '${activity['subtitle']} - ${activity['timeAgo']}',
                            _getActivityIcon(activity['type']),
                            _getActivityColor(activity['color']),
                            isSmallScreen,
                          ),
                          if (activity != _recentActivities.last) const Divider(height: 1),
                        ],
                      );
                    }).toList(),
                  ),
                ),
        ),
        if (_recentActivities.length > 5)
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

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: AppTheme.materialRed,
            ),
            const SizedBox(height: AppTheme.spacingMd),
            Text(
              'Terjadi Kesalahan',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: AppTheme.materialRed,
              ),
            ),
            const SizedBox(height: AppTheme.spacingSm),
            Text(
              _errorMessage!,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTheme.spacingLg),
            ElevatedButton.icon(
              onPressed: _refreshData,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.dashboard_outlined,
              size: 64,
              color: AppTheme.navyDarkGray.withValues(alpha: 0.5),
            ),
            const SizedBox(height: AppTheme.spacingMd),
            Text(
              'Belum Ada Data',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: AppTheme.navyDarkGray.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: AppTheme.spacingSm),
            Text(
              'Mulai dengan membuat ujian pertama Anda',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppTheme.navyDarkGray.withValues(alpha: 0.5),
              ),
            ),
            const SizedBox(height: AppTheme.spacingLg),
            ElevatedButton.icon(
              onPressed: () => context.go('/teacher/exams/create'),
              icon: const Icon(Icons.add_circle),
              label: const Text('Buat Ujian Pertama'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActionCard(
    BuildContext context,
    String title,
    IconData icon,
    Color color,
    VoidCallback onTap,
    bool isSmallScreen,
  ) {
    return Card(
      elevation: AppTheme.elevationSm,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        child: Padding(
          padding: EdgeInsets.all(isSmallScreen ? 12.0 : AppTheme.spacingLg),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: isSmallScreen ? 36 : 48,
                color: color,
              ),
              SizedBox(height: isSmallScreen ? 6.0 : AppTheme.spacingSm),
              Text(
                title,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppTheme.navyDarkGray,
                  fontWeight: FontWeight.w600,
                  fontSize: isSmallScreen ? 12 : 14,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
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
    bool isSmallScreen,
  ) {
    return ListTile(
      contentPadding: EdgeInsets.symmetric(
        horizontal: isSmallScreen ? 8.0 : 16.0,
        vertical: isSmallScreen ? 4.0 : 8.0,
      ),
      leading: Icon(
        icon,
        color: color,
        size: isSmallScreen ? 18 : 24,
      ),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.w500,
          color: AppTheme.navyDarkGray,
          fontSize: isSmallScreen ? 12 : 14,
        ),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(
          color: AppTheme.navyDarkGray.withValues(alpha: 0.7),
          fontSize: isSmallScreen ? 10 : 12,
        ),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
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
        // BottomNavigationBarItem(
        //   icon: Icon(Icons.assessment_outlined),
        //   label: 'Hasil',
        // ),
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
        context.go('/teacher/exams');
        break;
      case 2: // Profile (teacher hanya punya 3 tabs: 0,1,2)
        context.go('/teacher/profile');
        break;
    }
  }

  IconData _getIconFromString(String iconName) {
    switch (iconName) {
      case 'play_circle':
        return Icons.play_circle;
      case 'check_circle':
        return Icons.check_circle;
      case 'play_arrow':
        return Icons.play_arrow;
      case 'star':
        return Icons.star;
      case 'assessment':
        return Icons.assessment;
      case 'people':
        return Icons.people;
      case 'school':
        return Icons.school;
      default:
        return Icons.info;
    }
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
        return Colors.green;
      case 'orange':
        return Colors.orange;
      case 'blue':
        return AppTheme.primaryBlue;
      case 'red':
        return Colors.red;
      default:
        return AppTheme.primaryBlue;
    }
  }
}