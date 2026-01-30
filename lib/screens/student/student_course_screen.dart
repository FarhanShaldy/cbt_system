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
      final subjects = await ExamService.getSubjects();
      debugPrint('✅ [COURSES] Loaded ${subjects.length} subjects');

      if (mounted) {
        setState(() {
          _subjects = subjects;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('❌ [COURSES] Error loading subjects: $e');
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
        title: const Text('Mata Pelajaran'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outline),
            onPressed: () => context.go('/student/profile'),
            tooltip: 'Profile',
          ),
        ],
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
        title: const Text('Mata Pelajaran'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outline),
            onPressed: () => context.go('/student/profile'),
            tooltip: 'Profile',
          ),
        ],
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

    return _buildSubjectsGrid();
  }

  Widget _buildSubjectsGrid() {
    return Padding(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      child: GridView.builder(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: _getCrossAxisCount(context),
          crossAxisSpacing: AppTheme.spacingMd,
          mainAxisSpacing: AppTheme.spacingMd,
          childAspectRatio: 1.0,
        ),
        itemCount: _subjects.length,
        itemBuilder: (context, index) {
          final subject = _subjects[index];
          return _buildSubjectCard(subject);
        },
      ),
    );
  }

  // Get responsive column count based on screen width
  int _getCrossAxisCount(BuildContext context) {
    final double width = MediaQuery.of(context).size.width;
    if (width < 600) return 2;  // Mobile: 2 columns
    if (width < 900) return 3;  // Tablet: 3 columns
    return 4;  // Desktop: 4 columns
  }

  Widget _buildSubjectCard(Map<String, dynamic> subject) {
    // Ambil icon name dari database
    final iconName = subject['icon'] as String?;

    // Get IconData menggunakan mapper
    final IconData subjectIcon = SubjectIconMapper.getIconFromName(iconName);

    return Card(
      elevation: AppTheme.elevationSm,
      clipBehavior: Clip.antiAlias, // Prevent icon overflow
      child: InkWell(
        onTap: () {
          final subjectId = subject['id'];
          debugPrint('📚 [COURSES] Tapped subject: $subjectId');
          context.go('/student/courses/$subjectId');
        },
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Calculate responsive icon size based on card width
            // Smaller percentage for mobile, larger for desktop
            final double iconSize = constraints.maxWidth * 0.65; // 65% of card width

            // Calculate responsive font size based on card width
            // Mobile (180px card) -> 14px, Tablet -> 16px, Desktop (250px+ card) -> 18px
            final double fontSize = constraints.maxWidth * 0.08; // 8% of card width
            final double clampedFontSize = fontSize.clamp(14.0, 20.0); // Min 14px, Max 20px

            return Padding(
              padding: const EdgeInsets.all(AppTheme.spacingLg),
              child: Stack(
                children: [
                  // Icon Background (opacity 0.15) - Perfectly centered
                  Align(
                    alignment: Alignment.center,
                    child: Opacity(
                      opacity: 0.15,
                      child: Icon(
                        subjectIcon,
                        size: iconSize,
                        color: AppTheme.primaryBlue,
                      ),
                    ),
                  ),
                  // Nama Subject di tengah (depan)
                  Align(
                    alignment: Alignment.center,
                    child: Text(
                      subject['name'] ?? 'Tanpa Nama',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: AppTheme.navyDarkGray,
                        fontWeight: FontWeight.w600,
                        fontSize: clampedFontSize,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      softWrap: true,
                    ),
                  ),
                ],
              ),
            );
          },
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
              color: AppTheme.navyDarkGray.withValues(alpha: 0.5),
            ),
            const SizedBox(height: AppTheme.spacingMd),
            Text(
              'Belum Ada Mata Pelajaran',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: AppTheme.navyDarkGray.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: AppTheme.spacingSm),
            Text(
              'Silakan hubungi administrator',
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
            // Already on this page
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
}
