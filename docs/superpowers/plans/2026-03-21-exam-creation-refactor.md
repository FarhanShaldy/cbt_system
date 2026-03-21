# Exam Creation Screen Refactor — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Memecah `lib/screens/teacher/exam_creation_screen.dart` (±2.473 baris) menjadi 11 file terstruktur di dalam folder `lib/screens/teacher/exam_creation/` tanpa menghapus satu pun fitur yang sudah ada.

**Architecture:** Riverpod `StateNotifier` (`autoDispose`) menampung seluruh state dan logika bisnis. Setiap section UI adalah `ConsumerWidget` mandiri yang membaca state via `ref.watch(examCreationProvider)` — tidak ada prop drilling. Screen baru hanya berisi Scaffold, AppBar, Form, dan susunan section.

**Tech Stack:** Flutter, Riverpod (StateNotifier), Supabase, go_router, file_picker, archive (DOCX parsing)

**Spec:** `docs/Fitur/Teacher/exam_creation_refactor_design.md`
**Blueprint:** `docs/Guide/refactoring-screen-blueprint.md`

---

## File Map

### File Baru (dibuat)
| Path | Tanggung Jawab |
|---|---|
| `lib/screens/teacher/exam_creation/exam_creation_notifier.dart` | State + semua logika bisnis |
| `lib/screens/teacher/exam_creation/exam_creation_screen.dart` | Scaffold + AppBar + susunan section |
| `lib/screens/teacher/exam_creation/sections/basic_info_section.dart` | Form judul & deskripsi |
| `lib/screens/teacher/exam_creation/sections/config_section.dart` | Dropdown mapel, kelas, jenis, tipe, durasi, status |
| `lib/screens/teacher/exam_creation/sections/schedule_section.dart` | Date/time picker WIB → UTC |
| `lib/screens/teacher/exam_creation/sections/settings_section.dart` | Toggle acak soal & tampilkan hasil |
| `lib/screens/teacher/exam_creation/sections/status_indicator_section.dart` | Panel status ujian saat ini |
| `lib/screens/teacher/exam_creation/sections/file_upload_section.dart` | Upload file soal & jawaban |
| `lib/screens/teacher/exam_creation/sections/questions/question_section.dart` | Orchestrator MC/Essay/Campuran + bobot |
| `lib/screens/teacher/exam_creation/sections/questions/mc_question_dialog.dart` | Dialog tambah & edit soal MC |
| `lib/screens/teacher/exam_creation/sections/questions/essay_question_dialog.dart` | Dialog tambah & edit soal Essay |

### File Dimodifikasi
| Path | Perubahan |
|---|---|
| `lib/app_router.dart` | Ganti import ke file screen baru |
| `lib/screens/teacher/exam_creation_screen.dart` | Tambah komentar seksi (dokumentasi historis) |

### File Dihapus (di Task terakhir)
| Path |
|---|
| `lib/screens/teacher/exam_creation_screen.dart` |

---

## Task 1: Buat Struktur Folder

**Files:**
- Create: `lib/screens/teacher/exam_creation/` (folder)
- Create: `lib/screens/teacher/exam_creation/sections/` (folder)
- Create: `lib/screens/teacher/exam_creation/sections/questions/` (folder)

- [ ] **Step 1: Buat folder**

```bash
mkdir -p lib/screens/teacher/exam_creation/sections/questions
```

- [ ] **Step 2: Verifikasi struktur**

```bash
ls lib/screens/teacher/exam_creation/sections/questions
```

Expected: folder kosong tanpa error.

- [ ] **Step 3: Verifikasi versi Riverpod (penting untuk penggunaan `mounted` di Notifier)**

```bash
grep "flutter_riverpod" E:/Kuliah/Repo/cbt_system/pubspec.yaml
```

Jika versi `^2.x` atau lebih tinggi → `StateNotifier.mounted` tersedia, aman digunakan.
Jika versi `^1.x` → ganti semua `if (mounted)` di Notifier dengan pattern berikut:

```dart
// Ganti:  if (mounted) state = state.copyWith(isLoading: false);
// Dengan: try { state = state.copyWith(isLoading: false); } catch (_) {}
```

- [ ] **Step 4: Commit**

```bash
git add lib/screens/teacher/exam_creation/
git commit -m "chore: create exam_creation folder structure for refactor"
```

---

## Task 2: ExamCreationState

**Files:**
- Create: `lib/screens/teacher/exam_creation/exam_creation_notifier.dart`

- [ ] **Step 1: Buat file dengan ExamCreationState**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : exam_creation_notifier.dart
// Fungsi : State management dan business logic untuk halaman Buat Ujian
// Provider: examCreationProvider (autoDispose)
// ══════════════════════════════════════════════════════════════

import 'dart:io';
import 'dart:typed_data';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:file_picker/file_picker.dart';
import 'package:archive/archive.dart';
import '../../../services/exam_service.dart';
import '../../../providers/notification_provider.dart';

class ExamCreationState {
  // ── Basic Info ──────────────────────────────────────────────
  final String title;
  final String description;

  // ── Konfigurasi ─────────────────────────────────────────────
  final String? selectedSubjectId;
  final String? selectedClassId;
  final String? selectedExamTypeId;
  final String selectedStatus;
  final String examType;
  final int durationMinutes;
  final int mcWeight;

  // ── Jadwal (selalu UTC di state) ────────────────────────────
  final DateTime startTime;
  final DateTime endTime;

  // ── Pengaturan ──────────────────────────────────────────────
  final bool randomizeQuestions;
  final bool showResultsImmediately;

  // ── Soal ────────────────────────────────────────────────────
  final List<Map<String, dynamic>> mcQuestions;
  final List<Map<String, dynamic>> essayQuestions;

  // ── Soal hasil parsing (sementara) ──────────────────────────
  final List<Map<String, dynamic>> parsedMcQuestions;
  final List<Map<String, dynamic>> parsedEssayQuestions;
  final Map<int, String> mcAnswers;
  final Map<int, String> essayAnswers;

  // ── Dropdown data dari Supabase ─────────────────────────────
  final List<Map<String, dynamic>> subjects;
  final List<Map<String, dynamic>> classes;
  final List<Map<String, dynamic>> examTypes;

  // ── File upload (nama file untuk tampilan UI) ────────────────
  final String? questionsFileName;
  final String? answersFileName;

  // ── UI State ─────────────────────────────────────────────────
  final bool isLoading;
  final bool isParsing;
  final String? errorMessage;

  const ExamCreationState({
    this.title = '',
    this.description = '',
    this.selectedSubjectId,
    this.selectedClassId,
    this.selectedExamTypeId,
    this.selectedStatus = 'Draft',
    this.examType = 'multiple_choice',
    this.durationMinutes = 60,
    this.mcWeight = 50,
    required this.startTime,
    required this.endTime,
    this.randomizeQuestions = false,
    this.showResultsImmediately = true,
    this.mcQuestions = const [],
    this.essayQuestions = const [],
    this.parsedMcQuestions = const [],
    this.parsedEssayQuestions = const [],
    this.mcAnswers = const {},
    this.essayAnswers = const {},
    this.subjects = const [],
    this.classes = const [],
    this.examTypes = const [],
    this.questionsFileName,
    this.answersFileName,
    this.isLoading = false,
    this.isParsing = false,
    this.errorMessage,
  });

  // Deteksi apakah user sudah mengisi data (untuk konfirmasi back)
  bool get hasUnsavedData =>
      title.isNotEmpty ||
      description.isNotEmpty ||
      selectedSubjectId != null ||
      selectedClassId != null ||
      selectedExamTypeId != null ||
      mcQuestions.isNotEmpty ||
      essayQuestions.isNotEmpty;

  ExamCreationState copyWith({
    String? title,
    String? description,
    // nullable fields — null berarti "reset ke null" (intentional, bukan bug)
    Object? selectedSubjectId = _keep,
    Object? selectedClassId = _keep,
    Object? selectedExamTypeId = _keep,
    Object? questionsFileName = _keep,
    Object? answersFileName = _keep,
    Object? errorMessage = _keep,
    // non-nullable fields — null berarti "pertahankan nilai lama"
    String? selectedStatus,
    String? examType,
    int? durationMinutes,
    int? mcWeight,
    DateTime? startTime,
    DateTime? endTime,
    bool? randomizeQuestions,
    bool? showResultsImmediately,
    List<Map<String, dynamic>>? mcQuestions,
    List<Map<String, dynamic>>? essayQuestions,
    List<Map<String, dynamic>>? parsedMcQuestions,
    List<Map<String, dynamic>>? parsedEssayQuestions,
    Map<int, String>? mcAnswers,
    Map<int, String>? essayAnswers,
    List<Map<String, dynamic>>? subjects,
    List<Map<String, dynamic>>? classes,
    List<Map<String, dynamic>>? examTypes,
    bool? isLoading,
    bool? isParsing,
  }) {
    return ExamCreationState(
      title: title ?? this.title,
      description: description ?? this.description,
      selectedSubjectId: selectedSubjectId == _keep ? this.selectedSubjectId : selectedSubjectId as String?,
      selectedClassId: selectedClassId == _keep ? this.selectedClassId : selectedClassId as String?,
      selectedExamTypeId: selectedExamTypeId == _keep ? this.selectedExamTypeId : selectedExamTypeId as String?,
      questionsFileName: questionsFileName == _keep ? this.questionsFileName : questionsFileName as String?,
      answersFileName: answersFileName == _keep ? this.answersFileName : answersFileName as String?,
      errorMessage: errorMessage == _keep ? this.errorMessage : errorMessage as String?,
      selectedStatus: selectedStatus ?? this.selectedStatus,
      examType: examType ?? this.examType,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      mcWeight: mcWeight ?? this.mcWeight,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      randomizeQuestions: randomizeQuestions ?? this.randomizeQuestions,
      showResultsImmediately: showResultsImmediately ?? this.showResultsImmediately,
      mcQuestions: mcQuestions ?? this.mcQuestions,
      essayQuestions: essayQuestions ?? this.essayQuestions,
      parsedMcQuestions: parsedMcQuestions ?? this.parsedMcQuestions,
      parsedEssayQuestions: parsedEssayQuestions ?? this.parsedEssayQuestions,
      mcAnswers: mcAnswers ?? this.mcAnswers,
      essayAnswers: essayAnswers ?? this.essayAnswers,
      subjects: subjects ?? this.subjects,
      classes: classes ?? this.classes,
      examTypes: examTypes ?? this.examTypes,
      isLoading: isLoading ?? this.isLoading,
      isParsing: isParsing ?? this.isParsing,
    );
  }

  // Sentinel value untuk membedakan "tidak dipass" vs "dipass null"
  static const Object _keep = Object();
}
```

- [ ] **Step 2: Verifikasi**

```bash
cd E:/Kuliah/Repo/cbt_system && flutter analyze lib/screens/teacher/exam_creation/exam_creation_notifier.dart
```

Expected: no errors (hanya file state, belum ada notifier class).

- [ ] **Step 3: Commit**

```bash
git add lib/screens/teacher/exam_creation/exam_creation_notifier.dart
git commit -m "feat: add ExamCreationState with copyWith and hasUnsavedData"
```

---

## Task 3: ExamCreationNotifier — Inisialisasi & Basic Info

**Files:**
- Modify: `lib/screens/teacher/exam_creation/exam_creation_notifier.dart`

- [ ] **Step 1: Tambah class Notifier dan group Inisialisasi + Basic Info**

Tambahkan di bawah class `ExamCreationState`, sebelum sentinel `_keep`:

```dart
class ExamCreationNotifier extends StateNotifier<ExamCreationState> {
  final Ref _ref;
  static final _supabase = Supabase.instance.client;

  // Instance variables untuk file — tidak masuk state karena sementara
  File? _questionsFile;
  File? _answersFile;
  Uint8List? _questionsBytes;
  Uint8List? _answersBytes;

  ExamCreationNotifier(this._ref)
      : super(ExamCreationState(
          startTime: DateTime.now().toUtc().add(const Duration(hours: 1)),
          endTime: DateTime.now().toUtc().add(const Duration(hours: 2)),
        )) {
    loadInitialData();
  }

  // ========= GROUP: Inisialisasi =========

  // Memuat data awal dari Supabase dan menginisialisasi nilai default waktu
  // Dipanggil otomatis saat notifier dibuat
  Future<void> loadInitialData() async {
    debugPrint('=== [ExamCreation] loadInitialData() ===');
    try {
      final subjects = await _supabase
          .from('subjects')
          .select('id, name')
          .order('name');

      final classes = await _supabase
          .from('classes')
          .select('id, name, grade_level')
          .order('grade_level, name');

      final examTypes = await _supabase
          .from('exam_types')
          .select('id, name, duration_minutes')
          .order('name');

      final subjectList = List<Map<String, dynamic>>.from(subjects);
      final classList = List<Map<String, dynamic>>.from(classes);
      final examTypeList = List<Map<String, dynamic>>.from(examTypes);

      String? defaultExamTypeId;
      int defaultDuration = 60;
      if (examTypeList.isNotEmpty) {
        defaultExamTypeId = examTypeList.first['id'] as String;
        defaultDuration = examTypeList.first['duration_minutes'] as int;
      }

      state = state.copyWith(
        subjects: subjectList,
        classes: classList,
        examTypes: examTypeList,
        selectedSubjectId: subjectList.isNotEmpty ? subjectList.first['id'] as String : null,
        selectedClassId: classList.isNotEmpty ? classList.first['id'] as String : null,
        selectedExamTypeId: defaultExamTypeId,
        durationMinutes: defaultDuration,
      );

      debugPrint('[ExamCreation] Data berhasil dimuat');
    } catch (e, stackTrace) {
      debugPrint('[ExamCreation] ERROR loadInitialData: $e');
      debugPrint('[ExamCreation] StackTrace: $stackTrace');
      _ref.read(notificationProvider.notifier).showError('Gagal memuat data: $e');
    }
  }

  // ========= GROUP: Basic Info =========

  // Update judul ujian di state
  // Dipanggil oleh: basic_info_section.dart → TextFormField onChanged
  void updateTitle(String value) => state = state.copyWith(title: value);

  // Update deskripsi ujian di state
  // Dipanggil oleh: basic_info_section.dart → TextFormField onChanged
  void updateDescription(String value) => state = state.copyWith(description: value);
}
```

- [ ] **Step 2: Tambah provider definition di baris paling bawah file**

```dart
// Provider definition — autoDispose agar state bersih saat keluar halaman
final examCreationProvider =
    StateNotifierProvider.autoDispose<ExamCreationNotifier, ExamCreationState>(
  (ref) => ExamCreationNotifier(ref),
);
```

- [ ] **Step 3: Verifikasi**

```bash
cd E:/Kuliah/Repo/cbt_system && flutter analyze lib/screens/teacher/exam_creation/exam_creation_notifier.dart
```

Expected: no errors.

- [ ] **Step 4: Commit**

```bash
git add lib/screens/teacher/exam_creation/exam_creation_notifier.dart
git commit -m "feat: add ExamCreationNotifier with loadInitialData and basic info methods"
```

---

## Task 4: Notifier — Konfigurasi, Jadwal & Pengaturan

**Files:**
- Modify: `lib/screens/teacher/exam_creation/exam_creation_notifier.dart`

- [ ] **Step 1: Tambah group Konfigurasi di dalam class Notifier**

```dart
  // ========= GROUP: Konfigurasi =========

  // Memilih mata pelajaran dan mereset daftar soal
  // Dipanggil oleh: config_section.dart → Dropdown Mata Pelajaran
  void selectSubject(String id) {
    state = state.copyWith(
      selectedSubjectId: id,
      mcQuestions: [],
      essayQuestions: [],
    );
  }

  // Dipanggil oleh: config_section.dart → Dropdown Kelas
  void selectClass(String id) =>
      state = state.copyWith(selectedClassId: id);

  // Set tipe ujian dan auto-update durasi sesuai tipe yang dipilih
  // Dipanggil oleh: config_section.dart → Dropdown Tipe Ujian
  void selectExamType(String id) {
    final selected = state.examTypes.firstWhere(
      (t) => t['id'] == id,
      orElse: () => {},
    );
    state = state.copyWith(
      selectedExamTypeId: id,
      durationMinutes: selected['duration_minutes'] as int? ?? state.durationMinutes,
    );
  }

  // Dipanggil oleh: config_section.dart → Dropdown Status
  void selectStatus(String status) =>
      state = state.copyWith(selectedStatus: status);

  // Dipanggil oleh: config_section.dart → Dropdown Jenis Ujian
  void selectExamFormat(String format) =>
      state = state.copyWith(examType: format);

  // Dipanggil oleh: config_section.dart → TextFormField Durasi
  void updateDuration(int minutes) =>
      state = state.copyWith(durationMinutes: minutes);

  // Update bobot PG (0-100), input di luar range diabaikan
  // Dipanggil oleh: question_section.dart → input bobot PG
  void updateMcWeight(int weight) {
    if (weight < 0 || weight > 100) return;
    state = state.copyWith(mcWeight: weight);
  }

  // ========= GROUP: Jadwal =========

  // Menerima waktu WIB dari picker → konversi ke UTC → simpan ke state
  // Dipanggil oleh: schedule_section.dart → picker Waktu Mulai
  void updateStartTime(DateTime wibTime) {
    state = state.copyWith(
      startTime: wibTime.subtract(const Duration(hours: 7)),
    );
  }

  // Menerima waktu WIB dari picker → konversi ke UTC → simpan ke state
  // Dipanggil oleh: schedule_section.dart → picker Waktu Selesai
  void updateEndTime(DateTime wibTime) {
    state = state.copyWith(
      endTime: wibTime.subtract(const Duration(hours: 7)),
    );
  }

  // Konversi UTC → WIB untuk tampilan ke user
  // Dipanggil oleh: schedule_section.dart untuk display
  DateTime toWib(DateTime utc) => utc.add(const Duration(hours: 7));

  // ========= GROUP: Pengaturan =========

  // Dipanggil oleh: settings_section.dart → SwitchListTile Acak Soal
  void toggleRandomizeQuestions() =>
      state = state.copyWith(randomizeQuestions: !state.randomizeQuestions);

  // Dipanggil oleh: settings_section.dart → SwitchListTile Tampilkan Hasil
  void toggleShowResultsImmediately() =>
      state = state.copyWith(showResultsImmediately: !state.showResultsImmediately);
```

- [ ] **Step 2: Verifikasi**

```bash
cd E:/Kuliah/Repo/cbt_system && flutter analyze lib/screens/teacher/exam_creation/exam_creation_notifier.dart
```

Expected: no errors.

- [ ] **Step 3: Commit**

```bash
git add lib/screens/teacher/exam_creation/exam_creation_notifier.dart
git commit -m "feat: add config, schedule, and settings methods to ExamCreationNotifier"
```

---

## Task 5: Notifier — Soal MC & Essay

**Files:**
- Modify: `lib/screens/teacher/exam_creation/exam_creation_notifier.dart`

- [ ] **Step 1: Tambah group Soal MC dan Essay**

```dart
  // ========= GROUP: Soal Pilihan Ganda =========

  // Tambah soal MC baru ke daftar
  // Dipanggil oleh: mc_question_dialog.dart → tombol Tambah
  void addMcQuestion(Map<String, dynamic> question) {
    state = state.copyWith(mcQuestions: [...state.mcQuestions, question]);
  }

  // Update soal MC pada index tertentu
  // Dipanggil oleh: mc_question_dialog.dart → tombol Simpan (mode edit)
  void updateMcQuestion(int index, Map<String, dynamic> question) {
    final updated = [...state.mcQuestions];
    updated[index] = question;
    state = state.copyWith(mcQuestions: updated);
  }

  // Hapus soal MC pada index tertentu
  // Dipanggil oleh: question_section.dart → tombol hapus per soal card
  void deleteMcQuestion(int index) {
    final updated = [...state.mcQuestions]..removeAt(index);
    state = state.copyWith(mcQuestions: updated);
  }

  // ========= GROUP: Soal Essay =========

  // Tambah soal essay baru ke daftar
  // Dipanggil oleh: essay_question_dialog.dart → tombol Tambah
  void addEssayQuestion(Map<String, dynamic> question) {
    state = state.copyWith(essayQuestions: [...state.essayQuestions, question]);
  }

  // Update soal essay pada index tertentu
  // Dipanggil oleh: essay_question_dialog.dart → tombol Simpan (mode edit)
  void updateEssayQuestion(int index, Map<String, dynamic> question) {
    final updated = [...state.essayQuestions];
    updated[index] = question;
    state = state.copyWith(essayQuestions: updated);
  }

  // Hapus soal essay pada index tertentu
  // Dipanggil oleh: question_section.dart → tombol hapus per soal card
  void deleteEssayQuestion(int index) {
    final updated = [...state.essayQuestions]..removeAt(index);
    state = state.copyWith(essayQuestions: updated);
  }
```

- [ ] **Step 2: Verifikasi**

```bash
cd E:/Kuliah/Repo/cbt_system && flutter analyze lib/screens/teacher/exam_creation/exam_creation_notifier.dart
```

Expected: no errors.

- [ ] **Step 3: Commit**

```bash
git add lib/screens/teacher/exam_creation/exam_creation_notifier.dart
git commit -m "feat: add MC and essay question CRUD methods to ExamCreationNotifier"
```

---

## Task 6: Notifier — File Upload & Submit

**Files:**
- Modify: `lib/screens/teacher/exam_creation/exam_creation_notifier.dart`

- [ ] **Step 1: Tambah group File Upload**

```dart
  // ========= GROUP: File Upload =========

  // Buka file picker untuk file soal (.txt / .docx)
  // Dipanggil oleh: file_upload_section.dart → tombol pilih file soal
  Future<void> pickQuestionsFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['txt', 'docx'],
        allowMultiple: false,
      );
      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;
        if (kIsWeb) {
          _questionsBytes = file.bytes;
        } else {
          _questionsFile = File(file.path!);
        }
        state = state.copyWith(questionsFileName: file.name);
      }
    } catch (e, stackTrace) {
      debugPrint('[ExamCreation] ERROR pickQuestionsFile: $e');
      debugPrint('[ExamCreation] StackTrace: $stackTrace');
    }
  }

  // Buka file picker untuk file kunci jawaban (.txt / .docx)
  // Dipanggil oleh: file_upload_section.dart → tombol pilih file jawaban
  Future<void> pickAnswersFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['txt', 'docx'],
        allowMultiple: false,
      );
      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;
        if (kIsWeb) {
          _answersBytes = file.bytes;
        } else {
          _answersFile = File(file.path!);
        }
        state = state.copyWith(answersFileName: file.name);
      }
    } catch (e, stackTrace) {
      debugPrint('[ExamCreation] ERROR pickAnswersFile: $e');
      debugPrint('[ExamCreation] StackTrace: $stackTrace');
    }
  }

  // Parse file soal dan jawaban → isi mcQuestions / essayQuestions
  // Dipanggil oleh: file_upload_section.dart → tombol Upload & Preview
  Future<void> parseFiles() async {
    if (state.questionsFileName == null) {
      state = state.copyWith(errorMessage: 'Pilih file soal terlebih dahulu');
      return;
    }
    debugPrint('=== [ExamCreation] parseFiles() ===');
    state = state.copyWith(isParsing: true, errorMessage: null);
    try {
      // Ambil konten file soal
      String questionsContent = await _readFileContent(
        _questionsFile, _questionsBytes, state.questionsFileName!);

      // Ambil konten file jawaban (jika ada)
      String? answersContent;
      if (state.answersFileName != null) {
        answersContent = await _readFileContent(
          _answersFile, _answersBytes, state.answersFileName!);
      }

      // Parse sesuai format file
      final parsed = _parseQuestionsContent(questionsContent, answersContent);
      debugPrint('[ExamCreation] Parsed ${parsed['mc']?.length ?? 0} soal MC');
      debugPrint('[ExamCreation] Parsed ${parsed['essay']?.length ?? 0} soal Essay');

      state = state.copyWith(
        mcQuestions: [...state.mcQuestions, ...parsed['mc'] ?? []],
        essayQuestions: [...state.essayQuestions, ...parsed['essay'] ?? []],
      );
      debugPrint('=== [ExamCreation] parseFiles() SELESAI ===');
    } catch (e, stackTrace) {
      debugPrint('[ExamCreation] ERROR parseFiles: $e');
      debugPrint('[ExamCreation] StackTrace: $stackTrace');
      state = state.copyWith(errorMessage: 'Gagal memproses file: $e');
    } finally {
      // CATATAN: StateNotifier memiliki getter `mounted` di flutter_riverpod ^2.x.
      // Verifikasi dengan: flutter pub deps | grep riverpod
      // Jika versi < 2.x, ganti dengan try/catch tanpa mounted check.
      if (mounted) state = state.copyWith(isParsing: false);
    }
  }

  // Helper: baca konten file sebagai String (support mobile File & web Uint8List)
  Future<String> _readFileContent(
      File? file, Uint8List? bytes, String fileName) async {
    if (fileName.endsWith('.docx')) {
      final docxBytes = bytes ?? await file!.readAsBytes();
      return _extractTextFromDocx(docxBytes);
    }
    if (bytes != null) return String.fromCharCodes(bytes);
    return await file!.readAsString();
  }

  // Helper: ekstrak teks dari file DOCX menggunakan package archive
  String _extractTextFromDocx(Uint8List bytes) {
    final archive = ZipDecoder().decodeBytes(bytes);
    final wordXml = archive.findFile('word/document.xml');
    if (wordXml == null) return '';
    final content = String.fromCharCodes(wordXml.content as List<int>);
    return content
        .replaceAll(RegExp(r'<[^>]+>'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  // Helper: parse teks soal menjadi list MC dan Essay
  // CATATAN: Jangan salin dari _parseFiles() — itu hanya orchestrator.
  // Salin dari _parseQuestions() (line ~1892) dan _parseAnswers() (line ~1993)
  // di file lama exam_creation_screen.dart, lalu gabungkan outputnya:
  //   - _parseQuestions() → daftar soal MC dan Essay
  //   - _parseAnswers()   → mapping jawaban per soal
  //   - Merge jawaban ke soal → output {'mc': [...], 'essay': [...]}
  Map<String, List<Map<String, dynamic>>> _parseQuestionsContent(
      String questionsContent, String? answersContent) {
    // TODO: Implementasikan dengan menyalin _parseQuestions() + _parseAnswers()
    // dari lib/screens/teacher/exam_creation_screen.dart
    return {'mc': [], 'essay': []};
  }
```

- [ ] **Step 2: Tambah group Submit**

```dart
  // ========= GROUP: Submit =========

  // Validasi bisnis dan simpan ujian + soal ke Supabase
  // Dipanggil oleh: exam_creation_screen.dart → _handleSubmit()
  //                 (setelah formKey.currentState!.validate() = true)
  // Return: true jika berhasil, false jika gagal
  Future<bool> createExam() async {
    debugPrint('=== [ExamCreation] createExam() dipanggil ===');
    debugPrint('[ExamCreation] examType: ${state.examType}');
    debugPrint('[ExamCreation] mcQuestions: ${state.mcQuestions.length} soal');
    debugPrint('[ExamCreation] essayQuestions: ${state.essayQuestions.length} soal');
    debugPrint('[ExamCreation] subjectId: ${state.selectedSubjectId}');
    debugPrint('[ExamCreation] classId: ${state.selectedClassId}');
    debugPrint('[ExamCreation] startTime: ${state.startTime}');
    debugPrint('[ExamCreation] endTime: ${state.endTime}');

    // Validasi bisnis
    if (state.examType == 'multiple_choice' && state.mcQuestions.isEmpty) {
      _ref.read(notificationProvider.notifier)
          .showError('Harus ada minimal 1 soal Pilihan Ganda');
      return false;
    }
    if (state.examType == 'essay' && state.essayQuestions.isEmpty) {
      _ref.read(notificationProvider.notifier)
          .showError('Harus ada minimal 1 soal Essay');
      return false;
    }
    if (state.examType == 'campuran' &&
        state.mcQuestions.isEmpty &&
        state.essayQuestions.isEmpty) {
      _ref.read(notificationProvider.notifier)
          .showError('Harus ada minimal 1 soal');
      return false;
    }
    if (!state.endTime.isAfter(state.startTime)) {
      _ref.read(notificationProvider.notifier)
          .showError('Waktu selesai harus setelah waktu mulai');
      return false;
    }

    state = state.copyWith(isLoading: true);
    try {
      // Auto-kalkulasi mc_weight
      final int mcWeight;
      if (state.mcQuestions.isNotEmpty && state.essayQuestions.isEmpty) {
        mcWeight = 100;
      } else if (state.mcQuestions.isEmpty && state.essayQuestions.isNotEmpty) {
        mcWeight = 0;
      } else if (state.mcQuestions.isEmpty && state.essayQuestions.isEmpty) {
        mcWeight = 50;
      } else {
        mcWeight = state.mcWeight;
      }

      final examData = {
        'title': state.title.trim(),
        'description': state.description.trim(),
        'subject_id': state.selectedSubjectId,
        'class_id': state.selectedClassId,
        'exam_type_id': state.selectedExamTypeId,
        'start_time': state.startTime.toIso8601String(),
        'end_time': state.endTime.toIso8601String(),
        'status': state.selectedStatus,
        'randomize_questions': state.randomizeQuestions,
        'show_results_immediately': state.showResultsImmediately,
        'max_attempts': 1,       // hardcoded, tidak configurable
        'mc_weight': mcWeight,
      };

      debugPrint('[ExamCreation] Mengirim data ke ExamService...');
      final createdExam = await ExamService.createExam(examData);
      debugPrint('[ExamCreation] Exam berhasil dibuat. id: ${createdExam['id']}');

      await _saveQuestions(createdExam['id'] as String);

      debugPrint('=== [ExamCreation] createExam() SELESAI ===');
      return true;
    } catch (e, stackTrace) {
      debugPrint('=== [ExamCreation] ERROR di createExam() ===');
      debugPrint('[ExamCreation] Error: $e');
      debugPrint('[ExamCreation] StackTrace: $stackTrace');
      _ref.read(notificationProvider.notifier)
          .showError('Gagal membuat ujian: $e');
      return false;
    } finally {
      // Sama seperti di parseFiles() — verifikasi versi Riverpod sebelum menggunakan mounted
      if (mounted) state = state.copyWith(isLoading: false);
    }
  }

  // Simpan semua soal MC dan Essay ke Supabase
  // Private — dipanggil oleh createExam()
  Future<void> _saveQuestions(String examId) async {
    debugPrint('[ExamCreation] _saveQuestions() untuk examId: $examId');
    debugPrint('[ExamCreation] Total MC: ${state.mcQuestions.length}');
    debugPrint('[ExamCreation] Total Essay: ${state.essayQuestions.length}');
    try {
      // TODO: Salin logika _saveQuestions() dari file lama exam_creation_screen.dart
      // Pastikan semua soal MC dan Essay tersimpan beserta options-nya ke Supabase.
      // Log di sini HANYA setelah loop selesai — jangan log "berhasil" sebelum logic ada.
      debugPrint('[ExamCreation] Semua soal berhasil disimpan.');
    } catch (e, stackTrace) {
      debugPrint('[ExamCreation] ERROR _saveQuestions: $e');
      debugPrint('[ExamCreation] StackTrace: $stackTrace');
      rethrow; // lempar ke createExam() agar tertangkap di catch atasnya
    }
  }
```

> **Catatan implementasi:** Salin logika `_parseFiles()` dan `_saveQuestions()` dari
> file lama `lib/screens/teacher/exam_creation_screen.dart` ke method yang sesuai.
> Jangan tulis ulang dari nol — gunakan file lama sebagai referensi.

- [ ] **Step 3: Verifikasi**

```bash
cd E:/Kuliah/Repo/cbt_system && flutter analyze lib/screens/teacher/exam_creation/exam_creation_notifier.dart
```

Expected: no errors.

- [ ] **Step 4: Commit**

```bash
git add lib/screens/teacher/exam_creation/exam_creation_notifier.dart
git commit -m "feat: add file upload and createExam methods to ExamCreationNotifier"
```

---

## Task 7: SettingsSection

**Files:**
- Create: `lib/screens/teacher/exam_creation/sections/settings_section.dart`

- [ ] **Step 1: Buat file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : settings_section.dart
// SECTION: Pengaturan
// Fungsi : Toggle acak soal dan tampilkan hasil langsung
// State  : ExamCreationState via examCreationProvider
// Methods: toggleRandomizeQuestions(), toggleShowResultsImmediately()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../exam_creation_notifier.dart';

class SettingsSection extends ConsumerWidget {
  const SettingsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examCreationProvider);
    final notifier = ref.read(examCreationProvider.notifier);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Pengaturan',
                style: Theme.of(context).textTheme.headlineSmall),
            SwitchListTile(
              title: const Text('Acak Soal'),
              subtitle: const Text('Mengacak urutan soal secara acak'),
              value: state.randomizeQuestions,
              onChanged: (_) => notifier.toggleRandomizeQuestions(),
            ),
            SwitchListTile(
              title: const Text('Tampilkan Hasil Langsung'),
              subtitle: const Text('Siswa bisa melihat hasil setelah selesai'),
              value: state.showResultsImmediately,
              onChanged: (_) => notifier.toggleShowResultsImmediately(),
            ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: Verifikasi**

```bash
cd E:/Kuliah/Repo/cbt_system && flutter analyze lib/screens/teacher/exam_creation/sections/settings_section.dart
```

Expected: no errors.

- [ ] **Step 3: Commit**

```bash
git add lib/screens/teacher/exam_creation/sections/settings_section.dart
git commit -m "feat: add SettingsSection widget"
```

---

## Task 8: BasicInfoSection

**Files:**
- Create: `lib/screens/teacher/exam_creation/sections/basic_info_section.dart`

- [ ] **Step 1: Buat file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : basic_info_section.dart
// SECTION: Informasi Dasar
// Fungsi : Form input judul dan deskripsi ujian
// State  : ExamCreationState via examCreationProvider
// Methods: updateTitle(), updateDescription()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../exam_creation_notifier.dart';

class BasicInfoSection extends ConsumerWidget {
  const BasicInfoSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(examCreationProvider.notifier);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Informasi Dasar',
                style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 16),
            // CATATAN trade-off: TextFormField ini menggunakan initialValue (bukan
            // TextEditingController). Artinya jika widget di-rebuild dari nol
            // (misal setelah orientation change), teks yang sudah diketik tidak
            // hilang selama state Notifier masih ada — tapi initialValue hanya
            // dibaca sekali saat widget pertama dibuat.
            // Untuk screen creation (bukan edit), ini adalah trade-off yang acceptable.
            // JANGAN tambahkan TextEditingController di sini tanpa alasan kuat.
            TextFormField(
              decoration: const InputDecoration(
                labelText: 'Judul Ujian',
                border: OutlineInputBorder(),
              ),
              onChanged: notifier.updateTitle,
              validator: (value) =>
                  (value == null || value.trim().isEmpty)
                      ? 'Judul ujian harus diisi'
                      : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              decoration: const InputDecoration(
                labelText: 'Deskripsi (Opsional)',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
              onChanged: notifier.updateDescription,
            ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: Verifikasi**

```bash
cd E:/Kuliah/Repo/cbt_system && flutter analyze lib/screens/teacher/exam_creation/sections/basic_info_section.dart
```

- [ ] **Step 3: Commit**

```bash
git add lib/screens/teacher/exam_creation/sections/basic_info_section.dart
git commit -m "feat: add BasicInfoSection widget"
```

---

## Task 9: ScheduleSection

**Files:**
- Create: `lib/screens/teacher/exam_creation/sections/schedule_section.dart`

- [ ] **Step 1: Buat file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : schedule_section.dart
// SECTION: Jadwal Ujian
// Fungsi : Date/time picker untuk waktu mulai dan selesai
//          Picker menampilkan WIB, state menyimpan UTC
// State  : ExamCreationState via examCreationProvider
// Methods: updateStartTime(), updateEndTime(), toWib()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../exam_creation_notifier.dart';

class ScheduleSection extends ConsumerWidget {
  const ScheduleSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examCreationProvider);
    final notifier = ref.read(examCreationProvider.notifier);

    // Tampilkan dalam WIB (UTC+7)
    final startWib = notifier.toWib(state.startTime);
    final endWib = notifier.toWib(state.endTime);
    final fmt = DateFormat('dd MMM yyyy, HH:mm', 'id_ID');

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Jadwal Ujian',
                style: Theme.of(context).textTheme.headlineSmall),
            ListTile(
              title: const Text('Waktu Mulai'),
              subtitle: Text(fmt.format(startWib)),
              trailing: TextButton(
                onPressed: () => _pickDateTime(context, startWib,
                    (dt) => notifier.updateStartTime(dt)),
                child: const Text('Pilih'),
              ),
            ),
            ListTile(
              title: const Text('Waktu Selesai'),
              subtitle: Text(fmt.format(endWib)),
              trailing: TextButton(
                onPressed: () => _pickDateTime(context, endWib,
                    (dt) => notifier.updateEndTime(dt)),
                child: const Text('Pilih'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Tampilkan date picker lalu time picker secara berurutan
  // DateTime yang dikembalikan adalah WIB — konversi ke UTC dilakukan di Notifier
  Future<void> _pickDateTime(
    BuildContext context,
    DateTime initialWib,
    void Function(DateTime) onSelected,
  ) async {
    final date = await showDatePicker(
      context: context,
      initialDate: initialWib,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date == null || !context.mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initialWib),
    );
    if (time == null) return;

    onSelected(DateTime(date.year, date.month, date.day, time.hour, time.minute));
  }
}
```

- [ ] **Step 2: Verifikasi intl & locale**

```bash
# Pastikan intl ada di pubspec.yaml
grep "intl" E:/Kuliah/Repo/cbt_system/pubspec.yaml

# Pastikan initializeDateFormatting dipanggil di main.dart
grep "initializeDateFormatting" E:/Kuliah/Repo/cbt_system/lib/main.dart
```

Jika `initializeDateFormatting` belum ada di `main.dart`, tambahkan sebelum `runApp()`:

```dart
import 'package:intl/date_symbol_data_local.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id', null); // ← tambahkan ini
  // ... inisialisasi lainnya
  runApp(const MyApp());
}
```

Tanpa ini, `DateFormat('dd MMM yyyy, HH:mm', 'id_ID')` akan render bulan
dalam bahasa Inggris (Jan, Feb, dst) bukan Indonesia (Jan, Feb tetap sama
tapi nama hari berbeda).

- [ ] **Step 3: Verifikasi**

```bash
cd E:/Kuliah/Repo/cbt_system && flutter analyze lib/screens/teacher/exam_creation/sections/schedule_section.dart
```

- [ ] **Step 4: Commit**

```bash
git add lib/screens/teacher/exam_creation/sections/schedule_section.dart
git commit -m "feat: add ScheduleSection widget with WIB/UTC conversion"
```

---

## Task 10: ConfigSection

**Files:**
- Create: `lib/screens/teacher/exam_creation/sections/config_section.dart`

- [ ] **Step 1: Buat file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : config_section.dart
// SECTION: Konfigurasi Ujian
// Fungsi : Dropdown mata pelajaran, kelas, jenis ujian,
//          tipe ujian, durasi, dan status ujian
// State  : ExamCreationState via examCreationProvider
// Methods: selectSubject(), selectClass(), selectExamType(),
//          selectStatus(), selectExamFormat(), updateDuration()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../exam_creation_notifier.dart';

class ConfigSection extends ConsumerWidget {
  const ConfigSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examCreationProvider);
    final notifier = ref.read(examCreationProvider.notifier);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Konfigurasi Ujian',
                style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 16),

            // Mata Pelajaran
            DropdownButtonFormField<String>(
              value: state.selectedSubjectId,
              decoration: const InputDecoration(
                labelText: 'Mata Pelajaran',
                border: OutlineInputBorder(),
              ),
              items: state.subjects.map((s) => DropdownMenuItem<String>(
                value: s['id'] as String,
                child: Text(s['name'] as String,
                    overflow: TextOverflow.ellipsis),
              )).toList(),
              onChanged: (v) { if (v != null) notifier.selectSubject(v); },
              validator: (v) => v == null ? 'Pilih mata pelajaran' : null,
            ),
            const SizedBox(height: 12),

            // Kelas
            DropdownButtonFormField<String>(
              value: state.selectedClassId,
              decoration: const InputDecoration(
                labelText: 'Kelas',
                border: OutlineInputBorder(),
              ),
              items: state.classes.map((c) => DropdownMenuItem<String>(
                value: c['id'] as String,
                child: Text('${c['name']} (Kelas ${c['grade_level']})',
                    overflow: TextOverflow.ellipsis),
              )).toList(),
              onChanged: (v) { if (v != null) notifier.selectClass(v); },
              validator: (v) => v == null ? 'Pilih kelas' : null,
            ),
            const SizedBox(height: 12),

            // Jenis Ujian (format soal)
            DropdownButtonFormField<String>(
              value: state.examType,
              decoration: const InputDecoration(
                labelText: 'Jenis Ujian',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'multiple_choice', child: Text('Pilihan Ganda')),
                DropdownMenuItem(value: 'essay', child: Text('Essay')),
                DropdownMenuItem(value: 'campuran', child: Text('Campuran (MC + Essay)')),
              ],
              onChanged: (v) { if (v != null) notifier.selectExamFormat(v); },
            ),
            const SizedBox(height: 12),

            // Tipe Ujian (UTS, UAS, dll dari DB)
            DropdownButtonFormField<String>(
              value: state.selectedExamTypeId,
              decoration: const InputDecoration(
                labelText: 'Tipe Ujian',
                border: OutlineInputBorder(),
              ),
              items: state.examTypes.map((t) => DropdownMenuItem<String>(
                value: t['id'] as String,
                child: Text('${t['name']} (${t['duration_minutes']} menit)',
                    overflow: TextOverflow.ellipsis),
              )).toList(),
              onChanged: (v) { if (v != null) notifier.selectExamType(v); },
              validator: (v) => v == null ? 'Pilih tipe ujian' : null,
            ),
            const SizedBox(height: 12),

            // Durasi
            TextFormField(
              initialValue: state.durationMinutes.toString(),
              decoration: const InputDecoration(
                labelText: 'Durasi (menit)',
                border: OutlineInputBorder(),
                suffixIcon: Icon(Icons.timer),
              ),
              keyboardType: TextInputType.number,
              onChanged: (v) {
                final parsed = int.tryParse(v);
                if (parsed != null) notifier.updateDuration(parsed);
              },
              validator: (v) {
                final d = int.tryParse(v ?? '');
                if (d == null || d <= 0) return 'Durasi harus lebih dari 0';
                return null;
              },
            ),
            const SizedBox(height: 12),

            // Status
            DropdownButtonFormField<String>(
              value: state.selectedStatus,
              decoration: const InputDecoration(
                labelText: 'Status Ujian',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'Draft', child: Text('Draft')),
                DropdownMenuItem(value: 'Scheduled', child: Text('Terjadwal')),
                DropdownMenuItem(value: 'Active', child: Text('Aktif')),
                DropdownMenuItem(value: 'Inactive', child: Text('Tidak Aktif')),
              ],
              onChanged: (v) { if (v != null) notifier.selectStatus(v); },
            ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: Verifikasi**

```bash
cd E:/Kuliah/Repo/cbt_system && flutter analyze lib/screens/teacher/exam_creation/sections/config_section.dart
```

- [ ] **Step 3: Commit**

```bash
git add lib/screens/teacher/exam_creation/sections/config_section.dart
git commit -m "feat: add ConfigSection widget with all dropdowns"
```

---

## Task 11: StatusIndicatorSection

**Files:**
- Create: `lib/screens/teacher/exam_creation/sections/status_indicator_section.dart`

- [ ] **Step 1: Buat file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : status_indicator_section.dart
// SECTION: Status Ujian
// Fungsi : Panel informasi status ujian saat ini (warna + deskripsi)
// State  : ExamCreationState via examCreationProvider
// Helpers: _getStatusLabel, _getStatusDescription, _getStatusColor,
//          _getStatusBackgroundColor, _getStatusBorderColor, _getStatusIcon
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../exam_creation_notifier.dart';

class StatusIndicatorSection extends ConsumerWidget {
  const StatusIndicatorSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examCreationProvider);
    final status = state.selectedStatus;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Status Ujian',
                style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _getStatusBackgroundColor(status, context),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: _getStatusBorderColor(status, context),
                ),
              ),
              child: Row(
                children: [
                  Icon(_getStatusIcon(status),
                      color: _getStatusColor(status, context)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Status Saat Ini: ${_getStatusLabel(status)}',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(color: _getStatusColor(status, context),
                                         fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _getStatusDescription(status),
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: Theme.of(context)
                                  .colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getStatusLabel(String status) {
    return switch (status) {
      'Draft' => 'Draft',
      'Scheduled' => 'Terjadwal',
      'Active' => 'Aktif',
      'Inactive' => 'Tidak Aktif',
      _ => status,
    };
  }

  String _getStatusDescription(String status) {
    return switch (status) {
      'Draft' => 'Ujian belum dipublikasikan. Siswa belum bisa melihat ujian ini.',
      'Scheduled' => 'Ujian akan aktif sesuai jadwal yang ditentukan.',
      'Active' => 'Ujian sedang aktif. Siswa dapat mengikuti ujian sekarang.',
      'Inactive' => 'Ujian tidak aktif. Siswa tidak dapat mengikuti ujian.',
      _ => '',
    };
  }

  Color _getStatusColor(String status, BuildContext context) {
    return switch (status) {
      'Draft' => Colors.grey,
      'Scheduled' => Colors.blue,
      'Active' => Colors.green,
      'Inactive' => Colors.red,
      _ => Theme.of(context).colorScheme.onSurface,
    };
  }

  Color _getStatusBackgroundColor(String status, BuildContext context) {
    return _getStatusColor(status, context).withValues(alpha: 0.08);
  }

  Color _getStatusBorderColor(String status, BuildContext context) {
    return _getStatusColor(status, context).withValues(alpha: 0.3);
  }

  IconData _getStatusIcon(String status) {
    return switch (status) {
      'Draft' => Icons.edit_note,
      'Scheduled' => Icons.schedule,
      'Active' => Icons.play_circle_outline,
      'Inactive' => Icons.pause_circle_outline,
      _ => Icons.info_outline,
    };
  }
}
```

- [ ] **Step 2: Verifikasi**

```bash
cd E:/Kuliah/Repo/cbt_system && flutter analyze lib/screens/teacher/exam_creation/sections/status_indicator_section.dart
```

- [ ] **Step 3: Commit**

```bash
git add lib/screens/teacher/exam_creation/sections/status_indicator_section.dart
git commit -m "feat: add StatusIndicatorSection widget"
```

---

## Task 12: FileUploadSection

**Files:**
- Create: `lib/screens/teacher/exam_creation/sections/file_upload_section.dart`

- [ ] **Step 1: Buat file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : file_upload_section.dart
// SECTION: Upload File
// Fungsi : Upload file soal (.txt/.docx) dan file kunci jawaban,
//          parsing ke daftar soal, download template
// State  : ExamCreationState via examCreationProvider
// Methods: pickQuestionsFile(), pickAnswersFile(), parseFiles()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../exam_creation_notifier.dart';

class FileUploadSection extends ConsumerWidget {
  const FileUploadSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examCreationProvider);
    final notifier = ref.read(examCreationProvider.notifier);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Upload File',
                style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 16),

            // File Soal
            _FilePickerCard(
              title: 'File Soal (Questions)',
              icon: Icons.description,
              fileName: state.questionsFileName,
              onPick: notifier.pickQuestionsFile,
            ),
            const SizedBox(height: 12),

            // File Kunci Jawaban
            _FilePickerCard(
              title: 'File Kunci Jawaban (Answers)',
              icon: Icons.key,
              fileName: state.answersFileName,
              onPick: notifier.pickAnswersFile,
            ),
            const SizedBox(height: 16),

            // Download Template
            OutlinedButton.icon(
              onPressed: () => _showTemplateInfo(context),
              icon: const Icon(Icons.download),
              label: const Text('Download Template'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
              ),
            ),
            const SizedBox(height: 8),

            // Upload & Preview
            FilledButton.icon(
              onPressed: state.isParsing ? null : notifier.parseFiles,
              icon: state.isParsing
                  ? const SizedBox(
                      width: 16, height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2,
                          color: Colors.white))
                  : const Icon(Icons.upload),
              label: Text(state.isParsing ? 'Memproses...' : 'Upload & Preview'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
              ),
            ),

            // Error message
            if (state.errorMessage != null) ...[
              const SizedBox(height: 8),
              Text(
                state.errorMessage!,
                style: TextStyle(
                    color: Theme.of(context).colorScheme.error, fontSize: 12),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showTemplateInfo(BuildContext context) {
    // TODO: Salin _showTemplateDialog() dan _showTemplateContent() dari file lama
    // (lib/screens/teacher/exam_creation_screen.dart, sekitar line 1657-1742)
    // Dialog ini menampilkan template format file soal yang bisa di-select/copy user.
    // PENTING: Jangan biarkan placeholder ini ter-commit — teks placeholder
    // akan terlihat oleh user di production.
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Template File'),
        // TODO: Ganti content ini dengan konten template dari file lama
        content: const Text('(Implementasikan dari _showTemplateDialog di file lama)'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }
}

// Sub-widget card untuk satu tombol file picker
class _FilePickerCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final String? fileName;
  final VoidCallback onPick;

  const _FilePickerCard({
    required this.title,
    required this.icon,
    required this.fileName,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPick,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(color: Theme.of(context).colorScheme.outline),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                fileName ?? title,
                style: TextStyle(
                  color: fileName != null
                      ? Theme.of(context).colorScheme.onSurface
                      : Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const Icon(Icons.upload_file),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: Verifikasi**

```bash
cd E:/Kuliah/Repo/cbt_system && flutter analyze lib/screens/teacher/exam_creation/sections/file_upload_section.dart
```

- [ ] **Step 3: Commit**

```bash
git add lib/screens/teacher/exam_creation/sections/file_upload_section.dart
git commit -m "feat: add FileUploadSection widget"
```

---

## Task 13: MCQuestionDialog

**Files:**
- Create: `lib/screens/teacher/exam_creation/sections/questions/mc_question_dialog.dart`

- [ ] **Step 1: Buat file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : mc_question_dialog.dart
// Fungsi : Dialog tambah dan edit soal pilihan ganda
//          editIndex null = mode tambah, int = mode edit
// Validasi (widget level):
//   - question_text tidak boleh kosong
//   - minimal satu option tidak boleh kosong
// Methods: addMcQuestion(), updateMcQuestion()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../exam_creation_notifier.dart';

class MCQuestionDialog extends ConsumerStatefulWidget {
  final int? editIndex;

  const MCQuestionDialog({super.key, this.editIndex});

  @override
  ConsumerState<MCQuestionDialog> createState() => _MCQuestionDialogState();
}

class _MCQuestionDialogState extends ConsumerState<MCQuestionDialog> {
  final _questionController = TextEditingController();
  final _optionControllers = List.generate(4, (_) => TextEditingController());
  int _correctOption = 0;

  @override
  void initState() {
    super.initState();
    if (widget.editIndex != null) {
      // Mode edit — isi dari data yang ada
      final question = ref.read(examCreationProvider).mcQuestions[widget.editIndex!];
      _questionController.text = question['question_text'] as String;
      final options = question['options'] as List;
      for (int i = 0; i < options.length && i < 4; i++) {
        _optionControllers[i].text = options[i]['option_text'] as String;
        if (options[i]['is_correct'] == true) _correctOption = i;
      }
    }
  }

  @override
  void dispose() {
    _questionController.dispose();
    for (final c in _optionControllers) c.dispose();
    super.dispose();
  }

  void _save() {
    // Validasi widget level
    if (_questionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pertanyaan tidak boleh kosong')));
      return;
    }
    final hasOption = _optionControllers.any((c) => c.text.trim().isNotEmpty);
    if (!hasOption) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Setidaknya satu opsi harus diisi')));
      return;
    }

    final question = {
      'question_text': _questionController.text.trim(),
      'question_type': 'MultipleChoice',
      'points': 1,
      'options': List.generate(4, (i) => {
        'option_text': _optionControllers[i].text.trim(),
        'is_correct': i == _correctOption,
      }),
    };

    final notifier = ref.read(examCreationProvider.notifier);
    if (widget.editIndex == null) {
      notifier.addMcQuestion(question);
    } else {
      notifier.updateMcQuestion(widget.editIndex!, question);
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.editIndex == null ? 'Tambah Soal PG' : 'Edit Soal PG'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _questionController,
              decoration: const InputDecoration(
                  labelText: 'Pertanyaan', border: OutlineInputBorder()),
              maxLines: 3,
            ),
            const SizedBox(height: 12),
            const Text('Opsi Jawaban:'),
            ...List.generate(4, (i) => Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(children: [
                Expanded(
                  child: TextFormField(
                    controller: _optionControllers[i],
                    decoration: InputDecoration(
                      labelText: 'Opsi ${String.fromCharCode(65 + i)}',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                StatefulBuilder(
                  builder: (_, setState) => IconButton(
                    icon: Icon(
                      _correctOption == i
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    onPressed: () => setState(() => _correctOption = i),
                  ),
                ),
              ]),
            )),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context),
            child: const Text('Batal')),
        ElevatedButton(onPressed: _save,
            child: Text(widget.editIndex == null ? 'Tambah' : 'Simpan')),
      ],
    );
  }
}
```

- [ ] **Step 2: Verifikasi**

```bash
cd E:/Kuliah/Repo/cbt_system && flutter analyze lib/screens/teacher/exam_creation/sections/questions/mc_question_dialog.dart
```

- [ ] **Step 3: Commit**

```bash
git add lib/screens/teacher/exam_creation/sections/questions/mc_question_dialog.dart
git commit -m "feat: add MCQuestionDialog with add and edit modes"
```

---

## Task 14: EssayQuestionDialog

**Files:**
- Create: `lib/screens/teacher/exam_creation/sections/questions/essay_question_dialog.dart`

- [ ] **Step 1: Buat file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : essay_question_dialog.dart
// Fungsi : Dialog tambah dan edit soal essay
//          editIndex null = mode tambah, int = mode edit
// Validasi (widget level):
//   - question_text tidak boleh kosong
//   - keywords tidak boleh kosong
// Methods: addEssayQuestion(), updateEssayQuestion()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../exam_creation_notifier.dart';

class EssayQuestionDialog extends ConsumerStatefulWidget {
  final int? editIndex;

  const EssayQuestionDialog({super.key, this.editIndex});

  @override
  ConsumerState<EssayQuestionDialog> createState() => _EssayQuestionDialogState();
}

class _EssayQuestionDialogState extends ConsumerState<EssayQuestionDialog> {
  final _questionController = TextEditingController();
  final _keywordController = TextEditingController();
  int _points = 1;

  @override
  void initState() {
    super.initState();
    if (widget.editIndex != null) {
      final question =
          ref.read(examCreationProvider).essayQuestions[widget.editIndex!];
      _questionController.text = question['question_text'] as String;
      _points = (question['points'] as int?) ?? 1;

      // Ambil keywords dari field 'keywords' (state lokal) atau dari 'options' (DB)
      final keywords = question['keywords'];
      if (keywords != null) {
        _keywordController.text =
            (keywords as List).map((k) => k.toString()).join(', ');
      } else if (question['options'] != null) {
        final opts = question['options'] as List;
        final kws = opts
            .where((o) => o['is_correct'] == true)
            .map((o) => o['option_text'].toString())
            .toList();
        _keywordController.text = kws.join(', ');
      }
    }
  }

  @override
  void dispose() {
    _questionController.dispose();
    _keywordController.dispose();
    super.dispose();
  }

  void _save() {
    if (_questionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pertanyaan tidak boleh kosong')));
      return;
    }
    if (_keywordController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Kata kunci tidak boleh kosong')));
      return;
    }

    final keywords = _keywordController.text
        .split(',')
        .map((k) => k.trim())
        .where((k) => k.isNotEmpty)
        .toList();

    final question = {
      'question_text': _questionController.text.trim(),
      'question_type': 'Essay',
      'points': _points,
      'keywords': keywords,
      'options': keywords.map((k) => {'option_text': k, 'is_correct': true}).toList(),
    };

    final notifier = ref.read(examCreationProvider.notifier);
    if (widget.editIndex == null) {
      notifier.addEssayQuestion(question);
    } else {
      notifier.updateEssayQuestion(widget.editIndex!, question);
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return StatefulBuilder(
      builder: (_, setState) => AlertDialog(
        title: Text(
            widget.editIndex == null ? 'Tambah Soal Essay' : 'Edit Soal Essay'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _questionController,
                decoration: const InputDecoration(
                    labelText: 'Pertanyaan Essay',
                    border: OutlineInputBorder()),
                maxLines: 4,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _keywordController,
                decoration: const InputDecoration(
                  labelText: 'Kata Kunci (pisahkan dengan koma)',
                  hintText: 'contoh: fotosintesis, klorofil, cahaya',
                  border: OutlineInputBorder(),
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 12),
              Row(children: [
                const Text('Poin: '),
                IconButton(
                  icon: const Icon(Icons.remove),
                  onPressed: _points > 1
                      ? () => setState(() => _points--)
                      : null,
                ),
                Text('$_points'),
                IconButton(
                  icon: const Icon(Icons.add),
                  onPressed: () => setState(() => _points++),
                ),
              ]),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal')),
          ElevatedButton(
              onPressed: _save,
              child:
                  Text(widget.editIndex == null ? 'Tambah' : 'Simpan')),
        ],
      ),
    );
  }
}
```

- [ ] **Step 2: Verifikasi**

```bash
cd E:/Kuliah/Repo/cbt_system && flutter analyze lib/screens/teacher/exam_creation/sections/questions/essay_question_dialog.dart
```

- [ ] **Step 3: Commit**

```bash
git add lib/screens/teacher/exam_creation/sections/questions/essay_question_dialog.dart
git commit -m "feat: add EssayQuestionDialog with add and edit modes"
```

---

## Task 15: QuestionSection

**Files:**
- Create: `lib/screens/teacher/exam_creation/sections/questions/question_section.dart`

- [ ] **Step 1: Buat file**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : question_section.dart
// SECTION: Soal
// Fungsi : Orchestrator yang merender daftar soal sesuai examType
//          - 'multiple_choice' → daftar MC saja
//          - 'essay'           → daftar Essay saja
//          - 'campuran'        → keduanya + input bobot PG
// State  : ExamCreationState via examCreationProvider
// Methods: deleteMcQuestion(), deleteEssayQuestion(), updateMcWeight()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../exam_creation_notifier.dart';
import 'mc_question_dialog.dart';
import 'essay_question_dialog.dart';

class QuestionSection extends ConsumerWidget {
  const QuestionSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examCreationProvider);

    return Column(
      children: [
        if (state.examType == 'multiple_choice' || state.examType == 'campuran')
          _QuestionList(
            title: 'Soal Pilihan Ganda',
            icon: Icons.radio_button_checked,
            questions: state.mcQuestions,
            isMC: true,
            showWeight: state.examType == 'campuran',
            weight: state.mcWeight,
            // JANGAN tambahkan ref: ref di sini —
            // _QuestionList adalah ConsumerWidget yang mendapat ref segar di build()
          ),
        if (state.examType == 'campuran') const SizedBox(height: 16),
        if (state.examType == 'essay' || state.examType == 'campuran')
          _QuestionList(
            title: 'Soal Essay',
            icon: Icons.edit_note,
            questions: state.essayQuestions,
            isMC: false,
            showWeight: state.examType == 'campuran',
            weight: 100 - state.mcWeight,
            isWeightReadOnly: true,
            // JANGAN tambahkan ref: ref di sini
          ),
      ],
    );
  }
}

// CATATAN: _QuestionList adalah ConsumerWidget biasa — JANGAN tambahkan
// `final WidgetRef ref` sebagai field constructor. ConsumerWidget sudah
// menerima `ref` segar di setiap build(). Menyimpan WidgetRef lama di
// constructor menyebabkan compile error (WidgetRef tidak const-constructible)
// dan Riverpod anti-pattern (ref bisa stale setelah rebuild).
class _QuestionList extends ConsumerWidget {
  final String title;
  final IconData icon;
  final List<Map<String, dynamic>> questions;
  final bool isMC;
  final bool showWeight;
  final int weight;
  final bool isWeightReadOnly;

  const _QuestionList({
    required this.title,
    required this.icon,
    required this.questions,
    required this.isMC,
    required this.showWeight,
    required this.weight,
    this.isWeightReadOnly = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Helper functions menerima ref dari build() — bukan field constructor
    void openAddDialog() => showDialog(
      context: context,
      builder: (_) => isMC ? const MCQuestionDialog() : const EssayQuestionDialog(),
    );

    void openEditDialog(int index) => showDialog(
      context: context,
      builder: (_) => isMC
          ? MCQuestionDialog(editIndex: index)
          : EssayQuestionDialog(editIndex: index),
    );

    void delete(int index) {
      final notifier = ref.read(examCreationProvider.notifier);
      if (isMC) notifier.deleteMcQuestion(index);
      else notifier.deleteEssayQuestion(index);
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(
                child: Text('$title (${questions.length})',
                    style: Theme.of(context).textTheme.headlineSmall),
              ),
              if (showWeight) ...[
                const SizedBox(width: 8),
                SizedBox(
                  width: 85,
                  child: TextFormField(
                    key: ValueKey('weight_${isMC}_$weight'),
                    initialValue: weight.toString(),
                    readOnly: isWeightReadOnly,
                    textAlign: TextAlign.center,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      isDense: true,
                      suffixText: '%',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: isWeightReadOnly ? null : (v) {
                      final parsed = int.tryParse(v);
                      if (parsed != null) {
                        ref.read(examCreationProvider.notifier)
                            .updateMcWeight(parsed);
                      }
                    },
                  ),
                ),
              ],
            ]),
            const SizedBox(height: 12),

            if (questions.isEmpty)
              Center(
                child: Column(children: [
                  Icon(icon, size: 48, color: Colors.grey),
                  const SizedBox(height: 8),
                  Text('Belum ada $title'),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: openAddDialog,
                    icon: const Icon(Icons.add),
                    label: const Text('Tambah'),
                  ),
                ]),
              )
            else ...[
              ...questions.asMap().entries.map((e) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: CircleAvatar(child: Text('${e.key + 1}')),
                  title: Text('Soal ${e.key + 1}'),
                  subtitle: Text(
                    e.value['question_text'] as String,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(
                      icon: const Icon(Icons.edit),
                      onPressed: () => openEditDialog(e.key),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () => delete(e.key),
                    ),
                  ]),
                ),
              )),
              const SizedBox(height: 8),
              ElevatedButton.icon(
                onPressed: openAddDialog,
                icon: const Icon(Icons.add),
                label: Text('Tambah $title'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: Verifikasi**

```bash
cd E:/Kuliah/Repo/cbt_system && flutter analyze lib/screens/teacher/exam_creation/sections/questions/question_section.dart
```

- [ ] **Step 3: Commit**

```bash
git add lib/screens/teacher/exam_creation/sections/questions/question_section.dart
git commit -m "feat: add QuestionSection orchestrator with MC/Essay/Campuran support"
```

---

## Task 16: ExamCreationScreen (Baru)

**Files:**
- Create: `lib/screens/teacher/exam_creation/exam_creation_screen.dart`

- [ ] **Step 1: Buat file screen baru**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : exam_creation_screen.dart
// Fungsi : Entry point halaman Buat Ujian Baru
//          Hanya berisi Scaffold, AppBar, Form, dan susunan section
// Provider: examCreationProvider
// Note   : formKey dideklarasikan di sini (infrastruktur UI,
//          bukan business state)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../widgets/responsive_layout_wrapper.dart';
import 'exam_creation_notifier.dart';
import 'sections/basic_info_section.dart';
import 'sections/config_section.dart';
import 'sections/schedule_section.dart';
import 'sections/settings_section.dart';
import 'sections/status_indicator_section.dart';
import 'sections/file_upload_section.dart';
import 'sections/questions/question_section.dart';

class ExamCreationScreen extends ConsumerStatefulWidget {
  const ExamCreationScreen({super.key});

  @override
  ConsumerState<ExamCreationScreen> createState() => _ExamCreationScreenState();
}

class _ExamCreationScreenState extends ConsumerState<ExamCreationScreen> {
  // FormKey di sini karena merupakan infrastruktur UI, bukan business state
  final _formKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(examCreationProvider);

    final layout = PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Buat Ujian Baru'),
          leading: MediaQuery.of(context).size.width < 768
              ? IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: _handleBack,
                )
              : null,
          actions: [
            if (!state.isLoading)
              TextButton(
                onPressed: _handleBack,
                child: const Text('Batal'),
              ),
            IconButton(
              icon: state.isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check),
              onPressed: state.isLoading ? null : _handleSubmit,
              tooltip: 'Buat Ujian',
            ),
          ],
        ),
        body: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BasicInfoSection(),
                SizedBox(height: 16),
                ConfigSection(),
                SizedBox(height: 16),
                ScheduleSection(),
                SizedBox(height: 16),
                SettingsSection(),
                SizedBox(height: 16),
                QuestionSection(),
                SizedBox(height: 16),
                FileUploadSection(),
                SizedBox(height: 16),
                StatusIndicatorSection(),
                SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );

    return ResponsiveLayoutWrapper(
      mobileChild: layout,
      webChild: layout,
    );
  }

  // Cek data sebelum kembali — tampilkan konfirmasi jika ada perubahan
  // CATATAN: jangan deklarasikan notifier di sini jika tidak dipakai —
  // akan menghasilkan warning unused_local_variable dari dart analyzer
  void _handleBack() {
    final hasData = ref.read(examCreationProvider).hasUnsavedData;
    if (!hasData) {
      context.pop();
      return;
    }
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Keluar halaman?'),
        content: const Text('Data yang sudah diisi tidak akan tersimpan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Lanjut Edit'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              context.pop();
            },
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
  }

  // Validasi form dulu, lalu serahkan ke Notifier
  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;
    final success = await ref.read(examCreationProvider.notifier).createExam();
    if (success && mounted) {
      context.go('/teacher/dashboard');
    }
  }
}
```

- [ ] **Step 2: Verifikasi**

```bash
cd E:/Kuliah/Repo/cbt_system && flutter analyze lib/screens/teacher/exam_creation/
```

Expected: no errors di seluruh folder baru.

- [ ] **Step 3: Commit**

```bash
git add lib/screens/teacher/exam_creation/exam_creation_screen.dart
git commit -m "feat: add new ExamCreationScreen as thin entry point"
```

---

## Task 17: Switch Router & Test Manual

**Files:**
- Modify: `lib/app_router.dart`

- [ ] **Step 1: Update import di app_router.dart**

Cari baris import lama:
```dart
import 'screens/teacher/exam_creation_screen.dart';
```

Ganti dengan:
```dart
import 'screens/teacher/exam_creation/exam_creation_screen.dart';
```

- [ ] **Step 2: Verifikasi**

```bash
cd E:/Kuliah/Repo/cbt_system && flutter analyze lib/app_router.dart
```

Expected: no errors.

- [ ] **Step 3: Hot restart & test manual**

Jalankan app dan verifikasi semua fitur berikut:

```
□ Halaman terbuka, dropdown mapel/kelas/tipe terisi
□ Semua field bisa diisi (judul, deskripsi, durasi)
□ Validasi form muncul saat submit dengan field kosong
□ Tambah soal MC → soal muncul di daftar
□ Edit soal MC → perubahan tersimpan
□ Hapus soal MC → soal hilang dari daftar
□ Tambah soal Essay → soal muncul di daftar
□ Edit soal Essay → perubahan tersimpan
□ Hapus soal Essay → soal hilang dari daftar
□ Mode Campuran → kedua list muncul + input bobot PG
□ Upload file soal → nama file tampil
□ Upload & Preview → soal terparse ke daftar
□ Submit lengkap → exam tersimpan, navigasi ke dashboard
□ Submit mode MC tanpa soal → error "Harus ada minimal 1 soal PG"
□ Back dengan form diisi → konfirmasi dialog muncul
□ Back tanpa data → langsung kembali
□ Waktu tampil dalam WIB, cek di Supabase tersimpan UTC
□ Buat exam error (matikan internet) → debug log [ExamCreation] muncul di console
```

- [ ] **Step 4: Commit**

```bash
git add lib/app_router.dart
git commit -m "feat: switch router to new exam_creation folder structure"
```

---

## Task 18: Dokumentasi File Lama & Cleanup

**Files:**
- Modify: `lib/screens/teacher/exam_creation_screen.dart`
- Delete: `lib/screens/teacher/exam_creation_screen.dart`

- [ ] **Step 1: Tambah komentar seksi di file lama**

Buka `lib/screens/teacher/exam_creation_screen.dart` dan tambahkan komentar
pemisah di setiap section dan method penting:

```dart
// ========= SECTION: State Variables =========
// Fungsi : Semua state lokal screen sebelum refactoring
// Dipindahkan ke: exam_creation_notifier.dart → ExamCreationState
// =============================================

// ========= SECTION: initState / loadInitialData =========
// Fungsi : Memuat subjects, classes, examTypes dari Supabase
//          dan menginisialisasi waktu default (+1 jam & +2 jam dari sekarang)
// Dipindahkan ke: exam_creation_notifier.dart → loadInitialData()
// =========================================================

// ========= SECTION: Build - Basic Info =========
// Fungsi : Form judul dan deskripsi ujian
// Dipindahkan ke: sections/basic_info_section.dart
// ===============================================

// ========= SECTION: Build - Konfigurasi Ujian =========
// Fungsi : Dropdown mapel, kelas, jenis ujian, tipe ujian, durasi, status
// Dipindahkan ke: sections/config_section.dart
// ======================================================

// ========= SECTION: Build - Jadwal =========
// Fungsi : Date/time picker waktu mulai dan selesai (WIB → UTC)
// Dipindahkan ke: sections/schedule_section.dart
// ===========================================

// ========= SECTION: Build - Pengaturan =========
// Fungsi : Toggle acak soal dan tampilkan hasil
// Dipindahkan ke: sections/settings_section.dart
// ===============================================

// ========= SECTION: Build - Soal (MC / Essay / Campuran) =========
// Fungsi : Orchestrator render daftar soal + input bobot untuk campuran
// Dipindahkan ke: sections/questions/question_section.dart
// =================================================================

// ========= SECTION: Build - Upload File =========
// Fungsi : Upload file soal & kunci jawaban (.txt/.docx), parsing, preview
// Dipindahkan ke: sections/file_upload_section.dart
// ================================================

// ========= SECTION: Build - Status Ujian =========
// Fungsi : Panel informasi status saat ini dengan warna dan deskripsi
// Helpers: _getStatusLabel, _getStatusDescription, _getStatusColor,
//          _getStatusBackgroundColor, _getStatusBorderColor, _getStatusIcon
// Dipindahkan ke: sections/status_indicator_section.dart
// =================================================

// ========= METHOD: _buildQuestionDialog / _buildEditQuestionDialog =========
// Fungsi : Dialog tambah dan edit soal pilihan ganda (4 opsi A-D)
// Dipindahkan ke: sections/questions/mc_question_dialog.dart
// ==========================================================================

// ========= METHOD: _buildEssayQuestionDialog / _buildEditEssayQuestionDialog ===
// Fungsi : Dialog tambah dan edit soal essay dengan kata kunci dan poin
// Dipindahkan ke: sections/questions/essay_question_dialog.dart
// ================================================================================

// ========= METHOD: _createExam =========
// Fungsi : Validasi bisnis + auto-kalkulasi mc_weight + kirim ke ExamService
//          + simpan soal via _saveQuestions
// Dipindahkan ke: exam_creation_notifier.dart → createExam()
// =======================================

// ========= METHOD: _saveQuestions =========
// Fungsi : Simpan semua soal MC dan Essay ke Supabase
// Dipindahkan ke: exam_creation_notifier.dart → _saveQuestions()
// ==========================================

// ========= METHOD: _parseFiles / _readFileContent / _extractTextFromDocx =========
// Fungsi : Parse file .txt dan .docx menjadi daftar soal MC dan Essay
// Dipindahkan ke: exam_creation_notifier.dart → parseFiles() + helpers
// =================================================================================
```

- [ ] **Step 2: Verifikasi final seluruh project**

```bash
cd E:/Kuliah/Repo/cbt_system && flutter analyze lib/
```

Expected: no errors.

- [ ] **Step 3: Hapus file lama**

```bash
rm lib/screens/teacher/exam_creation_screen.dart
```

- [ ] **Step 4: Verifikasi setelah hapus**

```bash
cd E:/Kuliah/Repo/cbt_system && flutter analyze lib/
```

Expected: no errors — tidak ada import yang masih mengarah ke file lama.

- [ ] **Step 5: Update tabel Riwayat di blueprint (sudah ada, tidak perlu diubah)**

- [ ] **Step 6: Commit final**

```bash
# Step 1 (dokumentasi komentar) sudah di-commit terpisah di atas.
# Di sini hanya stage penghapusan file lama:
git rm lib/screens/teacher/exam_creation_screen.dart
git commit -m "refactor: complete exam_creation screen modularization

- Split 2473-line monolith into 11 focused files
- ExamCreationNotifier handles all state and business logic
- Each section is an independent ConsumerWidget
- No prop drilling — all state accessed via ref.watch
- UTC/WIB timezone conversion in Notifier
- Debug logging with [ExamCreation] prefix
- Old file documented and removed

Refs: docs/Fitur/Teacher/exam_creation_refactor_design.md"
```

---

## Checklist Selesai

```
□ flutter analyze lib/ — no errors
□ Semua fitur screen lama berjalan di screen baru
□ File lama sudah dihapus
□ Route mengarah ke folder baru
□ Dokumentasi fitur di docs/Fitur/Teacher/
□ Blueprint di docs/Guide/ sudah up-to-date
□ Commit final sudah dibuat
```
