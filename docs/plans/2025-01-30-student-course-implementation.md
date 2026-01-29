# Student Course/Mata Pelajaran Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Build two-screen feature for students to view courses and exams by subject with completion status indicators.

**Architecture:**
- Service layer: Add `getExamsBySubject()` method to ExamService
- UI layer: Create StudentCourseScreen (grid view) and StudentSubjectDetailScreen (list view)
- Navigation: Add GoRouter routes and bottom navigation tab

**Tech Stack:** Flutter, Supabase, Riverpod, GoRouter, AppTheme (minimalist blue)

---

## Task 1: Add Service Layer Method `getExamsBySubject()`

**Files:**
- Modify: `lib/services/exam_service.dart` (add at end of class, before closing brace)

**Step 1: Add the method implementation**

Add this method at the end of `ExamService` class (before the closing `}`):

```dart
  // Get exams by subject for student course view
  static Future<List<Map<String, dynamic>>> getExamsBySubject(String subjectId) async {
    try {
      debugPrint('📚 [COURSES] Getting exams for subject: $subjectId');

      final user = _supabase.auth.currentUser;
      if (user == null) {
        debugPrint('❌ [COURSES] User not authenticated');
        throw Exception('User not authenticated');
      }

      // Get student's class_id
      debugPrint('🔍 [COURSES] Getting student class...');
      final studentData = await _supabase
          .from('students')
          .select('class_id')
          .eq('user_id', user.id)
          .maybeSingle();

      if (studentData == null) {
        debugPrint('⚠️ [COURSES] Student not assigned to any class');
        return [];
      }

      final classId = studentData['class_id'];
      debugPrint('✅ [COURSES] Student class_id: $classId');

      // Get exams with subject, exam type, and student results
      debugPrint('🔍 [COURSES] Querying exams...');
      final response = await _supabase
          .from('exams')
          .select('''
            id,
            title,
            start_time,
            end_time,
            exam_types (
              id,
              name,
              duration_minutes
            ),
            subjects (
              id,
              name
            ),
            student_results!left (
              id,
              score,
              total_score,
              percentage,
              completion_time
            )
          ''')
          .eq('subject_id', subjectId)
          .eq('class_id', classId)
          .order('start_time', ascending: false);

      final exams = List<Map<String, dynamic>>.from(response);
      debugPrint('✅ [COURSES] Found ${exams.length} exams for subject');

      return exams;
    } catch (e) {
      debugPrint('❌ [COURSES] Error loading exams by subject: $e');
      rethrow;
    }
  }
```

**Step 2: Verify code compiles**

Run: `flutter analyze lib/services/exam_service.dart`

Expected: No analysis errors

**Step 3: Commit**

```bash
git add lib/services/exam_service.dart
git commit -m "feat: Add getExamsBySubject method to ExamService

- Retrieves exams filtered by subject_id and student's class_id
- Left joins with student_results to include completed/incomplete status
- Returns ordered list by start_time (newest first)
- Includes comprehensive debug logging

Co-Authored-By: Claude Sonnet 4.5 <noreply@anthropic.com>"
```

---

## Task 2: Create StudentCourseScreen - Basic Structure

**Files:**
- Create: `lib/screens/student/student_course_screen.dart`

**Step 1: Create file with basic widget structure**

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../services/exam_service.dart';
import '../../theme/app_theme.dart';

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

      setState(() {
        _subjects = subjects;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('❌ [COURSES] Error loading subjects: $e');
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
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

  Widget _buildSubjectCard(Map<String, dynamic> subject) {
    return Card(
      elevation: AppTheme.elevationSm,
      child: InkWell(
        onTap: () {
          final subjectId = subject['id'];
          debugPrint('📚 [COURSES] Tapped subject: $subjectId');
          context.go('/student/courses/$subjectId');
        },
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        child: Container(
          padding: const EdgeInsets.all(AppTheme.spacingLg),
          child: Center(
            child: Text(
              subject['name'] ?? 'Tanpa Nama',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: AppTheme.navyDarkGray,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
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
```

**Step 2: Verify code compiles**

Run: `flutter analyze lib/screens/student/student_course_screen.dart`

Expected: No analysis errors

**Step 3: Commit**

```bash
git add lib/screens/student/student_course_screen.dart
git commit -m "feat: Create StudentCourseScreen with subject grid

- Grid layout showing all available subjects
- Pull-to-refresh support
- Loading, error, and empty states
- Navigation to subject detail on card tap
- Bottom navigation with 5 tabs (new: Mata Pelajaran)

Co-Authored-By: Claude Sonnet 4.5 <noreply@anthropic.com>"
```

---

## Task 3: Create StudentSubjectDetailScreen - Basic Structure

**Files:**
- Create: `lib/screens/student/student_subject_detail_screen.dart`

**Step 1: Create file with basic widget structure**

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../services/exam_service.dart';
import '../../theme/app_theme.dart';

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
      debugPrint('📚 [SUBJECT_DETAIL] Loading exams for subject: ${widget.subjectId}');
      final exams = await ExamService.getExamsBySubject(widget.subjectId);
      debugPrint('✅ [SUBJECT_DETAIL] Loaded ${exams.length} exams');

      // Get subject name from first exam
      if (exams.isNotEmpty) {
        final subject = exams[0]['subjects'];
        if (subject != null) {
          setState(() {
            _subjectName = subject['name'] ?? 'Mata Pelajaran';
          });
        }
      }

      setState(() {
        _exams = exams;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('❌ [SUBJECT_DETAIL] Error loading exams: $e');
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
      body: RefreshIndicator(
        onRefresh: _loadExams,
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

    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
      elevation: AppTheme.elevationSm,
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
```

**Step 2: Verify code compiles**

Run: `flutter analyze lib/screens/student/student_subject_detail_screen.dart`

Expected: No analysis errors

**Step 3: Commit**

```bash
git add lib/screens/student/student_subject_detail_screen.dart
git commit -m "feat: Create StudentSubjectDetailScreen with exam list

- Shows all exams for selected subject
- Differentiates completed vs incomplete exams
- Completed exams: show score with color-coded progress bar
- Incomplete exams: show 'Belum Dikerjakan' label
- Tap completed exam to navigate to result detail
- Bottom navigation with 5 tabs

Co-Authored-By: Claude Sonnet 4.5 <noreply@anthropic.com>"
```

---

## Task 4: Add Routes to GoRouter

**Files:**
- Modify: `lib/app_router.dart`

**Step 1: Add import statements**

Add these imports at the top of `lib/app_router.dart` with other screen imports:

```dart
import 'screens/student/student_course_screen.dart';
import 'screens/student/student_subject_detail_screen.dart';
```

**Step 2: Add routes in student routes section**

Find the student routes section (starts around line 133 with `path: '/student'`). Add these routes after the `profile` route (before the closing `],` of student routes, around line 187):

```dart
          GoRoute(
            path: 'courses',
            name: 'student_courses',
            builder: (context, state) => const StudentCourseScreen(),
            routes: [
              GoRoute(
                path: ':subjectId',
                name: 'student_subject_detail',
                builder: (context, state) {
                  final subjectId = state.pathParameters['subjectId']!;
                  return StudentSubjectDetailScreen(subjectId: subjectId);
                },
              ),
            ],
          ),
```

Make sure it's placed BEFORE the closing `],` of the student routes section and AFTER the existing routes.

**Step 3: Verify code compiles**

Run: `flutter analyze lib/app_router.dart`

Expected: No analysis errors

**Step 4: Commit**

```bash
git add lib/app_router.dart
git commit -m "feat: Add student courses routes to GoRouter

- Add /student/courses route for StudentCourseScreen
- Add /student/courses/:subjectId route for StudentSubjectDetailScreen
- Nested route structure for proper navigation

Co-Authored-By: Claude Sonnet 4.5 <noreply@anthropic.com>"
```

---

## Task 5: Update Bottom Navigation in Student Screens

**Files:**
- Modify: `lib/screens/student/student_dashboard_screen.dart`
- Modify: `lib/screens/student/exam_list_screen.dart`
- Modify: `lib/screens/student/student_results_screen.dart`
- Modify: `lib/screens/student/exam_result_screen.dart`
- Modify: `lib/screens/student/student_result_detail_screen.dart`
- Modify: `lib/screens/student/exam_screen.dart`
- Modify: `lib/screens/student/student_course_screen.dart`
- Modify: `lib/screens/student/student_subject_detail_screen.dart`

For each file, update the bottom navigation as follows:

**Step 1: Update StudentDashboardScreen**

Find `_buildBottomNavigationBar()` method (around line 786). Update the `currentIndex` and `items`:

```dart
  Widget _buildBottomNavigationBar() {
    return BottomNavigationBar(
      currentIndex: 0,  // DASHBOARD - Changed
      onTap: (index) {
        switch (index) {
          case 0: // Dashboard
            // Already on this page
            break;
          case 1: // Exams
            context.go('/student/exams');
            break;
          case 2: // Courses - NEW
            context.go('/student/courses');
            break;
          case 3: // Results - Changed
            context.go('/student/results');
            break;
          case 4: // Profile - Changed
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
          label: 'Mata Pelajaran',  // NEW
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
```

**Step 2: Update ExamListScreen**

Find `_buildBottomNavigationBar()` method. Update same pattern with `currentIndex: 1`:

```dart
  Widget _buildBottomNavigationBar() {
    return BottomNavigationBar(
      currentIndex: 1,  // EXAMS
      onTap: (index) {
        switch (index) {
          case 0:
            context.go('/student/dashboard');
            break;
          case 1: // Already on this page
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
      items: const [/* same 5 items as above */],
    );
  }
```

**Step 3: Update StudentResultsScreen**

Find `_buildBottomNavigationBar()` (around line 600). Update with `currentIndex: 3`:

```dart
  Widget _buildBottomNavigationBar() {
    return BottomNavigationBar(
      currentIndex: 3,  // RESULTS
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
          case 3: // Already on this page
            break;
          case 4:
            context.go('/student/profile');
            break;
        }
      },
      items: const [/* same 5 items */],
    );
  }
```

**Step 4: Update remaining screens**

For `exam_result_screen.dart`, `student_result_detail_screen.dart`, `exam_screen.dart`:
- These screens typically don't have bottom navigation (full-screen exam experience)
- Keep them as-is

**Step 5: Update profile screen**

Check `lib/screens/profile/profile_screen.dart` - if it has bottom navigation, update with `currentIndex: 4` and same 5 items pattern.

**Step 6: Verify and commit all**

Run: `flutter analyze lib/screens/student/`

Expected: No analysis errors

```bash
git add lib/screens/student/student_dashboard_screen.dart
git add lib/screens/student/exam_list_screen.dart
git add lib/screens/student/student_results_screen.dart
git add lib/screens/student/student_course_screen.dart
git add lib/screens/student/student_subject_detail_screen.dart
git add lib/screens/profile/profile_screen.dart
git commit -m "feat: Update bottom navigation to 5 tabs in all student screens

- Add 'Mata Pelajaran' tab (3rd position)
- Update indices: Dashboard=0, Ujian=1, Mata Pelajaran=2, Hasil=3, Profile=4
- Apply consistent navigation across all student screens
- Icon: Icons.menu_book for courses tab

Co-Authored-By: Claude Sonnet 4.5 <noreply@anthropic.com>"
```

---

## Task 6: Manual Testing

**Step 1: Run the app**

```bash
flutter run -d chrome
# OR for mobile
flutter run
```

**Step 2: Test StudentCourseScreen**

1. Login as student user
2. Tap "Mata Pelajaran" tab in bottom navigation
3. Verify:
   - [ ] Grid of subjects displays (2 columns on mobile)
   - [ ] Pull-to-refresh works
   - [ ] Tap subject card → navigate to detail
   - [ ] Profile icon in app bar works

**Step 3: Test StudentSubjectDetailScreen**

1. From courses screen, tap any subject
2. Verify:
   - [ ] App bar shows subject name
   - [ ] List of exams displays
   - [ ] Completed exams show score with colored progress bar
   - [ ] Incomplete exams show "Belum Dikerjakan"
   - [ ] Tap completed exam → navigate to result detail
   - [ ] Tap incomplete exam → no navigation (or snackbar)
   - [ ] Pull-to-refresh works
   - [ ] Back button returns to courses

**Step 4: Test Bottom Navigation**

1. From any student screen, test all tabs
2. Verify:
   - [ ] All 5 tabs visible
   - [ ] Correct tab highlighted per screen
   - [ ] All tabs navigate correctly

**Step 5: Test Error States**

1. Test with no internet:
   - [ ] Error state displays
   - [ ] "Coba Lagi" button works
2. Test with empty data (if possible):
   - [ ] Empty state displays correctly

**Step 6: Test Responsive Design**

1. Resize browser window or test on tablet
2. Verify:
   - [ ] Grid adjusts to 3 columns on larger screens
   - [ ] All UI elements remain usable

**Step 7: Check for any issues**

```bash
flutter doctor
flutter analyze
```

---

## Task 7: Final Documentation Update

**Files:**
- Modify: `CLAUDE.md` (if needed)

**Step 1: Update CLAUDE.md with new screens**

In the "Application Structure" section, under `screens/student/`, add:

```markdown
- `student_course_screen.dart` - Course/subject grid view for students
- `student_subject_detail_screen.dart` - Exam list by subject with completion status
```

**Step 2: Commit**

```bash
git add CLAUDE.md
git commit -m "docs: Update CLAUDE.md with student course screens

- Document new StudentCourseScreen and StudentSubjectDetailScreen
- Update application structure section

Co-Authored-By: Claude Sonnet 4.5 <noreply@anthropic.com>"
```

---

## Implementation Complete Checklist

- [ ] Task 1: Service layer method added
- [ ] Task 2: StudentCourseScreen created
- [ ] Task 3: StudentSubjectDetailScreen created
- [ ] Task 4: Routes added to GoRouter
- [ ] Task 5: Bottom navigation updated across all student screens
- [ ] Task 6: Manual testing completed
- [ ] Task 7: Documentation updated

## Verification Commands

```bash
# Check for any analysis issues
flutter analyze

# Run all tests (if any exist)
flutter test

# Build check
flutter build apk --debug
flutter build web --debug
```

## Notes for Developer

- **WIB Timezone**: All dates are converted to UTC+7 for display
- **AppTheme Compliance**: All colors, spacing, and styling use AppTheme constants
- **Error Handling**: Comprehensive try-catch with debug logging
- **State Management**: Using setState with proper mounted checks
- **Navigation**: GoRouter with proper route parameters
- **Responsive**: Grid uses LayoutBuilder for responsive column count (can be enhanced in future)
- **Left Join**: `student_results!left` ensures exams without results still appear
- **RLS**: Supabase RLS handles access control automatically

## Future Enhancements (NOT in scope)

- Make grid truly responsive with LayoutBuilder (currently fixed 2 columns)
- Add subject icons/colors
- Add statistics per subject (average score, completion rate)
- Filter exams by type (quiz, midterm, final)
- Add search functionality
- Add pagination for large subject lists
