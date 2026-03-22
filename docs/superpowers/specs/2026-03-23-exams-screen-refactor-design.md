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
  final String? errorMessage;
  final String searchQuery;
  final String selectedSubject;     // DB value: 'Semua' atau nama subject
  final String selectedClass;       // DB value: 'Semua' atau nama class
  final String selectedStatus;      // DB value: 'Semua', 'Active', 'Draft', 'Scheduled'
  final String selectedExamType;    // DB value: 'Semua' atau nama exam type
  final List<Map<String, dynamic>> subjects;
  final List<Map<String, dynamic>> classes;
  final List<Map<String, dynamic>> statuses;   // [{id: 'Active', name: 'Aktif'}, ...]
  final List<Map<String, dynamic>> examTypes;

  const ExamsState({
    this.exams = const [],
    this.filteredExams = const [],
    this.isLoading = false,
    this.errorMessage,
    this.searchQuery = '',
    this.selectedSubject = 'Semua',
    this.selectedClass = 'Semua',
    this.selectedStatus = 'Semua',
    this.selectedExamType = 'Semua',
    this.subjects = const [],
    this.classes = const [],
    this.statuses = const [],
    this.examTypes = const [],
  });

  ExamsState copyWith({
    List<Map<String, dynamic>>? exams,
    List<Map<String, dynamic>>? filteredExams,
    bool? isLoading,
    String? errorMessage,           // POLA NULL-PASSTHROUGH: null = hapus error (INTENTIONAL)
    String? searchQuery,
    String? selectedSubject,
    String? selectedClass,
    String? selectedStatus,
    String? selectedExamType,
    List<Map<String, dynamic>>? subjects,
    List<Map<String, dynamic>>? classes,
    List<Map<String, dynamic>>? statuses,
    List<Map<String, dynamic>>? examTypes,
  }) {
    return ExamsState(
      exams: exams ?? this.exams,
      filteredExams: filteredExams ?? this.filteredExams,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,             // null-passthrough: bisa di-clear
      searchQuery: searchQuery ?? this.searchQuery,
      selectedSubject: selectedSubject ?? this.selectedSubject,
      selectedClass: selectedClass ?? this.selectedClass,
      selectedStatus: selectedStatus ?? this.selectedStatus,
      selectedExamType: selectedExamType ?? this.selectedExamType,
      subjects: subjects ?? this.subjects,
      classes: classes ?? this.classes,
      statuses: statuses ?? this.statuses,
      examTypes: examTypes ?? this.examTypes,
    );
  }
}
```

> **Penting — Konsekuensi null-passthrough `errorMessage`:**
> Karena `errorMessage` menggunakan pola tanpa `??`, setiap panggilan `copyWith` yang TIDAK menyertakan `errorMessage` akan otomatis me-clear error yang ada. Aturan wajib di Notifier: **setiap `copyWith` call yang tidak bermaksud menghapus error HARUS selalu menyertakan `errorMessage: state.errorMessage`** secara eksplisit. Contoh:
> ```dart
> // ✅ BENAR — errorMessage dipertahankan
> state = state.copyWith(isLoading: false, errorMessage: state.errorMessage);
>
> // ❌ SALAH — errorMessage terhapus tanpa sengaja
> state = state.copyWith(isLoading: false);
> ```

### `ExamsNotifier`

**Klarifikasi nilai `selectedStatus`:** State menyimpan **DB value** (`'Semua'`, `'Active'`, `'Draft'`, `'Scheduled'`) — bukan display name. Ini menyederhanakan logika filter (`_applyFilters` tinggal bandingkan `exam['status'] == selectedStatus`) dan menghilangkan kebutuhan lookup reverse yang ada di original. Dialog status mengirimkan DB value (field `id` dari map statuses) ke `updateSelectedStatus()`.

| Method | Keterangan |
|---|---|
| constructor `ExamsNotifier(Ref)` | Otomatis panggil `loadData()` saat notifier dibuat (sesuai template blueprint) |
| `loadData()` | Load exams, lalu filter options (`subjects`, `classes`, `examTypes`) secara **paralel via `Future.wait`**, kemudian `_loadQuestionCounts()`, lalu `_applyFilters()` |
| `_loadQuestionCounts()` | Private, iterasi exams dan fetch jumlah soal per ujian, embed ke tiap map exam sebagai `question_count` |
| `updateSearchQuery(String)` | Update `searchQuery` di state lalu panggil `_applyFilters()` |
| `updateSelectedSubject(String)` | Update `selectedSubject` lalu panggil `_applyFilters()` |
| `updateSelectedClass(String)` | Update `selectedClass` lalu panggil `_applyFilters()` |
| `updateSelectedStatus(String)` | Update `selectedStatus` (DB value) lalu panggil `_applyFilters()` |
| `updateSelectedExamType(String)` | Update `selectedExamType` lalu panggil `_applyFilters()` |
| `_applyFilters()` | Private. Filter `exams` → `filteredExams`. Status filter: bandingkan `exam['status'] == state.selectedStatus` (langsung, karena state menyimpan DB value) |
| `refresh()` | Reset `isLoading = true`, `errorMessage = null` (via `copyWith`), pertahankan semua filter aktif, panggil `loadData()`. **Perubahan dari original**: `loadData()` juga reload filter options (subject/class/examType) — ini **intentional improvement** dari original yang hanya reload exams saat refresh |
| `static String getExamStatusLabel(String)` | Konversi DB value → label display (`Active`→`Aktif`, `Draft`→`Draft`, `Completed`→`Selesai`, `Scheduled`→`Terjadwal`) |
| `static Color getStatusColor(String)` | Kembalikan warna sesuai DB value status |
| `static String formatDateTime(String?, bool isSmallScreen)` | Format UTC datetime string ke display WIB. Compact: `'dd/MM HH:mm'`, Full: `'dd/MM/yyyy HH:mm WIB'` |
| `static DateTime _convertUtcToWib(DateTime)` | Konversi UTC → WIB (+7 jam), dipanggil oleh `formatDateTime` |

Provider: `StateNotifierProvider.autoDispose<ExamsNotifier, ExamsState>`

### `exams_screen.dart`

- `ConsumerStatefulWidget`
- `TextEditingController _searchController` dideklarasikan di screen (UI state, bukan business state)
- `initState`: init controller, tambah listener → `notifier.updateSearchQuery(_searchController.text)`
- `dispose`: dispose controller
- `build()`: `ResponsiveLayoutWrapper`
  - **Mobile**: Scaffold dengan AppBar, body, FAB "Buat Ujian", `BottomNavSection`
  - **Web**: Scaffold dengan AppBar, body, FAB "Buat Ujian" (tanpa bottom nav)
- Body logic (urutan cek):
  1. `state.isLoading` → `Center(CircularProgressIndicator)`
  2. `state.errorMessage != null` → `_buildErrorState()`
  3. `state.filteredExams.isEmpty` → Column: `SearchFilterSection` + `_buildEmptyState(state)`
  4. else → Column: `SearchFilterSection` + `Expanded(ExamListSection)`
- `_buildErrorState(context, ref, message)` — private method di screen (blueprint rule 10), tampilkan icon error + teks + tombol "Coba Lagi" → `notifier.refresh()`
- `_buildEmptyState(context, state)` — private method di screen, **dua sub-case**:
  - `state.exams.isEmpty` → icon `quiz_outlined`, teks "Belum Ada Ujian", tombol `ElevatedButton.icon` "Buat Ujian Baru" → `context.push('/teacher/exams/create')`
  - `state.exams.isNotEmpty` (ada exam tapi filter kosong) → icon `search_off`, teks "Tidak Ada Ujian Ditemukan", **tanpa tombol**
- **Tidak ada `PopScope`/`_handleBack()`** — screen ini adalah pure read-only list screen tanpa data entry, sehingga unsaved data tidak mungkin ada dan confirmation dialog tidak akan pernah berguna. Rule 11 blueprint mendorong konsistensi, namun pengecualian ini justified secara mandiri tanpa bergantung pada screen lain.

### `sections/search_filter/search_filter_section.dart`

- `ConsumerWidget` dengan **satu constructor parameter**: `final TextEditingController searchController`
  - Pengecualian rule 3 yang justified: `TextEditingController` adalah UI state murni (bukan business state). Section membutuhkannya untuk: (1) pre-fill `TextField` saat rebuild, (2) menampilkan clear button (`suffixIcon`) jika `searchController.text.isNotEmpty`.
  - Search update tetap melalui `notifier.updateSearchQuery()` — bukan callback prop.
- Layout: `Column` berisi `TextField` + `SingleChildScrollView(scrollDirection: Axis.horizontal)` dengan 4 `FilterChip`
- **Urutan chip (kiri ke kanan, sesuai original):** Subject → Class → ExamType → Status
- **Format label chip:** `'Mata Pelajaran: $selectedSubject'`, `'Kelas: $selectedClass'`, `'Jenis Ujian: $selectedExamType'`, `'Status: $displayName'`
  - Untuk Status, label menggunakan display name (ambil dari `statuses.firstWhere((s) => s['id'] == selectedStatus)['name']` atau fallback ke DB value jika tidak ditemukan)
- Setiap FilterChip memanggil `showDialog()` dengan dialog file yang sesuai
- Clear button (`suffixIcon`): `searchController.clear()` → listener di screen akan panggil `notifier.updateSearchQuery('')`

### `sections/search_filter/*_filter_dialog.dart` (4 file)

`subject_filter_dialog.dart`, `class_filter_dialog.dart`, `status_filter_dialog.dart`, `exam_type_filter_dialog.dart`

- Masing-masing diekspos sebagai fungsi `showXxxFilterDialog(BuildContext context, WidgetRef ref)` (dipanggil dari section via `showDialog`)
- Isi: `AlertDialog` dengan `ListView(shrinkWrap: true)` berisi `RadioListTile`
- Item pertama selalu "Semua" dengan value `'Semua'`
- `status_filter_dialog.dart`: gunakan `status['id']` (DB value) sebagai `value` di RadioListTile, tampilkan `status['name']` (display name) sebagai label
- Saat opsi dipilih: panggil `notifier.updateSelected*()` dengan **DB value** lalu `Navigator.pop(context)`

### `sections/exam_list_section.dart`

- `ConsumerWidget`
- `RefreshIndicator` → `notifier.refresh()`
- `ListView.builder` menggunakan `padding: EdgeInsets.all(AppTheme.spacingMd)`
- Hitung `isSmallScreen` dari `MediaQuery.of(context).size.width < 400` (threshold sesuai original)
- Render `ExamCard(exam: exam, isSmallScreen: isSmallScreen)` per item di `state.filteredExams`

### `sections/exam_card.dart`

- Widget dengan dua constructor parameter:
  - `final Map<String, dynamic> exam` — data ujian (sudah termasuk `question_count` yang diembed oleh notifier)
  - `final bool isSmallScreen`
  - **Tidak ada parameter `index`** — tidak dibutuhkan, data sudah final dari notifier
- Layout card (`Column` di dalam `InkWell`):
  1. **Row 1**: judul (Expanded) + status badge (Container dengan border)
  2. **Deskripsi** (opsional): hanya tampil jika `exam['description'] != null && exam['description'].toString().isNotEmpty`
  3. **Row 2**: icon buku + nama subject + icon orang + `'$className (Kelas $gradeLevel)'` — `gradeLevel` diambil dari `exam['classes']?['grade_level']`
  4. **Row 3 (RESPONSIF)**:
     - `isSmallScreen` → `Column` dengan 2 sub-row: (examType + questionCount) dan (schedule)
     - Bukan `isSmallScreen` → `Row` dengan Spacer: examType + questionCount + schedule (kanan)
  5. **Row 4**: tombol "Monitor" (`OutlinedButton.icon`) + tombol "Edit" (`OutlinedButton.icon`)
- Tiga interaction points:
  1. `InkWell.onTap` → `context.go('/teacher/exams/$examId')` (detail)
  2. Tombol "Monitor" → `context.go('/teacher/exams/$examId/monitor')`
  3. Tombol "Edit" → `context.push('/teacher/exams/$examId/edit')`
- Gunakan static methods notifier: `ExamsNotifier.formatDateTime(...)`, `ExamsNotifier.getExamStatusLabel(...)`, `ExamsNotifier.getStatusColor(...)`

### `sections/bottom_nav_section.dart`

- `ConsumerWidget`
- `BottomNavigationBar` dengan `currentIndex: 1` (tab Ujian)
- Tab: Dashboard (0), Ujian (1), Profile (2)
- Navigasi via `context.go()`

---

## Alur Data

```
ExamsNotifier (constructor)
  → loadData()
    → fetch exams dari Supabase (filter by created_by = userId, order by created_at desc)
    → Future.wait([fetch subjects, fetch classes, fetch examTypes])
    → set statuses (hardcoded: [{id:'Semua'}, {id:'Active',name:'Aktif'}, {id:'Draft',...}, {id:'Scheduled',...}])
    → _loadQuestionCounts() → embed question_count ke tiap exam map
    → _applyFilters() → set filteredExams

User ketik search
  → _searchController listener → notifier.updateSearchQuery(text)
  → _applyFilters() → update filteredExams → UI rebuild

User pilih filter
  → dialog → notifier.updateSelected*(dbValue)
  → _applyFilters() → update filteredExams → UI rebuild

User pull-to-refresh
  → notifier.refresh() → pertahankan filter → loadData() → reload semua data
```

---

## Error Handling

- Semua error di-catch di Notifier (blueprint rule 5)
- Error load awal (exams) → set `state.errorMessage` → screen tampilkan `_buildErrorState()` dengan tombol "Coba Lagi" → `notifier.refresh()`
- Error load question counts → non-fatal, hanya `debugPrint('[ExamsScreen] ERROR loadQuestionCounts: $e')`, tampilkan 0 soal
- Error load filter options → non-fatal, `debugPrint`, filter options tetap kosong (tidak crash)

---

## Fase Implementasi

1. **Fase 1** — Buat folder, buat `ExamsState` + `ExamsNotifier` + provider, `dart analyze`
2. **Fase 2** — Buat sections (simpel → kompleks):
   - `BottomNavSection`
   - `ExamCard`
   - `ExamListSection`
   - 4 filter dialogs
   - `SearchFilterSection`
   - (verifikasi `dart analyze` tiap file)
3. **Fase 3** — Buat `exams_screen.dart` baru di folder baru, `dart analyze`
4. **Fase 4** — Update `app_router.dart`, test manual sesuai checklist blueprint
5. **Fase 5** — Hapus file lama, tulis feature doc, update blueprint history

---

## Checklist Selesai

- [ ] `dart analyze` tanpa error/warning baru
- [ ] Semua fitur berjalan: search, 4 filter, load, navigasi (detail/monitor/edit), refresh
- [ ] File lama `lib/screens/teacher/exams_screen.dart` sudah dihapus
- [ ] Router mengarah ke `lib/screens/teacher/exams/exams_screen.dart`
- [ ] Feature doc ditulis di `docs/Fitur/Teacher/exams_refactor_design.md`
- [ ] Tabel riwayat di `refactoring-screen-blueprint.md` diupdate dengan baris: `ExamsScreen | Teacher | docs/Fitur/Teacher/exams_refactor_design.md`
