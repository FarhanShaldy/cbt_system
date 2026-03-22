# Exam Monitor Screen — Refactor Design

**Tanggal:** 2026-03-23
**Screen:** `ExamMonitorScreen`
**Role:** Teacher
**Blueprint:** `docs/superpowers/Blueprints/refactoring-screen-blueprint.md`
**File Lama:** `lib/screens/teacher/exam_monitor_screen.dart`

---

## Latar Belakang

`exam_monitor_screen.dart` memenuhi semua 5 kriteria refactor dari blueprint:

- File 871 baris (> 500)
- 4 section UI berbeda (exam header, tab aktif, tab selesai, tab semua)
- Dialog inline di `_endStudentSession()`
- Supabase calls langsung di dalam `ConsumerStatefulWidget`
- Timer.periodic leak — objek `Timer` tidak pernah disimpan ke field, sehingga tidak bisa di-cancel saat widget di-dispose

---

## Keputusan Desain

| Aspek | Keputusan | Alasan |
|---|---|---|
| Polling vs Realtime | Tetap polling `Timer.periodic(5s)` | Scope refactor adalah struktur kode, bukan fitur baru. Realtime = task terpisah |
| Format utilities | Di Notifier (`formatDateTime`, `formatDuration`) | Konsisten dengan blueprint: semua logic non-UI di notifier |
| Kalkulasi durasi sesi | Di Notifier (`getSessionDurationSeconds`) | Bukan kalkulasi display murni — bergantung pada parsing timezone yang sama dengan `formatDateTime` |
| Provider type | `autoDispose.family<ExamMonitorNotifier, ExamMonitorState, String>` | `autoDispose` agar state bersih saat keluar; `.family` karena notifier butuh `examId` |
| Screen type | `ConsumerStatefulWidget` | `TabController` butuh `SingleTickerProviderStateMixin` |

---

## Struktur Folder Target

```
lib/screens/teacher/exam_monitor/
├── exam_monitor_screen.dart            # ~150 baris
├── exam_monitor_notifier.dart          # ~280 baris
└── sections/
    ├── exam_header_section.dart        # ~80 baris
    ├── active_sessions_section.dart    # ~50 baris
    ├── completed_sessions_section.dart # ~50 baris
    ├── all_sessions_section.dart       # ~50 baris
    └── session_cards/
        ├── active_session_card.dart    # ~90 baris
        ├── completed_session_card.dart # ~80 baris
        └── end_session_dialog.dart     # ~50 baris
```

`session_cards/` adalah ekstensi yang disengaja dari aturan subfolder blueprint. Aturan blueprint menyatakan subfolder dibuat untuk *section kompleks dengan file pendukungnya sendiri*. Di sini, tiga card/dialog (`active_session_card`, `completed_session_card`, `end_session_dialog`) adalah komponen bersama yang dipakai oleh lebih dari satu section (`all_sessions_section` memakai keduanya). Menempatkan file-file ini di `session_cards/` adalah keputusan pragmatis untuk menghindari duplikasi, dan lebih tepat daripada memaksakan tiap section punya subfolder sendiri untuk komponen yang di-share.

---

## State

```dart
class ExamMonitorState {
  final Map<String, dynamic>? exam;
  final List<Map<String, dynamic>> activeSessions;
  final List<Map<String, dynamic>> completedSessions;
  final List<Map<String, dynamic>> allSessions;
  final bool isLoading;
  final String? errorMessage;

  const ExamMonitorState({
    this.exam,
    this.activeSessions = const [],
    this.completedSessions = const [],
    this.allSessions = const [],
    this.isLoading = false,
    this.errorMessage,
  });

  ExamMonitorState copyWith({
    Map<String, dynamic>? exam,
    List<Map<String, dynamic>>? activeSessions,
    List<Map<String, dynamic>>? completedSessions,
    List<Map<String, dynamic>>? allSessions,
    bool? isLoading,
    String? errorMessage,
    bool clearExam = false,
    bool clearError = false,
  }) {
    return ExamMonitorState(
      exam: clearExam ? null : (exam ?? this.exam),
      activeSessions: activeSessions ?? this.activeSessions,
      completedSessions: completedSessions ?? this.completedSessions,
      allSessions: allSessions ?? this.allSessions,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}
```

**Catatan null-passthrough:**
- `exam` dan `errorMessage` adalah field nullable yang bisa di-clear. Karena `copyWith` tidak bisa membedakan "tidak dikirim" vs "dikirim null" untuk tipe `T?`, digunakan flag boolean `clearExam` dan `clearError`. Passing `clearError: true` akan set `errorMessage` ke `null`; tanpa flag, nilai lama dipertahankan.
- `activeSessions`, `completedSessions`, `allSessions`, `isLoading` selalu menggunakan `?? this.field` — tidak boleh null.

---

## Notifier

**Provider:**
```dart
final examMonitorProvider = StateNotifierProvider.autoDispose
    .family<ExamMonitorNotifier, ExamMonitorState, String>(
  (ref, examId) => ExamMonitorNotifier(ref, examId),
);
```

**Method Groups:**

| Group | Methods | Keterangan |
|---|---|---|
| Inisialisasi | `loadExamData()` | Fetch exam + sessions dari Supabase; enrich tiap sesi dengan user data dan normalisasi `student_results` (list → `Map?`) |
| Aksi | `endStudentSession(sessionId)` | Update status sesi ke Completed |
| Utilities | `formatDateTime(String?)` | Format datetime WIB untuk display |
| Utilities | `formatDuration(dynamic)` | Format detik → string `Xj Ym Zd` |
| Utilities | `getSessionDurationSeconds(session)` | Hitung durasi sesi aktif dari `start_time` hingga sekarang |

**Timer management (fix leak):**
```dart
Timer? _pollingTimer;

ExamMonitorNotifier(this._ref, this._examId) : super(const ExamMonitorState()) {
  loadExamData();
  _pollingTimer = Timer.periodic(const Duration(seconds: 5), (_) {
    if (mounted) loadExamData();
  });
}

@override
void dispose() {
  _pollingTimer?.cancel();
  super.dispose();
}
```

---

## Screen

`ExamMonitorScreen` tetap `ConsumerStatefulWidget` karena `TabController` butuh `SingleTickerProviderStateMixin`.

**Tanggung jawab screen:**
- Init dan dispose `TabController`
- Susun `AppBar` + `TabBar` + `TabBarView`
- Pasang `PopScope` (Rule 11: konsistensi)
- `_handleBack()` — langsung `context.pop()` tanpa dialog (screen read-mostly, tidak ada unsaved data)
- `_buildErrorState()` — private method (Rule 10)
- `_buildEmptyState()` — tidak ada di screen; tiap section tab menangani empty state-nya sendiri

**Tidak ada:**
- `_handleSubmit()` — bukan form screen
- `setState()` — semua state di notifier
- Supabase calls

---

## Sections

### `exam_header_section.dart`
Menampilkan info ujian (judul, mata pelajaran, kelas, status aktif/tidak) dan 3 stat cards (Total Peserta, Sedang Mengerjakan, Selesai). Butuh `examId` via constructor untuk akses `.family` provider.

> **Catatan Rule 3:** Passing `examId` via constructor ke section **bukan** prop drilling state. `examId` adalah routing key (identifier statis dari URL), bukan bagian dari `ExamMonitorState`. Ini adalah pola standar untuk `.family` provider di project ini — konsisten dengan cara `TeacherExamDetailScreen` dan screen lain meneruskan `examId` ke section-nya.

### `active_sessions_section.dart`
`ListView.builder` yang render `ActiveSessionCard` dari `state.activeSessions`. Tampilkan pesan empty state sederhana jika list kosong.

### `completed_sessions_section.dart`
`ListView.builder` yang render `CompletedSessionCard` dari `state.completedSessions`. Tampilkan pesan empty state sederhana jika list kosong.

### `all_sessions_section.dart`
`ListView.builder` dari `state.allSessions`. Render `ActiveSessionCard` jika status `'In Progress'`, `CompletedSessionCard` untuk status lainnya.

### `session_cards/active_session_card.dart`
Card untuk sesi aktif. Menampilkan nama siswa, durasi (via `notifier.getSessionDurationSeconds`), nomor soal, sisa waktu. Tombol "Akhiri Sesi" membuka `EndSessionDialog`.

### `session_cards/completed_session_card.dart`
Card untuk sesi selesai. Menampilkan nama siswa, waktu mulai/selesai, persentase nilai. Card hanya membaca field yang sudah dinormalisasi dari state — tidak ada type-checking atau parsing di sini.

> **Catatan Rule 2:** Normalisasi `student_results` (handle list vs object dari API Supabase) dilakukan di Notifier dalam `loadExamData()`, saat sesi di-loop untuk enrich user data. Setelah normalisasi, `student_results` di state selalu berupa `Map<String, dynamic>?` (bukan list), sehingga card tidak perlu melakukan parsing apapun.

### `session_cards/end_session_dialog.dart`
Dialog konfirmasi akhiri sesi. Memanggil `ref.read(examMonitorProvider(examId).notifier).endStudentSession(sessionId)` langsung dari dalam dialog.

---

## Urutan Implementasi (5 Fase Blueprint)

### Fase 1 — Setup Struktur & Notifier
- Buat folder `lib/screens/teacher/exam_monitor/` dan subfolder `sections/session_cards/`
- Buat `exam_monitor_notifier.dart` lengkap: `ExamMonitorState`, `ExamMonitorNotifier`, provider
- Verifikasi: `dart analyze` tanpa error

### Fase 2 — Buat Section Widgets (simpel → kompleks)
Urutan:
1. `exam_header_section.dart`
2. `active_sessions_section.dart`
3. `completed_sessions_section.dart`
4. `all_sessions_section.dart`
5. `session_cards/end_session_dialog.dart`
6. `session_cards/completed_session_card.dart`
7. `session_cards/active_session_card.dart`

### Fase 3 — Buat Screen Baru
- Buat `exam_monitor_screen.dart` di folder baru
- `ConsumerStatefulWidget` + `SingleTickerProviderStateMixin`
- Susun AppBar + TabBar + TabBarView + PopScope

### Fase 4 — Switch Router & Test Manual
- Update `app_router.dart`: ganti import ke file baru
- Hot restart, test manual semua fitur

### Fase 5 — Dokumentasi & Cleanup
- Verifikasi route baru berjalan normal
- Tambah komentar section di file lama (sebagai checkpoint sebelum hapus):
  ```
  // ========= SECTION: Nama Section =========
  // Fungsi : ...
  // Fields : ...
  // Methods: ...
  // =========================================
  ```
- Buat `docs/Fitur/Teacher/exam_monitor_refactor_design.md`
- Update tabel riwayat di blueprint
- Hapus file lama `lib/screens/teacher/exam_monitor_screen.dart`
- `dart analyze` — pastikan tidak ada import rusak
- Commit

---

## Checklist Sebelum Dianggap Selesai

```
□ dart analyze tanpa error atau warning baru
□ Semua fitur screen lama berjalan di screen baru
□ Timer polling berjalan dan ter-cancel saat keluar halaman
□ File lama sudah dihapus
□ Route sudah mengarah ke file baru (dalam folder baru)
□ Dokumentasi fitur sudah ditulis di docs/Fitur/Teacher/
□ Tabel riwayat di blueprint sudah diupdate
□ Commit sudah dibuat dengan pesan yang jelas
```
