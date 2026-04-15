// ══════════════════════════════════════════════════════════════
// FILE   : exam_creation_notifier.dart
// Fungsi : State management dan business logic untuk halaman Buat Ujian
// Provider: examCreationProvider (autoDispose)
// ══════════════════════════════════════════════════════════════

import 'dart:io';
import 'dart:typed_data'; // ignore: unnecessary_import
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:file_picker/file_picker.dart';
import '../../../services/teacher_exam_service.dart';
import '../../../providers/notification_provider.dart';
import '../../../utils/question_parser.dart';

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
      final results = await Future.wait([
        _supabase.from('subjects').select('id, name').order('name'),
        _supabase.from('classes').select('id, name, grade_level').order('grade_level, name'),
        _supabase.from('exam_types').select('id, name, duration_minutes').order('name'),
      ]);

      if (!mounted) return;

      final subjectList = List<Map<String, dynamic>>.from(results[0] as List);
      final classList = List<Map<String, dynamic>>.from(results[1] as List);
      final examTypeList = List<Map<String, dynamic>>.from(results[2] as List);

      String? defaultExamTypeId;
      int defaultDuration = 60;
      if (examTypeList.isNotEmpty) {
        defaultExamTypeId = examTypeList.first['id'] as String?;
        defaultDuration = (examTypeList.first['duration_minutes'] as int?) ?? 60;
      }

      state = state.copyWith(
        subjects: subjectList,
        classes: classList,
        examTypes: examTypeList,
        selectedSubjectId: subjectList.isNotEmpty ? subjectList.first['id'] as String? : null,
        selectedClassId: classList.isNotEmpty ? classList.first['id'] as String? : null,
        selectedExamTypeId: defaultExamTypeId,
        durationMinutes: defaultDuration,
      );

      debugPrint('[ExamCreation] Data berhasil dimuat');
    } catch (e, stackTrace) {
      if (!mounted) return;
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

  void clearAllQuestions() {
    state = state.copyWith(
      mcQuestions: [],
      essayQuestions: [],
    );
  }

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
        if (!mounted) return;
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
        if (!mounted) return;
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
      final questionsContent = await readFileContent(
          _questionsFile, _questionsBytes, state.questionsFileName!);

      String? answersContent;
      if (state.answersFileName != null) {
        answersContent = await readFileContent(
            _answersFile, _answersBytes, state.answersFileName!);
      }

      if (!mounted) return;

      final parsed = parseQuestionsContent(questionsContent, answersContent);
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
      if (!mounted) return;
      state = state.copyWith(errorMessage: 'Gagal memproses file: $e');
    } finally {
      if (mounted) state = state.copyWith(isParsing: false);
    }
  }

  // ========= GROUP: Submit =========

  // Validasi bisnis dan simpan ujian + soal ke Supabase
  // Dipanggil oleh: exam_creation_screen.dart → _handleSubmit()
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

    if (state.examType == 'multiple_choice' && state.mcQuestions.isEmpty) {
      _ref
          .read(notificationProvider.notifier)
          .showError('Harus ada minimal 1 soal Pilihan Ganda');
      return false;
    }
    if (state.examType == 'essay' && state.essayQuestions.isEmpty) {
      _ref
          .read(notificationProvider.notifier)
          .showError('Harus ada minimal 1 soal Essay');
      return false;
    }
    if (state.examType == 'campuran' &&
        state.mcQuestions.isEmpty &&
        state.essayQuestions.isEmpty) {
      _ref
          .read(notificationProvider.notifier)
          .showError('Harus ada minimal 1 soal');
      return false;
    }
    if (!state.endTime.isAfter(state.startTime)) {
      _ref
          .read(notificationProvider.notifier)
          .showError('Waktu selesai harus setelah waktu mulai');
      return false;
    }

    state = state.copyWith(isLoading: true);
    try {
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
        'max_attempts': 1,
        'mc_weight': mcWeight,
      };

      debugPrint('[ExamCreation] Mengirim data ke ExamService...');
      final createdExam = await TeacherExamService.createExam(examData);
      debugPrint('[ExamCreation] Exam berhasil dibuat. id: ${createdExam['id']}');

      await _saveQuestions(createdExam['id'] as String);

      debugPrint('=== [ExamCreation] createExam() SELESAI ===');
      return true;
    } catch (e, stackTrace) {
      debugPrint('=== [ExamCreation] ERROR di createExam() ===');
      debugPrint('[ExamCreation] Error: $e');
      debugPrint('[ExamCreation] StackTrace: $stackTrace');
      if (!mounted) return false;
      _ref
          .read(notificationProvider.notifier)
          .showError('Gagal membuat ujian: $e');
      return false;
    } finally {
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
      // Save Multiple Choice questions
      for (int i = 0; i < state.mcQuestions.length; i++) {
        final question = state.mcQuestions[i];

        final questionData = {
          'exam_id': examId,
          'question_text': question['question_text'],
          'question_type': question['question_type'],
          'points': question['points'],
          'question_number': i + 1,
        };

        final createdQuestion = await _supabase
            .from('questions')
            .insert(questionData)
            .select()
            .single();

        final options = question['options'] as List;
        for (int j = 0; j < options.length; j++) {
          final option = options[j];
          final optionData = {
            'question_id': createdQuestion['id'],
            'option_text': option['option_text'],
            'is_correct': option['is_correct'],
          };

          await _supabase.from('options').insert(optionData);
        }
      }

      // Save Essay questions
      final mcCount = state.mcQuestions.length;
      for (int i = 0; i < state.essayQuestions.length; i++) {
        final question = state.essayQuestions[i];

        final questionData = {
          'exam_id': examId,
          'question_text': question['question_text'],
          'question_type': question['question_type'],
          'points': question['points'],
          'question_number': mcCount + i + 1,
        };

        final createdQuestion = await _supabase
            .from('questions')
            .insert(questionData)
            .select()
            .single();

        // Store keywords as JSON array in a single option row
        final keywords = question['keywords'] as List<dynamic>;
        final optionData = {
          'question_id': createdQuestion['id'],
          'option_text': jsonEncode(keywords), // Store as JSON array
          'is_correct': true, // All keywords are correct answers
        };

        await _supabase.from('options').insert(optionData);
      }

      debugPrint('[ExamCreation] Semua soal berhasil disimpan.');
    } catch (e, stackTrace) {
      debugPrint('[ExamCreation] ERROR _saveQuestions: $e');
      debugPrint('[ExamCreation] StackTrace: $stackTrace');
      rethrow; // lempar ke createExam() agar tertangkap di catch atasnya
    }
  }
}

// Provider definition — autoDispose agar state bersih saat keluar halaman
final examCreationProvider =
    StateNotifierProvider.autoDispose<ExamCreationNotifier, ExamCreationState>(
  (ref) => ExamCreationNotifier(ref),
);
