import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/auth_provider.dart';
import '../../services/auth_service.dart';
import '../../services/exam_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/responsive_layout_wrapper.dart';

class StudentDashboardScreen extends ConsumerStatefulWidget {
  const StudentDashboardScreen({super.key});

  @override
  ConsumerState<StudentDashboardScreen> createState() => _StudentDashboardScreenState();
}

class _StudentDashboardScreenState extends ConsumerState<StudentDashboardScreen> {
  List<Map<String, dynamic>> _availableExams = [];
  List<Map<String, dynamic>> _recentResults = [];
  bool _isLoading = true;
  String? _errorMessage;
  Map<String, dynamic>? _studentClass; // Add class info state
  Map<String, dynamic>? _studentProgress; // Add student progress state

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
      final availableExams = await ExamService.getAvailableExams();
      final recentResults = await ExamService.getStudentResults();
      final classInfo = await AuthService.getStudentClass(); // Load class info here
      final studentProgress = await ExamService.getStudentProgress(); // Load student progress

      debugPrint('StudentDashboard: Jumlah ujian tersedia: ${availableExams.length}');
      if (availableExams.isNotEmpty) {
        for (var exam in availableExams) {
          debugPrint('StudentDashboard: Ujian - ${exam['title']}, Kelas: ${exam['class_id']}, Status: ${exam['status']}');
        }
      }

      setState(() {
        // Filter exams to only show Scheduled and Active status
        _availableExams = availableExams.where((exam) {
          final status = exam['status']?.toString().toLowerCase();
          return status == 'scheduled' || status == 'active';
        }).toList();

        debugPrint('StudentDashboard: Jumlah ujian setelah filter (Scheduled+Active): ${_availableExams.length}');
        if (_availableExams.isNotEmpty) {
          for (var exam in _availableExams) {
            debugPrint('StudentDashboard: Filtered - ${exam['title']}, Status: ${exam['status']}');
          }
        }

        _recentResults = recentResults; // Take all recent results
        _studentClass = classInfo; // Store class info
        _studentProgress = studentProgress; // Store student progress
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Mobile layout with bottom navigation
    final mobileLayout = Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard Siswa'),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () {
              // TODO: Implement notifications
            },
            tooltip: 'Notifikasi',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadDashboardData,
        child: _buildBody(),
      ),
      bottomNavigationBar: _buildBottomNavigationBar(),
    );

    // Web layout without bottom navigation (sidebar handles navigation)
    final webLayout = Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard Siswa'),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () {
              // TODO: Implement notifications
            },
            tooltip: 'Notifikasi',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadDashboardData,
        child: _buildBody(),
      ),
    );

    return ResponsiveLayoutWrapper(
      mobileChild: mobileLayout,
      webChild: webLayout,
    );
  }

  Widget _buildBody() {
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

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppTheme.spacingLg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Welcome section
          _buildWelcomeSection(),

          const SizedBox(height: AppTheme.spacingXl),

          // Quick stats
          _buildQuickStats(),

          const SizedBox(height: AppTheme.spacingXl),

          // Available exams
          _buildAvailableExams(),

          const SizedBox(height: AppTheme.spacingXl),

          // Recent results
          _buildRecentResults(),
        ],
      ),
    );
  }

  Widget _buildWelcomeSection() {
    final authProvider = ref.watch(authProviderProvider);
    final now = DateTime.now();
    final greeting = _getGreeting(now);

    return Card(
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
              greeting,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: Theme.of(context).colorScheme.onError.withValues(alpha: 0.9),
              ),
            ),
            const SizedBox(height: AppTheme.spacingXs),
            Text(
              authProvider.displayName,
              style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                color: Theme.of(context).colorScheme.onError,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: AppTheme.spacingSm),
            Text(
              'Kelas: ${_getUserClass()}',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onError.withValues(alpha: 0.8),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickStats() {
    final now = DateTime.now();

    final activeExams = _availableExams.where((exam) {
      try {
        final startTime = DateTime.parse(exam['start_time']);
        final endTime = DateTime.parse(exam['end_time']);
        final isActive = exam['status']?.toLowerCase() == 'active';

        // Check if current time is within exam window AND exam status is active
        return isActive && now.isAfter(startTime) && now.isBefore(endTime);
      } catch (e) {
        return false;
      }
    }).length;

    final upcomingExams = _availableExams.where((exam) {
      try {
        // Check if exam has 'Scheduled' status
        return exam['status']?.toLowerCase() == 'scheduled';
      } catch (e) {
        return false;
      }
    }).length;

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
        // Row 1: 2 stat cards
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                'Ujian Aktif',
                activeExams.toString(),
                Icons.play_circle_outline,
                AppTheme.materialGreen,
              ),
            ),
            const SizedBox(width: AppTheme.spacingMd),
            Expanded(
              child: _buildStatCard(
                'Akan Datang',
                upcomingExams.toString(),
                Icons.schedule,
                AppTheme.accentYellowOrange,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTheme.spacingMd),
        // Row 2: 2 stat cards
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                'Dikerjakan',
                '${_studentProgress?['exams_taken']?.toString() ?? '0'}/${_studentProgress?['total_exams_in_class']?.toString() ?? '0'}',
                Icons.assignment_turned_in,
                Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(width: AppTheme.spacingMd),
            Expanded(
              child: _buildStatCard(
                'Rata-rata Nilai',
                '${_studentProgress?['average_score']?.toString() ?? '0'}',
                Icons.assessment_outlined,
                _getAverageScoreColor(),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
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

  Color _getAverageScoreColor() {
    final averageScore = _studentProgress?['average_score'];
    if (averageScore == null) return AppTheme.materialRed;

    final score = double.tryParse(averageScore.toString()) ?? 0.0;

    if (score >= 80) {
      return AppTheme.materialGreen;
    } else if (score >= 75) {
      return AppTheme.accentYellowOrange;
    } else {
      return AppTheme.materialRed;
    }
  }

  Widget _buildAvailableExams() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Ujian Tersedia',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
            // Show count if more than 3 exams
            if (_availableExams.length > 3)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${_availableExams.length} Ujian',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              )
            else
              TextButton(
                onPressed: () => context.go('/student/exams'),
                child: const Text('Lihat Semua'),
              ),
          ],
        ),
        const SizedBox(height: AppTheme.spacingMd),
        if (_availableExams.isEmpty)
          _buildEmptyExamsWidget()
        else
          Container(
            // Make scrollable if more than 3 exams, show exactly 3 rows
            constraints: BoxConstraints(
              maxHeight: _availableExams.length > 3 ? 280 : double.infinity,
            ),
            child: SingleChildScrollView(
              physics: _availableExams.length > 3
                  ? const AlwaysScrollableScrollPhysics()
                  : const NeverScrollableScrollPhysics(),
              child: Column(
                children: _availableExams.map((exam) => _buildExamCard(exam)).toList(),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildEmptyExamsWidget() {
    final authProvider = ref.read(authProviderProvider);
    final hasClass = authProvider.userProfile?['class_name'] != null;

    return Card(
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          children: [
            Icon(
              hasClass ? Icons.quiz_outlined : Icons.class_outlined,
              size: 48,
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
            ),
            const SizedBox(height: AppTheme.spacingMd),
            Text(
              hasClass ? 'Tidak Ada Ujian' : 'Belum Ada Kelas',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppTheme.spacingSm),
            Text(
              hasClass
                ? 'Belum ada ujian yang tersedia saat ini'
                : 'Anda belum ditugaskan ke kelas mana pun. Silakan hubungi administrator untuk penugasan kelas.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
              ),
              textAlign: TextAlign.center,
            ),
            if (!hasClass) ...[
              const SizedBox(height: AppTheme.spacingLg),
              ElevatedButton.icon(
                onPressed: () => context.go('/student/profile'),
                icon: const Icon(Icons.contact_support),
                label: const Text('Hubungi Administrator'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // Check if student has completed this exam
  Future<bool> _hasStudentCompletedExam(String examId) async {
    try {
      final result = await ExamService.getExamResult(examId);
      return result != null; // If result exists, exam is completed
    } catch (e) {
      debugPrint('Error checking exam completion: $e');
      return false;
    }
  }

  Widget _buildExamCard(Map<String, dynamic> exam) {
    final startTime = DateTime.parse(exam['start_time']);
    final endTime = DateTime.parse(exam['end_time']);
    final now = DateTime.now();
    final examId = exam['id'];

    // Check if student has completed this exam
    final hasCompletedFuture = _hasStudentCompletedExam(examId);

    return FutureBuilder<bool>(
      future: hasCompletedFuture,
      builder: (context, snapshot) {
        bool hasCompleted = snapshot.data ?? false;

        String status;
        Color statusColor;

        // Priority: If exam is completed, show "Selesai"
        if (hasCompleted) {
          status = 'Selesai';
          statusColor = AppTheme.materialGreen;
        } else if (now.isBefore(startTime)) {
          status = 'Akan Dimulai';
          statusColor = AppTheme.accentYellowOrange;
        } else if (now.isAfter(endTime)) {
          status = 'Telah Berakhir';
          statusColor = Theme.of(context).colorScheme.onSurface;
        } else {
          status = 'Sedang Berlangsung';
          statusColor = AppTheme.primaryBlue;
        }

        final canStart = now.isAfter(startTime) && now.isBefore(endTime);

        return Card(
          margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
          elevation: AppTheme.elevationSm,
          color: Theme.of(context).colorScheme.surfaceContainer,
          child: InkWell(
            onTap: () async {
              // Use the cached hasCompleted value from FutureBuilder
              if (hasCompleted) {
                // Navigate to result detail if exam is completed
                final result = await ExamService.getExamResult(examId);
                if (result != null && result['id'] != null) {
                  context.go('/student/result/${result['id']}');
                }
              } else if (canStart) {
                // Navigate to exam if not completed and can start
                context.go('/student/exam/$examId');
              }
              // If cannot start and not completed, do nothing
            },
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacingMd),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      exam['title'] ?? 'Ujian Tanpa Judul',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingXs),
                    Row(
                      children: [
                        Icon(
                          Icons.menu_book,
                          size: 16,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          exam['subjects']['name'] ?? 'Tidak Ada Mata Pelajaran',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(width: AppTheme.spacingMd),
                        Icon(
                          Icons.timer_outlined,
                          size: 16,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${exam['exam_types']['duration_minutes'] ?? 0} menit',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.spacingSm,
                      vertical: AppTheme.spacingXs,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                    ),
                    child: Text(
                      status,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppTheme.spacingSm),
                  // Show icon based on exam status
                  if (hasCompleted)
                    Icon(
                      Icons.assessment_outlined,
                      color: AppTheme.materialGreen,
                      size: 24,
                    )
                  else if (canStart)
                    Icon(
                      Icons.play_circle,
                      color: Theme.of(context).colorScheme.primary,
                      size: 24,
                    )
                  else
                    Icon(
                      status == 'Telah Berakhir' ? Icons.lock_clock : Icons.schedule,
                      color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
                      size: 24,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
        );
      },
    );
  }

  Widget _buildRecentResults() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Hasil Terkini',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
            // Show count if more than 3 results
            if (_recentResults.length > 3)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${_recentResults.length} Hasil',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              )
            else
              TextButton(
                onPressed: () => context.go('/student/results'),
                child: const Text('Lihat Semua'),
              ),
          ],
        ),
        const SizedBox(height: AppTheme.spacingMd),
        if (_recentResults.isEmpty)
          _buildEmptyResultsWidget()
        else
          Container(
            // Make scrollable if more than 3 results, show exactly 3 rows
            constraints: BoxConstraints(
              maxHeight: _recentResults.length > 3 ? 280 : double.infinity,
            ),
            child: SingleChildScrollView(
              physics: _recentResults.length > 3
                  ? const AlwaysScrollableScrollPhysics()
                  : const NeverScrollableScrollPhysics(),
              child: Column(
                children: _recentResults.map((result) => _buildResultCard(result)).toList(),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildEmptyResultsWidget() {
    return Card(
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          children: [
            Icon(
              Icons.assessment_outlined,
              size: 48,
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
            ),
            const SizedBox(height: AppTheme.spacingMd),
            Text(
              'Belum Ada Hasil',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppTheme.spacingSm),
            Text(
              'Kerjakan ujian untuk melihat hasil di sini',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultCard(Map<String, dynamic> result) {
    final score = (result['percentage'] ?? 0).toDouble();
    final maxScore = 100.0;
    final percentage = (score / maxScore) * 100;

    Color scoreColor;
    if (percentage >= 80) {
      scoreColor = AppTheme.materialGreen;
    } else if (percentage >= 60) {
      scoreColor = AppTheme.accentYellowOrange;
    } else {
      scoreColor = AppTheme.materialRed;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: InkWell(
        onTap: () => context.go('/student/result/${result['id']}'),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacingMd),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      result['exam_title'] ?? 'Ujian Tanpa Judul',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingXs),
                    Text(
                      'Dikerjakan: ${_formatDate(result['completion_time'])}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                children: [
                  Text(
                    '${percentage.toStringAsFixed(1)}%',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: scoreColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Container(
                    width: 60,
                    height: 4,
                    decoration: BoxDecoration(
                      color: scoreColor.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(2),
                    ),
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: percentage / 100,
                      child: Container(
                        decoration: BoxDecoration(
                          color: scoreColor,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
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
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: AppTheme.spacingMd),
            Text(
              'Terjadi Kesalahan',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: Theme.of(context).colorScheme.error,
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
              onPressed: _loadDashboardData,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNavigationBar() {
    return BottomNavigationBar(
      currentIndex: 0,
      onTap: (index) {
        switch (index) {
          case 0: // Dashboard
            // Already on this page
            break;
          case 1: // Exams
            context.go('/student/exams');
            break;
          case 2: // Courses
            context.go('/student/courses');
            break;
          case 3: // Results
            context.go('/student/results');
            break;
          case 4: // Profile
            context.go('/student/profile');
            break;
        }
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
          icon: Icon(Icons.menu_book),
          label: 'Mata Pelajaran',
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

  String _getGreeting(DateTime dateTime) {
    // Use the input DateTime directly since DateTime.now() returns local time
    final hour = dateTime.hour;
    if (hour < 12) {
      return 'Selamat Pagi,';
    } else if (hour < 15) {
      return 'Selamat Siang,';
    } else if (hour < 18) {
      return 'Selamat Sore,';
    } else {
      return 'Selamat Malam,';
    }
  }

  String _formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      // Convert UTC to WIB for display
      DateTime wibTime = _convertUtcToWib(date);
      return '${wibTime.day.toString().padLeft(2, '0')}/${wibTime.month.toString().padLeft(2, '0')}/${wibTime.year}';
    } catch (e) {
      return 'Tanggal tidak valid';
    }
  }

  // Convert UTC DateTime to WIB DateTime for display
  DateTime _convertUtcToWib(DateTime utcDateTime) {
    // WIB is UTC+7
    return utcDateTime.add(const Duration(hours: 7));
  }

  String _getUserClass() {
    // Use class info loaded from AuthService
    if (_studentClass != null) {
      debugPrint('StudentDashboard: Using loaded class info: $_studentClass');
      return _studentClass!['name'] ?? 'Kelas tidak diketahui';
    }

    debugPrint('StudentDashboard: Class info still loading or null');
    return 'Loading...';
  }

  // Load student class info separately
  Future<void> _loadStudentClassInfo() async {
    try {
      debugPrint('StudentDashboard: Loading student class info from AuthService...');
      final classInfo = await AuthService.getStudentClass();

      if (mounted) {
        setState(() {
          _studentClass = classInfo;
        });
        debugPrint('StudentDashboard: Class info loaded: $classInfo');
      }
    } catch (e) {
      debugPrint('StudentDashboard: Error loading class info: $e');
      if (mounted) {
        setState(() {
          _studentClass = null;
        });
      }
    }
  }
}