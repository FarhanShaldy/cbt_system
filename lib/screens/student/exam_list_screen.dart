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
    // Use UTC time for consistent comparison
    final nowUtc = DateTime.now().toUtc();

    // Handle both old WIB format and new UTC format
    // Check if the exam is newly created (after our timezone fix) or old format
    final createdAt = DateTime.parse(exam['created_at'] ?? '2024-01-01T00:00:00Z');
    final isOldFormat = createdAt.isBefore(DateTime.parse('2024-11-06T00:00:00Z')); // Before today's changes

    DateTime startTimeUtc;
    DateTime endTimeUtc;

    if (isOldFormat) {
      // Old format: times are stored in WIB, convert to UTC
      startTimeUtc = startTime.subtract(const Duration(hours: 7));
      endTimeUtc = endTime.subtract(const Duration(hours: 7));
    } else {
      // New format: times are already in UTC
      startTimeUtc = startTime;
      endTimeUtc = endTime;
    }

    String status;
    Color statusColor;
    IconData statusIcon;

    if (nowUtc.isBefore(startTimeUtc)) {
      status = 'Akan Dimulai';
      statusColor = AppTheme.accentYellowOrange;
      statusIcon = Icons.schedule;
    } else if (nowUtc.isAfter(endTimeUtc)) {
      status = 'Telah Berakhir';
      statusColor = AppTheme.navyDarkGray;
      statusIcon = Icons.check_circle_outline;
    } else {
      status = 'Sedang Berlangsung';
      statusColor = AppTheme.materialGreen;
      statusIcon = Icons.play_circle_outline;
    }

    final canStart = nowUtc.isAfter(startTimeUtc) && nowUtc.isBefore(endTimeUtc);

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
                onPressed: canStart ? () => _startExam(exam['id']) : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: canStart ? AppTheme.primaryBlue : AppTheme.navyDarkGray.withValues(alpha: 0.3),
                  foregroundColor: canStart ? AppTheme.pureWhite : AppTheme.navyDarkGray,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: Text(
                  canStart ? 'Mulai Ujian' : status,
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
    return '${dateTime.day.toString().padLeft(2, '0')}/${dateTime.month.toString().padLeft(2, '0')}/${dateTime.year} ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }

  void _startExam(String examId) {
    context.go('/student/exam/$examId');
  }
}