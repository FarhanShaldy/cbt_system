# StudentResultsScreen Refactor — Design Spec

**Tanggal:** 2026-04-09
**Screen:** `StudentResultsScreen`
**Role:** Student
**File lama:** `lib/screens/student/student_results_screen.dart` (689 baris)
**Blueprint:** `docs/superpowers/Blueprints/refactoring-screen-blueprint.md`
**Branch:** `refactor/student-results-screen`

---

## Tujuan

Refactor `student_results_screen.dart` (689 baris, monolitik) ke struktur folder
`student_results/` dengan Notifier terpisah dan sections mandiri — mengikuti
refactoring-screen-blueprint dan pola yang sudah ada di `exam_list/`.

---

## Struktur Folder Target

```
lib/screens/student/student_results/
├── student_results_notifier.dart        # State + business logic (~150 baris)
├── student_results_screen.dart          # Scaffold + dispatch body (~100 baris)
└── sections/
    ├── bottom_nav_section.dart          # BottomNavigationBar currentIndex:1 (~50 baris)
    ├── result_card.dart                 # Card per hasil ujian (~100 baris)
    ├── results_list_section.dart        # ListView hasil ujian (~30 baris)
    └── search_filter/
        ├── search_filter_section.dart   # TextField + FilterChips (~80 baris)
        ├── subject_filter_dialog.dart   # Dialog pilih mata pelajaran (~50 baris)
        └── exam_type_filter_dialog.dart # Dialog pilih jenis ujian (~50 baris)
```

---

## State

```dart
class StudentResultsState {
  final List<Map<String, dynamic>> allResults;     // semua hasil dari DB (tidak berubah saat filter)
  final List<Map<String, dynamic>> results;        // hasil setelah filter (yang ditampilkan)
  final List<Map<String, dynamic>> examTypes;      // untuk dropdown filter
  final List<Map<String, dynamic>> subjects;       // untuk dropdown filter
  final String selectedSubject;                    // default: 'Semua'
  final String? selectedExamTypeId;                // null = semua jenis
  final String searchQuery;                        // default: ''
  final bool isLoading;
  final String? errorMessage;
}
```

**Getter di state:**
- `selectedExamTypeName` — lookup nama exam type dari `examTypes` berdasarkan `selectedExamTypeId`. Return `'Semua'` jika null.

---

## Notifier

**Provider:** `StateNotifierProvider.autoDispose<StudentResultsNotifier, StudentResultsState>`

**Method groups:**

### GROUP: Inisialisasi
- `loadResults()` — parallel fetch via `Future.wait`: `ExamService.getStudentResults()`, `ExamService.getExamTypes()`, `ExamService.getSubjects()`. Set `allResults`, `results`, `examTypes`, `subjects`. Error → `notificationProvider.showError()`.
- `refresh()` — re-call `loadResults()`

### GROUP: Filter
- `updateSearchQuery(String query)` — update `searchQuery`, panggil `_applyFilters()`
- `updateSubjectFilter(String subject)` — update `selectedSubject`, panggil `_applyFilters()`
- `updateExamTypeFilter(String? id)` — update `selectedExamTypeId`, panggil `_applyFilters()`
- `_applyFilters()` — private, hitung `results` dari `allResults` berdasarkan `searchQuery`, `selectedSubject`, `selectedExamTypeId`

**Filter logic (dipindah dari `_filterResults()` file lama):**
```
matchesSearch  = query kosong ATAU title/subjectName/examTypeName mengandung query
matchesSubject = selectedSubject == 'Semua' ATAU result['subject_name'] == selectedSubject
matchesType    = selectedExamTypeId == null ATAU result['exam_type_id'] == selectedExamTypeId
tampilkan jika: matchesSearch AND matchesSubject AND matchesType
```

---

## Sections

### `search_filter_section.dart` — `ConsumerStatefulWidget`
- Punya `TextEditingController` sendiri (dispose di `deactivate`)
- `TextField.onChanged` → `notifier.updateSearchQuery(value)`
- FilterChip "Mata Pelajaran: {state.selectedSubject}" → tap → `showSubjectFilterDialog(context, ref)`
- FilterChip "Jenis Ujian: {state.selectedExamTypeName}" → tap → `showExamTypeFilterDialog(context, ref)`

### `subject_filter_dialog.dart` — fungsi top-level `showSubjectFilterDialog(BuildContext, WidgetRef)`
- Tampilkan: "Semua" + semua item dari `state.subjects`
- Tap item → `notifier.updateSubjectFilter(name)` → `Navigator.pop()`
- Checkmark (Icons.check) pada item yang sedang dipilih

### `exam_type_filter_dialog.dart` — fungsi top-level `showExamTypeFilterDialog(BuildContext, WidgetRef)`
- Tampilkan: "Semua" + semua item dari `state.examTypes`
- Tap item → `notifier.updateExamTypeFilter(id)` → `Navigator.pop()`
- Checkmark pada item yang sedang dipilih

### `result_card.dart` — `StatelessWidget`
- Constructor: `final Map<String, dynamic> result`
- Tampilkan: judul ujian, subject name, tanggal (format WIB), score percentage, progress bar
- Warna score: ≥80 → hijau (`materialGreen`), ≥60 → kuning (`accentYellowOrange`), <60 → merah (`materialRed`)
- Tap → `context.go('/student/result/${result['id']}')`
- Helper `_formatDate()` dan `_convertUtcToWib()` sebagai private method di file ini

### `results_list_section.dart` — `ConsumerWidget`
- Baca `state.results` dari `studentResultsProvider`
- `ListView.builder` → render `ResultCard` per item
- Padding: `EdgeInsets.all(AppTheme.spacingMd)`

### `bottom_nav_section.dart` — `ConsumerWidget`
- `currentIndex: 1` (tab Ujian)
- 4 item: Dashboard (0), Ujian (1), Mata Pelajaran (2), Profile (3)
- Navigasi via `context.go()`

---

## Screen

**`student_results_screen.dart`** — `ConsumerWidget`

- Tidak perlu `ConsumerStatefulWidget` — tidak ada local state
- Mobile layout: `Scaffold` + `AppBar` (back → `/student/exams`, profile icon) + `RefreshIndicator` + `BottomNavSection`
- Web layout: sama tapi tanpa back button di AppBar dan tanpa `BottomNavSection`
- `_buildBody()` — dispatcher: loading → error → `Column([SearchFilterSection, Expanded(ResultsListSection)])`
- `_buildErrorState()` dan `_buildEmptyState()` tetap private method di screen (Blueprint Rule #10)
- `PopScope` + `_handleBack()` untuk konsistensi (Blueprint Rule #11)

**Empty state (smart):**
- Jika tidak ada filter aktif: "Tidak Ada Hasil" + "Kerjakan ujian untuk melihat hasil di sini" + tombol "Lihat Ujian"
- Jika filter aktif: pesan dinamis sesuai filter yang aktif (search/subject/examType)
- Logika empty state tetap di screen (Blueprint Rule #10)

---

## Router

Di `lib/app_router.dart`, ubah import:
```dart
// SEBELUM:
import 'screens/student/student_results_screen.dart';
// SESUDAH:
import 'screens/student/student_results/student_results_screen.dart';
```
Nama class `StudentResultsScreen` tidak berubah — tidak ada perubahan lain di router.

---

## File Map

| Action | Path |
|--------|------|
| Create | `lib/screens/student/student_results/student_results_notifier.dart` |
| Create | `lib/screens/student/student_results/sections/bottom_nav_section.dart` |
| Create | `lib/screens/student/student_results/sections/result_card.dart` |
| Create | `lib/screens/student/student_results/sections/results_list_section.dart` |
| Create | `lib/screens/student/student_results/sections/search_filter/search_filter_section.dart` |
| Create | `lib/screens/student/student_results/sections/search_filter/subject_filter_dialog.dart` |
| Create | `lib/screens/student/student_results/sections/search_filter/exam_type_filter_dialog.dart` |
| Create | `lib/screens/student/student_results/student_results_screen.dart` |
| Modify | `lib/app_router.dart` |
| Delete | `lib/screens/student/student_results_screen.dart` |

---

## Checklist Akhir

- [ ] `dart analyze lib/` tanpa error atau warning baru
- [ ] Semua fitur screen lama berjalan di screen baru
- [ ] Filter search, subject, dan exam type berfungsi
- [ ] Pull-to-refresh berfungsi
- [ ] Tap result card → navigasi ke `/student/result/{id}`
- [ ] Bottom navigation (mobile) berfungsi
- [ ] Empty state (normal & filtered) muncul dengan benar
- [ ] Error state + tombol "Coba Lagi" berfungsi
- [ ] File lama `student_results_screen.dart` sudah dihapus
- [ ] Router mengarah ke file baru
- [ ] Dokumentasi fitur di `docs/Fitur/Student/`
- [ ] Tabel riwayat blueprint diupdate
