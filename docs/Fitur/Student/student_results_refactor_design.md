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
