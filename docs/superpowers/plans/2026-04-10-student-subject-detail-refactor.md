# StudentSubjectDetailScreen Refactor Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Refactor `student_subject_detail_screen.dart` (575 baris) ke struktur folder + notifier + sections sesuai blueprint.

**Architecture:** State dan business logic dipindah ke `StudentSubjectDetailNotifier` (autoDispose.family). UI dipecah ke section widgets (`ExamListSection`, card widgets, `BottomNavSection`). Screen menjadi thin layer berisi Scaffold, AppBar, dan dispatch body.

**Tech Stack:** Flutter, Riverpod (`StateNotifierProvider.autoDispose.family`), GoRouter, `ExamService`, `SubjectIconMapper`, `ResponsiveLayoutWrapper`

**Branch:** `refactor/student-subject-detail`
**Spec:** `docs/superpowers/specs/2026-04-10-student-subject-detail-refactor-design.md`

---

## File Map

| Aksi | Path | Tanggung Jawab |
|---|---|---|
| Create | `lib/screens/student/student_subject_detail/student_subject_detail_notifier.dart` | State, load data, static helpers |
| Create | `lib/screens/student/student_subject_detail/student_subject_detail_screen.dart` | Scaffold, AppBar, body dispatch |
| Create | `lib/screens/student/student_subject_detail/sections/bottom_nav_section.dart` | BottomNavigationBar mobile |
| Create | `lib/screens/student/student_subject_detail/sections/exam_list/exam_list_section.dart` | ListView.builder + card dispatch |
| Create | `lib/screens/student/student_subject_detail/sections/exam_list/completed_exam_card.dart` | Card ujian yang sudah dikerjakan |
| Create | `lib/screens/student/student_subject_detail/sections/exam_list/incomplete_exam_card.dart` | Card ujian yang telah berakhir |
| Modify | `lib/app_router.dart:15` | Ganti import ke path folder baru |
| Delete | `lib/screens/student/student_subject_detail_screen.dart` | File lama dihapus |
| Create | `test/student_subject_detail_notifier_test.dart` | Unit test notifier |
| Create | `docs/Fitur/Student/student_subject_detail_refactor_design.md` | Dokumentasi fitur |

---

## Task 1: Setup Folder dan Notifier

**Files:**
- Create: `lib/screens/student/student_subject_detail/student_subject_detail_notifier.dart`
- Create: `test/student_subject_detail_notifier_test.dart`

- [ ] **Step 1: Buat folder struktur**

```bash
mkdir -p "lib/screens/student/student_subject_detail/sections/exam_list"
```

- [ ] **Step 2: Tulis test untuk notifier (TDD — test dulu)**

Buat file `test/student_subject_detail_notifier_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:cbt_system/screens/student/student_subject_detail/student_subject_detail_notifier.dart';
import 'package:cbt_system/theme/app_theme.dart';

void main() {
  group('StudentSubjectDetailNotifier.getScoreColor', () {
    test('returns materialGreen for percentage >= 80', () {
      expect(StudentSubjectDetailNotifier.getScoreColor(80), AppTheme.materialGreen);
      expect(StudentSubjectDetailNotifier.getScoreColor(100), AppTheme.materialGreen);
      expect(StudentSubjectDetailNotifier.getScoreColor(80.1), AppTheme.materialGreen);
    });

    test('returns accentYellowOrange for percentage >= 60 and < 80', () {
      expect(StudentSubjectDetailNotifier.getScoreColor(60), AppTheme.accentYellowOrange);
      expect(StudentSubjectDetailNotifier.getScoreColor(79.9), AppTheme.accentYellowOrange);
    });

    test('returns materialRed for percentage < 60', () {
      expect(StudentSubjectDetailNotifier.getScoreColor(59.9), AppTheme.materialRed);
      expect(StudentSubjectDetailNotifier.getScoreColor(0), AppTheme.materialRed);
    });
  });

  group('StudentSubjectDetailNotifier.formatDate', () {
    test('returns formatted WIB date string for valid UTC input', () {
      // UTC 00:00 → WIB 07:00
      final result = StudentSubjectDetailNotifier.formatDate('2026-04-10T00:00:00.000Z');
      expect(result, '10/04/2026 07:00 WIB');
    });

    test('returns Tanggal tidak valid for invalid date string', () {
      final result = StudentSubjectDetailNotifier.formatDate('invalid-date');
      expect(result, 'Tanggal tidak valid');
    });

    test('pads day and month with leading zero', () {
      final result = StudentSubjectDetailNotifier.formatDate('2026-01-05T00:00:00.000Z');
      expect(result, '05/01/2026 07:00 WIB');
    });
  });

  group('StudentSubjectDetailState via forTest()', () {
    test('initializes with subjectId and default values', () {
      final notifier = StudentSubjectDetailNotifier.forTest('subject-abc');
      expect(notifier.state.subjectId, 'subject-abc');
      expect(notifier.state.subjectName, 'Mata Pelajaran');
      expect(notifier.state.subjectIcon, 'subject');
      expect(notifier.state.exams, isEmpty);
      expect(notifier.state.isLoading, true);
      expect(notifier.state.errorMessage, isNull);
    });

    test('copyWith clears errorMessage when passed null (null-passthrough)', () {
      final notifier = StudentSubjectDetailNotifier.forTest('subject-abc');
      final stateWithError = notifier.state.copyWith(errorMessage: 'gagal');
      expect(stateWithError.errorMessage, 'gagal');
      final cleared = stateWithError.copyWith(errorMessage: null);
      expect(cleared.errorMessage, isNull);
    });

    test('copyWith preserves existing values when not overridden', () {
      final notifier = StudentSubjectDetailNotifier.forTest('subject-abc');
      final updated = notifier.state.copyWith(subjectName: 'Matematika');
      expect(updated.subjectName, 'Matematika');
      expect(updated.subjectId, 'subject-abc'); // tidak berubah
      expect(updated.subjectIcon, 'subject');   // tidak berubah
    });
  });
}
```

- [ ] **Step 3: Jalankan test — pastikan FAIL**

```bash
flutter test test/student_subject_detail_notifier_test.dart
```

Expected: error `Target of URI doesn't exist` atau `getScoreColor not found` — karena file notifier belum ada.

- [ ] **Step 4: Buat `student_subject_detail_notifier.dart`**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : student_subject_detail_notifier.dart
// Fungsi : State management dan business logic untuk StudentSubjectDetailScreen
// Provider: studentSubjectDetailProvider (autoDispose.family<..., String>)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../services/exam_service.dart';
import '../../../providers/notification_provider.dart';
import '../../../theme/app_theme.dart';

// ══════════════════════════════════════════════════════════════
// STATE
// ══════════════════════════════════════════════════════════════

class StudentSubjectDetailState {
  final String subjectId;
  final String subjectName;
  final String subjectIcon;
  final List<Map<String, dynamic>> exams;
  final bool isLoading;
  final String? errorMessage;

  const StudentSubjectDetailState({
    required this.subjectId,
    this.subjectName = 'Mata Pelajaran',
    this.subjectIcon = 'subject',
    this.exams = const [],
    this.isLoading = true,
    this.errorMessage,
  });

  StudentSubjectDetailState copyWith({
    String? subjectName,
    String? subjectIcon,
    List<Map<String, dynamic>>? exams,
    bool? isLoading,
    String? errorMessage,  // null-passthrough: null = hapus error
  }) {
    return StudentSubjectDetailState(
      subjectId: subjectId,
      subjectName: subjectName ?? this.subjectName,
      subjectIcon: subjectIcon ?? this.subjectIcon,
      exams: exams ?? this.exams,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,  // intentional — tidak pakai ?? this.errorMessage
    );
  }
}

// ══════════════════════════════════════════════════════════════
// NOTIFIER
// ══════════════════════════════════════════════════════════════

class StudentSubjectDetailNotifier
    extends StateNotifier<StudentSubjectDetailState> {
  final Ref? _ref;

  StudentSubjectDetailNotifier(Ref ref, String subjectId)
      : _ref = ref,
        super(StudentSubjectDetailState(subjectId: subjectId)) {
    loadData();
  }

  // Constructor khusus unit test — tidak memanggil loadData(), tidak butuh Supabase
  StudentSubjectDetailNotifier.forTest(String subjectId)
      : _ref = null,
        super(StudentSubjectDetailState(subjectId: subjectId));

  // ========= GROUP: Inisialisasi =========

  // Memuat data subject lalu exams secara sequential
  // Dipanggil otomatis saat notifier dibuat dan dari _buildErrorState retry button
  Future<void> loadData() async {
    assert(_ref != null, 'loadData requires Ref — jangan panggil dari forTest()');
    debugPrint('=== [StudentSubjectDetail] loadData() ===');
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      debugPrint('[StudentSubjectDetail] Loading subject: ${state.subjectId}');
      final subject = await ExamService.getSubjectById(state.subjectId);
      if (subject != null && mounted) {
        state = state.copyWith(
          subjectName: subject['name'] as String? ?? 'Mata Pelajaran',
          subjectIcon: subject['icon'] as String? ?? 'subject',
        );
        debugPrint('[StudentSubjectDetail] Subject loaded: ${state.subjectName}');
      }

      debugPrint('[StudentSubjectDetail] Loading exams for: ${state.subjectId}');
      final exams = await ExamService.getExamsBySubject(state.subjectId);
      debugPrint('[StudentSubjectDetail] Loaded ${exams.length} exams');

      if (mounted) {
        state = state.copyWith(
          exams: exams,
          isLoading: false,
        );
      }
      debugPrint('=== [StudentSubjectDetail] loadData() SELESAI ===');
    } catch (e, stackTrace) {
      debugPrint('[StudentSubjectDetail] ERROR loadData: $e');
      debugPrint('[StudentSubjectDetail] StackTrace: $stackTrace');
      _ref?.read(notificationProvider.notifier).showError('Gagal memuat data mata pelajaran');
      if (mounted) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: e.toString(),
        );
      }
    }
  }

  // Refresh: reload dari Supabase
  // Dipanggil oleh: student_subject_detail_screen.dart → RefreshIndicator + tombol "Coba Lagi"
  Future<void> refresh() async {
    await loadData();
  }

  // ========= GROUP: Helper Static =========

  // Menentukan warna score berdasarkan persentase nilai
  // Dipanggil oleh: completed_exam_card.dart
  static Color getScoreColor(double percentage) {
    if (percentage >= 80) return AppTheme.materialGreen;
    if (percentage >= 60) return AppTheme.accentYellowOrange;
    return AppTheme.materialRed;
  }

  // Format tanggal string UTC ke format dd/MM/yyyy HH:mm WIB
  // Dipanggil oleh: completed_exam_card.dart
  static String formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      final wib = convertUtcToWib(date);
      return '${wib.day.toString().padLeft(2, '0')}/'
             '${wib.month.toString().padLeft(2, '0')}/'
             '${wib.year} '
             '${wib.hour.toString().padLeft(2, '0')}:'
             '${wib.minute.toString().padLeft(2, '0')} WIB';
    } catch (e) {
      return 'Tanggal tidak valid';
    }
  }

  // Konversi DateTime UTC ke WIB (UTC+7)
  // Dipanggil oleh: formatDate()
  static DateTime convertUtcToWib(DateTime utcDateTime) {
    return utcDateTime.add(const Duration(hours: 7));
  }
}

// ══════════════════════════════════════════════════════════════
// PROVIDER
// ══════════════════════════════════════════════════════════════

// autoDispose.family karena butuh subjectId dari route param
final studentSubjectDetailProvider = StateNotifierProvider.autoDispose
    .family<StudentSubjectDetailNotifier, StudentSubjectDetailState, String>(
  (ref, subjectId) => StudentSubjectDetailNotifier(ref, subjectId),
);
```

- [ ] **Step 5: Jalankan test — pastikan PASS**

```bash
flutter test test/student_subject_detail_notifier_test.dart
```

Expected: semua test PASS.

- [ ] **Step 6: dart analyze — pastikan tidak ada error**

```bash
dart analyze lib/screens/student/student_subject_detail/student_subject_detail_notifier.dart
```

Expected: `No issues found!`

- [ ] **Step 7: Commit**

```bash
git add lib/screens/student/student_subject_detail/student_subject_detail_notifier.dart test/student_subject_detail_notifier_test.dart
git commit -m "refactor: tambah StudentSubjectDetailNotifier + test (Fase 1)"
```

---

## Task 2a: Buat BottomNavSection dan IncompleteExamCard

**Files:**
- Create: `lib/screens/student/student_subject_detail/sections/bottom_nav_section.dart`
- Create: `lib/screens/student/student_subject_detail/sections/exam_list/incomplete_exam_card.dart`

- [ ] **Step 1: Buat `bottom_nav_section.dart`**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : bottom_nav_section.dart
// SECTION: Bottom Navigation
// Fungsi : BottomNavigationBar untuk layout mobile
//          currentIndex = 2 (Mata Pelajaran)
// State  : — (tidak butuh state, navigasi langsung via context)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class BottomNavSection extends ConsumerWidget {
  const BottomNavSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return BottomNavigationBar(
      currentIndex: 2, // Mata Pelajaran tab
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
```

- [ ] **Step 2: Buat `incomplete_exam_card.dart`**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : incomplete_exam_card.dart
// SECTION: Exam List > Incomplete Exam Card
// Fungsi : Menampilkan card ujian yang telah berakhir
//          namun tidak dikerjakan oleh siswa
// State  : — (menerima data exam via constructor)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../theme/app_theme.dart';

class IncompleteExamCard extends ConsumerWidget {
  final Map<String, dynamic> exam;

  const IncompleteExamCard({super.key, required this.exam});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final examType = exam['exam_types'];
    final subject = exam['subjects'];

    return Container(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        boxShadow: [
          BoxShadow(
            color: AppTheme.materialBlack.withValues(alpha: 0.05),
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
                    exam['title'] as String? ?? 'Ujian Tanpa Judul',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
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
                    color: AppTheme.grey500.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  ),
                  child: Text(
                    'Telah Berakhir',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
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
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
                Text(
                  (subject as Map<String, dynamic>?)?['name'] as String? ?? 'Tidak Ada Mata Pelajaran',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.8),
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
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
                Text(
                  '${(examType as Map<String, dynamic>?)?['duration_minutes'] ?? 0} menit',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.8),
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
                  color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
                ),
                const SizedBox(width: 4),
                Text(
                  'Telah Berakhir',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 3: dart analyze kedua file baru**

```bash
dart analyze lib/screens/student/student_subject_detail/sections/bottom_nav_section.dart lib/screens/student/student_subject_detail/sections/exam_list/incomplete_exam_card.dart
```

Expected: `No issues found!`

- [ ] **Step 4: Commit**

```bash
git add lib/screens/student/student_subject_detail/sections/bottom_nav_section.dart lib/screens/student/student_subject_detail/sections/exam_list/incomplete_exam_card.dart
git commit -m "refactor: tambah BottomNavSection + IncompleteExamCard (Fase 2a)"
```

---

## Task 2b: Buat CompletedExamCard dan ExamListSection

**Files:**
- Create: `lib/screens/student/student_subject_detail/sections/exam_list/completed_exam_card.dart`
- Create: `lib/screens/student/student_subject_detail/sections/exam_list/exam_list_section.dart`

- [ ] **Step 1: Buat `completed_exam_card.dart`**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : completed_exam_card.dart
// SECTION: Exam List > Completed Exam Card
// Fungsi : Menampilkan card ujian yang sudah dikerjakan siswa,
//          beserta score badge, progress bar, dan tanggal pengerjaan
// State  : — (menerima data exam via constructor)
// Methods: StudentSubjectDetailNotifier.getScoreColor() (static)
//          StudentSubjectDetailNotifier.formatDate() (static)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../../theme/app_theme.dart';
import '../../student_subject_detail_notifier.dart';

class CompletedExamCard extends ConsumerWidget {
  final Map<String, dynamic> exam;

  const CompletedExamCard({super.key, required this.exam});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final result = (exam['student_results'] as List).first as Map<String, dynamic>;
    final percentage = (result['percentage'] ?? 0).toDouble();
    final scoreColor = StudentSubjectDetailNotifier.getScoreColor(percentage);
    final examType = exam['exam_types'];
    final subject = exam['subjects'];

    return Container(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        boxShadow: [
          BoxShadow(
            color: AppTheme.materialBlack.withValues(alpha: 0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        onTap: () {
          final resultId = result['id'].toString();
          debugPrint('[StudentSubjectDetail] Navigate to result: $resultId');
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
                      exam['title'] as String? ?? 'Ujian Tanpa Judul',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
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
                      percentage.toStringAsFixed(1),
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
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    (subject as Map<String, dynamic>?)?['name'] as String? ?? 'Tidak Ada Mata Pelajaran',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.8),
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
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${(examType as Map<String, dynamic>?)?['duration_minutes'] ?? 0} menit',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.8),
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
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Dikerjakan: ${StudentSubjectDetailNotifier.formatDate(result['completion_time'].toString())}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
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
}
```

- [ ] **Step 2: Buat `exam_list_section.dart`**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : exam_list_section.dart
// SECTION: Exam List
// Fungsi : Menampilkan daftar ujian dalam ListView.builder,
//          dispatch ke CompletedExamCard atau IncompleteExamCard
//          berdasarkan keberadaan student_results
// State  : StudentSubjectDetailState via studentSubjectDetailProvider
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../theme/app_theme.dart';
import '../../student_subject_detail_notifier.dart';
import 'completed_exam_card.dart';
import 'incomplete_exam_card.dart';

class ExamListSection extends ConsumerWidget {
  final String subjectId;

  const ExamListSection({super.key, required this.subjectId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(studentSubjectDetailProvider(subjectId));

    return ListView.builder(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      itemCount: state.exams.length,
      itemBuilder: (context, index) {
        final exam = state.exams[index];
        final hasResults = exam['student_results'] != null &&
            (exam['student_results'] as List).isNotEmpty;
        if (hasResults) {
          return CompletedExamCard(exam: exam);
        } else {
          return IncompleteExamCard(exam: exam);
        }
      },
    );
  }
}
```

- [ ] **Step 3: dart analyze kedua file baru**

```bash
dart analyze lib/screens/student/student_subject_detail/sections/exam_list/completed_exam_card.dart lib/screens/student/student_subject_detail/sections/exam_list/exam_list_section.dart
```

Expected: `No issues found!`

- [ ] **Step 4: Commit**

```bash
git add lib/screens/student/student_subject_detail/sections/exam_list/completed_exam_card.dart lib/screens/student/student_subject_detail/sections/exam_list/exam_list_section.dart
git commit -m "refactor: tambah CompletedExamCard + ExamListSection (Fase 2b)"
```

---

## Task 3: Buat Screen Baru

**Files:**
- Create: `lib/screens/student/student_subject_detail/student_subject_detail_screen.dart`

- [ ] **Step 1: Buat `student_subject_detail_screen.dart`**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : student_subject_detail_screen.dart
// Fungsi : Entry point halaman Detail Mata Pelajaran Siswa.
//          Hanya berisi Scaffold, AppBar, body dispatch, dan
//          background icon overlay.
// Provider: studentSubjectDetailProvider (family, subjectId dari route param)
// Note   : ConsumerStatefulWidget karena butuh widget.subjectId
//          untuk memanggil provider family.
//          PopScope tetap ada (blueprint Rule #11).
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/icon_mapper.dart';
import '../../../widgets/responsive_layout_wrapper.dart';
import 'student_subject_detail_notifier.dart';
import 'sections/bottom_nav_section.dart';
import 'sections/exam_list/exam_list_section.dart';

class StudentSubjectDetailScreen extends ConsumerStatefulWidget {
  final String subjectId;

  const StudentSubjectDetailScreen({
    super.key,
    required this.subjectId,
  });

  @override
  ConsumerState<StudentSubjectDetailScreen> createState() =>
      _StudentSubjectDetailScreenState();
}

class _StudentSubjectDetailScreenState
    extends ConsumerState<StudentSubjectDetailScreen> {
  @override
  Widget build(BuildContext context) {
    final state = ref.watch(studentSubjectDetailProvider(widget.subjectId));

    final body = Stack(
      children: [
        // Background icon overlay (structural UI)
        Positioned.fill(
          child: Center(
            child: Opacity(
              opacity: 0.07,
              child: Icon(
                SubjectIconMapper.getIconFromName(state.subjectIcon),
                size: _getBackgroundIconSize(context),
                color: AppTheme.primaryBlue,
              ),
            ),
          ),
        ),
        // Content (scrollable)
        RefreshIndicator(
          onRefresh: () => ref
              .read(studentSubjectDetailProvider(widget.subjectId).notifier)
              .refresh(),
          child: _buildBody(context),
        ),
      ],
    );

    final mobileLayout = Scaffold(
      appBar: AppBar(
        title: Text(state.subjectName),
      ),
      body: body,
      bottomNavigationBar: const BottomNavSection(),
    );

    final webLayout = Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(state.subjectName),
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
  Widget _buildBody(BuildContext context) {
    final state = ref.watch(studentSubjectDetailProvider(widget.subjectId));

    if (state.isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryBlue),
        ),
      );
    }

    if (state.errorMessage != null) {
      return _buildErrorState(context, state.errorMessage!);
    }

    if (state.exams.isEmpty) {
      return _buildEmptyState(context, state.subjectName);
    }

    return ExamListSection(subjectId: widget.subjectId);
  }

  // Blueprint Rule #10: error state tetap sebagai private method di screen
  Widget _buildErrorState(BuildContext context, String message) {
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
              onPressed: () => ref
                  .read(studentSubjectDetailProvider(widget.subjectId).notifier)
                  .refresh(),
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  // Blueprint Rule #10: empty state tetap sebagai private method di screen
  Widget _buildEmptyState(BuildContext context, String subjectName) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.quiz_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
            ),
            const SizedBox(height: AppTheme.spacingMd),
            Text(
              'Belum Ada Kegiatan',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppTheme.spacingSm),
            Text(
              'Tidak Ada kegiatan untuk $subjectName',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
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

  // Hitung ukuran background icon responsif
  // 70% dari dimensi terkecil layar, clamp antara 250–600px
  double _getBackgroundIconSize(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final smaller = size.width < size.height ? size.width : size.height;
    return (smaller * 0.7).clamp(250.0, 600.0);
  }
}
```

- [ ] **Step 2: dart analyze screen baru**

```bash
dart analyze lib/screens/student/student_subject_detail/student_subject_detail_screen.dart
```

Expected: `No issues found!`

- [ ] **Step 3: Commit**

```bash
git add lib/screens/student/student_subject_detail/student_subject_detail_screen.dart
git commit -m "refactor: tambah StudentSubjectDetailScreen baru di folder (Fase 3)"
```

---

## Task 4: Update Router dan Test Manual

**Files:**
- Modify: `lib/app_router.dart:15`

- [ ] **Step 1: Update import di `app_router.dart`**

Ganti baris 15:
```dart
// Sebelum:
import 'screens/student/student_subject_detail_screen.dart';

// Sesudah:
import 'screens/student/student_subject_detail/student_subject_detail_screen.dart';
```

(Nama class `StudentSubjectDetailScreen` tidak berubah — baris router lain tidak perlu diubah.)

- [ ] **Step 2: dart analyze full project**

```bash
dart analyze lib/
```

Expected: `No issues found!`

- [ ] **Step 3: Test manual checklist**

Hot restart app, buka halaman Mata Pelajaran → pilih salah satu subject, verifikasi:

```
□ Halaman bisa dibuka dan judul AppBar sesuai nama subject
□ Background icon muncul dengan opacity rendah
□ Daftar ujian termuat
□ Card ujian yang sudah dikerjakan menampilkan score dan progress bar
□ Card ujian yang belum dikerjakan menampilkan badge "Telah Berakhir"
□ Tap card completed → navigasi ke /student/result/{id}
□ RefreshIndicator bekerja saat pull-to-refresh
□ Tombol "Coba Lagi" muncul saat error (simulasi dengan mematikan koneksi)
□ Empty state muncul jika tidak ada ujian
□ Bottom nav mobile berfungsi (tap ke Dashboard, Ujian, Profile)
□ Web layout: tidak ada back button di AppBar
```

- [ ] **Step 4: Commit router update**

```bash
git add lib/app_router.dart
git commit -m "refactor: update router ke StudentSubjectDetailScreen folder baru (Fase 4)"
```

---

## Task 5: Dokumentasi dan Cleanup

**Files:**
- Create: `docs/Fitur/Student/student_subject_detail_refactor_design.md`
- Modify: `docs/superpowers/Blueprints/refactoring-screen-blueprint.md` (tambah baris riwayat)
- Delete: `lib/screens/student/student_subject_detail_screen.dart`

- [ ] **Step 1: Buat dokumentasi fitur**

Buat file `docs/Fitur/Student/student_subject_detail_refactor_design.md`:

```markdown
# StudentSubjectDetailScreen Refactor Design

**Tanggal:** 2026-04-10
**Branch:** refactor/student-subject-detail

## Ringkasan

Refactoring `student_subject_detail_screen.dart` (575 baris, flat) ke struktur
folder + notifier + sections sesuai blueprint.

## Struktur Baru

```
lib/screens/student/student_subject_detail/
├── student_subject_detail_screen.dart
├── student_subject_detail_notifier.dart
└── sections/
    ├── bottom_nav_section.dart
    └── exam_list/
        ├── exam_list_section.dart
        ├── completed_exam_card.dart
        └── incomplete_exam_card.dart
```

## Keputusan Penting

- Provider: `autoDispose.family<..., String>` karena butuh `subjectId` dari route param
- Score thresholds: `>=80` hijau, `>=60` kuning, `<60` merah
- `_formatDate` dan `_convertUtcToWib` → static method di notifier
- Error/empty state → private method di screen (blueprint rule #10)
- `exam_list` subfolder karena ada 2 file pendukung (blueprint rule subfolder)
```

- [ ] **Step 2: Update tabel riwayat di blueprint**

Edit `docs/superpowers/Blueprints/refactoring-screen-blueprint.md`, tambah baris di tabel riwayat:

```markdown
| 2026-04-10 | StudentSubjectDetailScreen | Student | `docs/Fitur/Student/student_subject_detail_refactor_design.md` |
```

- [ ] **Step 3: dart analyze — pastikan tidak ada import rusak**

```bash
dart analyze lib/
```

Expected: `No issues found!`

- [ ] **Step 4: Hapus file lama**

```bash
rm lib/screens/student/student_subject_detail_screen.dart
```

- [ ] **Step 5: dart analyze ulang setelah hapus**

```bash
dart analyze lib/
```

Expected: `No issues found!`

- [ ] **Step 6: Jalankan semua test**

```bash
flutter test
```

Expected: semua test PASS.

- [ ] **Step 7: Commit final**

```bash
git add docs/Fitur/Student/student_subject_detail_refactor_design.md docs/superpowers/Blueprints/refactoring-screen-blueprint.md
git rm lib/screens/student/student_subject_detail_screen.dart
git commit -m "refactor: dokumentasi + hapus file lama StudentSubjectDetailScreen (Fase 5)"
```

- [ ] **Step 8: Push branch ke remote**

```bash
git push origin refactor/student-subject-detail
```
