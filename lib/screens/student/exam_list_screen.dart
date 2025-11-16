import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/auth_provider.dart';
import '../../services/exam_service.dart';
import '../../theme/app_theme.dart';

class ExamListScreen extends ConsumerStatefulWidget {
  const ExamListScreen({super.key});

  @override
  ConsumerState<ExamListScreen> createState() => _ExamListScreenState();
}

class _ExamListScreenState extends ConsumerState<ExamListScreen> {
  final ScrollController _scrollController = ScrollController();
  List<Map<String, dynamic>> _exams = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadExams();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadExams() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final exams = await ExamService.getAvailableExams();
      setState(() {
        _exams = exams;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _refreshExams() async {
    await _loadExams();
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Ujian'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshExams,
            tooltip: 'Refresh',
          ),
          IconButton(
            icon: const Icon(Icons.person_outline),
            onPressed: () => context.go('/student/profile'),
            tooltip: 'Profile',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshExams,
        child: _buildBody(),
      ),
      bottomNavigationBar: _buildBottomNavigationBar(),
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

    if (_exams.isEmpty) {
      return _buildEmptyState();
    }

    return _buildExamList();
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
              onPressed: _refreshExams,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    final authProvider = ref.read(authProviderProvider);
    final hasClass = authProvider.userProfile?['class_name'] != null;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              hasClass ? Icons.quiz_outlined : Icons.class_outlined,
              size: 64,
              color: AppTheme.navyDarkGray.withValues(alpha: 0.5),
            ),
            const SizedBox(height: AppTheme.spacingMd),
            Text(
              hasClass ? 'Tidak Ada Ujian' : 'Belum Ada Kelas',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: AppTheme.navyDarkGray.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: AppTheme.spacingSm),
            Text(
              hasClass
                ? 'Belum ada ujian yang tersedia saat ini.\nSilakan periksa kembali nanti.'
                : 'Anda belum ditugaskan ke kelas mana pun.\nSilakan hubungi administrator untuk penugasan kelas.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppTheme.navyDarkGray.withValues(alpha: 0.6),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTheme.spacingLg),
            if (hasClass)
              ElevatedButton.icon(
                onPressed: _refreshExams,
                icon: const Icon(Icons.refresh),
                label: const Text('Refresh'),
              )
            else
              ElevatedButton.icon(
                onPressed: () => context.go('/student/profile'),
                icon: const Icon(Icons.contact_support),
                label: const Text('Hubungi Administrator'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildExamList() {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      itemCount: _exams.length,
      itemBuilder: (context, index) {
        final exam = _exams[index];
        return _buildExamCard(exam);
      },
    );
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
        IconData statusIcon;

        // Priority: If exam is completed, show "Selesai"
        if (hasCompleted) {
          status = 'Selesai';
          statusColor = AppTheme.materialGreen;
          statusIcon = Icons.assessment_outlined;
        } else if (now.isBefore(startTime)) {
          status = 'Akan Dimulai';
          statusColor = AppTheme.accentYellowOrange;
          statusIcon = Icons.schedule;
        } else if (now.isAfter(endTime)) {
          status = 'Telah Berakhir';
          statusColor = AppTheme.navyDarkGray;
          statusIcon = Icons.check_circle_outline;
        } else {
          status = 'Sedang Berlangsung';
          statusColor = AppTheme.primaryBlue;
          statusIcon = Icons.play_circle_outline;
        }

        final canStart = now.isAfter(startTime) && now.isBefore(endTime) && !hasCompleted;

    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
      elevation: AppTheme.elevationSm,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    exam['title'] ?? 'Ujian Tanpa Judul',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: AppTheme.navyDarkGray,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.spacingSm,
                    vertical: AppTheme.spacingXs,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        statusIcon,
                        size: 16,
                        color: statusColor,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        status,
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: AppTheme.spacingMd),

            // Subject and duration
            Row(
              children: [
                Icon(
                  Icons.menu_book,
                  size: 16,
                  color: AppTheme.navyDarkGray.withValues(alpha: 0.7),
                ),
                const SizedBox(width: AppTheme.spacingXs),
                Text(
                  exam['subjects']['name'] ?? 'Tidak Ada Mata Pelajaran',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppTheme.navyDarkGray.withValues(alpha: 0.8),
                  ),
                ),
                const Spacer(),
                Icon(
                  Icons.timer_outlined,
                  size: 16,
                  color: AppTheme.navyDarkGray.withValues(alpha: 0.7),
                ),
                const SizedBox(width: AppTheme.spacingXs),
                Text(
                  '${exam['exam_types']['duration_minutes'] ?? 0} menit',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppTheme.navyDarkGray.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),

            const SizedBox(height: AppTheme.spacingMd),

            // Time information
            Container(
              padding: const EdgeInsets.all(AppTheme.spacingMd),
              decoration: BoxDecoration(
                color: AppTheme.lightGray,
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.play_circle,
                        size: 16,
                        color: AppTheme.primaryBlue,
                      ),
                      const SizedBox(width: AppTheme.spacingXs),
                      Text(
                        'Mulai: ${_formatDateTime(startTime)}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppTheme.navyDarkGray,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTheme.spacingXs),
                  Row(
                    children: [
                      Icon(
                        Icons.stop_circle,
                        size: 16,
                        color: AppTheme.primaryBlue,
                      ),
                      const SizedBox(width: AppTheme.spacingXs),
                      Text(
                        'Selesai: ${_formatDateTime(endTime)}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppTheme.navyDarkGray,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppTheme.spacingLg),

            // Action button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  if (hasCompleted) {
                    // Navigate to result detail if exam is completed
                    final result = await ExamService.getExamResult(examId);
                    if (result != null && result['id'] != null) {
                      context.go('/student/result/${result['id']}');
                    }
                  } else if (canStart) {
                    // Start exam if not completed and can start
                    _startExam(examId);
                  }
                  // If cannot start and not completed, do nothing
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: (hasCompleted || canStart)
                      ? (hasCompleted ? AppTheme.materialGreen : AppTheme.primaryBlue)
                      : AppTheme.navyDarkGray.withValues(alpha: 0.3),
                  foregroundColor: (hasCompleted || canStart) ? AppTheme.pureWhite : AppTheme.navyDarkGray,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: Text(
                  hasCompleted
                      ? 'Lihat Hasil'
                      : (canStart ? 'Mulai Ujian' : status),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
        );
      },
    );
  }

  Widget _buildBottomNavigationBar() {
    return BottomNavigationBar(
      currentIndex: 1, // Exams tab (Dashboard=0, Exams=1, Results=2, Profile=3)
      onTap: (index) {
        switch (index) {
          case 0: // Dashboard
            context.go('/student/dashboard');
            break;
          case 1: // Exams
            // Already on this page
            break;
          case 2: // Results
            context.go('/student/results');
            break;
          case 3: // Profile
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

  String _formatDateTime(DateTime dateTime) {
    // Convert UTC to WIB for display
    DateTime wibTime = _convertUtcToWib(dateTime);
    return '${wibTime.day.toString().padLeft(2, '0')}/${wibTime.month.toString().padLeft(2, '0')}/${wibTime.year} ${wibTime.hour.toString().padLeft(2, '0')}:${wibTime.minute.toString().padLeft(2, '0')} WIB';
  }

  // Convert UTC DateTime to WIB DateTime for display
  DateTime _convertUtcToWib(DateTime utcDateTime) {
    // WIB is UTC+7
    return utcDateTime.add(const Duration(hours: 7));
  }

  void _startExam(String examId) {
    context.go('/student/exam/$examId');
  }
}