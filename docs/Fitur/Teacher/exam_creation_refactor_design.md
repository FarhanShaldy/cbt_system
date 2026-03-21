# Exam Creation Screen — Refactor Design
**Tanggal:** 2026-03-21
**Status:** Approved — Siap Implementasi
**Author:** Brainstorming session with Claude

---

## Overview

Halaman ini digunakan oleh guru untuk membuat ujian baru. Sebelum refactoring, semua
logika, state, dan UI berada dalam satu file monolitik (`exam_creation_screen.dart`)
sepanjang ±2.473 baris yang sulit di-maintain.

Refactoring ini memisahkan file tersebut menjadi 11 file terstruktur dengan total
estimasi ±1.400 baris, menggunakan pendekatan **Riverpod StateNotifier + Feature Folder**.

---

## Perbandingan Sebelum & Sesudah

| | Sebelum | Sesudah |
|---|---|---|
| Jumlah file | 1 | 11 |
| Total baris | ±2.473 | ±1.400 |
| State management | Local StatefulWidget | Riverpod StateNotifier |
| Lokasi file | `lib/screens/teacher/exam_creation_screen.dart` | `lib/screens/teacher/exam_creation/` |

---

## Struktur Folder Baru

```
lib/screens/teacher/exam_creation/
├── exam_creation_screen.dart          # Entry point, ~180 baris
├── exam_creation_notifier.dart        # State + business logic, ~400 baris
└── sections/
    ├── basic_info_section.dart        # ~60 baris
    ├── config_section.dart            # ~130 baris
    ├── schedule_section.dart          # ~70 baris
    ├── settings_section.dart          # ~50 baris
    ├── status_indicator_section.dart  # ~80 baris
    ├── file_upload_section.dart       # ~100 baris
    └── questions/
        ├── question_section.dart      # ~120 baris (termasuk weight input)
        ├── mc_question_dialog.dart    # ~150 baris
        └── essay_question_dialog.dart # ~150 baris
```

---

## Tanggung Jawab Tiap File

| File | Tanggung Jawab |
|---|---|
| `exam_creation_screen.dart` | Scaffold, AppBar, Form wrapper, menyusun semua section |
| `exam_creation_notifier.dart` | Semua state, validasi, Supabase calls, file parsing |
| `basic_info_section.dart` | Form judul dan deskripsi ujian |
| `config_section.dart` | Dropdown mapel, kelas, jenis ujian, tipe ujian, durasi, status |
| `schedule_section.dart` | Date/time picker waktu mulai dan waktu selesai (WIB → UTC) |
| `settings_section.dart` | Toggle acak soal dan tampilkan hasil |
| `status_indicator_section.dart` | Panel informasi status ujian saat ini (warna + deskripsi) |
| `question_section.dart` | Orchestrator render MC / Essay / Campuran + weight input |
| `mc_question_dialog.dart` | Dialog tambah & edit soal pilihan ganda |
| `essay_question_dialog.dart` | Dialog tambah & edit soal essay |
| `file_upload_section.dart` | Upload file soal & kunci jawaban, parsing, preview |

---

## ExamCreationState

```dart
class ExamCreationState {
  // ── Basic Info ──────────────────────────────────────────
  final String title;
  final String description;

  // ── Konfigurasi ─────────────────────────────────────────
  final String? selectedSubjectId;
  final String? selectedClassId;
  final String? selectedExamTypeId;
  final String selectedStatus;        // 'Draft' | 'Scheduled' | 'Active' | 'Inactive'
  final String examType;              // 'multiple_choice' | 'essay' | 'campuran'
  final int durationMinutes;
  final int mcWeight;                 // bobot PG untuk mode campuran (0-100)

  // ── Jadwal (disimpan dalam UTC) ─────────────────────────
  final DateTime startTime;           // selalu UTC di state
  final DateTime endTime;             // selalu UTC di state

  // ── Pengaturan ──────────────────────────────────────────
  final bool randomizeQuestions;
  final bool showResultsImmediately;

  // ── Soal ────────────────────────────────────────────────
  final List<Map<String, dynamic>> mcQuestions;
  final List<Map<String, dynamic>> essayQuestions;

  // ── Soal hasil parsing file (belum committed ke list soal utama) ──
  final List<Map<String, dynamic>> parsedMcQuestions;
  final List<Map<String, dynamic>> parsedEssayQuestions;
  final Map<int, String> mcAnswers;     // sementara dari hasil parse file
  final Map<int, String> essayAnswers;  // sementara dari hasil parse file

  // ── Dropdown data (dari Supabase) ───────────────────────
  final List<Map<String, dynamic>> subjects;
  final List<Map<String, dynamic>> classes;
  final List<Map<String, dynamic>> examTypes;

  // ── File upload (nama file untuk tampilan UI) ────────────
  final String? questionsFileName;
  final String? answersFileName;
  // Catatan: raw file bytes dan File object disimpan sebagai
  // instance variable di Notifier (bukan di state), karena
  // bersifat sementara dan tidak perlu di-watch oleh widget.

  // ── UI State ─────────────────────────────────────────────
  final bool isLoading;
  final bool isParsing;
  final String? errorMessage;
}
```

> **Catatan copyWith — null-passthrough:**
> Field nullable di `ExamCreationState` dibagi dua kelompok dalam `copyWith()`:
>
> - **Bisa di-reset ke null** — gunakan tanpa `??` agar passing `null` berarti "hapus":
>   `errorMessage`, `questionsFileName`, `answersFileName`,
>   `selectedSubjectId`, `selectedClassId`, `selectedExamTypeId`
>   ```dart
>   errorMessage: errorMessage,           // null → hapus pesan error
>   selectedSubjectId: selectedSubjectId, // null → reset pilihan mapel
>   ```
>
> - **Tidak boleh null** — gunakan dengan `??` agar nilai lama dipertahankan:
>   `title`, `description`, `isLoading`, `isParsing`, `mcQuestions`,
>   `essayQuestions`, `subjects`, `classes`, `examTypes`, dll.
>   ```dart
>   title: title ?? this.title,
>   isLoading: isLoading ?? this.isLoading,
>   ```

> **Catatan FormKey:** `GlobalKey<FormState>` bukan bagian dari state karena
> merupakan infrastruktur UI. Ia dideklarasikan sebagai field di
> `exam_creation_screen.dart` dan `validate()` dipanggil di `_handleSubmit()`
> sebelum memanggil `notifier.createExam()`.

---

## ExamCreationNotifier — Instance Variables (bukan bagian state)

```dart
class ExamCreationNotifier extends StateNotifier<ExamCreationState> {
  // File references — disimpan di sini karena bersifat sementara
  // dan tidak perlu di-rebuild widget saat berubah
  File? _questionsFile;         // untuk platform mobile
  File? _answersFile;
  Uint8List? _questionsBytes;   // untuk platform web
  Uint8List? _answersBytes;
}
```

---

## ExamCreationNotifier — Daftar Method

```
========= GROUP: Inisialisasi =========
loadInitialData()
  Fungsi : Memuat data subjects, classes, exam_types dari Supabase
           sekaligus menginisialisasi waktu default:
             startTime = DateTime.now().toUtc() + 1 jam
             endTime   = DateTime.now().toUtc() + 2 jam
  Dipanggil : otomatis di constructor Notifier
  Side effect : mengisi state subjects, classes, examTypes,
                startTime, endTime
=======================================

========= GROUP: Basic Info =========
updateTitle(String value)
  Fungsi : Update judul ujian di state
  Dipanggil : basic_info_section.dart → TextFormField onChanged

updateDescription(String value)
  Fungsi : Update deskripsi ujian di state
  Dipanggil : basic_info_section.dart → TextFormField onChanged
=====================================

========= GROUP: Konfigurasi =========
selectSubject(String id)
  Fungsi : Set mata pelajaran yang dipilih, reset daftar soal MC dan essay
  Dipanggil : config_section.dart → Dropdown Mata Pelajaran

selectClass(String id)
  Fungsi : Set kelas yang dipilih
  Dipanggil : config_section.dart → Dropdown Kelas

selectExamType(String id)
  Fungsi : Set tipe ujian dan auto-update durationMinutes sesuai
           field duration_minutes pada tipe yang dipilih
  Dipanggil : config_section.dart → Dropdown Tipe Ujian

selectStatus(String status)
  Fungsi : Set status ujian ('Draft'|'Scheduled'|'Active'|'Inactive')
  Dipanggil : config_section.dart → Dropdown Status

selectExamFormat(String format)
  Fungsi : Set format ujian ('multiple_choice'|'essay'|'campuran')
  Dipanggil : config_section.dart → Dropdown Jenis Ujian

updateDuration(int minutes)
  Fungsi : Update durasi ujian dalam menit
  Dipanggil : config_section.dart → TextFormField Durasi

updateMcWeight(int weight)
  Fungsi : Update bobot persentase PG (0-100), essay = 100 - weight
           Input diabaikan jika weight di luar range 0-100
  Dipanggil : question_section.dart → TextFormField input bobot PG
  Catatan  : weight input hanya tampil saat examType == 'campuran'
======================================

========= GROUP: Jadwal =========
updateStartTime(DateTime wibTime)
  Fungsi : Menerima waktu dalam WIB (dari date/time picker),
           mengkonversi ke UTC, menyimpan ke state.startTime
  Dipanggil : schedule_section.dart → date/time picker Waktu Mulai
  Konversi : wibTime.subtract(Duration(hours: 7)) → UTC

updateEndTime(DateTime wibTime)
  Fungsi : Menerima waktu dalam WIB (dari date/time picker),
           mengkonversi ke UTC, menyimpan ke state.endTime
  Dipanggil : schedule_section.dart → date/time picker Waktu Selesai
  Konversi : wibTime.subtract(Duration(hours: 7)) → UTC
=================================

========= GROUP: Pengaturan =========
toggleRandomizeQuestions()
  Fungsi : Toggle on/off pengacakan urutan soal
  Dipanggil : settings_section.dart → SwitchListTile

toggleShowResultsImmediately()
  Fungsi : Toggle on/off tampilkan hasil setelah ujian selesai
  Dipanggil : settings_section.dart → SwitchListTile
=====================================

========= GROUP: Soal Pilihan Ganda =========
addMcQuestion(Map<String, dynamic> question)
  Fungsi : Tambah soal MC baru ke daftar state.mcQuestions
  Dipanggil : mc_question_dialog.dart → tombol Tambah
  Validasi di dialog (widget level):
    - question_text tidak boleh kosong
    - minimal satu option tidak boleh kosong

updateMcQuestion(int index, Map<String, dynamic> question)
  Fungsi : Update soal MC pada index tertentu
  Dipanggil : mc_question_dialog.dart → tombol Simpan (mode edit)

deleteMcQuestion(int index)
  Fungsi : Hapus soal MC pada index tertentu
  Dipanggil : question_section.dart → tombol hapus per soal card
=============================================

========= GROUP: Soal Essay =========
addEssayQuestion(Map<String, dynamic> question)
  Fungsi : Tambah soal essay baru ke daftar state.essayQuestions
  Dipanggil : essay_question_dialog.dart → tombol Tambah
  Validasi di dialog (widget level):
    - question_text tidak boleh kosong
    - keywords tidak boleh kosong

updateEssayQuestion(int index, Map<String, dynamic> question)
  Fungsi : Update soal essay pada index tertentu
  Dipanggil : essay_question_dialog.dart → tombol Simpan (mode edit)

deleteEssayQuestion(int index)
  Fungsi : Hapus soal essay pada index tertentu
  Dipanggil : question_section.dart → tombol hapus per soal card
=====================================

========= GROUP: File Upload =========
pickQuestionsFile()
  Fungsi : Buka file picker untuk file soal (.txt / .docx)
           Menyimpan File/Uint8List ke instance variable Notifier
           Menyimpan nama file ke state.questionsFileName
  Dipanggil : file_upload_section.dart → tombol pilih file soal

pickAnswersFile()
  Fungsi : Buka file picker untuk file kunci jawaban (.txt / .docx)
           Menyimpan File/Uint8List ke instance variable Notifier
           Menyimpan nama file ke state.answersFileName
  Dipanggil : file_upload_section.dart → tombol pilih file jawaban

parseFiles()
  Fungsi : Parse file soal dan jawaban menjadi daftar soal
           Mengisi state.parsedMcQuestions / parsedEssayQuestions
           Lalu merge ke state.mcQuestions / essayQuestions
  Dipanggil : file_upload_section.dart → tombol Upload & Preview
  Validasi : questionsFileName != null sebelum parsing
  Debug log : prefix [ExamCreation] di setiap langkah parsing
======================================

========= GROUP: Submit =========
createExam()
  Fungsi : Validasi bisnis → kirim ke ExamService.createExam(examData)
           → simpan soal via _saveQuestions(examId)
  Return  : Future<bool> — true jika berhasil, false jika gagal
  Dipanggil : exam_creation_screen.dart → _handleSubmit()
            (setelah formKey.currentState!.validate() = true)

  Payload yang dikirim ke ExamService.createExam():
    {
      'title'                   : state.title,
      'description'             : state.description,
      'subject_id'              : state.selectedSubjectId,
      'class_id'                : state.selectedClassId,
      'exam_type_id'            : state.selectedExamTypeId,
      'start_time'              : state.startTime.toIso8601String(),
      'end_time'                : state.endTime.toIso8601String(),
      'status'                  : state.selectedStatus,
      'randomize_questions'     : state.randomizeQuestions,
      'show_results_immediately': state.showResultsImmediately,
      'max_attempts'            : 1,  // hardcoded, tidak configurable
      'mc_weight'               : <hasil auto-kalkulasi berikut>
    }

  Auto-kalkulasi mc_weight:
    mcQuestions.isNotEmpty && essayQuestions.isEmpty  → 100 (only MC)
    mcQuestions.isEmpty  && essayQuestions.isNotEmpty → 0   (only Essay)
    mcQuestions.isEmpty  && essayQuestions.isEmpty    → 50  (default)
    keduanya non-empty                                → state.mcWeight

  Debug log : prefix [ExamCreation] di setiap langkah

_saveQuestions(String examId)
  Fungsi : Simpan semua soal MC dan essay ke Supabase
           (private, dipanggil oleh createExam())
  Debug log : prefix [ExamCreation] per soal yang disimpan
              full StackTrace saat error, lalu rethrow
=================================
```

---

## Batasan Validasi Dialog (Widget Level)

Validasi form di dalam dialog adalah tanggung jawab **widget** (bukan Notifier),
karena bersifat UI field validation. Notifier hanya menerima data yang sudah valid.

| Dialog | Validasi |
|---|---|
| `mc_question_dialog.dart` | question_text tidak kosong, minimal 1 option tidak kosong |
| `essay_question_dialog.dart` | question_text tidak kosong, keywords tidak kosong |

---

## Alur Data

```
ExamCreationNotifier (state)
        ↑ ref.watch / ref.read
        │
ExamCreationScreen (scaffold only + formKey)
        │
        ├── BasicInfoSection
        ├── ExamConfigSection
        ├── ScheduleSection
        ├── SettingsSection
        ├── QuestionSection          ← termasuk weight input untuk mode campuran
        │       ├── MCQuestionDialog
        │       └── EssayQuestionDialog
        ├── FileUploadSection
        └── StatusIndicatorSection
```

Semua section widget menggunakan `ref.watch(examCreationProvider)` untuk membaca
state dan `ref.read(examCreationProvider.notifier).method()` untuk trigger aksi.
**Tidak ada parameter yang diteruskan via constructor antar widget.**

---

## Validasi

### Form Level (di widget — `exam_creation_screen.dart`)
| Field | Kondisi | Pesan |
|---|---|---|
| Judul | Kosong | "Judul ujian harus diisi" |
| Mata Pelajaran | Tidak dipilih | "Pilih mata pelajaran" |
| Kelas | Tidak dipilih | "Pilih kelas" |
| Tipe Ujian | Tidak dipilih | "Pilih tipe ujian" |
| Durasi | Kosong / ≤ 0 | "Durasi harus lebih dari 0" |

### Bisnis Level (di Notifier — `createExam()`)
| Kondisi | Penanganan |
|---|---|
| MC mode, 0 soal PG | showError, return false |
| Essay mode, 0 soal essay | showError, return false |
| Campuran, 0 soal semua | showError, return false |
| endTime ≤ startTime | showError, return false |
| mcWeight di luar 0-100 | Input diabaikan, nilai tidak diupdate |

---

## Error Handling

### Jaringan / Supabase
| Sumber | Penanganan |
|---|---|
| `loadInitialData()` gagal | showError, state tetap kosong, dropdown tampil kosong |
| `createExam()` gagal | showError, isLoading → false |
| `_saveQuestions()` gagal | error di-rethrow ke createExam() untuk ditangani terpusat |
| `parseFiles()` gagal | state.errorMessage diisi, tampil di UI |

### File Upload
| Kondisi | Penanganan |
|---|---|
| Upload tanpa pilih file | errorMessage = "Pilih file soal terlebih dahulu" |
| Format tidak didukung | Dicegah oleh FilePicker (allowedExtensions: ['txt','docx']) |
| File rusak / gagal parse | errorMessage diisi dengan detail error |
| Parsing berhasil | mcQuestions/essayQuestions terupdate, errorMessage = null |

### Back Navigation
Kondisi "ada data yang belum tersimpan" (tampilkan konfirmasi dialog):
```dart
bool get hasUnsavedData =>
    state.title.isNotEmpty ||
    state.description.isNotEmpty ||
    state.selectedSubjectId != null ||
    state.selectedClassId != null ||
    state.selectedExamTypeId != null ||
    state.mcQuestions.isNotEmpty ||
    state.essayQuestions.isNotEmpty;
```

---

## Debug Logging

Semua log menggunakan `debugPrint()` dengan prefix `[ExamCreation]`.
`debugPrint()` otomatis tidak muncul di production build.

```
Format normal   : debugPrint('[ExamCreation] langkah...');
Format error    : debugPrint('[ExamCreation] ERROR: $e');
                  debugPrint('[ExamCreation] StackTrace: $stackTrace');
Format boundary : debugPrint('=== [ExamCreation] Nama Operasi ===');
```

Log tersedia di:
- `createExam()` — setiap parameter, langkah, dan error dengan stackTrace
- `_saveQuestions()` — per soal yang disimpan, error dengan rethrow
- `parseFiles()` — langkah parsing dan error detail

---

## Provider Definition

```dart
final examCreationProvider =
    StateNotifierProvider.autoDispose<ExamCreationNotifier, ExamCreationState>(
  (ref) => ExamCreationNotifier(ref),
);
```

`autoDispose` memastikan state bersih saat user keluar halaman.

---

## Penanganan Timezone

Semua DateTime di state disimpan dalam **UTC**.
Konversi WIB ↔ UTC dilakukan di dalam Notifier:

```dart
// WIB → UTC (masuk ke state)
updateStartTime(DateTime wibTime) {
  final utc = wibTime.subtract(const Duration(hours: 7));
  state = state.copyWith(startTime: utc);
}

// UTC → WIB (untuk tampilan di widget)
DateTime toWib(DateTime utc) => utc.add(const Duration(hours: 7));
```

Widget `schedule_section.dart` memanggil `toWib(state.startTime)` untuk menampilkan
waktu ke user, dan mengirim hasil picker (WIB) ke `updateStartTime()`.

---

## `status_indicator_section.dart` — Helper Methods

Section ini menampilkan panel berwarna sesuai status ujian saat ini.
Semua helper method dipindahkan ke dalam widget atau ke Notifier sebagai getter:

```
_getStatusLabel()        → label teks status ('Draft', 'Terjadwal', dll)
_getStatusDescription()  → deskripsi penjelasan status
_getStatusColor()        → Color untuk teks dan ikon
_getStatusBackgroundColor() → Color latar panel
_getStatusBorderColor()  → Color border panel
_getStatusIcon()         → IconData sesuai status
```

Semua helper ini membaca dari `state.selectedStatus` dan bisa diimplementasikan
sebagai method statis atau extension di dalam file `status_indicator_section.dart`.

---

## Strategi Implementasi

### Fase 1 — Setup Struktur & Notifier
- Buat seluruh folder dan subfolder
- Buat `exam_creation_notifier.dart` dengan `ExamCreationState` + semua method
- Verifikasi: `dart analyze` tanpa error

### Fase 2 — Buat Section Widgets (simpel → kompleks)
Urutan: settings → basic_info → schedule → config → status_indicator →
file_upload → mc_question_dialog → essay_question_dialog → question_section

### Fase 3 — Buat Screen Baru
- Scaffold + AppBar + Form (dengan formKey) + susun semua section
- Hubungkan `_handleSubmit()` → validate form → `notifier.createExam()`
- Hubungkan back navigation + konfirmasi dialog

### Fase 4 — Switch Router & Test Manual
- Update `app_router.dart` → import dari folder baru
- Test checklist:
  - [ ] Halaman terbuka, dropdown terisi
  - [ ] Semua field bisa diisi
  - [ ] Validasi form muncul saat field kosong
  - [ ] Tambah / edit / hapus soal MC
  - [ ] Tambah / edit / hapus soal Essay
  - [ ] Mode Campuran + atur bobot PG
  - [ ] Upload file soal & kunci jawaban
  - [ ] Submit berhasil → navigasi ke dashboard
  - [ ] Submit gagal → pesan error muncul + debug log di console
  - [ ] Back dengan data diisi → konfirmasi dialog
  - [ ] Back tanpa data → langsung kembali
  - [ ] Waktu ditampilkan dalam WIB, disimpan dalam UTC

### Fase 5 — Dokumentasi & Cleanup
1. Verifikasi route baru berjalan normal
2. Tambah komentar seksi di file lama (`exam_creation_screen.dart`)
3. Update dokumentasi ini jika ada perubahan dari implementasi
4. Hapus file lama setelah dokumentasi lengkap
5. `dart analyze` final + commit

---

## Referensi File Lama

File lama: `lib/screens/teacher/exam_creation_screen.dart` (±2.473 baris)

Berisi seluruh logika yang kemudian dipecah ke struktur baru ini.
Dijadikan referensi historis selama proses implementasi berlangsung,
dihapus setelah fase dokumentasi selesai.
