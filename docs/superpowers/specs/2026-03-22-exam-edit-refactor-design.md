# Exam Edit Screen — Refactor Design
**Tanggal:** 2026-03-22
**Status:** Approved — Siap Implementasi
**Blueprint Referensi:** `docs/superpowers/plans/refactoring-screen-blueprint.md`

---

## Overview

`exam_edit_screen.dart` adalah halaman edit ujian yang digunakan guru untuk mengubah
data ujian yang sudah ada. Sebelum refactoring, semua logika, state, dan UI berada
dalam satu file monolitik sepanjang ±1.719 baris.

Refactoring ini memisahkan file tersebut menjadi 10 file terstruktur menggunakan
pendekatan **Riverpod StateNotifier.family + Feature Folder** sesuai blueprint.

---

## Perbandingan Sebelum & Sesudah

| | Sebelum | Sesudah |
|---|---|---|
| Jumlah file | 1 | 10 |
| Total baris | ±1.719 | ±1.090 (estimasi) |
| State management | Local StatefulWidget + setState | Riverpod StateNotifier.family |
| Provider | — | `examEditProvider` (autoDispose.family) |
| Lokasi file | `lib/screens/teacher/exam_edit_screen.dart` | `lib/screens/teacher/exam_edit/` |

---

## Struktur Folder Baru

```
lib/screens/teacher/exam_edit/
├── exam_edit_screen.dart              # Entry point, ~150 baris
├── exam_edit_notifier.dart            # State + business logic, ~350 baris
└── sections/
    ├── basic_info_section.dart        # ~60 baris
    ├── config_section.dart            # ~130 baris
    ├── schedule_section.dart          # ~70 baris
    ├── settings_section.dart          # ~50 baris
    ├── status_indicator_section.dart  # ~60 baris
    └── questions/
        ├── question_section.dart      # ~120 baris  ← file section ada di DALAM subfolder
        ├── mc_question_dialog.dart    # ~150 baris
        └── essay_question_dialog.dart # ~150 baris
```

---

## Tanggung Jawab Tiap File

| File | Tanggung Jawab |
|---|---|
| `exam_edit_screen.dart` | Scaffold, AppBar, Form wrapper, susun sections, `_handleBack()`, `_handleSubmit()` |
| `exam_edit_notifier.dart` | `ExamEditState`, `ExamEditNotifier`, semua Supabase calls, `_updateQuestions()`, `hasUnsavedData` |
| `basic_info_section.dart` | Form judul dan deskripsi ujian |
| `config_section.dart` | Dropdown mapel, kelas, jenis ujian, tipe ujian, durasi, status |
| `schedule_section.dart` | Date/time picker waktu mulai & selesai (WIB ↔ UTC) |
| `settings_section.dart` | Toggle acak soal + tampilkan hasil langsung |
| `status_indicator_section.dart` | Panel status saat ini (warna + ikon + deskripsi) |
| `questions/question_section.dart` | Orchestrator render MC / Essay / Campuran + weight input |
| `mc_question_dialog.dart` | Dialog tambah & edit soal pilihan ganda |
| `essay_question_dialog.dart` | Dialog tambah & edit soal essay — enkoding keyword ke `options` rows |

---

## ExamEditState

```dart
class ExamEditState {
  // ── Identitas ────────────────────────────────────────────
  final String examId;
  // Constructor (examId required, semua field lain punya default):
  // const ExamEditState({
  //   required this.examId,
  //   this.title = '',
  //   this.description = '',
  //   this.selectedSubjectId,
  //   this.selectedClassId,
  //   this.selectedExamTypeId,
  //   this.examType = 'multiple_choice',
  //   this.selectedStatus = 'Draft',
  //   this.duration = 60,
  //   this.startTime,
  //   this.endTime,
  //   this.randomizeQuestions = false,
  //   this.showResultsImmediately = true,
  //   this.mcWeight = 50,
  //   this.mcQuestions = const [],
  //   this.essayQuestions = const [],
  //   this.subjects = const [],
  //   this.classes = const [],
  //   this.examTypes = const [],
  //   this.isLoading = false,
  //   this.isSaving = false,
  //   this.errorMessage,
  //   this.hasUnsavedData = false,
  // });

  // ── Basic Info ───────────────────────────────────────────
  final String title;
  final String description;

  // ── Konfigurasi ──────────────────────────────────────────
  final String? selectedSubjectId;
  final String? selectedClassId;
  final String? selectedExamTypeId;
  final String examType;        // 'multiple_choice' | 'essay' | 'campuran'
  final String selectedStatus;  // 'Draft' | 'Scheduled' | 'Active' | 'Inactive'
  final int duration;           // menit — di-sync dari exam_types.duration_minutes saat examTypeId berubah

  // ── Jadwal (disimpan UTC) ────────────────────────────────
  final DateTime? startTime;
  final DateTime? endTime;

  // ── Pengaturan ───────────────────────────────────────────
  final bool randomizeQuestions;
  final bool showResultsImmediately;
  final int mcWeight;

  // ── Soal ─────────────────────────────────────────────────
  final List<Map<String, dynamic>> mcQuestions;
  final List<Map<String, dynamic>> essayQuestions;
  final List<Map<String, dynamic>> subjects;
  final List<Map<String, dynamic>> classes;
  final List<Map<String, dynamic>> examTypes;

  // ── UI State ─────────────────────────────────────────────
  final bool isLoading;   // true selama loadInitialData() — copyWith: ?? this.isLoading
  final bool isSaving;    // true selama submit()          — copyWith: ?? this.isSaving
  final String? errorMessage;  // hanya untuk full-screen error saat loadInitialData() gagal
                                // error saat submit() → notificationProvider.showError(), bukan field ini

  // ── Unsaved Data ─────────────────────────────────────────
  final bool hasUnsavedData;
}
```

**Aturan `copyWith` null-passthrough:**
- Field yang bisa di-clear (tanpa `?? this.field`): `errorMessage`, `selectedSubjectId`, `selectedClassId`, `selectedExamTypeId`
- Field yang tidak boleh null (dengan `?? this.field`): semua field lainnya
- `hasUnsavedData` diset `true` secara eksplisit di setiap `update*()` call

---

## Provider

```dart
final examEditProvider = StateNotifierProvider
    .autoDispose.family<ExamEditNotifier, ExamEditState, String>(
  (ref, examId) => ExamEditNotifier(ref, examId),
);
```

`examId` dipass sebagai family parameter sehingga notifier langsung menerima `examId`
sejak dibuat dan dapat memanggil `loadInitialData()` di constructor tanpa perlu `init()`
manual dari screen.

---

## ExamEditNotifier — Method Groups

```dart
class ExamEditNotifier extends StateNotifier<ExamEditState> {
  final Ref _ref;
  final String _examId;
  static final _supabase = Supabase.instance.client;

  ExamEditNotifier(this._ref, this._examId)
      : super(ExamEditState(examId: _examId)) {
    loadInitialData();
  }
}
```

| Group | Methods |
|---|---|
| Inisialisasi | `loadInitialData()` |
| Basic Info | `updateTitle()`, `updateDescription()` |
| Konfigurasi | `updateSubject()`, `updateClass()`, `updateExamType()`, `updateExamTypeId()`, `updateStatus()`, `updateDuration()` |
| Jadwal | `updateStartTime()`, `updateEndTime()`, `_convertWibToUtc()`, `_convertUtcToWib()` |
| Pengaturan | `updateRandomizeQuestions()`, `updateShowResultsImmediately()`, `updateMcWeight()` |
| Soal | `addMcQuestion()`, `updateMcQuestion()`, `deleteMcQuestion()`, `addEssayQuestion()`, `updateEssayQuestion()`, `deleteEssayQuestion()` |
| Submit | `submit()`, `_updateQuestions()`, `_processQuestionList()` |

**`submit()` logic:**
1. Set `isSaving: true` — gunakan `isSaving`, BUKAN `isLoading` (berbeda dari blueprint template yang memakai `isLoading`)
2. Validasi bisnis (startTime < endTime)
3. Hitung `mc_weight` final sebelum kirim ke Supabase:
   - Hanya MC (essayQuestions kosong) → `mc_weight = 100`
   - Hanya Essay (mcQuestions kosong) → `mc_weight = 0`
   - Tidak ada soal → `mc_weight = 50` (default)
   - Keduanya ada → gunakan `state.mcWeight` (nilai dari user)
4. Update exam di Supabase
5. Panggil `_updateQuestions()` untuk diff DB vs state
6. Set `hasUnsavedData: false` pada success path
7. Panggil `_ref.read(notificationProvider.notifier).showSuccess('Ujian berhasil diperbarui!')`
8. Return `true` pada success path
9. Di `finally` block: `if (mounted) state = state.copyWith(isSaving: false)` — wajib ada `mounted` guard karena `autoDispose` bisa dispose notifier sebelum async selesai
10. Return `false` pada catch block

**Flag ownership:**
- `isLoading` → aktif selama `loadInitialData()`, gates tampilan body (loading spinner di tengah layar)
- `isSaving` → aktif selama `submit()`, gates tombol simpan di AppBar: `state.isSaving ? CircularProgressIndicator : Icon(Icons.check)`
- AppBar save button: `onPressed: state.isSaving ? null : _handleSubmit`

**`_updateQuestions()` diff logic (owner: inline di method ini):**
1. Fetch `id, question_number` dari DB dengan `.eq('exam_id', examId)` — hanya questions yang masih terhubung ke exam ini (soft-removed dari edit sebelumnya tidak akan muncul karena exam_id-nya sudah null)
2. Hitung `currentIds` = semua `id` dari `mcQuestions` + `essayQuestions` di state (yang punya `id`)
3. `toDelete` = DB IDs yang tidak ada di `currentIds`
4. Untuk setiap `toDelete`: hapus `options`, set `exam_id = null` (soft remove, jaga student_answers)
5. Hitung `existingMaxNumber` = max `question_number` dari snapshot step 1 yang sudah difilter: **exclude `toDelete` IDs** — `existingQuestions.where((q) => !toDelete.contains(q['id']))`. Jika hasil filter kosong → `existingMaxNumber = 0`
6. `startNumber` = `existingMaxNumber + 1`
7. Panggil `_processQuestionList(mcQuestions, 'MultipleChoice', startNumber: startNumber)`
8. Hitung `essayStartNumber = startNumber + mcQuestions.length` (total MC — bukan hanya yang baru). Ini menjamin tidak ada collision dengan soal MC baru meskipun menimbulkan gap di `question_number`. Gap dapat diterima.
9. Panggil `_processQuestionList(essayQuestions, 'Essay', startNumber: essayStartNumber)`

**Keputusan re-numbering:** Question numbers TIDAK di-assign ulang saat update. Soal existing (punya `id`) mempertahankan `question_number` lamanya di DB — hanya `question_text`, `question_type`, dan `points` yang diupdate. Hanya soal baru (tanpa `id`) yang mendapat `question_number` baru dari `startNumber + index`. Ini konsisten dengan perilaku screen lama. Gap pada `question_number` dapat diterima.

**`_processQuestionList(List<Map<String, dynamic>> questions, String questionType, {int startNumber = 1})`:**
Helper yang dipanggil oleh `_updateQuestions()` untuk update/insert satu tipe soal.
- Soal dengan `id` (existing) → update `question_text`, `question_type`, `points` + hapus & re-insert options
- Soal tanpa `id` (baru) → insert ke tabel `questions` dengan `question_number = startNumber + index`, lalu insert options
- Soft-remove (DB-only) **tidak** ditangani di sini — itu milik `_updateQuestions()` langsung

**Essay keyword encoding/decoding:**
Keyword jawaban essay disimpan sebagai rows di tabel `options`, satu row per keyword:
```dart
// Simpan (dari dialog ke state, lalu ke Supabase via _processQuestionList):
options: keywords.map((k) => {'option_text': k, 'is_correct': true}).toList()

// Baca kembali dari DB (di essay_question_dialog saat edit):
final keywords = (question['options'] as List)
    .where((o) => o['is_correct'] == true)
    .map((o) => o['option_text'].toString())
    .toList();
// Lalu join jadi string untuk TextFormField: keywords.join(', ')
```
MC questions tidak punya keyword — options mereka menyimpan teks pilihan dengan `is_correct` menandai jawaban benar.

**`question_type` values untuk insert ke DB:**
- Pilihan Ganda: `'MultipleChoice'` (kapital M dan C)
- Essay: `'Essay'` (kapital E)
- Konsisten dengan data yang sudah ada di DB

**`hasUnsavedData` — dirty flag:**
Setiap `update*()` method set `hasUnsavedData: true`. Tidak perlu equality comparison.
`loadInitialData()` TIDAK boleh set `hasUnsavedData: true` — flag harus tetap `false` setelah data awal dimuat. Hanya aksi user (via `update*()`) yang mengaktifkan flag ini.

**Debug log prefix:** `[ExamEdit]` — digunakan konsisten di seluruh file notifier.
Contoh: `debugPrint('=== [ExamEdit] loadInitialData() ===');`

**Sumber `examType` di `loadInitialData()`:**
Re-derive dari questions yang diload (bukan dari kolom DB), konsisten dengan screen lama:
- Ada MC dan Essay → `'campuran'`
- Hanya Essay → `'essay'`
- Default (hanya MC atau tidak ada soal) → `'multiple_choice'`

---

## Screen Entry Point

```dart
class TeacherExamEditScreen extends ConsumerStatefulWidget {
  final String examId;
}
```

Screen hanya berisi:
- `GlobalKey<FormState> _formKey`
- `_handleBack()` — cek `hasUnsavedData`, tampilkan dialog konfirmasi jika ada perubahan
- `_handleSubmit()` — validasi form → `notifier.submit()` → `if (success && mounted) context.go('/teacher/exams/${widget.examId}')` (gunakan `State.mounted`, bukan `context.mounted`); jika gagal: tetap di halaman edit (error sudah ditampilkan via `notificationProvider` di notifier)
- Scaffold + AppBar + Form + susunan section widgets

**Tidak ada `TextEditingController` di screen.** Semua text field di sections dikelola via state notifier (`updateTitle()`, `updateDescription()`, `updateDuration()`) menggunakan `onChanged` callback. Screen tidak perlu `dispose()` controller apapun.

**`_handleBack()` flow:**
```
hasUnsavedData == false → context.pop() langsung
hasUnsavedData == true  → showDialog konfirmasi
                          "Lanjut Edit" → tutup dialog
                          "Keluar"      → pop dialog + pop screen
```

Screen wajib dibungkus `PopScope(canPop: false, onPopInvokedWithResult: (didPop, _) { if (!didPop) _handleBack(); })` agar gesture back sistem (Android hardware back, swipe gesture) juga dicegat ke `_handleBack()` dan tidak melewati unsaved-data check.

---

## Sections — Konvensi

Semua sections adalah `ConsumerWidget` yang menerima `examId` sebagai satu-satunya
constructor parameter. Ini adalah penyesuaian dari blueprint Rule 3 karena provider
menggunakan `.family` — `examId` bukan state, melainkan identifier untuk lookup
provider yang benar. Passing state/callbacks via constructor tetap dilarang.

```dart
class BasicInfoSection extends ConsumerWidget {
  final String examId;
  const BasicInfoSection({super.key, required this.examId});

  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examEditProvider(examId));
    final notifier = ref.read(examEditProvider(examId).notifier);
    // ...
  }
}
```

---

## Konvensi Header File

Setiap file baru wajib memiliki header komentar di baris paling atas, sesuai blueprint:

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : nama_file.dart
// SECTION: Nama Section (untuk section widgets)
// Fungsi : Deskripsi singkat fungsi file ini
// State  : ExamEditState via examEditProvider(examId)
// Methods: method1(), method2()
// ══════════════════════════════════════════════════════════════
```

---

## Routing

Tidak ada perubahan route path. Hanya ganti import di `app_router.dart`:

```dart
// Sebelum:
import 'screens/teacher/exam_edit_screen.dart';

// Sesudah:
import 'screens/teacher/exam_edit/exam_edit_screen.dart';
```

---

## Urutan Implementasi (sesuai blueprint Fase 1–5)

1. **Fase 1** — Buat folder + `exam_edit_notifier.dart` (`ExamEditState` + `ExamEditNotifier` + provider) → `dart analyze`
2. **Fase 2** — Buat sections dari simpel ke kompleks: `settings_section` → `basic_info_section` → `schedule_section` → `config_section` → `status_indicator_section` → `question_section` → `mc_question_dialog` → `essay_question_dialog` → `dart analyze` tiap file
3. **Fase 3** — Buat `exam_edit_screen.dart` baru → `dart analyze`
4. **Fase 4** — Update `app_router.dart`, hot restart, test manual checklist
5. **Fase 5** — Verifikasi route berjalan normal → tambah komentar section di file lama → tulis dokumentasi di `docs/Fitur/Teacher/exam_edit_refactor_design.md` → hapus file lama → update tabel riwayat di blueprint → commit

---

## Checklist Selesai

```
□ dart analyze tanpa error atau warning baru
□ Semua fitur screen lama berjalan di screen baru
□ hasUnsavedData + dialog konfirmasi back berfungsi
□ mc_weight auto-calculation berjalan benar (100/0/50/user-input)
□ File lama (exam_edit_screen.dart) sudah dihapus
□ Route sudah mengarah ke file baru
□ Dokumentasi fitur ditulis di docs/Fitur/Teacher/exam_edit_refactor_design.md
□ Tabel riwayat di blueprint sudah diupdate
□ Commit sudah dibuat
```
