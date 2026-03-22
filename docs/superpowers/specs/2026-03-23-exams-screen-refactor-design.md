# Design Spec: Refactor ExamsScreen
**Tanggal:** 2026-03-23
**Blueprint:** `docs/superpowers/Blueprints/refactoring-screen-blueprint.md`
**Screen saat ini:** `lib/screens/teacher/exams_screen.dart` (~1090 baris)

---

## Latar Belakang

`exams_screen.dart` memenuhi kriteria refactor dari blueprint:
- File > 500 baris (1090 baris)
- Lebih dari 3 section UI (search/filter, exam list, bottom nav, exam card)
- Ada 4 dialog yang bisa berdiri sendiri
- Supabase calls langsung di dalam widget (`_loadExams`, `_loadFilterOptions`, `_loadQuestionCounts`)
- `setState()` digunakan untuk update data

---

## Struktur Folder Target

```
lib/screens/teacher/exams/
├── exams_screen.dart              # Scaffold + AppBar + susun section, ~100-150 baris
├── exams_notifier.dart            # State + business logic, ~300 baris
└── sections/
    ├── bottom_nav_section.dart    # BottomNavigationBar dengan currentIndex: 1, ~50 baris
    ├── exam_list_section.dart     # RefreshIndicator + ListView.builder, ~60 baris
    ├── exam_card.dart             # Card widget responsif per ujian, ~150 baris
    └── search_filter/             # Subfolder karena punya 4 file dialog pendukung
        ├── search_filter_section.dart      # TextField + 4 FilterChip
        ├── subject_filter_dialog.dart
        ├── class_filter_dialog.dart
        ├── status_filter_dialog.dart
        └── exam_type_filter_dialog.dart
```

> `exam_list` tidak memerlukan subfolder karena hanya memiliki 1 file pendukung (`exam_card.dart`), sesuai aturan blueprint.

---

## Komponen

### `ExamsState` (Immutable)

```dart
class ExamsState {
  final List<Map<String, dynamic>> exams;
  final List<Map<String, dynamic>> filteredExams;
  final bool isLoading;
  final String? errorMessage;       // nullable, pola tanpa ?? (bisa di-clear)
  final String searchQuery;
  final String selectedSubject;     // default: 'Semua'
  final String selectedClass;       // default: 'Semua'
  final String selectedStatus;      // default: 'Semua'
  final String selectedExamType;    // default: 'Semua'
  final List<Map<String, dynamic>> subjects;
  final List<Map<String, dynamic>> classes;
  final List<Map<String, dynamic>> statuses;
  final List<Map<String, dynamic>> examTypes;
}
```

### `ExamsNotifier`

| Method | Keterangan |
|---|---|
| `loadData()` | Load exams + filter options, panggil `_loadQuestionCounts()` setelah exams selesai |
| `_loadQuestionCounts()` | Private, iterasi exams dan fetch jumlah soal per ujian |
| `updateSearchQuery(String)` | Update `searchQuery` di state lalu panggil `_applyFilters()` |
| `updateSelectedSubject(String)` | Update `selectedSubject` lalu panggil `_applyFilters()` |
| `updateSelectedClass(String)` | Update `selectedClass` lalu panggil `_applyFilters()` |
| `updateSelectedStatus(String)` | Update `selectedStatus` lalu panggil `_applyFilters()` |
| `updateSelectedExamType(String)` | Update `selectedExamType` lalu panggil `_applyFilters()` |
| `_applyFilters()` | Private, filter `exams` → `filteredExams` berdasarkan semua kriteria aktif |
| `refresh()` | Reset state lalu panggil `loadData()` ulang |

Utility methods (`getExamStatusLabel`, `getStatusColor`) tetap di notifier sebagai static/private helpers karena bergantung pada konstanta status yang sama.

Provider: `StateNotifierProvider.autoDispose<ExamsNotifier, ExamsState>`

### `exams_screen.dart`

- `ConsumerStatefulWidget`
- `TextEditingController _searchController` dideklarasikan di screen (UI state, bukan business state)
- `initState`: init controller, tambah listener → `notifier.updateSearchQuery()`
- `dispose`: dispose controller
- `build()`: `ResponsiveLayoutWrapper`
  - **Mobile**: Scaffold dengan AppBar, body, FAB "Buat Ujian", `BottomNavSection`
  - **Web**: Scaffold dengan AppBar, body, FAB "Buat Ujian" (tanpa bottom nav)
- Body logic:
  - `state.isLoading` → `CircularProgressIndicator`
  - `state.errorMessage != null` → `_buildErrorState()`
  - `state.filteredExams.isEmpty` → `SearchFilterSection` + `_buildEmptyState()`
  - else → `SearchFilterSection` + `ExamListSection`
- `_buildErrorState()` dan `_buildEmptyState()` sebagai private method (blueprint rule 10)
- **Tidak ada** `PopScope`/`_handleBack()` — screen read-only, tidak ada unsaved data

### `sections/search_filter/search_filter_section.dart`

- `ConsumerWidget`
- Tampilkan `TextField` (search) + `SingleChildScrollView` dengan 4 `FilterChip`
- `TextField.onChanged` → `notifier.updateSearchQuery()`
- Setiap FilterChip memanggil `showDialog()` dengan dialog file yang sesuai

### `sections/search_filter/*_filter_dialog.dart` (4 file)

Masing-masing: `subject_filter_dialog.dart`, `class_filter_dialog.dart`, `status_filter_dialog.dart`, `exam_type_filter_dialog.dart`

- Setiap dialog adalah fungsi atau widget yang menerima `WidgetRef ref`
- Isi: `AlertDialog` dengan `ListView` berisi `RadioListTile`
- Saat opsi dipilih: panggil `notifier.updateSelected*()` lalu `Navigator.pop(context)`

### `sections/exam_list_section.dart`

- `ConsumerWidget`
- `RefreshIndicator` → `notifier.refresh()`
- `ListView.builder` → render `ExamCard` per item di `state.filteredExams`

### `sections/exam_card.dart`

- `ConsumerWidget` dengan parameter `exam` (Map) dan `isSmallScreen` (bool)
- Navigasi via `context.go()` / `context.push()` (tidak perlu ref untuk navigasi)
- Mempertahankan layout responsif dari implementasi lama

### `sections/bottom_nav_section.dart`

- `ConsumerWidget`
- `BottomNavigationBar` dengan `currentIndex: 1` (tab Ujian)
- Tab: Dashboard (0), Ujian (1), Profile (2)
- Navigasi via `context.go()`

---

## Alur Data

```
ExamsNotifier.loadData()
  → fetch exams dari Supabase
  → fetch subjects, classes, examTypes paralel
  → set statuses (hardcoded: Active, Draft, Scheduled)
  → _loadQuestionCounts() → update question_count per exam
  → _applyFilters() → set filteredExams

User ketik search / pilih filter
  → notifier.updateSearch* / updateSelected*()
  → _applyFilters() → update filteredExams di state
  → UI rebuild otomatis
```

---

## Error Handling

- Semua error di-catch di Notifier (sesuai blueprint rule 5)
- Error ditampilkan via `notificationProvider` (untuk non-fatal) atau di-set ke `state.errorMessage` (untuk fatal seperti gagal load awal)
- Widget hanya membaca `state.errorMessage` dan menampilkan `_buildErrorState()`

---

## Fase Implementasi

Mengikuti urutan dari blueprint:

1. **Fase 1** — Buat folder, buat `ExamsState` + `ExamsNotifier`
2. **Fase 2** — Buat sections: `BottomNavSection` → `ExamCard` → `ExamListSection` → 4 filter dialogs → `SearchFilterSection`
3. **Fase 3** — Buat `exams_screen.dart` baru di folder baru
4. **Fase 4** — Update router, test manual
5. **Fase 5** — Hapus file lama, update docs & blueprint history

---

## Checklist Selesai

- [ ] `dart analyze` tanpa error/warning baru
- [ ] Semua fitur screen lama berjalan di screen baru (search, filter, load, navigasi)
- [ ] File lama `lib/screens/teacher/exams_screen.dart` sudah dihapus
- [ ] Router mengarah ke file baru
- [ ] Dokumentasi fitur ditulis di `docs/Fitur/Teacher/exams_refactor_design.md`
- [ ] Tabel riwayat di blueprint diupdate
