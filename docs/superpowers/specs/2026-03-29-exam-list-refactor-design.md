# Design Spec: ExamListScreen Refactor
**Tanggal:** 2026-03-29
**Blueprint:** `docs/superpowers/Blueprints/refactoring-screen-blueprint.md`
**File asal:** `lib/screens/student/exam_list_screen.dart` (903 baris)

---

## Latar Belakang

`exam_list_screen.dart` memenuhi semua 5 kondisi refactor dalam blueprint:

- ✅ > 500 baris (903 baris)
- ✅ > 3 section UI berbeda (search/filter, exam list, exam card, bottom nav, empty states)
- ✅ Ada dialog (subject filter, exam type filter) yang bisa berdiri sendiri
- ✅ Business logic + Supabase calls langsung di dalam widget (setState)
- ✅ Sulit dipahami tanpa baca dari atas ke bawah

**Masalah tambahan ditemukan:**
- N+1 query: `_hasStudentCompletedExam()` dipanggil via `FutureBuilder` per exam card — query per render
- Semua state tersebar sebagai field `_ExamListScreenState` tanpa state management yang proper

---

## Struktur Folder Target

```
lib/screens/student/exam_list/
├── exam_list_screen.dart
├── exam_list_notifier.dart
└── sections/
    ├── bottom_nav_section.dart
    ├── exam_list_section.dart
    ├── exam_card.dart
    └── search_filter/
        ├── search_filter_section.dart
        ├── subject_filter_dialog.dart
        └── exam_type_filter_dialog.dart
```

> `search_filter` memerlukan subfolder karena memiliki 2 file dialog pendukung — sesuai aturan blueprint.

---

## State

```dart
class ExamListState {
  final List<Map<String, dynamic>> allExams;        // setelah filter inactive >24h
  final List<Map<String, dynamic>> filteredExams;   // setelah search + subject + examType
  final List<Map<String, dynamic>> subjects;
  final List<Map<String, dynamic>> examTypes;
  final Map<String, dynamic>? studentClass;
  final Map<String, String> completedExamResultIds; // examId → resultId (fix N+1)
  final String selectedSubject;   // default: 'Semua'
  final String selectedExamType;  // default: 'Semua'
  final String searchQuery;       // default: ''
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
}
```

**Catatan copyWith:**
- Tanpa `??` (bisa di-reset ke null): `errorMessage`, `studentClass`
- Dengan `??` (tidak boleh null): semua field lainnya

> **Penting — Konsekuensi null-passthrough `studentClass`:**
> Setiap `copyWith` yang tidak bermaksud menghapus `studentClass` **harus** menyertakan `studentClass: state.studentClass` secara eksplisit. Contoh:
> ```dart
> // ✅ BENAR — studentClass dipertahankan
> state = state.copyWith(isLoading: true, errorMessage: null, studentClass: state.studentClass);
>
> // ❌ SALAH — studentClass terhapus, menyebabkan UI flash "Belum Ada Kelas" saat refresh
> state = state.copyWith(isLoading: true, errorMessage: null);
> ```
> Aturan ini berlaku terutama di `refresh()`.

---

## Notifier

**Class:** `ExamListNotifier extends StateNotifier<ExamListState>`
**Provider:** `examListProvider` — `StateNotifierProvider.autoDispose`
**Debug prefix:** `[ExamList]` — digunakan konsisten di semua `debugPrint` di file ini

### Method Groups

#### GROUP: Inisialisasi

- `loadData()` — dipanggil di constructor. Jalankan 4 calls secara paralel via `Future.wait()`:
  1. `ExamService.getAvailableExams()`
  2. `ExamService.getSubjects()`
  3. `ExamService.getExamTypes()`
  4. `AuthService.getStudentClass()`

  `Future.wait()` melempar exception pertama jika ada future yang gagal — **semua error dari keempat calls ini bersifat fatal** (masuk ke catch block, set `errorMessage`). Satu catch block di luar sudah cukup, tidak perlu try/catch individual.

  Setelah `Future.wait()` selesai:
  1. Filter exams: sembunyikan `Inactive` yang `hoursSinceEnd > 24` → simpan ke `allExams`
  2. Batch-fetch `ExamService.getCompletedExamResultIds(examIds)` secara sequential (bergantung pada allExams). Ini **non-fatal**: wrap dalam try/catch sendiri, jika gagal fallback ke `{}` dan lanjutkan (tidak set `errorMessage`)
  3. Panggil `_applyFilters()` → set `filteredExams`

- `refresh()` — reset isLoading + errorMessage, **pertahankan** semua filter aktif dan studentClass, panggil `loadData()`:
  ```dart
  Future<void> refresh() async {
    state = state.copyWith(
      isLoading: true,
      errorMessage: null,
      studentClass: state.studentClass,  // wajib — cegah flash "Belum Ada Kelas"
    );
    await loadData();
  }
  ```

#### GROUP: Filter

- `updateSearchQuery(String)` — update `searchQuery` di state → panggil `_applyFilters()`
- `updateSelectedSubject(String)` — update `selectedSubject` → panggil `_applyFilters()`
- `updateSelectedExamType(String)` — update `selectedExamType` → panggil `_applyFilters()`
- `_applyFilters()` — private. Filter `allExams` → `filteredExams` berdasarkan kombinasi: search (title/subject name/examType name), selectedSubject, selectedExamType

#### GROUP: Helper

- `static String formatDateTime(DateTime dateTime)` — konversi UTC → WIB via `_convertUtcToWib()`, format `dd/MM/yyyy HH:mm WIB`
- `static DateTime _convertUtcToWib(DateTime utcDateTime)` — `return utcDateTime.add(const Duration(hours: 7))`. Keduanya `static` agar `formatDateTime` bisa memanggil `_convertUtcToWib` tanpa instance.

---

## Screen

**Class:** `ExamListScreen extends ConsumerStatefulWidget`

Alasan `ConsumerStatefulWidget`: `TextEditingController` (UI state) + `RefreshIndicator.onRefresh` membutuhkan `Future<void> Function()` yang mengakses `ref`.

**State screen:**
- `TextEditingController _searchController` — UI state, bukan business state

**Catatan: tidak ada `ScrollController`.**
Original menggunakan `_scrollController` tapi hanya sebagai controller pasif di `ListView` tanpa logika scroll position. Di refactor ini controller tersebut dihilangkan — `ListView.builder` tanpa explicit controller tetap berfungsi normal, dan tidak ada fungsionalitas yang hilang.

**Lifecycle:**
- `initState`: init controller, tambah listener → `notifier.updateSearchQuery(_searchController.text)`
- `dispose`: dispose controller (tidak ada ScrollController untuk di-dispose)

**build():**
- `ResponsiveLayoutWrapper`:
  - Mobile: `Scaffold` dengan `AppBar` "Daftar Ujian" + tombol refresh di AppBar, `RefreshIndicator`, `BottomNavSection`, FAB "Lihat Hasil"
  - Web: `Scaffold` dengan `AppBar` "Daftar Ujian" tanpa tombol refresh (RefreshIndicator tetap ada untuk pull-to-refresh), FAB "Lihat Hasil" (tanpa bottom nav)
- Body logic (urutan cek):
  1. `state.isLoading` → `CircularProgressIndicator`
  2. `state.errorMessage != null` → `_buildErrorState()`
  3. else → `Column`: `SearchFilterSection(searchController: _searchController)` + `Expanded(ExamListSection)` atau `_buildEmptyState(state)` jika `filteredExams.isEmpty`

**Private methods di screen (blueprint rule 10):**
- `_buildErrorState()` — icon error + teks "Terjadi Kesalahan" + tombol "Coba Lagi" → `notifier.refresh()`
- `_buildEmptyState(ExamListState state)` — 3 kasus:
  1. `state.studentClass == null` → icon `class_outlined`, judul "Belum Ada Kelas", subtitle "Anda belum ditempatkan ke kelas mana pun. Silakan hubungi administrator untuk penempatan kelas."
  2. Filter aktif (`searchQuery` tidak kosong, atau `selectedSubject != 'Semua'`, atau `selectedExamType != 'Semua'`) → icon `search_off`, judul dinamis (misal "Tidak Ada Ujian untuk "keyword""), tombol "Reset Filter" → clear semua filter via notifier
  3. Tidak ada ujian sama sekali → icon `quiz_outlined`, judul "Tidak Ada Ujian", subtitle "Belum ada ujian yang tersedia saat ini. Silakan periksa kembali nanti."

**Tidak ada `PopScope`** — screen read-only, tidak ada unsaved data. Pengecualian blueprint rule 11 yang justified (sama dengan `ExamsScreen` teacher).

---

## Sections

### `bottom_nav_section.dart`
Header file:
```dart
// FILE   : bottom_nav_section.dart
// SECTION: Bottom Navigation
// Fungsi : BottomNavigationBar dengan 4 item navigasi student
// State  : Tidak menggunakan examListProvider
```
- `ConsumerWidget`
- `BottomNavigationBar` dengan `currentIndex: 1` (tab Ujian)
- 4 item: Dashboard (0), Ujian (1), Mata Pelajaran (2), Profile (3)
- Navigasi via `context.go()`

### `exam_card.dart`
Header file:
```dart
// FILE   : exam_card.dart
// SECTION: Exam Card
// Fungsi : Card per ujian dengan status dan tombol aksi
// State  : ExamListState via examListProvider
// Methods: (read-only, tidak ada update)
```
- `ConsumerWidget`
- Constructor parameter: `final Map<String, dynamic> exam`
- Status dihitung **secara sync** dari `state.completedExamResultIds.containsKey(exam['id'])` — tidak ada `FutureBuilder` (fix N+1)
- Status logic:
  - `hasCompleted` → status "Selesai", warna hijau, icon `assessment_outlined`
  - `now.isBefore(startTime)` → status "Akan Dimulai", warna kuning, icon `schedule`
  - `now.isAfter(endTime)` → status "Telah Berakhir", warna abu, icon `check_circle_outline`
  - else → status "Sedang Berlangsung", warna biru, icon `play_circle_outline`
- `canStart = now.isAfter(startTime) && now.isBefore(endTime) && !hasCompleted`
- **Label tombol aksi:**
  - `hasCompleted` → "Lihat Hasil"
  - `canStart` → "Mulai Ujian"
  - else → tampilkan string `status` (misal "Akan Dimulai", "Telah Berakhir")
- `onPressed`:
  - `hasCompleted` → `context.go('/student/result/${state.completedExamResultIds[exam['id']]}')` — gunakan resultId dari map
  - `canStart` → `context.go('/student/exam/$examId')`
  - Selain itu → tidak ada aksi (`onPressed: null` atau handler kosong)
- Gunakan `ExamListNotifier.formatDateTime()` untuk menampilkan waktu

### `exam_list_section.dart`
Header file:
```dart
// FILE   : exam_list_section.dart
// SECTION: Exam List
// Fungsi : ListView ujian yang tersedia setelah filter
// State  : ExamListState via examListProvider
// Methods: (read-only)
```
- `ConsumerWidget`
- `ListView.builder` dari `state.filteredExams` (tanpa explicit ScrollController)
- `padding: EdgeInsets.all(AppTheme.spacingMd)`
- Render `ExamCard(exam: exam)` per item

### `search_filter/search_filter_section.dart`
Header file:
```dart
// FILE   : search_filter_section.dart
// SECTION: Search & Filter
// Fungsi : TextField pencarian dan filter chip subject/examType
// State  : ExamListState via examListProvider
// Methods: updateSearchQuery(), updateSelectedSubject(), updateSelectedExamType()
```
- `ConsumerWidget`
- Constructor parameter: `final TextEditingController searchController`
  - Pengecualian rule 3 yang justified: diperlukan untuk pre-fill TextField dan tampilkan clear button
  - Search update tetap melalui `notifier.updateSearchQuery()` — bukan callback prop
- Layout: `Column` berisi `TextField` + `SingleChildScrollView(horizontal)` dengan 2 `FilterChip`
- **Urutan chip (kiri ke kanan):** `'Mata Pelajaran: $selectedSubject'` → `'Jenis Ujian: $selectedExamType'`
- Clear button (`suffixIcon`): `searchController.clear()` → listener di screen panggil `notifier.updateSearchQuery('')`
- Setiap FilterChip panggil `showSubjectFilterDialog()` / `showExamTypeFilterDialog()`

### `search_filter/subject_filter_dialog.dart`
Header file:
```dart
// ══════════════════════════════════════════════════════════════
// FILE   : subject_filter_dialog.dart
// Fungsi : Dialog pilih mata pelajaran untuk filter exam list
// State  : ExamListState via examListProvider
// Methods: updateSelectedSubject()
// ══════════════════════════════════════════════════════════════
```
- Fungsi `showSubjectFilterDialog(BuildContext context, WidgetRef ref)`
- `AlertDialog` dengan `ListView(shrinkWrap: true)` berisi `ListTile` + trailing `Icon(Icons.check)` untuk item terpilih (parity dengan original)
- Item pertama: "Semua" dengan value `'Semua'`
- Saat dipilih: `notifier.updateSelectedSubject(value)` → `Navigator.pop(context)`

### `search_filter/exam_type_filter_dialog.dart`
Header file:
```dart
// ══════════════════════════════════════════════════════════════
// FILE   : exam_type_filter_dialog.dart
// Fungsi : Dialog pilih jenis ujian untuk filter exam list
// State  : ExamListState via examListProvider
// Methods: updateSelectedExamType()
// ══════════════════════════════════════════════════════════════
```
- Fungsi `showExamTypeFilterDialog(BuildContext context, WidgetRef ref)`
- `AlertDialog` dengan `ListView(shrinkWrap: true)` berisi `ListTile` + trailing `Icon(Icons.check)` untuk item terpilih (parity dengan original)
- Item pertama: "Semua" dengan value `'Semua'`
- Saat dipilih: `notifier.updateSelectedExamType(value)` → `Navigator.pop(context)`

---

## Fix N+1 Detail

**Sebelum:** `FutureBuilder<bool>` per card → `_hasStudentCompletedExam()` dipanggil per render, per ujian

**Sesudah:**
```dart
// Di loadData() — setelah dapat allExams:
final examIds = allExams.map((e) => e['id'] as String).toList();
final completedMap = await ExamService.getCompletedExamResultIds(examIds);
// completedMap: { 'exam-uuid-1': 'result-uuid-1', 'exam-uuid-2': 'result-uuid-2', ... }
state = state.copyWith(completedExamResultIds: completedMap);
```

`ExamService.getCompletedExamResultIds()` sudah tersedia di `exam_service.dart` (ditambahkan pada refactor StudentDashboardScreen).

---

## Alur Data

```
ExamListNotifier (constructor)
  → loadData()
    → Future.wait([getAvailableExams, getSubjects, getExamTypes, getStudentClass])
      (semua error dari Future.wait() bersifat fatal → catch → set errorMessage)
    → filter inactive >24h → allExams
    → getCompletedExamResultIds(examIds)  [non-fatal, try/catch sendiri, fallback {}]
    → _applyFilters() → filteredExams

User ketik search
  → _searchController listener → notifier.updateSearchQuery(text)
  → _applyFilters() → update filteredExams → UI rebuild

User pilih filter subject/examType
  → dialog → notifier.updateSelectedSubject/ExamType(value) → Navigator.pop()
  → _applyFilters() → update filteredExams → UI rebuild

User pull-to-refresh
  → notifier.refresh()
    → copyWith(isLoading: true, errorMessage: null, studentClass: state.studentClass)
    → loadData() → reload semua data, pertahankan filter aktif
```

---

## Error Handling

- Error load awal (dari `Future.wait()`) → set `state.errorMessage` → screen tampilkan `_buildErrorState()` dengan tombol "Coba Lagi" → `notifier.refresh()`
- Error `getCompletedExamResultIds` → non-fatal (try/catch terpisah), fallback ke `{}`, semua card tampil seolah belum dikerjakan (acceptable degraded UX)
- Error `getSubjects` atau `getExamTypes` → **fatal** (di dalam `Future.wait()`), sama seperti error `getAvailableExams` — seluruh load gagal dan `errorMessage` di-set

---

## Urutan Implementasi (sesuai blueprint)

1. **Fase 1** — Buat folder + `exam_list_notifier.dart` (State + Notifier + provider), `dart analyze`
2. **Fase 2** — Buat sections (simpel → kompleks):
   - `bottom_nav_section.dart`
   - `exam_card.dart`
   - `exam_list_section.dart`
   - `search_filter/subject_filter_dialog.dart`
   - `search_filter/exam_type_filter_dialog.dart`
   - `search_filter/search_filter_section.dart`
   - (verifikasi `dart analyze` tiap file)
3. **Fase 3** — Buat `exam_list_screen.dart`, `dart analyze`
4. **Fase 4** — Update `app_router.dart`, test manual
5. **Fase 5** — Hapus file lama, tulis feature doc, update blueprint history, commit

---

## Checklist Selesai

```
□ dart analyze tanpa error atau warning baru
□ Semua fitur screen lama berjalan di screen baru:
  □ Search berdasarkan judul, mata pelajaran, jenis ujian
  □ Filter subject dan exam type
  □ Load exams dengan filter inactive >24h
  □ Pull-to-refresh (filter dipertahankan, tidak ada UI flash "Belum Ada Kelas")
  □ Navigasi: mulai ujian, lihat hasil, bottom nav (4 tab), FAB hasil
□ N+1 query sudah dihilangkan (tidak ada FutureBuilder di exam_card)
□ ExamCard onTap navigasi ke result menggunakan resultId dari completedExamResultIds
□ Empty state cek 3 kasus (no class, filtered empty, no exams) dengan teks yang benar
□ File lama lib/screens/student/exam_list_screen.dart sudah dihapus
□ Route sudah mengarah ke lib/screens/student/exam_list/exam_list_screen.dart
□ docs/Fitur/Student/exam_list_refactor_design.md sudah dibuat
□ Tabel riwayat di refactoring-screen-blueprint.md sudah diupdate
□ Commit sudah dibuat
```
