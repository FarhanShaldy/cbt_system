# Design Spec: Teacher Exam Detail Screen Refactor
**Tanggal:** 2026-03-22
**Screen:** `lib/screens/teacher/exam_detail_screen.dart`
**Role:** Teacher
**Blueprint Referensi:** `docs/superpowers/Blueprints/refactoring-screen-blueprint.md`

---

## Latar Belakang

`exam_detail_screen.dart` saat ini memiliki 823 baris dan memenuhi syarat refactor berdasarkan blueprint:

- File > 500 baris
- Ada lebih dari 3 section UI berbeda (ExamInfo, Questions MC, Questions Essay, Sessions)
- Business logic / Supabase calls langsung di dalam widget (`_loadExamDetails()`, `_deleteExam()`)
- State management menggunakan `setState` — bukan Riverpod StateNotifier

---

## Pendekatan

**Full Refactor sesuai Blueprint** — buat folder baru, notifier, screen, dan sections secara penuh, lalu hapus file lama.

---

## Struktur Folder Target

```
lib/screens/teacher/exam_detail/
├── exam_detail_screen.dart       # ~130-160 baris
├── exam_detail_notifier.dart     # ~250-300 baris
└── sections/
    ├── exam_info_section.dart    # ~150 baris
    ├── questions_section.dart    # ~180 baris
    └── sessions_section.dart     # ~120 baris
```

**Catatan struktur:**
- Tidak ada subfolder di `sections/` — tidak ada section yang memiliki lebih dari 1 file pendukung
- Delete confirmation dialog tetap sebagai private method `_handleDelete()` di screen — simple 2-button dialog, bukan section mandiri
- `_buildInfoRow()`, `_buildInfoGrid()` menjadi private method di `exam_info_section.dart`
- `_buildQuestionItem()` menjadi private method di `questions_section.dart`
- `_buildSessionItem()` menjadi private method di `sessions_section.dart`

---

## ExamDetailState

```dart
class ExamDetailState {
  final Map<String, dynamic>? exam;           // null → belum dimuat
  final List<Map<String, dynamic>> questions;
  final List<Map<String, dynamic>> mcQuestions;
  final List<Map<String, dynamic>> essayQuestions;
  final List<Map<String, dynamic>> examSessions;
  final bool mcSectionExpanded;
  final bool essaySectionExpanded;
  final bool isLoading;
  final String? errorMessage;                 // null → tidak ada error

  const ExamDetailState({
    this.exam,
    this.questions = const [],
    this.mcQuestions = const [],
    this.essayQuestions = const [],
    this.examSessions = const [],
    this.mcSectionExpanded = true,
    this.essaySectionExpanded = true,
    this.isLoading = false,
    this.errorMessage,
  });

  ExamDetailState copyWith({
    Map<String, dynamic>? exam,
    List<Map<String, dynamic>>? questions,
    List<Map<String, dynamic>>? mcQuestions,
    List<Map<String, dynamic>>? essayQuestions,
    List<Map<String, dynamic>>? examSessions,
    bool? mcSectionExpanded,
    bool? essaySectionExpanded,
    bool? isLoading,
    String? errorMessage,
  }) {
    return ExamDetailState(
      exam: exam ?? this.exam,
      questions: questions ?? this.questions,
      mcQuestions: mcQuestions ?? this.mcQuestions,
      essayQuestions: essayQuestions ?? this.essayQuestions,
      examSessions: examSessions ?? this.examSessions,
      mcSectionExpanded: mcSectionExpanded ?? this.mcSectionExpanded,
      essaySectionExpanded: essaySectionExpanded ?? this.essaySectionExpanded,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,   // null → clear error (intentional)
    );
  }
}
```

**Pola `copyWith`:**
- `errorMessage`: tanpa `??` — di-clear ke `null` setiap kali load baru dimulai
- Semua field lain: dengan `??` — dipertahankan sampai data baru tiba

---

## ExamDetailNotifier

```dart
// Provider menggunakan .family karena membutuhkan examId sebagai parameter
final examDetailProvider = StateNotifierProvider.autoDispose
    .family<ExamDetailNotifier, ExamDetailState, String>(
  (ref, examId) => ExamDetailNotifier(ref, examId),
);
```

> **Catatan call site:** Karena menggunakan `.family`, semua pemanggilan di screen dan sections menggunakan `examDetailProvider(examId)`, bukan `examDetailProvider`. Contoh: `ref.watch(examDetailProvider(examId))`, `ref.read(examDetailProvider(examId).notifier)`.

**Method list:**

| Method | Dipanggil oleh | Keterangan |
|---|---|---|
| `loadExamDetails()` | Constructor (otomatis) | Fetch exam, questions, sessions dari Supabase |
| `refresh()` | `exam_detail_screen.dart` → `RefreshIndicator.onRefresh` | Delegate ke `loadExamDetails()` |
| `toggleMcSection()` | `questions_section.dart` → `InkWell.onTap` | Toggle `mcSectionExpanded` |
| `toggleEssaySection()` | `questions_section.dart` → `InkWell.onTap` | Toggle `essaySectionExpanded` |
| `deleteExam()` | `exam_detail_screen.dart` → `_handleDelete()` (setelah user confirm) | Delete dari Supabase → `context.go('/teacher/exams')` (bukan `pop`) |
| `formatDateTime(String? dateTimeStr, {bool convertToWib = true})` | `exam_info_section.dart`, `sessions_section.dart` | Public helper — konversi + format string tanggal WIB |

> **Catatan `formatDateTime`:** Parameter `convertToWib` dipertahankan dari implementasi asli. Di `exam_info_section.dart` dipanggil tanpa parameter (default `true` = konversi UTC→WIB). Di `sessions_section.dart` dipanggil dengan `convertToWib: false` untuk waktu sesi — karena waktu sesi sudah tersimpan dalam format yang tidak memerlukan konversi ulang.

**Helper private (di Notifier):**
- `_convertUtcToWib()` — dipanggil oleh `formatDateTime()` hanya jika `convertToWib == true`

**Field yang di-fetch tapi tidak di-render:**
- `max_attempts` (dari tabel `exams`) — di-fetch agar query konsisten dengan kebutuhan masa depan, tapi tidak ditampilkan di UI saat ini
- `remaining_time` (dari tabel `student_exam_sessions`) — sama, di-fetch tapi tidak ditampilkan

**Field yang perlu ditambahkan ke query (tidak ada di screen asli):**
- `score` harus ditambahkan ke SELECT `student_exam_sessions` di `loadExamDetails()`. Query asli tidak menyertakan field ini, sehingga `session['score']` selalu `null`. Notifier harus menambahkan `score` agar rendering skor di `sessions_section.dart` berfungsi.

**Helper private (di masing-masing section):**
- `_getExamStatus()`, `_getStatusColor()` → di `exam_info_section.dart`
- `_getSessionStatus()`, `_getSessionStatusColor()` → di `sessions_section.dart`

**Debug logging prefix:** `[ExamDetail]`

---

## Screen (`exam_detail_screen.dart`)

**Widget type:** `ConsumerWidget`

> **Alasan `ConsumerWidget` bukan `ConsumerStatefulWidget`:** Screen tidak memiliki form, tidak memerlukan `GlobalKey<FormState>`, dan tidak memiliki local mutable state. Semua state (termasuk expand/collapse) dikelola oleh `ExamDetailNotifier`.

**Struktur:**
- `PopScope(canPop: false)` + `_handleBack()` — langsung `context.pop()` tanpa dialog (screen read-only, tidak ada unsaved data)

> **Catatan perubahan navigasi:** Screen asli menggunakan `context.go('/teacher/exams')` pada leading back button. Refactor mengganti ini dengan `context.pop()` di `_handleBack()` — lebih konvensional dan aman selama screen selalu di-push ke stack oleh router (bukan di-go). Ini adalah perubahan yang disengaja.
>
> **Catatan asimetri navigasi:** `_handleBack()` menggunakan `context.pop()` (kembali ke halaman sebelumnya di stack), sedangkan `notifier.deleteExam()` menggunakan `context.go('/teacher/exams')` (hard navigation ke list ujian). Ini disengaja: setelah delete, stack lama tidak valid sehingga `pop()` tidak tepat.
- `ResponsiveLayoutWrapper` di level screen (mobile layout = web layout, tanpa bottom nav)
- `RefreshIndicator` membungkus body, memanggil `ref.read(examDetailProvider(examId).notifier).refresh()`

**AppBar actions:**
- `IconButton` Edit → `context.push('/teacher/exams/${examId}/edit')`
- `IconButton` Monitor → `context.go('/teacher/exams/${examId}/monitor')`
- `PopupMenuButton` → item "Hapus Ujian" → memanggil `_handleDelete()`

**Leading back button:** hanya tampil di mobile (`MediaQuery.of(context).size.width < 768`)

**`_handleDelete()`** (private method di screen):
- Tampilkan `AlertDialog` konfirmasi
- On confirm → `ref.read(examDetailProvider(examId).notifier).deleteExam()`

**Conditional body (private methods di screen):**
```
state.isLoading              → CircularProgressIndicator (center)
state.errorMessage != null   → _buildErrorState()
state.exam == null           → Center('Data ujian tidak ditemukan')
else                         → RefreshIndicator + SingleChildScrollView + sections
```

**Error state:** Tetap sebagai private method `_buildErrorState()` di screen — sederhana, jarang tampil, bukan section UI mandiri.

**Estimasi panjang screen:** ~130–160 baris.

**Susunan sections dalam body:**
```dart
ExamInfoSection()
SizedBox(height: AppTheme.spacingLg)
QuestionsSection()
SizedBox(height: AppTheme.spacingLg)
SessionsSection()
```

---

## Sections

### `exam_info_section.dart`
- Card dengan judul ujian + status badge
- Info grid: mata pelajaran, kelas, tipe ujian, durasi, waktu mulai/selesai, jumlah soal, peserta, acak soal, tampilkan hasil
- Membaca data dari `ref.watch(examDetailProvider(examId))`
- Memanggil `ref.read(examDetailProvider(examId).notifier).formatDateTime()` untuk format waktu (default `convertToWib: true`)
- Private methods: `_getExamStatus()`, `_getStatusColor()`, `_buildInfoGrid()`, `_buildInfoRow()`

### `questions_section.dart`
- MC section: collapsible dengan `AnimatedCrossFade`, header `InkWell` memanggil `notifier.toggleMcSection()`
- Essay section: collapsible dengan `AnimatedCrossFade`, header `InkWell` memanggil `notifier.toggleEssaySection()`
- Empty state inline jika `state.questions.isEmpty`
- Membaca data dari `ref.watch(examDetailProvider(examId))`
- Private method: `_buildQuestionItem()`

### `sessions_section.dart`
- Header "Sesi Ujian (n)"
- Empty state jika `state.examSessions.isEmpty`
- List sesi siswa: avatar inisial, nama, waktu mulai/selesai, status badge, skor (jika ada)
- **Rendering skor:** tampilkan hanya jika `session['score'] != null`. Warna: hijau (`AppTheme.materialGreen`) jika `score >= 70`, orange (`AppTheme.materialOrange`) jika `score < 70`. Nilai `score` dari Supabase bertipe `num` — gunakan casting yang aman (`(session['score'] as num)`)
- Membaca data dari `ref.watch(examDetailProvider(examId))`
- Memanggil `ref.read(examDetailProvider(examId).notifier).formatDateTime(..., convertToWib: false)` untuk waktu sesi
- Private methods: `_getSessionStatus()`, `_getSessionStatusColor()`, `_buildSessionItem()`

---

## Urutan Implementasi (sesuai Blueprint)

1. **Fase 1** — Buat folder + `exam_detail_notifier.dart` (state + notifier + provider)
2. **Fase 2** — Buat sections (simpel → kompleks): `exam_info_section` → `sessions_section` → `questions_section`
3. **Fase 3** — Buat `exam_detail_screen.dart` baru di dalam folder
4. **Fase 4** — Update router, test manual
5. **Fase 5** — Dokumentasi, update blueprint, hapus file lama, commit

---

## Checklist Sebelum Dianggap Selesai

```
□ dart analyze tanpa error atau warning baru
□ Semua fitur screen lama berjalan di screen baru
□ File lama sudah dihapus
□ Route sudah mengarah ke file baru (dalam folder baru)
□ Dokumentasi fitur sudah ditulis di docs/Fitur/Teacher/exam_detail_refactor_design.md
□ Tabel riwayat di blueprint sudah diupdate ✓ (sudah ditambahkan saat spec ditulis)
□ Commit sudah dibuat dengan pesan yang jelas
```
