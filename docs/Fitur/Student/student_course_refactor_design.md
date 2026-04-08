# Student Course Screen — Refactor Design

**Tanggal:** 2026-04-08
**Screen:** StudentCourseScreen
**Role:** Student

## Struktur Baru

```
lib/screens/student/student_course/
├── student_course_screen.dart      # Scaffold + dispatch body (~160 baris)
├── student_course_notifier.dart    # State + business logic (~100 baris)
└── sections/
    ├── course_list_section.dart    # ListView subjects (~30 baris)
    ├── subject_card.dart           # Card + _ScoreBadge (~170 baris)
    └── bottom_nav_section.dart     # BottomNavigationBar currentIndex:2 (~50 baris)
```

## Perubahan dari File Lama

- State `_subjects`, `_subjectProgress`, `_isLoading`, `_errorMessage` → `StudentCourseState`
- `_loadSubjects()` di `initState` → `StudentCourseNotifier.loadSubjects()` (autoDispose)
- `_buildSubjectCard()` + `_ScoreBadge` → `SubjectCard` + `_ScoreBadge` di `subject_card.dart`
- `_buildBottomNavigationBar()` → `BottomNavSection` di `bottom_nav_section.dart`
- `_buildSubjectsList()` → `CourseListSection` di `course_list_section.dart`
- Error/empty state tetap private method di screen (blueprint Rule #10)
- Downgrade ke ConsumerWidget — tidak ada local state (blueprint clarity)
- `_ScoreBadge` color token diperbaiki: `onSecondary`/`onError` → `onSurface.withValues(alpha: 0.12)` untuk badge neutral

## Provider

`studentCourseProvider` — `StateNotifierProvider.autoDispose<StudentCourseNotifier, StudentCourseState>`

## Data Flow

```
studentCourseProvider
  └── StudentCourseNotifier.loadSubjects()
        ├── ExamService.getSubjects()
        └── ExamService.getSubjectProgressSummary()

StudentCourseScreen._buildBody()
  └── CourseListSection → SubjectCard (+ _ScoreBadge) per item
```
