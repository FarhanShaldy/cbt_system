# StudentResultsScreen Refactor Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Refactor `lib/screens/student/student_results_screen.dart` (689 baris, monolitik) ke struktur folder `student_results/` dengan Notifier terpisah dan sections mandiri.

**Architecture:** Pisahkan state/logika bisnis ke `StudentResultsNotifier`, UI ke screen + sections. Screen menjadi `ConsumerStatefulWidget` karena memiliki `TextEditingController`. `SearchFilterSection` menerima controller sebagai parameter (justified exception Rule #3 blueprint — pola identik dengan `exam_list/`).

**Tech Stack:** Flutter, Riverpod (StateNotifierProvider.autoDispose), go_router, ExamService

**Spec:** `docs/superpowers/specs/2026-04-09-student-results-screen-refactor-design.md`
**Blueprint:** `docs/superpowers/Blueprints/refactoring-screen-blueprint.md`
**Branch:** `refactor/student-results-screen`

---

## File Map

| Action | Path | Tanggung Jawab |
|--------|------|----------------|
| Create | `lib/screens/student/student_results/student_results_notifier.dart` | State + Notifier + Provider |
| Create | `lib/screens/student/student_results/sections/bottom_nav_section.dart` | BottomNavigationBar currentIndex:1 |
| Create | `lib/screens/student/student_results/sections/result_card.dart` | Card per hasil ujian |
| Create | `lib/screens/student/student_results/sections/results_list_section.dart` | ListView hasil ujian |
| Create | `lib/screens/student/student_results/sections/search_filter/search_filter_section.dart` | TextField + FilterChips |
| Create | `lib/screens/student/student_results/sections/search_filter/subject_filter_dialog.dart` | Dialog filter mapel |
| Create | `lib/screens/student/student_results/sections/search_filter/exam_type_filter_dialog.dart` | Dialog filter jenis ujian |
| Create | `lib/screens/student/student_results/student_results_screen.dart` | Scaffold + dispatch body |
| Modify | `lib/app_router.dart` (baris 12) | Ganti import path |
| Delete | `lib/screens/student/student_results_screen.dart` | File lama dihapus |

---

## Task 1: Setup Folder & Buat Notifier

**Files:**
- Create: `lib/screens/student/student_results/student_results_notifier.dart`

- [ ] **Step 1: Buat folder struktur**

```bash
mkdir -p lib/screens/student/student_results/sections/search_filter
```

- [ ] **Step 2: Buat `student_results_notifier.dart`**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : student_results_notifier.dart
// Fungsi : State management dan business logic untuk StudentResultsScreen
// Provider: studentResultsProvider (autoDispose)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../services/exam_service.dart';
import '../../../providers/notification_provider.dart';

// ══════════════════════════════════════════════════════════════
// STATE
// ══════════════════════════════════════════════════════════════

class StudentResultsState {
  final List<Map<String, dynamic>> allResults;
  final List<Map<String, dynamic>> results;
  final List<Map<String, dynamic>> examTypes;
  final List<Map<String, dynamic>> subjects;
  final String selectedSubject;     // 'Semua' = tidak ada filter
  final String selectedExamTypeId;  // '' = tidak ada filter
  final String searchQuery;
  final bool isLoading;
  final String? errorMessage;

  const StudentResultsState({
    this.allResults = const [],
    this.results = const [],
    this.examTypes = const [],
    this.subjects = const [],
    this.selectedSubject = 'Semua',
    this.selectedExamTypeId = '',
    this.searchQuery = '',
    this.isLoading = true,
    this.errorMessage,
  });

  // Getter: nama exam type yang sedang dipilih untuk label chip
  String get selectedExamTypeName {
    if (selectedExamTypeId.isEmpty) return 'Semua';
    final found = examTypes.firstWhere(
      (t) => t['id'] == selectedExamTypeId,
      orElse: () => {'name': 'Tidak Diketahui'},
    );
    return found['name'] as String? ?? 'Tidak Diketahui';
  }

  // Getter: apakah ada filter aktif (dipakai di screen untuk _buildEmptyState)
  bool get isFiltered =>
      searchQuery.isNotEmpty ||
      selectedSubject != 'Semua' ||
      selectedExamTypeId.isNotEmpty;

  StudentResultsState copyWith({
    List<Map<String, dynamic>>? allResults,
    List<Map<String, dynamic>>? results,
    List<Map<String, dynamic>>? examTypes,
    List<Map<String, dynamic>>? subjects,
    String? selectedSubject,
    String? selectedExamTypeId,
    String? searchQuery,
    bool? isLoading,
    String? errorMessage,  // null-passthrough: null = hapus error
  }) {
    return StudentResultsState(
      allResults: allResults ?? this.allResults,
      results: results ?? this.results,
      examTypes: examTypes ?? this.examTypes,
      subjects: subjects ?? this.subjects,
      selectedSubject: selectedSubject ?? this.selectedSubject,
      selectedExamTypeId: selectedExamTypeId ?? this.selectedExamTypeId,
      searchQuery: searchQuery ?? this.searchQuery,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,  // intentional — tidak pakai ?? this.errorMessage
    );
  }
}

// ══════════════════════════════════════════════════════════════
// NOTIFIER
// ══════════════════════════════════════════════════════════════

class StudentResultsNotifier extends StateNotifier<StudentResultsState> {
  final Ref _ref;

  StudentResultsNotifier(this._ref) : super(const StudentResultsState()) {
    loadResults();
  }

  // ========= GROUP: Inisialisasi =========

  // Memuat semua data secara paralel (results + examTypes + subjects)
  // Dipanggil otomatis saat notifier dibuat
  Future<void> loadResults() async {
    debugPrint('=== [StudentResults] loadResults() ===');
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final fetched = await Future.wait([
        ExamService.getStudentResults(),
        ExamService.getExamTypes(),
        ExamService.getSubjects(),
      ]);

      final allResults = fetched[0] as List<Map<String, dynamic>>;
      final examTypes  = fetched[1] as List<Map<String, dynamic>>;
      final subjects   = fetched[2] as List<Map<String, dynamic>>;

      debugPrint('[StudentResults] Loaded ${allResults.length} results');
      debugPrint('[StudentResults] Loaded ${examTypes.length} exam types');
      debugPrint('[StudentResults] Loaded ${subjects.length} subjects');

      state = state.copyWith(
        allResults: allResults,
        examTypes: examTypes,
        subjects: subjects,
        isLoading: false,
      );

      _applyFilters();
      debugPrint('=== [StudentResults] loadResults() SELESAI ===');
    } catch (e, stackTrace) {
      debugPrint('[StudentResults] ERROR loadResults: $e');
      debugPrint('[StudentResults] StackTrace: $stackTrace');
      _ref.read(notificationProvider.notifier).showError('Gagal memuat hasil ujian');
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
    }
  }

  // Refresh: reload dari Supabase, pertahankan filter aktif
  // Dipanggil oleh: student_results_screen.dart → RefreshIndicator + tombol "Coba Lagi"
  Future<void> refresh() async {
    await loadResults();
  }

  // ========= GROUP: Filter =========

  // Update query pencarian dan terapkan filter
  // Dipanggil oleh: student_results_screen.dart → _searchController listener
  void updateSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
    _applyFilters();
  }

  // Update filter mata pelajaran dan terapkan filter
  // Dipanggil oleh: subject_filter_dialog.dart
  void updateSubjectFilter(String subject) {
    state = state.copyWith(selectedSubject: subject);
    _applyFilters();
  }

  // Update filter jenis ujian dan terapkan filter
  // Dipanggil oleh: exam_type_filter_dialog.dart
  // Gunakan '' untuk reset ke "Semua"
  void updateExamTypeFilter(String id) {
    state = state.copyWith(selectedExamTypeId: id);
    _applyFilters();
  }

  // Private: hitung results dari allResults berdasarkan 3 filter aktif
  void _applyFilters() {
    final query = state.searchQuery.toLowerCase();

    final filtered = state.allResults.where((result) {
      final examTitle   = result['exam_title']?.toString().toLowerCase() ?? '';
      final subjectName = result['subject_name']?.toString().toLowerCase() ?? '';
      final examTypeName = result['exam_type_name']?.toString().toLowerCase() ?? '';

      final matchesSearch = query.isEmpty ||
          examTitle.contains(query) ||
          subjectName.contains(query) ||
          examTypeName.contains(query);

      final matchesSubject = state.selectedSubject == 'Semua' ||
          result['subject_name'] == state.selectedSubject;

      final matchesExamType = state.selectedExamTypeId.isEmpty ||
          result['exam_type_id'] == state.selectedExamTypeId;

      return matchesSearch && matchesSubject && matchesExamType;
    }).toList();

    state = state.copyWith(results: filtered);
    debugPrint('[StudentResults] _applyFilters: ${filtered.length} results');
  }
}

// ══════════════════════════════════════════════════════════════
// PROVIDER
// ══════════════════════════════════════════════════════════════

final studentResultsProvider =
    StateNotifierProvider.autoDispose<StudentResultsNotifier, StudentResultsState>(
  (ref) => StudentResultsNotifier(ref),
);
```

- [ ] **Step 3: Verifikasi analyze**

```bash
dart analyze lib/screens/student/student_results/student_results_notifier.dart
```

Expected: tidak ada error atau warning baru.

- [ ] **Step 4: Commit**

```bash
git add lib/screens/student/student_results/student_results_notifier.dart
git commit -m "refactor: tambah StudentResultsNotifier (Fase 1)"
```

---

## Task 2: Buat BottomNavSection

**Files:**
- Create: `lib/screens/student/student_results/sections/bottom_nav_section.dart`

- [ ] **Step 1: Buat `bottom_nav_section.dart`**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : bottom_nav_section.dart
// SECTION: Bottom Navigation
// Fungsi : BottomNavigationBar dengan 4 item navigasi student
// State  : Tidak menggunakan studentResultsProvider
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
            context.go('/student/exams');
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

- [ ] **Step 2: Verifikasi analyze**

```bash
dart analyze lib/screens/student/student_results/sections/bottom_nav_section.dart
```

Expected: tidak ada error atau warning baru.

- [ ] **Step 3: Commit**

```bash
git add lib/screens/student/student_results/sections/bottom_nav_section.dart
git commit -m "refactor: tambah BottomNavSection untuk StudentResults (Fase 2a)"
```

---

## Task 3: Buat ResultCard

**Files:**
- Create: `lib/screens/student/student_results/sections/result_card.dart`

- [ ] **Step 1: Buat `result_card.dart`**

`ResultCard` adalah `StatelessWidget` yang menerima 1 item result via constructor dari `ResultsListSection`.

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : result_card.dart
// Fungsi : Card per hasil ujian dengan score badge dan progress bar
// State  : Menerima data via constructor dari ResultsListSection
// Methods: navigasi via context.go (read-only)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../theme/app_theme.dart';

class ResultCard extends StatelessWidget {
  final Map<String, dynamic> result;

  const ResultCard({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    final score = (result['percentage'] ?? 0).toDouble();

    Color scoreColor;
    if (score >= 80) {
      scoreColor = AppTheme.materialGreen;
    } else if (score >= 60) {
      scoreColor = AppTheme.accentYellowOrange;
    } else {
      scoreColor = AppTheme.materialRed;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: InkWell(
        onTap: () => context.go('/student/result/${result['id']}'),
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
                      result['exam_title'] ?? 'Ujian Tanpa Judul',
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
                      '${score.toStringAsFixed(1)}%',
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
                    result['subject_name'] ?? 'Tidak Ada Mata Pelajaran',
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
                    'Dikerjakan: ${_formatDate(result['completion_time'])}',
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
                  widthFactor: (score / 100).clamp(0.0, 1.0),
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

  String _formatDate(String? dateString) {
    if (dateString == null) return 'Tanggal tidak valid';
    try {
      final date = DateTime.parse(dateString);
      final wib = date.add(const Duration(hours: 7));
      return '${wib.day.toString().padLeft(2, '0')}/'
             '${wib.month.toString().padLeft(2, '0')}/'
             '${wib.year} '
             '${wib.hour.toString().padLeft(2, '0')}:'
             '${wib.minute.toString().padLeft(2, '0')} WIB';
    } catch (e) {
      return 'Tanggal tidak valid';
    }
  }
}
```

- [ ] **Step 2: Verifikasi analyze**

```bash
dart analyze lib/screens/student/student_results/sections/result_card.dart
```

Expected: tidak ada error atau warning baru.

- [ ] **Step 3: Commit**

```bash
git add lib/screens/student/student_results/sections/result_card.dart
git commit -m "refactor: tambah ResultCard (Fase 2b)"
```

---

## Task 4: Buat SearchFilterSection + Dialog

**Files:**
- Create: `lib/screens/student/student_results/sections/search_filter/search_filter_section.dart`
- Create: `lib/screens/student/student_results/sections/search_filter/subject_filter_dialog.dart`
- Create: `lib/screens/student/student_results/sections/search_filter/exam_type_filter_dialog.dart`

- [ ] **Step 1: Buat `search_filter_section.dart`**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : search_filter_section.dart
// SECTION: Search & Filter
// Fungsi : TextField pencarian dan 2 FilterChip (subject/examType)
// State  : StudentResultsState via studentResultsProvider
// Methods: updateSearchQuery(), updateSubjectFilter(), updateExamTypeFilter()
// Note   : searchController diterima sebagai parameter (justified exception
//          rule 3): dibutuhkan untuk pre-fill TextField dan clear button
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../theme/app_theme.dart';
import '../../student_results_notifier.dart';
import 'subject_filter_dialog.dart';
import 'exam_type_filter_dialog.dart';

class SearchFilterSection extends ConsumerWidget {
  final TextEditingController searchController;

  const SearchFilterSection({super.key, required this.searchController});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(studentResultsProvider);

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
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.only(right: 12),
                  child: FilterChip(
                    label: Text('Mata Pelajaran: ${state.selectedSubject}'),
                    selected: true,
                    onSelected: (_) => showSubjectFilterDialog(context, ref),
                    backgroundColor: AppTheme.grey100,
                    selectedColor: AppTheme.primaryBlue.withValues(alpha: 0.2),
                    checkmarkColor: AppTheme.primaryBlue,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.only(right: 12),
                  child: FilterChip(
                    label: Text('Jenis Ujian: ${state.selectedExamTypeName}'),
                    selected: true,
                    onSelected: (_) => showExamTypeFilterDialog(context, ref),
                    backgroundColor: AppTheme.grey100,
                    selectedColor: AppTheme.primaryBlue.withValues(alpha: 0.2),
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

- [ ] **Step 2: Buat `subject_filter_dialog.dart`**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : subject_filter_dialog.dart
// Fungsi : Dialog pilih mata pelajaran untuk filter hasil ujian
// State  : StudentResultsState via studentResultsProvider
// Methods: updateSubjectFilter()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../theme/app_theme.dart';
import '../../student_results_notifier.dart';

void showSubjectFilterDialog(BuildContext context, WidgetRef ref) {
  final state = ref.read(studentResultsProvider);
  final notifier = ref.read(studentResultsProvider.notifier);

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
                notifier.updateSubjectFilter('Semua');
                Navigator.pop(context);
              },
            ),
            ...state.subjects.map((subject) => ListTile(
                  title: Text(subject['name'] ?? 'No Name'),
                  trailing: state.selectedSubject == subject['name']
                      ? const Icon(Icons.check, color: AppTheme.primaryBlue)
                      : null,
                  onTap: () {
                    notifier.updateSubjectFilter(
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

- [ ] **Step 3: Buat `exam_type_filter_dialog.dart`**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : exam_type_filter_dialog.dart
// Fungsi : Dialog pilih jenis ujian untuk filter hasil ujian
// State  : StudentResultsState via studentResultsProvider
// Methods: updateExamTypeFilter()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../theme/app_theme.dart';
import '../../student_results_notifier.dart';

void showExamTypeFilterDialog(BuildContext context, WidgetRef ref) {
  final state = ref.read(studentResultsProvider);
  final notifier = ref.read(studentResultsProvider.notifier);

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
              trailing: state.selectedExamTypeId.isEmpty
                  ? const Icon(Icons.check, color: AppTheme.primaryBlue)
                  : null,
              onTap: () {
                notifier.updateExamTypeFilter('');
                Navigator.pop(context);
              },
            ),
            ...state.examTypes.map((examType) => ListTile(
                  title: Text(examType['name'] ?? 'Unknown'),
                  trailing: state.selectedExamTypeId == examType['id']
                      ? const Icon(Icons.check, color: AppTheme.primaryBlue)
                      : null,
                  onTap: () {
                    notifier.updateExamTypeFilter(
                        examType['id'] as String? ?? '');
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

- [ ] **Step 4: Verifikasi analyze seluruh search_filter/**

```bash
dart analyze lib/screens/student/student_results/sections/search_filter/
```

Expected: tidak ada error atau warning baru.

- [ ] **Step 5: Commit**

```bash
git add lib/screens/student/student_results/sections/search_filter/
git commit -m "refactor: tambah SearchFilterSection + 2 dialog (Fase 2c)"
```

---

## Task 5: Buat ResultsListSection

**Files:**
- Create: `lib/screens/student/student_results/sections/results_list_section.dart`

- [ ] **Step 1: Buat `results_list_section.dart`**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : results_list_section.dart
// SECTION: Results List
// Fungsi : ListView hasil ujian siswa
// State  : StudentResultsState via studentResultsProvider
// Methods: (read-only)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../student_results_notifier.dart';
import 'result_card.dart';

class ResultsListSection extends ConsumerWidget {
  const ResultsListSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(studentResultsProvider);

    return ListView.builder(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      itemCount: state.results.length,
      itemBuilder: (context, index) {
        return ResultCard(result: state.results[index]);
      },
    );
  }
}
```

- [ ] **Step 2: Verifikasi analyze**

```bash
dart analyze lib/screens/student/student_results/sections/results_list_section.dart
```

Expected: tidak ada error atau warning baru.

- [ ] **Step 3: Commit**

```bash
git add lib/screens/student/student_results/sections/results_list_section.dart
git commit -m "refactor: tambah ResultsListSection (Fase 2d)"
```

---

## Task 6: Buat Screen Baru

**Files:**
- Create: `lib/screens/student/student_results/student_results_screen.dart`

- [ ] **Step 1: Buat `student_results_screen.dart` baru di dalam folder**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : student_results_screen.dart
// Fungsi : Entry point halaman Hasil Ujian Siswa
//          Hanya berisi Scaffold, AppBar, dan dispatch body
// Provider: studentResultsProvider
// Note   : ConsumerStatefulWidget karena TextEditingController (UI state)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/responsive_layout_wrapper.dart';
import 'student_results_notifier.dart';
import 'sections/bottom_nav_section.dart';
import 'sections/results_list_section.dart';
import 'sections/search_filter/search_filter_section.dart';

class StudentResultsScreen extends ConsumerStatefulWidget {
  const StudentResultsScreen({super.key});

  @override
  ConsumerState<StudentResultsScreen> createState() =>
      _StudentResultsScreenState();
}

class _StudentResultsScreenState extends ConsumerState<StudentResultsScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      ref
          .read(studentResultsProvider.notifier)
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
    final body = RefreshIndicator(
      onRefresh: () => ref.read(studentResultsProvider.notifier).refresh(),
      child: _buildBody(),
    );

    // Mobile: Scaffold + AppBar (back + profile) + bottom nav
    final mobileLayout = Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: _handleBack,
          tooltip: 'Kembali',
        ),
        title: const Text('Hasil Ujian'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outline),
            onPressed: () => context.go('/student/profile'),
            tooltip: 'Profile',
          ),
        ],
      ),
      body: body,
      bottomNavigationBar: const BottomNavSection(),
    );

    // Web: tanpa back button dan tanpa bottom nav (sidebar menangani navigasi)
    final webLayout = Scaffold(
      appBar: AppBar(
        title: const Text('Hasil Ujian'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outline),
            onPressed: () => context.go('/student/profile'),
            tooltip: 'Profile',
          ),
        ],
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

  // Dispatch ke state yang sesuai: loading → error → content
  Widget _buildBody() {
    final state = ref.watch(studentResultsProvider);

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

    return Column(
      children: [
        SearchFilterSection(searchController: _searchController),
        Expanded(
          child: state.results.isEmpty
              ? _buildEmptyState(state)
              : const ResultsListSection(),
        ),
      ],
    );
  }

  // Blueprint Rule #10: error state tetap sebagai private method di screen
  Widget _buildErrorState(String message) {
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
              onPressed: () =>
                  ref.read(studentResultsProvider.notifier).refresh(),
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  // Blueprint Rule #10: empty state tetap sebagai private method di screen
  // 2 kasus: (1) filter aktif tapi kosong, (2) tidak ada hasil sama sekali
  Widget _buildEmptyState(StudentResultsState state) {
    if (state.isFiltered) {
      String emptyMessage;
      String subMessage;

      if (state.searchQuery.isNotEmpty) {
        emptyMessage = 'Tidak Ada Hasil Untuk "${state.searchQuery}"';
        subMessage = 'Coba ubah kata kunci pencarian atau reset filter';
      } else if (state.selectedSubject != 'Semua') {
        emptyMessage =
            'Tidak Ada Hasil Mata Pelajaran: ${state.selectedSubject}';
        subMessage = 'Anda belum mengerjakan ujian mata pelajaran ini';
      } else {
        emptyMessage = 'Tidak Ada Hasil ${state.selectedExamTypeName}';
        subMessage = 'Anda belum mengerjakan ujian jenis ini';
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
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.5),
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
                      .read(studentResultsProvider.notifier)
                      .updateSubjectFilter('Semua');
                  ref
                      .read(studentResultsProvider.notifier)
                      .updateExamTypeFilter('');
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

    // Tidak ada filter aktif dan memang tidak ada hasil
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.assessment_outlined,
              size: 64,
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.5),
            ),
            const SizedBox(height: AppTheme.spacingMd),
            Text(
              'Tidak Ada Hasil',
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
              'Kerjakan ujian untuk melihat hasil di sini',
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
              onPressed: () => context.go('/student/exams'),
              icon: const Icon(Icons.quiz_outlined),
              label: const Text('Lihat Ujian'),
            ),
          ],
        ),
      ),
    );
  }

  // Blueprint Rule #11: tetap pakai PopScope + _handleBack() untuk konsistensi
  void _handleBack() {
    context.go('/student/exams');
  }
}
```

- [ ] **Step 2: Verifikasi analyze seluruh folder baru**

```bash
dart analyze lib/screens/student/student_results/
```

Expected: tidak ada error atau warning baru.

- [ ] **Step 3: Commit**

```bash
git add lib/screens/student/student_results/student_results_screen.dart
git commit -m "refactor: tambah StudentResultsScreen baru dalam folder (Fase 3)"
```

---

## Task 7: Update Router & Test Manual

**Files:**
- Modify: `lib/app_router.dart` (baris 12)

- [ ] **Step 1: Update import di `app_router.dart`**

Di `lib/app_router.dart`, ubah baris 12:

```dart
// SEBELUM:
import 'screens/student/student_results_screen.dart';

// SESUDAH:
import 'screens/student/student_results/student_results_screen.dart';
```

Nama class `StudentResultsScreen` tidak berubah — tidak ada perubahan lain di router.

- [ ] **Step 2: Verifikasi analyze**

```bash
dart analyze lib/app_router.dart
```

Expected: tidak ada error atau warning baru.

- [ ] **Step 3: Hot restart app dan test manual**

Checklist:
- [ ] Halaman Hasil Ujian bisa dibuka dari navigasi
- [ ] Daftar hasil ujian termuat
- [ ] Search bar: ketik query → daftar terfilter secara real-time
- [ ] Clear button (×) di search bar muncul saat ada teks → tap → query dibersihkan
- [ ] FilterChip "Mata Pelajaran" → tap → dialog terbuka → pilih item → chip label berubah → list terfilter
- [ ] FilterChip "Jenis Ujian" → tap → dialog terbuka → pilih item → chip label berubah → list terfilter
- [ ] Checkmark muncul pada item yang sedang dipilih di dialog
- [ ] Empty state (filter aktif): muncul pesan yang sesuai + tombol "Reset Filter"
- [ ] Tombol "Reset Filter" → semua filter kembali ke Semua dan list kembali penuh
- [ ] Empty state (tidak ada data): muncul "Tidak Ada Hasil" + tombol "Lihat Ujian"
- [ ] Pull-to-refresh bekerja
- [ ] Tap result card → navigasi ke `/student/result/{id}`
- [ ] Error state muncul + tombol "Coba Lagi" trigger refresh
- [ ] Bottom navigation (mobile): currentIndex = 1 (Ujian), tab lain bisa diklik
- [ ] Back button → navigasi ke `/student/exams`

- [ ] **Step 4: Commit**

```bash
git add lib/app_router.dart
git commit -m "refactor: update router ke StudentResultsScreen folder baru (Fase 4)"
```

---

## Task 8: Hapus File Lama & Dokumentasi

**Files:**
- Delete: `lib/screens/student/student_results_screen.dart`
- Create: `docs/Fitur/Student/student_results_refactor_design.md`
- Modify: `docs/superpowers/Blueprints/refactoring-screen-blueprint.md` (tabel riwayat)

- [ ] **Step 1: Verifikasi tidak ada import yang masih pakai file lama**

```bash
dart analyze lib/
```

Jika ada error `Target of URI doesn't exist`, perbaiki import tersebut sebelum hapus. Jika analyze clean, lanjutkan.

- [ ] **Step 2: Hapus file lama**

```bash
rm lib/screens/student/student_results_screen.dart
```

- [ ] **Step 3: Verifikasi analyze setelah hapus**

```bash
dart analyze lib/
```

Expected: tidak ada error baru.

- [ ] **Step 4: Buat dokumentasi fitur**

Buat file `docs/Fitur/Student/student_results_refactor_design.md`:

```markdown
# Student Results Screen — Refactor Design

**Tanggal:** 2026-04-09
**Screen:** StudentResultsScreen
**Role:** Student

## Struktur Baru

```
lib/screens/student/student_results/
├── student_results_screen.dart       # Scaffold + dispatch body (~150 baris)
├── student_results_notifier.dart     # State + business logic (~120 baris)
└── sections/
    ├── bottom_nav_section.dart       # BottomNavigationBar currentIndex:1 (~50 baris)
    ├── result_card.dart              # Card per hasil ujian (~80 baris)
    ├── results_list_section.dart     # ListView results (~25 baris)
    └── search_filter/
        ├── search_filter_section.dart   # TextField + FilterChips (~80 baris)
        ├── subject_filter_dialog.dart   # Dialog filter mapel (~45 baris)
        └── exam_type_filter_dialog.dart # Dialog filter jenis ujian (~45 baris)
```

## Perubahan dari File Lama

- State `_results`, `_allResults`, `_examTypes`, `_subjects`, `_selectedExamTypeId`, `_selectedSubject`, `_isLoading`, `_errorMessage` → `StudentResultsState`
- `_selectedExamTypeId` (nullable `String?`) → `selectedExamTypeId` (non-nullable `String`, `''` = Semua)
- `_loadResults()` di `initState` → `StudentResultsNotifier.loadResults()` (autoDispose, parallel fetch)
- `_filterResults()` → `StudentResultsNotifier._applyFilters()` (private)
- `_buildResultCard()` → `ResultCard` di `result_card.dart`
- `_buildBottomNavigationBar()` → `BottomNavSection` di `bottom_nav_section.dart`
- `_buildSearchAndFilterSection()` → `SearchFilterSection` (menerima controller sebagai param)
- `_showSubjectFilterDialog()` → `showSubjectFilterDialog()` di `subject_filter_dialog.dart`
- `_showExamTypeFilterDialog()` → `showExamTypeFilterDialog()` di `exam_type_filter_dialog.dart`
- Error/empty state tetap private method di screen (Blueprint Rule #10)
- PopScope + _handleBack() ditambah untuk konsistensi (Blueprint Rule #11)
- `_resetFilters()` (tidak dipanggil di UI lama) → diintegrasikan ke tombol "Reset Filter" di empty state

## Provider

`studentResultsProvider` — `StateNotifierProvider.autoDispose<StudentResultsNotifier, StudentResultsState>`

## Data Flow

```
studentResultsProvider
  └── StudentResultsNotifier.loadResults()
        ├── ExamService.getStudentResults()
        ├── ExamService.getExamTypes()
        └── ExamService.getSubjects()

update*Filter() / updateSearchQuery()
  └── _applyFilters() → state.results (subset dari allResults)

StudentResultsScreen._buildBody()
  ├── SearchFilterSection (searchController, baca state, panggil notifier)
  └── ResultsListSection → ResultCard per item
```
```

- [ ] **Step 5: Update tabel riwayat di blueprint**

Di `docs/superpowers/Blueprints/refactoring-screen-blueprint.md`, tambah baris baru di tabel riwayat (setelah baris StudentCourseScreen):

```markdown
| 2026-04-09 | StudentResultsScreen | Student | `docs/Fitur/Student/student_results_refactor_design.md` |
```

- [ ] **Step 6: Commit akhir**

```bash
git add -A
git commit -m "refactor: StudentResultsScreen — pisah ke folder student_results/ (blueprint)"
```

---

## Checklist Akhir

- [ ] `dart analyze lib/` tanpa error atau warning baru
- [ ] Semua fitur screen lama berjalan di screen baru
- [ ] File lama `student_results_screen.dart` sudah dihapus
- [ ] Router mengarah ke `student_results/student_results_screen.dart`
- [ ] Dokumentasi ditulis di `docs/Fitur/Student/student_results_refactor_design.md`
- [ ] Tabel riwayat blueprint diupdate
- [ ] Semua commit sudah dibuat dengan pesan yang jelas
