# Design: Student Course/Mata Pelajaran Feature

**Date:** 2025-01-30
**Author:** Claude Code
**Status:** Design Approved

## Overview

Fitur baru untuk menampilkan rekap semua quiz dan ujian per mata pelajaran untuk siswa. Fitur ini terdiri dari dua halaman:

1. **Halaman Mata Pelajaran** - Menampilkan daftar semua mata pelajaran dalam bentuk card grid
2. **Halaman Detail Mata Pelajaran** - Menampilkan semua ujian/quiz untuk mata pelajaran yang dipilih

## Requirements

Dari dosen penguji: "Rekap semua quiz + tugas per mata pelajaran untuk siswa."

### Functional Requirements

1. Siswa dapat melihat semua mata pelajaran yang tersedia di sistem
2. Siswa dapat mengklik mata pelajaran untuk melihat semua ujian/quiz untuk mata pelajaran tersebut
3. Halaman detail menampilkan semua ujian (sudah dan belum dikerjakan)
4. Ujian yang sudah dikerjakan menampilkan nilai dengan indikator warna
5. Ujian yang belum dikerjakan menampilkan label "Belum Dikerjakan"
6. Akses melalui tab baru di bottom navigation

### Non-Functional Requirements

- Responsif untuk mobile dan tablet
- Mengikuti tema minimalis blue (AppTheme)
- Loading states dengan indikator
- Error handling yang jelas
- Pull-to-refresh support

## Architecture

### Files to Create

1. `lib/screens/student/student_course_screen.dart` - Halaman utama (list mata pelajaran)
2. `lib/screens/student/student_subject_detail_screen.dart` - Halaman detail ujian per mata pelajaran

### Files to Modify

1. `lib/app_router.dart` - Menambahkan route baru
2. `lib/services/exam_service.dart` - Menambahkan method `getExamsBySubject()`
3. Semua student screen dengan bottom navigation - Menambahkan tab "Mata Pelajaran"

### Database Queries

```sql
-- Query untuk mengambil semua ujian per subject dan per class siswa
SELECT
  exams.id,
  exams.title,
  exams.start_time,
  exams.end_time,
  exam_types.id,
  exam_types.name,
  exam_types.duration_minutes,
  subjects.id,
  subjects.name,
  student_results.id,
  student_results.score,
  student_results.total_score,
  student_results.percentage,
  student_results.completion_time
FROM exams
JOIN exam_types ON exams.exam_type_id = exam_types.id
JOIN subjects ON exams.subject_id = subjects.id
LEFT JOIN student_results ON exams.id = student_results.exam_id
  AND student_results.student_id = [current_student_id]
WHERE exams.subject_id = [selected_subject_id]
  AND exams.class_id = [student_class_id]
ORDER BY exams.start_time DESC;
```

## UI/UX Design

### StudentCourseScreen

**Route:** `/student/courses`
**Bottom Navigation:** Tab ke-3 (index 2)

**Layout:**
- AppBar dengan title "Mata Pelajaran" dan icon profile
- Grid mata pelajaran dengan layout responsif:
  - Mobile (< 600px): 2 kolom
  - Tablet (>= 600px): 3 kolom
- RefreshIndicator untuk pull-to-refresh
- Loading/Error/Empty states

**Card Component:**
```dart
Card(
  elevation: AppTheme.elevationSm,
  child: InkWell(
    onTap: () => context.go('/student/courses/$subjectId'),
    child: Container(
      padding: EdgeInsets.all(AppTheme.spacingLg),
      child: Center(
        child: Text(
          subjectName,
          style: headlineSmall.copyWith(
            color: AppTheme.navyDarkGray,
            fontWeight: FontWeight.w600,
          ),
          textAlign: TextAlign.center,
        ),
      ),
    ),
  ),
)
```

**States:**
1. Loading: `CircularProgressIndicator` (primary blue)
2. Error: Error icon + pesan + tombol "Coba Lagi"
3. Empty: "Belum Ada Mata Pelajaran"
4. Success: Grid of subject cards

### StudentSubjectDetailScreen

**Route:** `/student/courses/:subjectId`
**Parameter:** `subjectId` dari route

**Layout:**
- AppBar dengan nama mata pelajaran (dari data) dan icon profile
- ListView dengan card ujian (mirip StudentResultsScreen)
- RefreshIndicator untuk pull-to-refresh
- Loading/Error/Empty states

**Card - Sudah Dikerjakan:**
- Row 1: Judul ujian (kiri) + Persentase nilai (kanan) dengan warna:
  - >=80%: Material Green
  - 60-79%: Accent Yellow Orange
  - <60%: Material Red
- Row 2: Icon mata pelajaran + nama mata pelajaran + Icon timer + durasi
- Row 3: Icon calendar + tanggal pengerjaan
- Row 4: Progress bar
- Tap: Navigate ke `/student/result/{resultId}`

**Card - Belum Dikerjakan:**
- Row 1: Judul ujian (kiri) + Label "Belum Dikerjakan" (kanan, grey)
- Row 2: Icon mata pelajaran + nama mata pelajaran + Icon timer + durasi
- Row 3: Icon pending + "Belum dikerjakan"
- Tap: Tidak navigate (atau show snackbar)

**States:**
1. Loading: `CircularProgressIndicator` (primary blue)
2. Error: Error icon + pesan + tombol "Coba Lagi"
3. Empty: "Belum Ada Ujian untuk {Mata Pelajaran}"
4. Success: List of exam cards

## Data Flow

### StudentCourseScreen Flow

```
1. initState()
2. _loadSubjects()
   → ExamService.getSubjects()
   → setState(_subjects)
3. build()
   → if loading: show loading
   → if error: show error
   → if empty: show empty
   → else: show grid
4. User taps card
   → context.go('/student/courses/$subjectId')
```

### StudentSubjectDetailScreen Flow

```
1. initState()
2. Get subjectId from GoRouter state
3. _loadExamsBySubject(subjectId)
   → ExamService.getExamsBySubject(subjectId)
   → setState(_exams)
4. build()
   → if loading: show loading
   → if error: show error
   → if empty: show empty
   → else: show list
5. User taps completed exam card
   → context.go('/student/result/$resultId')
6. User taps incomplete exam card
   → do nothing (or show snackbar)
```

## Service Layer

### New Method: ExamService.getExamsBySubject()

```dart
static Future<List<Map<String, dynamic>>> getExamsBySubject(String subjectId) async {
  try {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    // Get student's class_id first
    final studentData = await Supabase.instance.client
      .from('students')
      .select('class_id')
      .eq('user_id', user.id)
      .single();

    final response = await Supabase.instance.client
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
      .eq('class_id', studentData['class_id'])
      .order('start_time', ascending: false);

    return List<Map<String, dynamic>>.from(response);
  } catch (e) {
    debugPrint('Error loading exams by subject: $e');
    rethrow;
  }
}
```

### Data Structure

```dart
{
  'id': 'exam_uuid',
  'title': 'Quiz 1 - Aljabar',
  'start_time': '2025-01-20T10:00:00Z',
  'end_time': '2025-01-20T11:00:00Z',
  'exam_types': {
    'id': 'type_uuid',
    'name': 'Quiz',
    'duration_minutes': 30
  },
  'subjects': {
    'id': 'subject_uuid',
    'name': 'Matematika'
  },
  'student_results': [
    {
      'id': 'result_uuid',
      'score': 85,
      'total_score': 100,
      'percentage': 85.0,
      'completion_time': '2025-01-20T10:30:00Z'
    }
  ]
}
```

### Status Detection Logic

```dart
bool hasCompleted = exam['student_results'] != null &&
                   exam['student_results'].isNotEmpty;

String statusLabel = hasCompleted ? 'Selesai' : 'Belum Dikerjakan';
Color statusColor = hasCompleted
    ? _getScoreColor(exam['student_results'][0]['percentage'])
    : Colors.grey;

String _getScoreColor(double percentage) {
  if (percentage >= 80) return AppTheme.materialGreen;
  if (percentage >= 60) return AppTheme.accentYellowOrange;
  return AppTheme.materialRed;
}
```

## Navigation

### GoRouter Configuration

```dart
// In student routes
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

### Bottom Navigation Updates

Update semua bottom navigation di student screens:

```dart
BottomNavigationBar(
  currentIndex: currentIndex, // Update indices
  onTap: (index) {
    switch (index) {
      case 0: context.go('/student/dashboard'); break;
      case 1: context.go('/student/exams'); break;
      case 2: context.go('/student/courses'); break; // NEW
      case 3: context.go('/student/results'); break;
      case 4: context.go('/student/profile'); break;
    }
  },
  items: const [
    BottomNavigationBarItem(icon: Icon(Icons.dashboard_outlined), label: 'Dashboard'),
    BottomNavigationBarItem(icon: Icon(Icons.quiz_outlined), label: 'Ujian'),
    BottomNavigationBarItem(icon: Icon(Icons.menu_book), label: 'Mata Pelajaran'), // NEW
    BottomNavigationBarItem(icon: Icon(Icons.assessment_outlined), label: 'Hasil'),
    BottomNavigationBarItem(icon: Icon(Icons.person_outline), label: 'Profile'),
  ],
);
```

## Error Handling

### Error States

1. **Not Authenticated**
   - GoRouter redirect otomatis ke `/auth/login`

2. **Network Error**
   - Show error state dengan tombol "Coba Lagi"
   - Log error untuk debugging

3. **Empty Data**
   - StudentCourseScreen: "Belum Ada Mata Pelajaran"
   - StudentSubjectDetailScreen: "Belum Ada Ujian untuk {Mata Pelajaran}"

4. **Invalid SubjectId**
   - GoRouter 404 page (sudah ada)

### User Feedback

- SnackBar untuk error messages
- RefreshIndicator untuk manual refresh
- Loading indicator selama fetch data

## Testing

### Unit Tests

1. `ExamService.getExamsBySubject()`
   - Empty result untuk invalid subject_id
   - Filter by subject_id berfungsi
   - Filter by class_id berfungsi
   - Left join student_results berfungsi
   - Ordering berfungsi

2. `StudentCourseScreen`
   - Loading state
   - Error state
   - Empty state
   - Success state dengan grid
   - Navigate on tap

3. `StudentSubjectDetailScreen`
   - Loading state
   - Error state
   - Empty state
   - Success state dengan list
   - Completed vs incomplete card rendering
   - Navigate on completed card tap
   - No navigate on incomplete card tap

### Integration Tests

- Flow: Course → Detail → Result
- Bottom navigation
- Pull-to-refresh

### Manual Testing Checklist

- [ ] User tidak login → redirect ke login
- [ ] Tab "Mata Pelajaran" → navigate ke StudentCourseScreen
- [ ] Card subject diklik → navigate ke detail dengan subject yang benar
- [ ] Card "Selesai" diklik → navigate ke result
- [ ] Card "Belum Dikerjakan" diklik → tidak navigate
- [ ] Pull to refresh → data dimuat ulang
- [ ] Responsive grid (mobile vs tablet)

## Theme Compliance

Semua komponen mengikuti `AppTheme`:

- Colors: `primaryBlue`, `navyDarkGray`, `materialGreen`, `materialRed`, `accentYellowOrange`
- Spacing: `spacingXs`, `spacingSm`, `spacingMd`, `spacingLg`, `spacingXl`
- Border Radius: `radiusSm`, `radiusMd`, `radiusLg`, `radiusXl`
- Elevation: `elevationNone`, `elevationSm`, `elevationMd`
- Typography: TextTheme dari theme

## Implementation Priority

1. **Phase 1:** Service layer (`getExamsBySubject`)
2. **Phase 2:** StudentCourseScreen
3. **Phase 3:** StudentSubjectDetailScreen
4. **Phase 4:** Routing updates
5. **Phase 5:** Bottom navigation updates
6. **Phase 6:** Testing

## Notes

- Semua tanggal ditampilkan dalam WIB (UTC+7)
- Menggunakan pattern yang sama dengan StudentResultsScreen untuk konsistensi
- Icon menggunakan Material Icons
- Minimalis design sesuai theme aplikasi
