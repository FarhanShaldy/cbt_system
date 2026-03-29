# ExamListScreen Refactor Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Refactor `lib/screens/student/exam_list_screen.dart` (903 baris, `setState`-based) ke struktur folder modular dengan Riverpod `StateNotifier`, sekaligus memperbaiki N+1 query pada exam card.

**Architecture:** Ikuti blueprint `docs/superpowers/Blueprints/refactoring-screen-blueprint.md` — semua state & business logic di `ExamListNotifier`, screen hanya berisi UI struktural, section widgets akses state langsung via `ref.watch`. Fix N+1: batch-fetch `completedExamResultIds` (Map examId→resultId) di notifier saat load, sehingga `ExamCard` tidak perlu `FutureBuilder`.

**Tech Stack:** Flutter, Riverpod (`StateNotifierProvider.autoDispose`), GoRouter, Supabase Flutter, `flutter_test`

**Spec:** `docs/superpowers/specs/2026-03-29-exam-list-refactor-design.md`

---

## File Map

**Tambah:**
- `lib/screens/student/exam_list/exam_list_notifier.dart` — `ExamListState` + `ExamListNotifier` + `examListProvider`
- `lib/screens/student/exam_list/exam_list_screen.dart` — Entry point, Scaffold + sections
- `lib/screens/student/exam_list/sections/bottom_nav_section.dart`
- `lib/screens/student/exam_list/sections/exam_card.dart`
- `lib/screens/student/exam_list/sections/exam_list_section.dart`
- `lib/screens/student/exam_list/sections/search_filter/search_filter_section.dart`
- `lib/screens/student/exam_list/sections/search_filter/subject_filter_dialog.dart`
- `lib/screens/student/exam_list/sections/search_filter/exam_type_filter_dialog.dart`
- `test/exam_list_notifier_test.dart`
- `docs/Fitur/Student/exam_list_refactor_design.md`

**Modifikasi:**
- `lib/app_router.dart` — ganti import + builder ke `ExamListScreen` baru

**Hapus:**
- `lib/screens/student/exam_list_screen.dart`

> **Catatan:** `ExamService.getCompletedExamResultIds()` sudah ada di `lib/services/exam_service.dart` (ditambahkan pada refactor StudentDashboardScreen). Tidak perlu diubah.

---

## Task 1: Buat Folder Struktur + `exam_list_notifier.dart` + Tests (Fase 1)

**Files:**
- Create: `lib/screens/student/exam_list/exam_list_notifier.dart`
- Create: `test/exam_list_notifier_test.dart`

- [ ] **Step 1: Buat folder struktur**

```bash
mkdir -p "E:/Kuliah/Repo/cbt_system/lib/screens/student/exam_list/sections/search_filter"
mkdir -p "E:/Kuliah/Repo/cbt_system/docs/Fitur/Student"
```

- [ ] **Step 2: Tulis test terlebih dahulu (TDD)**

Buat `test/exam_list_notifier_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:cbt_system/screens/student/exam_list/exam_list_notifier.dart';

void main() {
  group('ExamListState.copyWith', () {
    test('isLoading diupdate, field lain dipertahankan', () {
      const initial = ExamListState(
        allExams: [{'id': '1', 'title': 'Ujian A'}],
        isLoading: false,
      );
      final result = initial.copyWith(isLoading: true);
      expect(result.isLoading, isTrue);
      expect(result.allExams, equals(initial.allExams));
    });

    test('errorMessage: null → dihapus (null-passthrough intentional)', () {
      const initial = ExamListState(errorMessage: 'Ada error');
      final result = initial.copyWith(errorMessage: null);
      expect(result.errorMessage, isNull);
    });

    test('studentClass: null → di-reset (null-passthrough intentional)', () {
      final initial = ExamListState(studentClass: {'name': 'X IPA 1'});
      final result = initial.copyWith(studentClass: null);
      expect(result.studentClass, isNull);
    });

    test('completedExamResultIds diupdate dengan map baru', () {
      const initial = ExamListState();
      final newMap = {'exam-1': 'result-1', 'exam-2': 'result-2'};
      final result = initial.copyWith(completedExamResultIds: newMap);
      expect(result.completedExamResultIds, equals(newMap));
    });

    test('selectedSubject dan selectedExamType diupdate', () {
      const initial = ExamListState();
      final result = initial.copyWith(
        selectedSubject: 'Matematika',
        selectedExamType: 'UTS',
      );
      expect(result.selectedSubject, 'Matematika');
      expect(result.selectedExamType, 'UTS');
    });

    test('tanpa parameter → non-nullable dipertahankan, nullable di-reset ke null', () {
      final initial = ExamListState(
        allExams: [{'id': '1'}],
        completedExamResultIds: {'e1': 'r1'},
        isLoading: false,
        errorMessage: 'err',
        studentClass: {'name': 'X IPA 1'},
        selectedSubject: 'Matematika',
        selectedExamType: 'UTS',
        searchQuery: 'test',
      );
      final result = initial.copyWith();
      expect(result.allExams, equals(initial.allExams));
      expect(result.completedExamResultIds, equals(initial.completedExamResultIds));
      expect(result.isLoading, isFalse);
      expect(result.errorMessage, isNull);    // null-passthrough
      expect(result.studentClass, isNull);    // null-passthrough
      expect(result.selectedSubject, 'Matematika');
      expect(result.selectedExamType, 'UTS');
      expect(result.searchQuery, 'test');
    });
  });

  group('ExamListNotifier.formatDateTime', () {
    test('UTC 17:00 dikonversi ke WIB 00:00 hari berikutnya', () {
      final utc = DateTime.utc(2026, 3, 29, 17, 0, 0);
      expect(ExamListNotifier.formatDateTime(utc), '30/03/2026 00:00 WIB');
    });

    test('UTC 00:00 dikonversi ke WIB 07:00', () {
      final utc = DateTime.utc(2026, 3, 29, 0, 0, 0);
      expect(ExamListNotifier.formatDateTime(utc), '29/03/2026 07:00 WIB');
    });

    test('padding dua digit pada hari/bulan/jam/menit', () {
      // WIB: 05/01/2026 09:05
      final utc = DateTime.utc(2026, 1, 5, 2, 5, 0);
      expect(ExamListNotifier.formatDateTime(utc), '05/01/2026 09:05 WIB');
    });
  });

  group('ExamListNotifier filter (via update methods)', () {
    late ExamListNotifier notifier;

    final exams = [
      {
        'id': '1',
        'title': 'Ujian Matematika UTS',
        'status': 'Active',
        'subjects': {'name': 'Matematika'},
        'exam_types': {'name': 'UTS', 'duration_minutes': 90},
        'start_time': '2026-03-29T00:00:00Z',
        'end_time': '2026-03-29T02:00:00Z',
      },
      {
        'id': '2',
        'title': 'Ujian Fisika UAS',
        'status': 'Active',
        'subjects': {'name': 'Fisika'},
        'exam_types': {'name': 'UAS', 'duration_minutes': 120},
        'start_time': '2026-03-29T00:00:00Z',
        'end_time': '2026-03-29T02:00:00Z',
      },
      {
        'id': '3',
        'title': 'Ujian Matematika UAS',
        'status': 'Scheduled',
        'subjects': {'name': 'Matematika'},
        'exam_types': {'name': 'UAS', 'duration_minutes': 120},
        'start_time': '2026-04-01T00:00:00Z',
        'end_time': '2026-04-01T02:00:00Z',
      },
    ];

    setUp(() {
      notifier = ExamListNotifier.forTest();
      // Seed allExams; filteredExams mulai kosong
      notifier.state = notifier.state.copyWith(
        allExams: exams,
        filteredExams: exams,
      );
    });

    tearDown(() => notifier.dispose());

    test('updateSearchQuery "matematika" → hanya exam dengan title/subject mengandung "matematika"', () {
      notifier.updateSearchQuery('matematika');
      expect(notifier.state.filteredExams.length, 2);
      expect(
        notifier.state.filteredExams.map((e) => e['id']),
        containsAll(['1', '3']),
      );
    });

    test('updateSearchQuery kosong → semua exam', () {
      notifier.state = notifier.state.copyWith(
        searchQuery: 'fisika',
        studentClass: null,
      );
      notifier.updateSearchQuery('');
      expect(notifier.state.filteredExams.length, 3);
    });

    test('updateSelectedSubject "Fisika" → hanya exam Fisika', () {
      notifier.updateSelectedSubject('Fisika');
      expect(notifier.state.filteredExams.length, 1);
      expect(notifier.state.filteredExams.first['id'], '2');
    });

    test('updateSelectedExamType "UTS" → hanya exam UTS', () {
      notifier.updateSelectedExamType('UTS');
      expect(notifier.state.filteredExams.length, 1);
      expect(notifier.state.filteredExams.first['id'], '1');
    });

    test('kombinasi subject + examType → filter bertumpuk', () {
      notifier.updateSelectedSubject('Matematika');
      notifier.updateSelectedExamType('UAS');
      expect(notifier.state.filteredExams.length, 1);
      expect(notifier.state.filteredExams.first['id'], '3');
    });

    test('filter tidak match → filteredExams kosong', () {
      notifier.updateSelectedSubject('Kimia');
      expect(notifier.state.filteredExams, isEmpty);
    });

    test('selectedSubject dipertahankan setelah updateSearchQuery', () {
      notifier.updateSelectedSubject('Matematika');
      notifier.updateSearchQuery('UAS');
      expect(notifier.state.selectedSubject, 'Matematika');
      expect(notifier.state.filteredExams.length, 1);
      expect(notifier.state.filteredExams.first['id'], '3');
    });

    test('searchQuery dipertahankan di state setelah updateSearchQuery', () {
      notifier.updateSearchQuery('fisika');
      expect(notifier.state.searchQuery, 'fisika');
    });

    test('selectedSubject dipertahankan di state setelah update', () {
      notifier.updateSelectedSubject('Matematika');
      expect(notifier.state.selectedSubject, 'Matematika');
    });
  });
}
```

- [ ] **Step 3: Jalankan test — pastikan FAIL (ExamListNotifier belum ada)**

```bash
cd "E:/Kuliah/Repo/cbt_system" && flutter test test/exam_list_notifier_test.dart
```

Expected: Error/FAIL — `ExamListNotifier` dan `ExamListState` belum ada

- [ ] **Step 4: Buat `exam_list_notifier.dart`**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : exam_list_notifier.dart
// Fungsi : State management dan business logic untuk ExamListScreen
// Provider: examListProvider (autoDispose)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../services/auth_service.dart';
import '../../../services/exam_service.dart';
import '../../../providers/notification_provider.dart';

// ══════════════════════════════════════════════════════════════
// STATE
// ══════════════════════════════════════════════════════════════

class ExamListState {
  final List<Map<String, dynamic>> allExams;
  final List<Map<String, dynamic>> filteredExams;
  final List<Map<String, dynamic>> subjects;
  final List<Map<String, dynamic>> examTypes;
  final Map<String, dynamic>? studentClass;
  final Map<String, String> completedExamResultIds;
  final String selectedSubject;
  final String selectedExamType;
  final String searchQuery;
  final bool isLoading;
  final String? errorMessage;

  const ExamListState({
    this.allExams = const [],
    this.filteredExams = const [],
    this.subjects = const [],
    this.examTypes = const [],
    this.studentClass,
    this.completedExamResultIds = const {},
    this.selectedSubject = 'Semua',
    this.selectedExamType = 'Semua',
    this.searchQuery = '',
    this.isLoading = false,
    this.errorMessage,
  });

  ExamListState copyWith({
    List<Map<String, dynamic>>? allExams,
    List<Map<String, dynamic>>? filteredExams,
    List<Map<String, dynamic>>? subjects,
    List<Map<String, dynamic>>? examTypes,
    Map<String, dynamic>? studentClass,
    Map<String, String>? completedExamResultIds,
    String? selectedSubject,
    String? selectedExamType,
    String? searchQuery,
    bool? isLoading,
    String? errorMessage,
  }) {
    return ExamListState(
      allExams: allExams ?? this.allExams,
      filteredExams: filteredExams ?? this.filteredExams,
      subjects: subjects ?? this.subjects,
      examTypes: examTypes ?? this.examTypes,
      studentClass: studentClass,                           // null-passthrough — intentional
      completedExamResultIds: completedExamResultIds ?? this.completedExamResultIds,
      selectedSubject: selectedSubject ?? this.selectedSubject,
      selectedExamType: selectedExamType ?? this.selectedExamType,
      searchQuery: searchQuery ?? this.searchQuery,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,                           // null-passthrough — intentional
    );
  }
}

// ══════════════════════════════════════════════════════════════
// NOTIFIER
// ══════════════════════════════════════════════════════════════

class ExamListNotifier extends StateNotifier<ExamListState> {
  final Ref? _ref;

  ExamListNotifier(Ref ref)
      : _ref = ref,
        super(const ExamListState()) {
    loadData();
  }

  // Constructor khusus unit test — tidak memanggil loadData(), tidak butuh Supabase
  ExamListNotifier.forTest()
      : _ref = null,
        super(const ExamListState());

  // ========= GROUP: Inisialisasi =========

  // Memuat semua data exam list secara paralel, lalu batch-fetch completedExamResultIds
  // Dipanggil otomatis saat notifier dibuat
  Future<void> loadData() async {
    debugPrint('=== [ExamList] loadData() ===');
    // Preserve studentClass — cegah flash "Belum Ada Kelas" saat load/refresh
    state = state.copyWith(
      isLoading: true,
      errorMessage: null,
      studentClass: state.studentClass,
    );

    try {
      // Jalankan 4 requests secara paralel via Future.wait()
      // Jika salah satu gagal, exception langsung diteruskan ke catch block (fatal)
      final results = await Future.wait([
        ExamService.getAvailableExams(),
        ExamService.getSubjects(),
        ExamService.getExamTypes(),
        AuthService.getStudentClass(),
      ]);

      final rawExams = results[0] as List<Map<String, dynamic>>;
      final subjects = results[1] as List<Map<String, dynamic>>;
      final examTypes = results[2] as List<Map<String, dynamic>>;
      final classInfo = results[3] as Map<String, dynamic>?;

      // Filter: sembunyikan Inactive yang sudah >24 jam setelah end_time
      final now = DateTime.now();
      final allExams = rawExams.where((exam) {
        final status = exam['status'];
        if (status != 'Inactive') return true;
        final endTime = DateTime.parse(exam['end_time'] as String);
        return now.difference(endTime).inHours <= 24;
      }).toList();

      debugPrint('[ExamList] Exams setelah filter Inactive: ${allExams.length} (dari ${rawExams.length})');

      // Batch-fetch completed exams — NON-FATAL (try/catch tersendiri)
      // Jika gagal: fallback ke {}, card tampil seolah belum dikerjakan (acceptable UX)
      Map<String, String> completedMap = {};
      try {
        final examIds = allExams.map((e) => e['id'] as String).toList();
        completedMap = await ExamService.getCompletedExamResultIds(examIds);
        debugPrint('[ExamList] Completed exams: ${completedMap.length}');
      } catch (e) {
        debugPrint('[ExamList] getCompletedExamResultIds gagal, fallback ke {}: $e');
      }

      state = state.copyWith(
        allExams: allExams,
        subjects: subjects,
        examTypes: examTypes,
        studentClass: classInfo,
        completedExamResultIds: completedMap,
        isLoading: false,
      );

      _applyFilters();
      debugPrint('[ExamList] loadData() SELESAI');
    } catch (e, stackTrace) {
      debugPrint('[ExamList] ERROR loadData: $e');
      debugPrint('[ExamList] StackTrace: $stackTrace');
      _ref?.read(notificationProvider.notifier).showError('Gagal memuat data ujian');
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
        studentClass: state.studentClass, // preserve — jangan clear saat error
      );
    }
  }

  // Refresh: reload data, pertahankan semua filter aktif
  // Dipanggil oleh: exam_list_screen.dart → RefreshIndicator + tombol "Coba Lagi"
  Future<void> refresh() async {
    await loadData();
  }

  // ========= GROUP: Filter =========

  // Update query pencarian dan terapkan filter
  // Dipanggil oleh: exam_list_screen.dart → _searchController listener
  void updateSearchQuery(String query) {
    state = state.copyWith(searchQuery: query, studentClass: state.studentClass);
    _applyFilters();
  }

  // Update filter mata pelajaran dan terapkan filter
  // Dipanggil oleh: subject_filter_dialog.dart
  void updateSelectedSubject(String subject) {
    state = state.copyWith(selectedSubject: subject, studentClass: state.studentClass);
    _applyFilters();
  }

  // Update filter jenis ujian dan terapkan filter
  // Dipanggil oleh: exam_type_filter_dialog.dart
  void updateSelectedExamType(String examType) {
    state = state.copyWith(selectedExamType: examType, studentClass: state.studentClass);
    _applyFilters();
  }

  // Private: filter allExams → filteredExams berdasarkan search + subject + examType
  void _applyFilters() {
    final query = state.searchQuery.toLowerCase();
    final filtered = state.allExams.where((exam) {
      final matchesSearch = query.isEmpty ||
          exam['title']?.toString().toLowerCase().contains(query) == true ||
          exam['subjects']?['name']?.toString().toLowerCase().contains(query) == true ||
          exam['exam_types']?['name']?.toString().toLowerCase().contains(query) == true;

      final matchesSubject = state.selectedSubject == 'Semua' ||
          exam['subjects']?['name'] == state.selectedSubject;

      final matchesExamType = state.selectedExamType == 'Semua' ||
          exam['exam_types']?['name'] == state.selectedExamType;

      return matchesSearch && matchesSubject && matchesExamType;
    }).toList();

    // Preserve studentClass — wajib karena null-passthrough
    state = state.copyWith(filteredExams: filtered, studentClass: state.studentClass);
    debugPrint('[ExamList] Filtered exams: ${filtered.length}');
  }

  // ========= GROUP: Helper =========

  // Format UTC DateTime ke tampilan WIB dd/MM/yyyy HH:mm WIB
  // Dipanggil oleh: exam_card.dart
  static String formatDateTime(DateTime dateTime) {
    final wib = _convertUtcToWib(dateTime);
    return '${wib.day.toString().padLeft(2, '0')}/'
        '${wib.month.toString().padLeft(2, '0')}/'
        '${wib.year} '
        '${wib.hour.toString().padLeft(2, '0')}:'
        '${wib.minute.toString().padLeft(2, '0')} WIB';
  }

  // Konversi UTC DateTime ke WIB (UTC+7)
  // Dipanggil oleh: formatDateTime()
  static DateTime _convertUtcToWib(DateTime utcDateTime) {
    return utcDateTime.add(const Duration(hours: 7));
  }
}

// ══════════════════════════════════════════════════════════════
// PROVIDER
// ══════════════════════════════════════════════════════════════

final examListProvider =
    StateNotifierProvider.autoDispose<ExamListNotifier, ExamListState>(
  (ref) => ExamListNotifier(ref),
);
```

- [ ] **Step 5: Jalankan test — pastikan PASS**

```bash
cd "E:/Kuliah/Repo/cbt_system" && flutter test test/exam_list_notifier_test.dart
```

Expected: All tests PASS

- [ ] **Step 6: dart analyze**

```bash
cd "E:/Kuliah/Repo/cbt_system" && dart analyze lib/screens/student/exam_list/exam_list_notifier.dart
```

Expected: `No issues found!`

- [ ] **Step 7: Commit**

```bash
git add lib/screens/student/exam_list/exam_list_notifier.dart test/exam_list_notifier_test.dart
git commit -m "feat: tambah ExamListNotifier + ExamListState + tests (Fase 1)"
```

---

## Task 2: `bottom_nav_section.dart` (Fase 2a)

**Files:**
- Create: `lib/screens/student/exam_list/sections/bottom_nav_section.dart`

- [ ] **Step 1: Buat file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : bottom_nav_section.dart
// SECTION: Bottom Navigation
// Fungsi : BottomNavigationBar dengan 4 item navigasi student
// State  : Tidak menggunakan examListProvider
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class BottomNavSection extends ConsumerWidget {
  const BottomNavSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return BottomNavigationBar(
      currentIndex: 1, // tab Ujian
      onTap: (index) {
        switch (index) {
          case 0:
            context.go('/student/dashboard');
          case 1:
            break; // Sudah di halaman ini
          case 2:
            context.go('/student/courses');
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

- [ ] **Step 2: dart analyze**

```bash
cd "E:/Kuliah/Repo/cbt_system" && dart analyze lib/screens/student/exam_list/sections/bottom_nav_section.dart
```

Expected: `No issues found!`

- [ ] **Step 3: Commit**

```bash
git add lib/screens/student/exam_list/sections/bottom_nav_section.dart
git commit -m "feat: tambah BottomNavSection exam_list (Fase 2a)"
```

---

## Task 3: `exam_card.dart` (Fase 2b)

**Files:**
- Create: `lib/screens/student/exam_list/sections/exam_card.dart`

- [ ] **Step 1: Buat file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : exam_card.dart
// SECTION: Exam Card
// Fungsi : Card per ujian dengan status sync dan tombol aksi
// State  : ExamListState via examListProvider
// Methods: (read-only, tidak ada update)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../theme/app_theme.dart';
import '../exam_list_notifier.dart';

class ExamCard extends ConsumerWidget {
  final Map<String, dynamic> exam;

  const ExamCard({super.key, required this.exam});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examListProvider);

    final examId = exam['id'] as String;
    final startTime = DateTime.parse(exam['start_time'] as String);
    final endTime = DateTime.parse(exam['end_time'] as String);
    final now = DateTime.now();

    // Status dihitung sync dari completedExamResultIds — tidak ada FutureBuilder (fix N+1)
    final hasCompleted = state.completedExamResultIds.containsKey(examId);
    final canStart = now.isAfter(startTime) && now.isBefore(endTime) && !hasCompleted;

    String status;
    Color statusColor;
    IconData statusIcon;

    if (hasCompleted) {
      status = 'Selesai';
      statusColor = AppTheme.materialGreen;
      statusIcon = Icons.assessment_outlined;
    } else if (now.isBefore(startTime)) {
      status = 'Akan Dimulai';
      statusColor = AppTheme.accentYellowOrange;
      statusIcon = Icons.schedule;
    } else if (now.isAfter(endTime)) {
      status = 'Telah Berakhir';
      statusColor = Theme.of(context).colorScheme.onSurface;
      statusIcon = Icons.check_circle_outline;
    } else {
      status = 'Sedang Berlangsung';
      statusColor = AppTheme.primaryBlue;
      statusIcon = Icons.play_circle_outline;
    }

    final buttonLabel = hasCompleted
        ? 'Lihat Hasil'
        : (canStart ? 'Mulai Ujian' : status);

    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Judul + status badge
            Row(
              children: [
                Expanded(
                  child: Text(
                    exam['title'] ?? 'Ujian Tanpa Judul',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurface,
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
                      Icon(statusIcon, size: 16, color: statusColor),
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

            // Mata pelajaran + durasi
            Row(
              children: [
                Icon(
                  Icons.menu_book,
                  size: 16,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: AppTheme.spacingXs),
                Text(
                  exam['subjects']['name'] ?? 'Tidak Ada Mata Pelajaran',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.8),
                      ),
                ),
                const Spacer(),
                Icon(
                  Icons.timer_outlined,
                  size: 16,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: AppTheme.spacingXs),
                Text(
                  '${exam['exam_types']['duration_minutes'] ?? 0} menit',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.8),
                      ),
                ),
              ],
            ),

            const SizedBox(height: AppTheme.spacingMd),

            // Informasi waktu
            Container(
              padding: const EdgeInsets.all(AppTheme.spacingMd),
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.play_circle,
                          size: 16, color: AppTheme.primaryBlue),
                      const SizedBox(width: AppTheme.spacingXs),
                      Text(
                        'Mulai: ${ExamListNotifier.formatDateTime(startTime)}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTheme.spacingXs),
                  Row(
                    children: [
                      Icon(Icons.stop_circle,
                          size: 16, color: AppTheme.primaryBlue),
                      const SizedBox(width: AppTheme.spacingXs),
                      Text(
                        'Selesai: ${ExamListNotifier.formatDateTime(endTime)}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppTheme.spacingLg),

            // Tombol aksi
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: (hasCompleted || canStart)
                    ? () {
                        if (hasCompleted) {
                          final resultId =
                              state.completedExamResultIds[examId];
                          if (resultId != null) {
                            context.go('/student/result/$resultId');
                          }
                        } else {
                          context.go('/student/exam/$examId');
                        }
                      }
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: hasCompleted
                      ? AppTheme.materialGreen
                      : (canStart
                          ? AppTheme.primaryBlue
                          : Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.3)),
                  foregroundColor: (hasCompleted || canStart)
                      ? AppTheme.pureWhite
                      : Theme.of(context).colorScheme.onSurface,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: Text(
                  buttonLabel,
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
}
```

- [ ] **Step 2: dart analyze**

```bash
cd "E:/Kuliah/Repo/cbt_system" && dart analyze lib/screens/student/exam_list/sections/exam_card.dart
```

Expected: `No issues found!`

- [ ] **Step 3: Commit**

```bash
git add lib/screens/student/exam_list/sections/exam_card.dart
git commit -m "feat: tambah ExamCard tanpa FutureBuilder — fix N+1 (Fase 2b)"
```

---

## Task 4: `exam_list_section.dart` (Fase 2c)

**Files:**
- Create: `lib/screens/student/exam_list/sections/exam_list_section.dart`

- [ ] **Step 1: Buat file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : exam_list_section.dart
// SECTION: Exam List
// Fungsi : ListView ujian yang tersedia setelah filter
// State  : ExamListState via examListProvider
// Methods: (read-only)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../exam_list_notifier.dart';
import 'exam_card.dart';

class ExamListSection extends ConsumerWidget {
  const ExamListSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examListProvider);

    return ListView.builder(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      itemCount: state.filteredExams.length,
      itemBuilder: (context, index) {
        return ExamCard(exam: state.filteredExams[index]);
      },
    );
  }
}
```

- [ ] **Step 2: dart analyze**

```bash
cd "E:/Kuliah/Repo/cbt_system" && dart analyze lib/screens/student/exam_list/sections/exam_list_section.dart
```

Expected: `No issues found!`

- [ ] **Step 3: Commit**

```bash
git add lib/screens/student/exam_list/sections/exam_list_section.dart
git commit -m "feat: tambah ExamListSection (Fase 2c)"
```

---

## Task 5: Filter Dialogs (Fase 2d–2e)

**Files:**
- Create: `lib/screens/student/exam_list/sections/search_filter/subject_filter_dialog.dart`
- Create: `lib/screens/student/exam_list/sections/search_filter/exam_type_filter_dialog.dart`

- [ ] **Step 1: Buat `subject_filter_dialog.dart`**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : subject_filter_dialog.dart
// Fungsi : Dialog pilih mata pelajaran untuk filter exam list
// State  : ExamListState via examListProvider
// Methods: updateSelectedSubject()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../theme/app_theme.dart';
import '../../exam_list_notifier.dart';

void showSubjectFilterDialog(BuildContext context, WidgetRef ref) {
  final state = ref.read(examListProvider);
  final notifier = ref.read(examListProvider.notifier);

  showDialog(
    context: context,
    builder: (_) => AlertDialog(
      title: const Text('Pilih Mata Pelajaran'),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              title: const Text('Semua'),
              trailing: state.selectedSubject == 'Semua'
                  ? const Icon(Icons.check, color: AppTheme.primaryBlue)
                  : null,
              onTap: () {
                notifier.updateSelectedSubject('Semua');
                Navigator.pop(context);
              },
            ),
            ...state.subjects.map((subject) => ListTile(
                  title: Text(subject['name'] ?? 'No Name'),
                  trailing: state.selectedSubject == subject['name']
                      ? const Icon(Icons.check, color: AppTheme.primaryBlue)
                      : null,
                  onTap: () {
                    notifier.updateSelectedSubject(
                        subject['name'] as String? ?? 'Semua');
                    Navigator.pop(context);
                  },
                )),
          ],
        ),
      ),
    ),
  );
}
```

- [ ] **Step 2: Buat `exam_type_filter_dialog.dart`**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : exam_type_filter_dialog.dart
// Fungsi : Dialog pilih jenis ujian untuk filter exam list
// State  : ExamListState via examListProvider
// Methods: updateSelectedExamType()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../theme/app_theme.dart';
import '../../exam_list_notifier.dart';

void showExamTypeFilterDialog(BuildContext context, WidgetRef ref) {
  final state = ref.read(examListProvider);
  final notifier = ref.read(examListProvider.notifier);

  showDialog(
    context: context,
    builder: (_) => AlertDialog(
      title: const Text('Pilih Jenis Ujian'),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              title: const Text('Semua'),
              trailing: state.selectedExamType == 'Semua'
                  ? const Icon(Icons.check, color: AppTheme.primaryBlue)
                  : null,
              onTap: () {
                notifier.updateSelectedExamType('Semua');
                Navigator.pop(context);
              },
            ),
            ...state.examTypes.map((examType) => ListTile(
                  title: Text(examType['name'] ?? 'Unknown'),
                  trailing: state.selectedExamType == examType['name']
                      ? const Icon(Icons.check, color: AppTheme.primaryBlue)
                      : null,
                  onTap: () {
                    notifier.updateSelectedExamType(
                        examType['name'] as String? ?? 'Semua');
                    Navigator.pop(context);
                  },
                )),
          ],
        ),
      ),
    ),
  );
}
```

- [ ] **Step 3: dart analyze kedua file**

```bash
cd "E:/Kuliah/Repo/cbt_system" && dart analyze lib/screens/student/exam_list/sections/search_filter/subject_filter_dialog.dart lib/screens/student/exam_list/sections/search_filter/exam_type_filter_dialog.dart
```

Expected: `No issues found!`

- [ ] **Step 4: Commit**

```bash
git add lib/screens/student/exam_list/sections/search_filter/subject_filter_dialog.dart lib/screens/student/exam_list/sections/search_filter/exam_type_filter_dialog.dart
git commit -m "feat: tambah subject + exam_type filter dialogs (Fase 2d-2e)"
```

---

## Task 6: `search_filter_section.dart` (Fase 2f)

**Files:**
- Create: `lib/screens/student/exam_list/sections/search_filter/search_filter_section.dart`

- [ ] **Step 1: Buat file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : search_filter_section.dart
// SECTION: Search & Filter
// Fungsi : TextField pencarian dan 2 FilterChip (subject/examType)
// State  : ExamListState via examListProvider
// Methods: updateSearchQuery(), updateSelectedSubject(), updateSelectedExamType()
// Note   : searchController diterima sebagai parameter (justified exception
//          rule 3): dibutuhkan untuk pre-fill TextField dan clear button
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../theme/app_theme.dart';
import '../../exam_list_notifier.dart';
import 'subject_filter_dialog.dart';
import 'exam_type_filter_dialog.dart';

class SearchFilterSection extends ConsumerWidget {
  final TextEditingController searchController;

  const SearchFilterSection({super.key, required this.searchController});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examListProvider);

    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        boxShadow: [
          BoxShadow(
            color: AppTheme.grey500.withValues(alpha: 0.1),
            spreadRadius: 1,
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Search box
          TextField(
            controller: searchController,
            decoration: InputDecoration(
              hintText:
                  'Cari ujian berdasarkan nama, mata pelajaran, atau jenis ujian...',
              hintStyle: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              prefixIcon: Icon(
                Icons.search,
                color: Theme.of(context).colorScheme.primary,
              ),
              suffixIcon: searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () => searchController.clear(),
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppTheme.grey300),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppTheme.primaryBlue),
              ),
              filled: true,
              fillColor: Theme.of(context).colorScheme.surfaceContainer,
            ),
          ),
          const SizedBox(height: 16),

          // Filter chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                // Subject filter
                Container(
                  padding: const EdgeInsets.only(right: 12),
                  child: FilterChip(
                    label: Text('Mata Pelajaran: ${state.selectedSubject}'),
                    selected: true,
                    onSelected: (_) => showSubjectFilterDialog(context, ref),
                    backgroundColor: AppTheme.grey100,
                    selectedColor:
                        AppTheme.primaryBlue.withValues(alpha: 0.2),
                    checkmarkColor: AppTheme.primaryBlue,
                  ),
                ),

                // Exam type filter
                Container(
                  padding: const EdgeInsets.only(right: 12),
                  child: FilterChip(
                    label: Text('Jenis Ujian: ${state.selectedExamType}'),
                    selected: true,
                    onSelected: (_) => showExamTypeFilterDialog(context, ref),
                    backgroundColor: AppTheme.grey100,
                    selectedColor:
                        AppTheme.primaryBlue.withValues(alpha: 0.2),
                    checkmarkColor: AppTheme.primaryBlue,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 2: dart analyze**

```bash
cd "E:/Kuliah/Repo/cbt_system" && dart analyze lib/screens/student/exam_list/sections/search_filter/search_filter_section.dart
```

Expected: `No issues found!`

- [ ] **Step 3: Commit**

```bash
git add lib/screens/student/exam_list/sections/search_filter/search_filter_section.dart
git commit -m "feat: tambah SearchFilterSection (Fase 2f)"
```

---

## Task 7: `exam_list_screen.dart` (Fase 3)

**Files:**
- Create: `lib/screens/student/exam_list/exam_list_screen.dart`

- [ ] **Step 1: Buat file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : exam_list_screen.dart
// Fungsi : Entry point halaman Daftar Ujian Siswa
//          Hanya berisi Scaffold, AppBar, dan susunan section
// Provider: examListProvider
// Note   : ConsumerStatefulWidget karena TextEditingController (UI state)
//          dan RefreshIndicator butuh Future<void> Function() yang akses ref
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/responsive_layout_wrapper.dart';
import 'exam_list_notifier.dart';
import 'sections/bottom_nav_section.dart';
import 'sections/exam_list_section.dart';
import 'sections/search_filter/search_filter_section.dart';

class ExamListScreen extends ConsumerStatefulWidget {
  const ExamListScreen({super.key});

  @override
  ConsumerState<ExamListScreen> createState() => _ExamListScreenState();
}

class _ExamListScreenState extends ConsumerState<ExamListScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      ref
          .read(examListProvider.notifier)
          .updateSearchQuery(_searchController.text);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(examListProvider);

    final body = RefreshIndicator(
      onRefresh: () => ref.read(examListProvider.notifier).refresh(),
      child: _buildBody(context, state),
    );

    final fab = FloatingActionButton(
      onPressed: () => context.go('/student/results'),
      backgroundColor: AppTheme.primaryBlue,
      foregroundColor: AppTheme.pureWhite,
      tooltip: 'Lihat Hasil',
      child: const Icon(Icons.assessment_outlined),
    );

    // Mobile: AppBar dengan tombol refresh + bottom nav
    final mobileLayout = Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Ujian'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.read(examListProvider.notifier).refresh(),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: body,
      bottomNavigationBar: const BottomNavSection(),
      floatingActionButton: fab,
    );

    // Web: AppBar title only (tanpa refresh button di AppBar), tanpa bottom nav
    final webLayout = Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Ujian'),
      ),
      body: body,
      floatingActionButton: fab,
    );

    return ResponsiveLayoutWrapper(
      mobileChild: mobileLayout,
      webChild: webLayout,
    );
  }

  Widget _buildBody(BuildContext context, ExamListState state) {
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

    return Column(
      children: [
        SearchFilterSection(searchController: _searchController),
        Expanded(
          child: state.filteredExams.isEmpty
              ? _buildEmptyState(context, state)
              : const ExamListSection(),
        ),
      ],
    );
  }

  // Error state — blueprint rule 10: tetap sebagai private method di screen
  Widget _buildErrorState(BuildContext context, String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: AppTheme.materialRed),
            const SizedBox(height: AppTheme.spacingMd),
            Text(
              'Terjadi Kesalahan',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: AppTheme.materialRed,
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
              onPressed: () => ref.read(examListProvider.notifier).refresh(),
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  // Empty state — blueprint rule 10: tetap sebagai private method di screen
  // 3 kasus: (1) belum ada kelas, (2) filter aktif tapi kosong, (3) tidak ada ujian
  Widget _buildEmptyState(BuildContext context, ExamListState state) {
    // Kasus 1: Siswa belum punya kelas
    if (state.studentClass == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacingLg),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.class_outlined,
                size: 64,
                color:
                    Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
              ),
              const SizedBox(height: AppTheme.spacingMd),
              Text(
                'Belum Ada Kelas',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(height: AppTheme.spacingSm),
              Text(
                'Anda belum ditempatkan ke kelas mana pun.\nSilakan hubungi administrator untuk penempatan kelas.',
                style: TextStyle(
                  fontSize: 14,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.6),
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    // Kasus 2: Filter aktif tapi tidak ada hasil
    final isFiltered = state.searchQuery.isNotEmpty ||
        state.selectedSubject != 'Semua' ||
        state.selectedExamType != 'Semua';

    if (isFiltered) {
      String emptyMessage = 'Tidak Ada Hasil';
      String subMessage = 'Tidak ada ujian yang cocok dengan filter';

      if (state.searchQuery.isNotEmpty) {
        emptyMessage = 'Tidak Ada Ujian Untuk "${state.searchQuery}"';
        subMessage = 'Coba ubah kata kunci pencarian atau ubah filter';
      } else if (state.selectedSubject != 'Semua') {
        emptyMessage = 'Tidak Ada Ujian Mata Pelajaran: ${state.selectedSubject}';
        subMessage = 'Tidak ada ujian yang tersedia untuk mata pelajaran ini';
      } else if (state.selectedExamType != 'Semua') {
        emptyMessage = 'Tidak Ada Ujian Jenis: ${state.selectedExamType}';
        subMessage = 'Tidak ada ujian yang tersedia untuk jenis ujian ini';
      }

      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacingLg),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.search_off,
                size: 64,
                color:
                    Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
              ),
              const SizedBox(height: AppTheme.spacingMd),
              Text(
                emptyMessage,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.7),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppTheme.spacingSm),
              Text(
                subMessage,
                style: TextStyle(
                  fontSize: 14,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.6),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppTheme.spacingLg),
              ElevatedButton.icon(
                onPressed: () {
                  _searchController.clear();
                  ref
                      .read(examListProvider.notifier)
                      .updateSelectedSubject('Semua');
                  ref
                      .read(examListProvider.notifier)
                      .updateSelectedExamType('Semua');
                },
                icon: const Icon(Icons.refresh),
                label: const Text('Reset Filter'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.accentYellowOrange,
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Kasus 3: Tidak ada ujian tersedia
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.quiz_outlined,
              size: 64,
              color:
                  Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
            ),
            const SizedBox(height: AppTheme.spacingMd),
            Text(
              'Tidak Ada Ujian',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: AppTheme.spacingSm),
            Text(
              'Belum ada ujian yang tersedia saat ini.\nSilakan periksa kembali nanti.',
              style: TextStyle(
                fontSize: 14,
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.6),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: dart analyze**

```bash
cd "E:/Kuliah/Repo/cbt_system" && dart analyze lib/screens/student/exam_list/exam_list_screen.dart
```

Expected: `No issues found!`

- [ ] **Step 3: dart analyze seluruh folder baru**

```bash
cd "E:/Kuliah/Repo/cbt_system" && dart analyze lib/screens/student/exam_list/
```

Expected: `No issues found!`

- [ ] **Step 4: Commit**

```bash
git add lib/screens/student/exam_list/exam_list_screen.dart
git commit -m "feat: tambah ExamListScreen baru dalam folder modular (Fase 3)"
```

---

## Task 8: Update Router + Test Manual (Fase 4)

**Files:**
- Modify: `lib/app_router.dart` — baris 8 dan 156

- [ ] **Step 1: Update import di `app_router.dart`**

Cari baris (sekitar baris 8):
```dart
import 'screens/student/exam_list_screen.dart';
```

Ganti dengan:
```dart
import 'screens/student/exam_list/exam_list_screen.dart';
```

> Catatan: nama class `ExamListScreen` tidak berubah, hanya path import-nya.

- [ ] **Step 2: dart analyze**

```bash
cd "E:/Kuliah/Repo/cbt_system" && dart analyze lib/app_router.dart
```

Expected: `No issues found!`

- [ ] **Step 3: dart analyze seluruh project**

```bash
cd "E:/Kuliah/Repo/cbt_system" && dart analyze lib/
```

Expected: `No issues found!` (tidak ada import yang rusak)

- [ ] **Step 4: Hot restart app dan test manual**

Jalankan app, navigasi ke halaman Daftar Ujian, verifikasi:
- [ ] Halaman terbuka tanpa crash
- [ ] Daftar ujian termuat
- [ ] Search berfungsi (ketik nama ujian, list ter-filter)
- [ ] Filter Mata Pelajaran berfungsi (tap chip → dialog → pilih → list ter-filter)
- [ ] Filter Jenis Ujian berfungsi
- [ ] Reset Filter berfungsi (jika ada filter aktif)
- [ ] Pull-to-refresh berfungsi
- [ ] Tombol refresh di AppBar berfungsi
- [ ] Tombol "Mulai Ujian" navigasi ke halaman ujian
- [ ] Tombol "Lihat Hasil" navigasi ke halaman hasil (jika ujian sudah selesai)
- [ ] FAB "Lihat Hasil" navigasi ke `/student/results`
- [ ] Bottom nav 4 item berfungsi (Dashboard, Ujian, Mata Pelajaran, Profile)
- [ ] Empty state "Belum Ada Kelas" muncul jika siswa tidak punya kelas

- [ ] **Step 5: Commit**

```bash
git add lib/app_router.dart
git commit -m "feat: update router ke ExamListScreen folder baru (Fase 4)"
```

---

## Task 9: Cleanup + Dokumentasi (Fase 5)

**Files:**
- Delete: `lib/screens/student/exam_list_screen.dart`
- Create: `docs/Fitur/Student/exam_list_refactor_design.md`
- Modify: `docs/superpowers/Blueprints/refactoring-screen-blueprint.md` — tambah baris di tabel riwayat

- [ ] **Step 1: Verifikasi route berjalan normal sebelum hapus file lama**

Pastikan langkah test manual di Task 8 sudah selesai dan semua fitur berfungsi.

- [ ] **Step 2: Hapus file lama**

```bash
rm "E:/Kuliah/Repo/cbt_system/lib/screens/student/exam_list_screen.dart"
```

- [ ] **Step 3: dart analyze — pastikan tidak ada import rusak**

```bash
cd "E:/Kuliah/Repo/cbt_system" && dart analyze lib/
```

Expected: `No issues found!`

- [ ] **Step 4: Buat feature doc**

Buat `docs/Fitur/Student/exam_list_refactor_design.md`:

```markdown
# ExamListScreen Refactor

**Tanggal:** 2026-03-29
**Status:** Selesai

## Ringkasan

Refactor `lib/screens/student/exam_list_screen.dart` (903 baris, setState-based) ke struktur modular di `lib/screens/student/exam_list/` dengan Riverpod StateNotifier.

## Masalah yang Diperbaiki

1. **N+1 query** — `FutureBuilder<bool>` per card diganti dengan batch-fetch `getCompletedExamResultIds()` sekali saat load
2. **State tersebar** — semua state dipindahkan ke `ExamListState` + `ExamListNotifier`
3. **File monolitik** — 903 baris dipecah jadi 9 file dengan tanggung jawab yang jelas

## Struktur Baru

```
lib/screens/student/exam_list/
├── exam_list_screen.dart        (~150 baris)
├── exam_list_notifier.dart      (~180 baris)
└── sections/
    ├── bottom_nav_section.dart
    ├── exam_list_section.dart
    ├── exam_card.dart
    └── search_filter/
        ├── search_filter_section.dart
        ├── subject_filter_dialog.dart
        └── exam_type_filter_dialog.dart
```

## Referensi

- Spec: `docs/superpowers/specs/2026-03-29-exam-list-refactor-design.md`
- Blueprint: `docs/superpowers/Blueprints/refactoring-screen-blueprint.md`
- Tests: `test/exam_list_notifier_test.dart`
```

- [ ] **Step 5: Update tabel riwayat di blueprint**

Buka `docs/superpowers/Blueprints/refactoring-screen-blueprint.md` dan tambah baris di tabel **Riwayat Implementasi** (bagian paling bawah):

```
| 2026-03-29 | ExamListScreen | Student | `docs/Fitur/Student/exam_list_refactor_design.md` |
```

- [ ] **Step 6: Commit final**

```bash
git add docs/Fitur/Student/exam_list_refactor_design.md docs/superpowers/Blueprints/refactoring-screen-blueprint.md
git commit -m "feat: docs, hapus file lama exam_list_screen (Fase 5)"
```

---

## Checklist Selesai

```
□ dart analyze tanpa error atau warning baru
□ Semua fitur berjalan: search, 2 filter, load, pull-to-refresh, navigasi
□ N+1 query dihilangkan — tidak ada FutureBuilder di exam_card.dart
□ ExamCard navigasi ke result menggunakan resultId dari completedExamResultIds
□ Empty state 3 kasus berfungsi (no class, filtered empty, no exams)
□ File lama lib/screens/student/exam_list_screen.dart sudah dihapus
□ Route mengarah ke lib/screens/student/exam_list/exam_list_screen.dart
□ docs/Fitur/Student/exam_list_refactor_design.md sudah dibuat
□ Tabel riwayat di refactoring-screen-blueprint.md sudah diupdate
□ Semua tests PASS
□ Commit sudah dibuat per fase
```
