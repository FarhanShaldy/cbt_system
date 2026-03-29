# Design Spec: StudentDashboardScreen Refactor
**Tanggal:** 2026-03-29
**Blueprint:** `docs/superpowers/Blueprints/refactoring-screen-blueprint.md`
**File asal:** `lib/screens/student/student_dashboard_screen.dart` (922 baris)

---

## Latar Belakang

`StudentDashboardScreen` adalah halaman utama siswa yang menampilkan ujian tersedia, statistik cepat, dan hasil terkini. File saat ini memenuhi semua 5 kondisi refactor dalam blueprint:

- ✅ > 500 baris (922 baris)
- ✅ > 3 section UI berbeda (welcome, stats, exams, results, bottom nav)
- ✅ Ada widget card yang bisa berdiri sendiri
- ✅ Business logic + Supabase calls langsung di widget
- ✅ Sulit dipahami tanpa baca dari atas ke bawah

**Masalah tambahan ditemukan:**
- N+1 query: `_hasStudentCompletedExam()` dipanggil via `FutureBuilder` per exam card
- Dead code: `_loadStudentClassInfo()` tidak pernah dipanggil

---

## Struktur Folder Target

```
lib/screens/student/dashboard/
├── dashboard_screen.dart
├── dashboard_notifier.dart
└── sections/
    ├── welcome_section.dart
    ├── quick_stats_section.dart
    ├── bottom_nav_section.dart
    ├── available_exams/
    │   ├── available_exams_section.dart
    │   └── exam_card.dart
    └── recent_results/
        ├── recent_results_section.dart
        └── result_card.dart
```

---

## State

```dart
class DashboardState {
  final List<Map<String, dynamic>> availableExams;
  final List<Map<String, dynamic>> recentResults;
  final Map<String, dynamic>? studentClass;
  final Map<String, dynamic>? studentProgress;
  final Map<String, String> completedExamResultIds;  // fix N+1 — examId → resultId
  final bool isLoading;
  final String? errorMessage;

  const DashboardState({
    this.availableExams = const [],
    this.recentResults = const [],
    this.studentClass,
    this.studentProgress,
    this.completedExamResultIds = const {},
    this.isLoading = false,
    this.errorMessage,
  });
}
```

**Catatan copyWith:**
- `availableExams`, `recentResults`, `completedExamResultIds`, `isLoading` → gunakan `?? this.field` (tidak boleh di-reset ke null)
- `studentClass`, `studentProgress`, `errorMessage` → tanpa `??` agar bisa di-reset ke `null`

---

## Notifier

**Class:** `DashboardNotifier extends StateNotifier<DashboardState>`
**Provider:** `dashboardProvider` — `StateNotifierProvider.autoDispose`

### Method Groups

#### GROUP: Inisialisasi
- `loadDashboardData()` — dipanggil di constructor. Jalankan 4 service calls secara paralel via `Future.wait()`:
  1. `ExamService.getAvailableExams()` → filter status `scheduled` / `active`
  2. `ExamService.getRecentStudentResults()`
  3. `AuthService.getStudentClass()`
  4. `ExamService.getStudentProgress()`

  `Future.wait()` melempar exception pertama jika ada future yang gagal — satu catch block di luar sudah cukup, tidak perlu try/catch individual per future.

  Setelah `await Future.wait()` selesai dan `filteredExams` tersedia, lakukan batch-fetch **secara sequential** (bukan bagian dari `Future.wait()` yang sama, karena bergantung pada output `availableExams`): panggil `ExamService.getCompletedExamResultIds(examIds)` → simpan ke `completedExamResultIds` (Map examId → resultId). Jika batch-fetch ini gagal, `completedExamResultIds` fallback ke `{}` — semua exam card tampil seolah belum dikerjakan, ini acceptable degraded UX (bukan crash).

  > **Catatan:** `ExamService.getCompletedExamResultIds(List<String> examIds)` perlu ditambahkan ke `exam_service.dart`. Method ini mengembalikan `Map<String, String>` (examId → resultId) dengan 1 query `WHERE exam_id IN (...)`.

#### GROUP: Helper
- `getAverageScoreColor()` — kembalikan `Color` berdasarkan nilai rata-rata (≥80 hijau, ≥75 kuning, <75 merah)
- `getUserClass()` — kembalikan nama kelas dari `studentClass`
- `formatDate(String dateString)` — parse + konversi UTC→WIB (add 7 jam) + format `dd/MM/yyyy`
- `getGreeting(DateTime dt)` — kembalikan sapaan berdasarkan jam. Menerima local `DateTime` (bukan UTC) — panggil dengan `DateTime.now()`

---

## Screen

**Class:** `DashboardScreen extends ConsumerStatefulWidget`

Alasan `ConsumerStatefulWidget` (bukan `ConsumerWidget`): `RefreshIndicator.onRefresh` membutuhkan `Future<void> Function()`, sehingga perlu akses ke `ref` di dalam callback — lebih bersih dengan `ConsumerStatefulWidget`.

**Isi:**
- `PopScope` dengan `_handleBack()` — konsisten dengan blueprint aturan #11
- `Scaffold` dengan `AppBar` "Dashboard Siswa" + tombol notifikasi
- `body`: `RefreshIndicator` → `_buildBody()` yang switch antara loading / error / content
- `_buildBody()` susun: `WelcomeSection`, `QuickStatsSection`, `AvailableExamsSection`, `RecentResultsSection`
- `bottomNavigationBar: const BottomNavSection()` (mobile) / tidak ada (web)
- `_buildErrorState()` dan loading state sebagai private method di screen (blueprint aturan #10)
- Dua layout (mobile + web) via `ResponsiveLayoutWrapper` — sama seperti implementasi asal

---

## Sections

### `welcome_section.dart`
- Baca `state.studentClass` → tampilkan nama kelas
- Baca `authProviderProvider` → tampilkan nama siswa
- Hitung greeting dari `notifier.getGreeting(DateTime.now())`
- Gradient card biru (sama seperti sekarang)

### `quick_stats_section.dart`
- 4 stat card: Ujian Aktif, Akan Datang, Dikerjakan, Rata-rata Nilai
- Hitung `activeExams` dan `upcomingExams` dari `state.availableExams` (filter by status)
- `getAverageScoreColor()` dipanggil dari notifier

### `available_exams/available_exams_section.dart`
- Header "Ujian Tersedia" + badge count / "Lihat Semua" button
- Scroll container (maxHeight 280 jika > 3 ujian)
- List `ExamCard` widgets
- Empty state inline jika `availableExams.isEmpty` — cek `state.studentClass != null`:
  - `hasClass = true`: icon `Icons.quiz_outlined`, teks "Tidak Ada Ujian"
  - `hasClass = false`: icon `Icons.class_outlined`, teks "Belum Ada Kelas"

### `available_exams/exam_card.dart`
- Terima `exam` sebagai parameter constructor (data map)
- Status dihitung **secara sync** dari `state.completedExamResultIds.containsKey(exam['id'])`
- `onTap`:
  - Jika completed → `context.go('/student/result/${state.completedExamResultIds[exam['id']]}')` — gunakan resultId dari map
  - Jika `canStart` → `context.go('/student/exam/$examId')`
  - Jika tidak keduanya → tidak ada aksi
- Tidak ada `FutureBuilder` (fix N+1)

### `recent_results/recent_results_section.dart`
- Header "Hasil Terkini" + badge count / "Lihat Semua" button
- Scroll container (maxHeight 280 jika > 3 hasil)
- List `ResultCard` widgets
- Empty state inline jika `recentResults.isEmpty`: icon `Icons.assessment_outlined`, teks "Belum Ada Hasil", subtitle "Kerjakan ujian untuk melihat hasil di sini"

### `recent_results/result_card.dart`
- Terima `result` sebagai parameter constructor
- Tampilkan: judul ujian, tanggal dikerjakan (via `notifier.formatDate()`), skor + progress bar
- Warna skor: ≥80 hijau, ≥60 kuning, <60 merah

### `bottom_nav_section.dart`
- 4 item: Dashboard (index 0), Ujian, Mata Pelajaran, Profile
- `currentIndex: 0` (sudah di dashboard)
- Navigasi via `context.go()`

---

## Fix N+1 Detail

**Sebelum:** `FutureBuilder` per card → N query per render (1 query per ujian per build)

**Sesudah:**
```dart
// Di loadDashboardData() — setelah dapat filteredExams:
final examIds = filteredExams.map((e) => e['id'] as String).toList();
final completedMap = await ExamService.getCompletedExamResultIds(examIds);
// completedMap: { 'exam-uuid-1': 'result-uuid-1', 'exam-uuid-2': 'result-uuid-2', ... }
state = state.copyWith(completedExamResultIds: completedMap);
```

`ExamService.getCompletedExamResultIds(List<String> examIds)` → `Future<Map<String, String>>`:
- 1 query dengan `WHERE exam_id IN (...)`
- Return: Map examId → resultId (student_results.id)
- Method ini perlu ditambahkan ke `exam_service.dart` sebagai bagian dari fase implementasi ini

---

## Urutan Implementasi (sesuai blueprint)

1. **Fase 1** — Buat folder + `dashboard_notifier.dart` (State + Notifier + provider)
2. **Fase 2** — Buat sections: `welcome` → `quick_stats` → `bottom_nav` → `available_exams/exam_card` → `available_exams/available_exams_section` → `recent_results/result_card` → `recent_results/recent_results_section`
3. **Fase 3** — Buat `dashboard_screen.dart`
4. **Fase 4** — Update `app_router.dart`, test manual
5. **Fase 5** — Hapus file lama, update blueprint riwayat, commit

---

## Checklist Selesai

```
□ dart analyze tanpa error atau warning baru
□ Semua fitur screen lama berjalan di screen baru
□ N+1 query sudah dihilangkan (tidak ada FutureBuilder di exam_card)
□ ExamService.getCompletedExamResultIds() sudah ditambahkan ke exam_service.dart
□ Dead code _loadStudentClassInfo() tidak ada di kode baru
□ ExamCard onTap navigasi ke result menggunakan resultId dari completedExamResultIds
□ Empty state available_exams cek hasClass (icon & teks berbeda)
□ Empty state recent_results tampilkan subtitle
□ File lama student_dashboard_screen.dart sudah dihapus
□ Route sudah mengarah ke file baru (lib/screens/student/dashboard/dashboard_screen.dart)
□ docs/Fitur/Student/student_dashboard_refactor_design.md sudah dibuat
□ Tabel riwayat di blueprint sudah diupdate (tambah baris StudentDashboardScreen)
□ Commit sudah dibuat
```
