# StudentCourseScreen Refactor Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Refactor `lib/screens/student/student_course_screen.dart` ke struktur folder blueprint dengan Notifier terpisah dan 3 sections mandiri.

**Architecture:** Pisahkan state/logika bisnis ke `StudentCourseNotifier`, UI ke screen + 3 section files (`bottom_nav_section.dart`, `subject_card.dart`, `course_list_section.dart`). Screen hanya berisi Scaffold + dispatch body. Pola identik dengan `exam_list/` yang sudah ada.

**Tech Stack:** Flutter, Riverpod (StateNotifierProvider.autoDispose), go_router, ExamService

---

## File Map

| Action | Path |
|--------|------|
| Create | `lib/screens/student/student_course/student_course_notifier.dart` |
| Create | `lib/screens/student/student_course/sections/bottom_nav_section.dart` |
| Create | `lib/screens/student/student_course/sections/subject_card.dart` |
| Create | `lib/screens/student/student_course/sections/course_list_section.dart` |
| Create | `lib/screens/student/student_course/student_course_screen.dart` |
| Modify | `lib/app_router.dart` (line 14 — ubah import path) |
| Delete | `lib/screens/student/student_course_screen.dart` |

---

## Task 1: Setup Folder & Buat Notifier

**Files:**
- Create: `lib/screens/student/student_course/student_course_notifier.dart`

- [ ] **Step 1: Buat folder struktur**

```bash
mkdir -p lib/screens/student/student_course/sections
```

- [ ] **Step 2: Buat `student_course_notifier.dart`**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : student_course_notifier.dart
// Fungsi : State management dan business logic untuk StudentCourseScreen
// Provider: studentCourseProvider (autoDispose)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../services/exam_service.dart';
import '../../../providers/notification_provider.dart';

// ══════════════════════════════════════════════════════════════
// STATE
// ══════════════════════════════════════════════════════════════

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
    String? errorMessage,         // null-passthrough: null = hapus error
  }) {
    return StudentCourseState(
      subjects: subjects ?? this.subjects,
      subjectProgress: subjectProgress ?? this.subjectProgress,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage, // intentional — tidak pakai ?? this.errorMessage
    );
  }
}

// ══════════════════════════════════════════════════════════════
// NOTIFIER
// ══════════════════════════════════════════════════════════════

class StudentCourseNotifier extends StateNotifier<StudentCourseState> {
  final Ref _ref;

  StudentCourseNotifier(this._ref) : super(const StudentCourseState()) {
    loadSubjects();
  }

  // ========= GROUP: Inisialisasi =========

  // Memuat subjects dan progress secara paralel, lalu sort alphabetically
  // Dipanggil otomatis saat notifier dibuat
  Future<void> loadSubjects() async {
    debugPrint('=== [StudentCourse] loadSubjects() ===');
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final results = await Future.wait([
        ExamService.getSubjects(),
        ExamService.getSubjectProgressSummary(),
      ]);

      final subjects = results[0] as List<Map<String, dynamic>>;
      final progressList = results[1] as List<Map<String, dynamic>>;

      subjects.sort((a, b) {
        final aName = (a['name'] as String).toLowerCase();
        final bName = (b['name'] as String).toLowerCase();
        return aName.compareTo(bName);
      });

      final progressMap = <String, Map<String, dynamic>>{};
      for (final progress in progressList) {
        progressMap[progress['subject_id'] as String] = progress;
      }

      debugPrint('[StudentCourse] Loaded ${subjects.length} subjects');
      debugPrint('[StudentCourse] Loaded ${progressList.length} progress data');

      state = state.copyWith(
        subjects: subjects,
        subjectProgress: progressMap,
        isLoading: false,
      );

      debugPrint('=== [StudentCourse] loadSubjects() SELESAI ===');
    } catch (e, stackTrace) {
      debugPrint('[StudentCourse] ERROR loadSubjects: $e');
      debugPrint('[StudentCourse] StackTrace: $stackTrace');
      _ref.read(notificationProvider.notifier).showError('Gagal memuat mata pelajaran');
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
    }
  }

  // ========= GROUP: Actions =========

  // Refresh: reload data dari Supabase
  // Dipanggil oleh: student_course_screen.dart → RefreshIndicator + tombol "Coba Lagi"
  Future<void> refresh() async {
    await loadSubjects();
  }
}

// ══════════════════════════════════════════════════════════════
// PROVIDER
// ══════════════════════════════════════════════════════════════

final studentCourseProvider =
    StateNotifierProvider.autoDispose<StudentCourseNotifier, StudentCourseState>(
  (ref) => StudentCourseNotifier(ref),
);
```

- [ ] **Step 3: Verifikasi analyze**

```bash
dart analyze lib/screens/student/student_course/student_course_notifier.dart
```

Expected: tidak ada error atau warning baru.

- [ ] **Step 4: Commit**

```bash
git add lib/screens/student/student_course/student_course_notifier.dart
git commit -m "refactor: tambah StudentCourseNotifier (Fase 1)"
```

---

## Task 2: Buat BottomNavSection

**Files:**
- Create: `lib/screens/student/student_course/sections/bottom_nav_section.dart`

- [ ] **Step 1: Buat `bottom_nav_section.dart`**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : bottom_nav_section.dart
// SECTION: Bottom Navigation
// Fungsi : BottomNavigationBar dengan 4 item navigasi student
// State  : Tidak menggunakan studentCourseProvider
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class BottomNavSection extends ConsumerWidget {
  const BottomNavSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return BottomNavigationBar(
      currentIndex: 2, // tab Mata Pelajaran
      onTap: (index) {
        switch (index) {
          case 0:
            context.go('/student/dashboard');
          case 1:
            context.go('/student/exams');
          case 2:
            break; // Sudah di halaman ini
          case 3:
            context.go('/student/profile');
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
```

- [ ] **Step 2: Verifikasi analyze**

```bash
dart analyze lib/screens/student/student_course/sections/bottom_nav_section.dart
```

Expected: tidak ada error atau warning baru.

- [ ] **Step 3: Commit**

```bash
git add lib/screens/student/student_course/sections/bottom_nav_section.dart
git commit -m "refactor: tambah BottomNavSection untuk StudentCourse (Fase 2a)"
```

---

## Task 3: Buat SubjectCard (+ _ScoreBadge)

**Files:**
- Create: `lib/screens/student/student_course/sections/subject_card.dart`

- [ ] **Step 1: Buat `subject_card.dart`**

`SubjectCard` adalah `StatelessWidget` yang menerima `subject` dan `progress` dari `CourseListSection`. `_ScoreBadge` adalah private class di file yang sama karena hanya dipakai oleh `SubjectCard`.

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : subject_card.dart
// SECTION: Subject Card
// Fungsi : Card per mata pelajaran dengan icon dan score badge
// State  : Menerima data via constructor dari CourseListSection
// Methods: navigasi via context.go (read-only)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../theme/app_theme.dart';
import '../../../../utils/icon_mapper.dart';

class SubjectCard extends StatelessWidget {
  final Map<String, dynamic> subject;
  final Map<String, dynamic>? progress;

  const SubjectCard({
    super.key,
    required this.subject,
    this.progress,
  });

  @override
  Widget build(BuildContext context) {
    final subjectId = subject['id'] as String;
    final iconName = subject['icon'] as String?;
    final IconData subjectIcon = SubjectIconMapper.getIconFromName(iconName);

    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: InkWell(
        onTap: () {
          debugPrint('[StudentCourse] Tapped subject: $subjectId');
          context.go('/student/courses/$subjectId');
        },
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacingLg),
          child: Row(
            children: [
              // Icon container di sisi kiri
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
              // Score badge di sisi kanan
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
}

// Private — hanya dipakai oleh SubjectCard di file ini
class _ScoreBadge extends StatelessWidget {
  final String? score;
  final String status;

  const _ScoreBadge({
    required this.status,
    this.score,
  });

  @override
  Widget build(BuildContext context) {
    Color backgroundColor;
    Color textColor;
    String displayText;

    if (status == 'not_started') {
      backgroundColor =
          Theme.of(context).colorScheme.onSecondary.withValues(alpha: 0.35);
      textColor = Theme.of(context).colorScheme.onSurface;
      displayText = '-';
    } else if (status == 'all_missed') {
      backgroundColor =
          Theme.of(context).colorScheme.error.withValues(alpha: 0.35);
      textColor = Theme.of(context).colorScheme.error;
      displayText = '0';
    } else if (status == 'has_score' && score != null) {
      final scoreValue = double.tryParse(score!);
      if (scoreValue == null || scoreValue.isNaN) {
        backgroundColor =
            Theme.of(context).colorScheme.onError.withValues(alpha: 0.35);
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
        backgroundColor =
            Theme.of(context).colorScheme.error.withValues(alpha: 0.35);
        textColor = Theme.of(context).colorScheme.error;
        displayText = score!;
      }
    } else {
      backgroundColor =
          Theme.of(context).colorScheme.onError.withValues(alpha: 0.35);
      textColor =
          Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.35);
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
```

- [ ] **Step 2: Verifikasi analyze**

```bash
dart analyze lib/screens/student/student_course/sections/subject_card.dart
```

Expected: tidak ada error atau warning baru.

- [ ] **Step 3: Commit**

```bash
git add lib/screens/student/student_course/sections/subject_card.dart
git commit -m "refactor: tambah SubjectCard + _ScoreBadge (Fase 2b)"
```

---

## Task 4: Buat CourseListSection

**Files:**
- Create: `lib/screens/student/student_course/sections/course_list_section.dart`

- [ ] **Step 1: Buat `course_list_section.dart`**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : course_list_section.dart
// SECTION: Course List
// Fungsi : ListView mata pelajaran beserta progress siswa
// State  : StudentCourseState via studentCourseProvider
// Methods: (read-only)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../student_course_notifier.dart';
import 'subject_card.dart';

class CourseListSection extends ConsumerWidget {
  const CourseListSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(studentCourseProvider);

    return ListView.builder(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      itemCount: state.subjects.length,
      itemBuilder: (context, index) {
        final subject = state.subjects[index];
        final subjectId = subject['id'] as String;
        return SubjectCard(
          subject: subject,
          progress: state.subjectProgress[subjectId],
        );
      },
    );
  }
}
```

- [ ] **Step 2: Verifikasi analyze**

```bash
dart analyze lib/screens/student/student_course/sections/course_list_section.dart
```

Expected: tidak ada error atau warning baru.

- [ ] **Step 3: Commit**

```bash
git add lib/screens/student/student_course/sections/course_list_section.dart
git commit -m "refactor: tambah CourseListSection (Fase 2c)"
```

---

## Task 5: Buat Screen Baru

**Files:**
- Create: `lib/screens/student/student_course/student_course_screen.dart`

- [ ] **Step 1: Buat `student_course_screen.dart` baru di dalam folder**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : student_course_screen.dart
// Fungsi : Entry point halaman Mata Pelajaran Siswa
//          Hanya berisi Scaffold, AppBar, dan dispatch body
// Provider: studentCourseProvider
// Note   : PopScope tetap ada (blueprint Rule #11 — konsistensi)
//          meski screen read-only dan tidak ada unsaved data
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/responsive_layout_wrapper.dart';
import 'student_course_notifier.dart';
import 'sections/bottom_nav_section.dart';
import 'sections/course_list_section.dart';

class StudentCourseScreen extends ConsumerStatefulWidget {
  const StudentCourseScreen({super.key});

  @override
  ConsumerState<StudentCourseScreen> createState() =>
      _StudentCourseScreenState();
}

class _StudentCourseScreenState extends ConsumerState<StudentCourseScreen> {
  @override
  Widget build(BuildContext context) {
    final body = RefreshIndicator(
      onRefresh: () => ref.read(studentCourseProvider.notifier).refresh(),
      child: _buildBody(),
    );

    // Mobile: Scaffold + bottom nav
    final mobileLayout = Scaffold(
      appBar: AppBar(
        title: const Text('Mata Pelajaran'),
      ),
      body: body,
      bottomNavigationBar: const BottomNavSection(),
    );

    // Web: tanpa bottom nav (sidebar menangani navigasi)
    final webLayout = Scaffold(
      appBar: AppBar(
        title: const Text('Mata Pelajaran'),
      ),
      body: body,
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: ResponsiveLayoutWrapper(
        mobileChild: mobileLayout,
        webChild: webLayout,
      ),
    );
  }

  // Dispatch ke state yang sesuai: loading → error → empty → list
  Widget _buildBody() {
    final state = ref.watch(studentCourseProvider);

    if (state.isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryBlue),
        ),
      );
    }

    if (state.errorMessage != null) {
      return _buildErrorState(state.errorMessage!);
    }

    if (state.subjects.isEmpty) {
      return _buildEmptyState();
    }

    return const CourseListSection();
  }

  // Blueprint Rule #10: error state tetap sebagai private method di screen
  Widget _buildErrorState(String message) {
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
              message,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTheme.spacingLg),
            ElevatedButton.icon(
              onPressed: () =>
                  ref.read(studentCourseProvider.notifier).refresh(),
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  // Blueprint Rule #10: empty state tetap sebagai private method di screen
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
              color:
                  Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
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
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.5),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Blueprint Rule #11: tetap pakai PopScope + _handleBack() meski screen read-only
  void _handleBack() {
    context.pop();
  }
}
```

- [ ] **Step 2: Verifikasi analyze seluruh folder baru**

```bash
dart analyze lib/screens/student/student_course/
```

Expected: tidak ada error atau warning baru.

- [ ] **Step 3: Commit**

```bash
git add lib/screens/student/student_course/student_course_screen.dart
git commit -m "refactor: tambah StudentCourseScreen baru dalam folder (Fase 3)"
```

---

## Task 6: Update Router & Test Manual

**Files:**
- Modify: `lib/app_router.dart` (line 14)

- [ ] **Step 1: Update import di `app_router.dart`**

Di `lib/app_router.dart`, ubah baris 14:

```dart
// SEBELUM:
import 'screens/student/student_course_screen.dart';

// SESUDAH:
import 'screens/student/student_course/student_course_screen.dart';
```

Nama class `StudentCourseScreen` tidak berubah — tidak ada perubahan lain di router.

- [ ] **Step 2: Verifikasi analyze**

```bash
dart analyze lib/app_router.dart
```

Expected: tidak ada error atau warning baru.

- [ ] **Step 3: Hot restart app dan test manual**

Checklist:
- [ ] Halaman Mata Pelajaran bisa dibuka
- [ ] Daftar mata pelajaran termuat (sorted alphabetically)
- [ ] Score badge muncul dengan warna yang sesuai (hijau ≥80, kuning ≥75, merah <75, abu tidak_started)
- [ ] Pull-to-refresh bekerja
- [ ] Tap subject card → navigasi ke `/student/courses/{id}` berhasil
- [ ] Bottom navigation (mobile): tab Mata Pelajaran aktif, tab lain bisa diklik
- [ ] Error state muncul jika network gagal (matikan internet, refresh)
- [ ] Empty state muncul jika tidak ada data
- [ ] Tombol "Coba Lagi" di error state → trigger refresh

- [ ] **Step 4: Commit**

```bash
git add lib/app_router.dart
git commit -m "refactor: update router ke StudentCourseScreen folder baru (Fase 4)"
```

---

## Task 7: Hapus File Lama & Dokumentasi

**Files:**
- Delete: `lib/screens/student/student_course_screen.dart`
- Create: `docs/Fitur/Student/student_course_refactor_design.md`
- Modify: `docs/superpowers/Blueprints/refactoring-screen-blueprint.md` (tabel riwayat)

- [ ] **Step 1: Verifikasi tidak ada import yang masih pakai file lama**

```bash
dart analyze lib/
```

Jika ada error `Target of URI doesn't exist` atau `Undefined class 'StudentCourseScreen'` dari file lain, perbaiki import tersebut sebelum hapus. Jika analyze clean, lanjutkan.

- [ ] **Step 2: Hapus file lama**

```bash
rm lib/screens/student/student_course_screen.dart
```

- [ ] **Step 3: Verifikasi analyze setelah hapus**

```bash
dart analyze lib/
```

Expected: tidak ada error baru.

- [ ] **Step 4: Buat dokumentasi fitur**

Buat file `docs/Fitur/Student/student_course_refactor_design.md`:

```markdown
# Student Course Screen — Refactor Design

**Tanggal:** 2026-04-08
**Screen:** StudentCourseScreen
**Role:** Student

## Struktur Baru

```
lib/screens/student/student_course/
├── student_course_screen.dart      # Scaffold + dispatch body (~100 baris)
├── student_course_notifier.dart    # State + business logic (~100 baris)
└── sections/
    ├── course_list_section.dart    # ListView subjects (~30 baris)
    ├── subject_card.dart           # Card + _ScoreBadge (~130 baris)
    └── bottom_nav_section.dart     # BottomNavigationBar currentIndex:2 (~50 baris)
```

## Perubahan dari File Lama

- State `_subjects`, `_subjectProgress`, `_isLoading`, `_errorMessage` → `StudentCourseState`
- `_loadSubjects()` di `initState` → `StudentCourseNotifier.loadSubjects()` (autoDispose)
- `_buildSubjectCard()` + `_ScoreBadge` → `SubjectCard` + `_ScoreBadge` di `subject_card.dart`
- `_buildBottomNavigationBar()` → `BottomNavSection` di `bottom_nav_section.dart`
- `_buildSubjectsList()` → `CourseListSection` di `course_list_section.dart`
- Error/empty state tetap private method di screen (blueprint Rule #10)
- PopScope + _handleBack() ditambah untuk konsistensi (blueprint Rule #11)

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
```

- [ ] **Step 5: Update tabel riwayat di blueprint**

Di `docs/superpowers/Blueprints/refactoring-screen-blueprint.md`, tambah baris baru di tabel riwayat (setelah baris StudentAnswerReviewScreen):

```markdown
| 2026-04-08 | StudentCourseScreen | Student | `docs/Fitur/Student/student_course_refactor_design.md` |
```

- [ ] **Step 6: Commit akhir**

```bash
git add -A
git commit -m "refactor: StudentCourseScreen — pisah ke folder student_course/ (blueprint)"
```

---

## Checklist Akhir

- [ ] `dart analyze lib/` tanpa error atau warning baru
- [ ] Semua fitur screen lama berjalan di screen baru
- [ ] File lama `student_course_screen.dart` sudah dihapus
- [ ] Router mengarah ke `student_course/student_course_screen.dart`
- [ ] Dokumentasi ditulis di `docs/Fitur/Student/student_course_refactor_design.md`
- [ ] Tabel riwayat blueprint diupdate
- [ ] Semua commit sudah dibuat dengan pesan yang jelas
