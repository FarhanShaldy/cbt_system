import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../services/exam_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/icon_mapper.dart';
import '../../widgets/responsive_layout_wrapper.dart';

class StudentSubjectDetailScreen extends ConsumerStatefulWidget {
  final String subjectId;

  const StudentSubjectDetailScreen({
    super.key,
    required this.subjectId,
  });

  @override
  ConsumerState<StudentSubjectDetailScreen> createState() => _StudentSubjectDetailScreenState();
}

class _StudentSubjectDetailScreenState extends ConsumerState<StudentSubjectDetailScreen> {
  List<Map<String, dynamic>> _exams = [];
  String _subjectName = 'Mata Pelajaran';
  String _subjectIcon = 'subject'; // Default icon
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadExams();
  }

  Future<void> _loadExams() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Load subject data first (independent of exams)
      debugPrint('📚 [SUBJECT_DETAIL] Loading subject data: ${widget.subjectId}');
      final subject = await ExamService.getSubjectById(widget.subjectId);
      if (subject != null && mounted) {
        setState(() {
          _subjectName = subject['name'] ?? 'Mata Pelajaran';
          _subjectIcon = subject['icon'] as String? ?? 'subject';
        });
        debugPrint('✅ [SUBJECT_DETAIL] Loaded subject: $_subjectName with icon: $_subjectIcon');
      }

      // Then load exams
      debugPrint('📚 [SUBJECT_DETAIL] Loading exams for subject: ${widget.subjectId}');
      final exams = await ExamService.getExamsBySubject(widget.subjectId);
      debugPrint('✅ [SUBJECT_DETAIL] Loaded ${exams.length} exams');

      if (mounted) {
        setState(() {
          _exams = exams;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('❌ [SUBJECT_DETAIL] Error loading: $e');
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  // Calculate responsive background icon size - fills most of the screen
  double _getBackgroundIconSize(BuildContext context) {
    final Size screenSize = MediaQuery.of(context).size;
    // Use 70% of the smaller dimension (width or height)
    final double smallerDimension = screenSize.width < screenSize.height
        ? screenSize.width
        : screenSize.height;
    final double calculatedSize = smallerDimension * 0.7;
    // Min 250px for mobile, max 600px for large screens
    return calculatedSize.clamp(250.0, 600.0);
  }

  @override
  Widget build(BuildContext context) {
    // Mobile layout with bottom navigation
    final mobileLayout = Scaffold(
      appBar: AppBar(
        title: Text(_subjectName),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outline),
            onPressed: () => context.go('/student/profile'),
            tooltip: 'Profile',
          ),
        ],
      ),
      body: Stack(
        children: [
          // Icon Background (Fixed position)
          Positioned.fill(
            child: Center(
              child: Opacity(
                opacity: 0.07,
                child: Icon(
                  SubjectIconMapper.getIconFromName(_subjectIcon),
                  size: _getBackgroundIconSize(context),
                  color: AppTheme.primaryBlue,
                ),
              ),
            ),
          ),
          // Content (Scrollable)
          RefreshIndicator(
            onRefresh: _loadExams,
            child: _buildBody(),
          ),
        ],
      ),
      bottomNavigationBar: _buildBottomNavigationBar(),
    );

    // Web layout without bottom navigation (sidebar handles navigation)
    final webLayout = Scaffold(
      appBar: AppBar(
        title: Text(_subjectName),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outline),
            onPressed: () => context.go('/student/profile'),
            tooltip: 'Profile',
          ),
        ],
      ),
      body: Stack(
        children: [
          // Icon Background (Fixed position)
          Positioned.fill(
            child: Center(
              child: Opacity(
                opacity: 0.07,
                child: Icon(
                  SubjectIconMapper.getIconFromName(_subjectIcon),
                  size: _getBackgroundIconSize(context),
                  color: AppTheme.primaryBlue,
                ),
              ),
            ),
          ),
          // Content (Scrollable)
          RefreshIndicator(
            onRefresh: _loadExams,
            child: _buildBody(),
          ),
        ],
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

    if (_exams.isEmpty) {
      return _buildEmptyState();
    }

    return ListView.builder(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      itemCount: _exams.length,
      itemBuilder: (context, index) {
        final exam = _exams[index];
        return _buildExamCard(exam);
      },
    );
  }

  Widget _buildExamCard(Map<String, dynamic> exam) {
    // Check if exam has been completed
    final hasResults = exam['student_results'] != null &&
                      (exam['student_results'] as List).isNotEmpty;

    if (hasResults) {
      return _buildCompletedExamCard(exam);
    } else {
      return _buildIncompleteExamCard(exam);
    }
  }

  Widget _buildCompletedExamCard(Map<String, dynamic> exam) {
    final result = exam['student_results'][0];
    final percentage = (result['percentage'] ?? 0).toDouble();

    Color scoreColor;
    if (percentage >= 80) {
      scoreColor = AppTheme.materialGreen;
    } else if (percentage >= 60) {
      scoreColor = AppTheme.accentYellowOrange;
    } else {
      scoreColor = AppTheme.materialRed;
    }

    final examType = exam['exam_types'];
    final subject = exam['subjects'];

    return Container(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.70), // Semi-transparent white
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        onTap: () {
          final resultId = result['id'];
          debugPrint('📚 [SUBJECT_DETAIL] Navigate to result: $resultId');
          context.go('/student/result/$resultId');
        },
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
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
                      horizontal: AppTheme.spacingMd,
                      vertical: AppTheme.spacingSm,
                    ),
                    decoration: BoxDecoration(
                      color: scoreColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    ),
                    child: Text(
                      '${percentage.toStringAsFixed(1)}%',
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: scoreColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.spacingMd),
              Row(
                children: [
                  Icon(
                    Icons.menu_book,
                    size: 16,
                    color: AppTheme.navyDarkGray.withValues(alpha: 0.7),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    subject?['name'] ?? 'Tidak Ada Mata Pelajaran',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppTheme.navyDarkGray.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.spacingSm),
              Row(
                children: [
                  Icon(
                    Icons.timer_outlined,
                    size: 16,
                    color: AppTheme.navyDarkGray.withValues(alpha: 0.7),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${examType?['duration_minutes'] ?? 0} menit',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppTheme.navyDarkGray.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.spacingSm),
              Row(
                children: [
                  Icon(
                    Icons.calendar_today,
                    size: 16,
                    color: AppTheme.navyDarkGray.withValues(alpha: 0.7),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Dikerjakan: ${_formatDate(result['completion_time'])}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppTheme.navyDarkGray.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.spacingMd),
              Container(
                width: double.infinity,
                height: 6,
                decoration: BoxDecoration(
                  color: scoreColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(3),
                ),
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: percentage / 100,
                  child: Container(
                    decoration: BoxDecoration(
                      color: scoreColor,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIncompleteExamCard(Map<String, dynamic> exam) {
    final examType = exam['exam_types'];
    final subject = exam['subjects'];

    return Container(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.70), // Semi-transparent white
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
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
                    horizontal: AppTheme.spacingMd,
                    vertical: AppTheme.spacingSm,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  ),
                  child: Text(
                    'Belum Dikerjakan',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.grey,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spacingMd),
            Row(
              children: [
                Icon(
                  Icons.menu_book,
                  size: 16,
                  color: AppTheme.navyDarkGray.withValues(alpha: 0.7),
                ),
                const SizedBox(width: 4),
                Text(
                  subject?['name'] ?? 'Tidak Ada Mata Pelajaran',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppTheme.navyDarkGray.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spacingSm),
            Row(
              children: [
                Icon(
                  Icons.timer_outlined,
                  size: 16,
                  color: AppTheme.navyDarkGray.withValues(alpha: 0.7),
                ),
                const SizedBox(width: 4),
                Text(
                  '${examType?['duration_minutes'] ?? 0} menit',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppTheme.navyDarkGray.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spacingSm),
            Row(
              children: [
                Icon(
                  Icons.pending_outlined,
                  size: 16,
                  color: Colors.grey,
                ),
                const SizedBox(width: 4),
                Text(
                  'Belum dikerjakan',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.grey,
                  ),
                ),
              ],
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
              Icons.quiz_outlined,
              size: 64,
              color: AppTheme.navyDarkGray.withValues(alpha: 0.5),
            ),
            const SizedBox(height: AppTheme.spacingMd),
            Text(
              'Belum Ada Ujian',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: AppTheme.navyDarkGray.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: AppTheme.spacingSm),
            Text(
              'Tidak ada ujian untuk $_subjectName',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppTheme.navyDarkGray.withValues(alpha: 0.5),
              ),
            ),
          ],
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
              onPressed: _loadExams,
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
      currentIndex: 2, // Courses tab
      onTap: (index) {
        switch (index) {
          case 0:
            context.go('/student/dashboard');
            break;
          case 1:
            context.go('/student/exams');
            break;
          case 2:
            context.go('/student/courses');
            break;
          case 3:
            context.go('/student/results');
            break;
          case 4:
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

  String _formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      final wibTime = _convertUtcToWib(date);
      return '${wibTime.day.toString().padLeft(2, '0')}/'
             '${wibTime.month.toString().padLeft(2, '0')}/'
             '${wibTime.year} ${wibTime.hour.toString().padLeft(2, '0')}:'
             '${wibTime.minute.toString().padLeft(2, '0')} WIB';
    } catch (e) {
      return 'Tanggal tidak valid';
    }
  }

  DateTime _convertUtcToWib(DateTime utcDateTime) {
    return utcDateTime.add(const Duration(hours: 7));
  }
}
