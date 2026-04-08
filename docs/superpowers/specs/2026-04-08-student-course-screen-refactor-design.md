# Design: Refactor StudentCourseScreen

**Tanggal:** 2026-04-08  
**Screen:** `lib/screens/student/student_course_screen.dart`  
**Role:** Student  
**Referensi Blueprint:** `docs/superpowers/Blueprints/refactoring-screen-blueprint.md`

---

## Alasan Refactor

Screen memenuhi minimal 2 kriteria refactor:
- Ada logika bisnis dan Supabase calls (`ExamService.getSubjects()`, `ExamService.getSubjectProgressSummary()`) langsung di dalam widget state (`_loadSubjects()` di `initState`)
- Ada lebih dari 3 section UI berbeda: subjects list, subject card, score badge, bottom nav, error state, empty state
- File menggunakan `setState()` untuk update data, padahal seharusnya di Notifier

---

## Struktur Folder Target

```
lib/screens/student/student_course/
├── student_course_screen.dart         # Scaffold + AppBar + body dispatch (~80-100 baris)
├── student_course_notifier.dart       # State + business logic (~120-150 baris)
└── sections/
    ├── course_list_section.dart       # ListView yang menggunakan SubjectCard (~40-60 baris)
    ├── subject_card.dart              # Card widget + ScoreBadge sub-widget (~130 baris)
    └── bottom_nav_section.dart        # BottomNavigationBar (currentIndex: 2) (~50 baris)
```

---

## State: StudentCourseState

```dart
class StudentCourseState {
  final List<Map<String, dynamic>> subjects;
  final Map<String, Map<String, dynamic>> subjectProgress;
  final bool isLoading;
  final String? errorMessage;

  const StudentCourseState({
    this.subjects = const [],
    this.subjectProgress = const {},
    this.isLoading = true,
    this.errorMessage,
  });

  StudentCourseState copyWith({
    List<Map<String, dynamic>>? subjects,
    Map<String, Map<String, dynamic>>? subjectProgress,
    bool? isLoading,
    String? errorMessage,       // null-passthrough: null = hapus error
  }) {
    return StudentCourseState(
      subjects: subjects ?? this.subjects,
      subjectProgress: subjectProgress ?? this.subjectProgress,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }
}
```

---

## Notifier: StudentCourseNotifier

File: `student_course_notifier.dart`

**Groups:**
- `GROUP: Inisialisasi` — `loadSubjects()`: fetch subjects + progress secara parallel, sort alphabetically, convert progress list ke Map
- `GROUP: Actions` — `refresh()`: trigger ulang loadSubjects (untuk RefreshIndicator)

**Error handling:** Di-catch di Notifier, pesan error masuk ke `state.errorMessage`. Widget tidak perlu tahu detail error.

**Debug logging:** Prefix `[StudentCourse]` di semua log.

**Provider:**
```dart
final studentCourseProvider =
    StateNotifierProvider.autoDispose<StudentCourseNotifier, StudentCourseState>(
  (ref) => StudentCourseNotifier(ref),
);
```

---

## Screen: StudentCourseScreen

File: `student_course_screen.dart`

- `ConsumerStatefulWidget` (tidak ada formKey, tapi perlu `PopScope` untuk konsistensi blueprint Rule #11)
- `build()`: `ResponsiveLayoutWrapper` dengan mobile (+ `BottomNavSection`) dan web layout
- `_buildBody()`: dispatch ke loading indicator / `CourseListSection` / error state / empty state
- `_buildErrorState()`: private method di screen (Rule #10)
- `_buildEmptyState()`: private method di screen (Rule #10)
- `RefreshIndicator.onRefresh`: memanggil `ref.read(studentCourseProvider.notifier).refresh()`
- Tidak ada `_handleSubmit()` — screen ini read-only
- `_handleBack()`: langsung `context.pop()` tanpa konfirmasi (tidak ada unsaved data)

---

## Sections

### `course_list_section.dart`
- `ConsumerWidget`
- `ref.watch(studentCourseProvider).subjects` untuk data
- `ref.watch(studentCourseProvider).subjectProgress` untuk progress
- Render `ListView.builder` yang memanggil `SubjectCard` per item

### `subject_card.dart`
- `SubjectCard` sebagai `StatelessWidget` (menerima `subject` dan `progress` via constructor — data sudah siap, tidak perlu ref)
- `_ScoreBadge` tetap di file yang sama sebagai private class (hanya dipakai oleh `SubjectCard`)
- `onTap`: `context.go('/student/courses/$subjectId')` via callback atau langsung
- Icon di-resolve dari `SubjectIconMapper.getIconFromName(iconName)`

### `bottom_nav_section.dart`
- `ConsumerWidget`, `currentIndex: 2` (Mata Pelajaran)
- Navigasi: Dashboard=0, Ujian=1, Mata Pelajaran=2 (stay), Profile=3
- Pola identik dengan `exam_list/sections/bottom_nav_section.dart`

---

## Alur Data

```
studentCourseProvider (autoDispose)
  └── StudentCourseNotifier
        └── loadSubjects()
              ├── ExamService.getSubjects()
              └── ExamService.getSubjectProgressSummary()

StudentCourseScreen
  ├── _buildBody() → CourseListSection | loading | error | empty
  └── bottomNavigationBar → BottomNavSection (mobile only)

CourseListSection
  └── SubjectCard (per subject)
        └── _ScoreBadge
```

---

## Router Update

File: `lib/router/app_router.dart`  
Import lama: `student/student_course_screen.dart`  
Import baru: `student/student_course/student_course_screen.dart`  
Nama class tidak berubah: `StudentCourseScreen`

---

## Urutan Implementasi (sesuai blueprint)

1. **Fase 1** — Setup folder + buat `student_course_notifier.dart`
2. **Fase 2** — Buat sections: `bottom_nav_section.dart` → `subject_card.dart` → `course_list_section.dart`
3. **Fase 3** — Buat `student_course_screen.dart` baru (dalam folder)
4. **Fase 4** — Update router, test manual
5. **Fase 5** — Dokumentasi, hapus file lama, commit

---

## Checklist Selesai

- [ ] `dart analyze` tanpa error atau warning baru
- [ ] Semua fitur screen lama berjalan di screen baru (load subjects, progress, refresh, navigasi)
- [ ] File lama `student_course_screen.dart` sudah dihapus
- [ ] Router mengarah ke file baru dalam folder
- [ ] Dokumentasi fitur ditulis di `docs/Fitur/Student/student_course_refactor_design.md`
- [ ] Tabel riwayat di blueprint diupdate
- [ ] Commit dibuat dengan pesan yang jelas
