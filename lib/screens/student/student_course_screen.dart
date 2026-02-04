import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../services/exam_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/icon_mapper.dart';
import '../../widgets/responsive_layout_wrapper.dart';

class StudentCourseScreen extends ConsumerStatefulWidget {
  const StudentCourseScreen({super.key});

  @override
  ConsumerState<StudentCourseScreen> createState() => _StudentCourseScreenState();
}

class _StudentCourseScreenState extends ConsumerState<StudentCourseScreen> {
  List<Map<String, dynamic>> _subjects = [];
  Map<String, Map<String, dynamic>> _subjectProgress = {};
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadSubjects();
  }

  Future<void> _loadSubjects() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      debugPrint('📚 [COURSES] Loading subjects...');

      // Load subjects dan progress secara parallel
      final results = await Future.wait([
        ExamService.getSubjects(),
        ExamService.getSubjectProgressSummary(),
      ]);

      final subjects = results[0] as List<Map<String, dynamic>>;
      final progressList = results[1] as List<Map<String, dynamic>>;

      // Sort subjects alphabetically by name
      subjects.sort((a, b) {
        final aName = (a['name'] as String).toLowerCase();
        final bName = (b['name'] as String).toLowerCase();
        return aName.compareTo(bName);
      });

      // Convert progress list ke Map untuk easy lookup
      final progressMap = <String, Map<String, dynamic>>{};
      for (var progress in progressList) {
        progressMap[progress['subject_id']] = progress;
      }

      debugPrint('✅ [COURSES] Loaded ${subjects.length} subjects');
      debugPrint('✅ [COURSES] Loaded ${progressList.length} progress data');

      if (mounted) {
        setState(() {
          _subjects = subjects;
          _subjectProgress = progressMap;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('❌ [COURSES] Error: $e');
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Mobile layout with bottom navigation
    final mobileLayout = Scaffold(
      appBar: AppBar(
        title: const Text('Mata Pelajaran')
      ),
      body: RefreshIndicator(
        onRefresh: _loadSubjects,
        child: _buildBody(),
      ),
      bottomNavigationBar: _buildBottomNavigationBar(),
    );

    // Web layout without bottom navigation (sidebar handles navigation)
    final webLayout = Scaffold(
      appBar: AppBar(
        title: const Text('Mata Pelajaran')
      ),
      body: RefreshIndicator(
        onRefresh: _loadSubjects,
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

    if (_subjects.isEmpty) {
      return _buildEmptyState();
    }

    return _buildSubjectsList();
  }

  Widget _buildSubjectsList() {
    return ListView.builder(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      itemCount: _subjects.length,
      itemBuilder: (context, index) {
        final subject = _subjects[index];
        return _buildSubjectCard(subject);
      },
    );
  }

  Widget _buildSubjectCard(Map<String, dynamic> subject) {
    // Ambil icon name dari database
    final iconName = subject['icon'] as String?;

    // Get progress data for this subject
    final subjectId = subject['id'] as String;
    final progress = _subjectProgress[subjectId];
    debugPrint('📊 [COURSES] Subject: $subjectId, Progress: ${progress?['status']}, Score: ${progress?['average_score']}');

    // Get IconData menggunakan mapper
    final IconData subjectIcon = SubjectIconMapper.getIconFromName(iconName);

    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: InkWell(
        onTap: () {
          debugPrint('📚 [COURSES] Tapped subject: $subjectId');
          context.go('/student/courses/$subjectId');
        },
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacingLg),
          child: Row(
            children: [
              // Icon di sisi kiri
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
                child: Icon(
                  subjectIcon,
                  size: 32,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              const SizedBox(width: AppTheme.spacingMd),
              // Informasi mata pelajaran
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      subject['name'] ?? 'Tanpa Nama',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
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
                          'Mata Pelajaran',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // Score badge
              _ScoreBadge(
                score: progress?['average_score']?.toString(),
                status: progress?['status'] ?? 'not_started',
              ),
            ],
          ),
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
              Icons.menu_book_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
            ),
            const SizedBox(height: AppTheme.spacingMd),
            Text(
              'Belum Ada Mata Pelajaran',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppTheme.spacingSm),
            Text(
              'Silakan hubungi administrator',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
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
              onPressed: _loadSubjects,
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
      currentIndex: 2, // Courses tab (Dashboard=0, Ujian=1, Mata Pelajaran=2, Profile=3)
      onTap: (index) {
        switch (index) {
          case 0:
            context.go('/student/dashboard');
            break;
          case 1:
            context.go('/student/exams');
            break;
          case 2:
            // Already on this page
            break;
          case 3:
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
          icon: Icon(Icons.person_outline),
          label: 'Profile',
        ),
      ],
    );
  }
}

class _ScoreBadge extends StatelessWidget {
  final String? score;
  final String status;

  const _ScoreBadge({
    required this.status,
    this.score,
    Key? key,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    Color backgroundColor;
    Color textColor;
    String displayText;

    if (status == 'not_started') {
      backgroundColor = Theme.of(context).colorScheme.onSecondary.withValues(alpha: 0.35);
      textColor = Theme.of(context).colorScheme.onSurface;
      displayText = '-';
    } else if (status == 'all_missed') {
      backgroundColor = Theme.of(context).colorScheme.error.withValues(alpha: 0.35);
      textColor = Theme.of(context).colorScheme.error;
      displayText = '0';
    } else if (status == 'has_score' && score != null) {
      final scoreValue = double.tryParse(score!);
      if (scoreValue == null || scoreValue.isNaN) {
        backgroundColor = Theme.of(context).colorScheme.onError.withValues(alpha: 0.35);
        textColor = Theme.of(context).colorScheme.onSurface;
        displayText = '-';
      } else if (scoreValue >= 80) {
        backgroundColor = Colors.green.withValues(alpha: 0.35);
        textColor = Colors.green.shade600;
        displayText = score!;
      } else if (scoreValue >= 75) {
        backgroundColor = Colors.amber.withValues(alpha: 0.35);
        textColor = Colors.amber.shade700;
        displayText = score!;
      } else {
        backgroundColor = Theme.of(context).colorScheme.error.withValues(alpha: 0.35);
        textColor = Theme.of(context).colorScheme.error;
        displayText = score!;
      }
    } else {
      backgroundColor = Theme.of(context).colorScheme.onError.withValues(alpha: 0.35);
      textColor = Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.35);
      displayText = '-';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        displayText,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: textColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
