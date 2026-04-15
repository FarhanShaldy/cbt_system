// ══════════════════════════════════════════════════════════════
// FILE   : exam_edit_notifier.dart
// Fungsi : State management dan business logic untuk halaman Edit Ujian
// Provider: adminExamEditProvider (autoDispose.family<..., String>)
// State  : ExamEditState
// ══════════════════════════════════════════════════════════════

import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:file_picker/file_picker.dart';
import '../../../providers/notification_provider.dart';
import '../../../utils/question_parser.dart';

// ─── State ───────────────────────────────────────────────────

// Sentinel untuk nullable clearable fields
const _keep = Object();

class ExamEditState {
  // Identitas
  final String examId;

  // Basic Info
  final String title;
  final String description;

  // Konfigurasi
  final String? selectedSubjectId;
  final String? selectedClassId;
  final String? selectedExamTypeId;
  final String examType;       // 'multiple_choice' | 'essay' | 'campuran'
  final String selectedStatus; // 'Draft' | 'Scheduled' | 'Active' | 'Inactive'
  final int duration;          // menit

  // Jadwal (disimpan UTC)
  final DateTime? startTime;
  final DateTime? endTime;

  // Pengaturan
  final bool randomizeQuestions;
  final bool showResultsImmediately;
  final int mcWeight;

  // Soal
  final List<Map<String, dynamic>> mcQuestions;
  final List<Map<String, dynamic>> essayQuestions;

  // Dropdown data dari Supabase
  final List<Map<String, dynamic>> subjects;
  final List<Map<String, dynamic>> classes;
  final List<Map<String, dynamic>> examTypes;

  // UI State
  final bool isLoading;
  final bool isSaving;
  final String? errorMessage;

  // Import file state
  final String? questionsFileName;
  final String? answersFileName;
  final bool isParsing;

  // Dirty flag
  final bool hasUnsavedData;

  const ExamEditState({
    required this.examId,
    this.title = '',
    this.description = '',
    this.selectedSubjectId,
    this.selectedClassId,
    this.selectedExamTypeId,
    this.examType = 'multiple_choice',
    this.selectedStatus = 'Draft',
    this.duration = 60,
    this.startTime,
    this.endTime,
    this.randomizeQuestions = false,
    this.showResultsImmediately = true,
    this.mcWeight = 50,
    this.mcQuestions = const [],
    this.essayQuestions = const [],
    this.subjects = const [],
    this.classes = const [],
    this.examTypes = const [],
    this.isLoading = false,
    this.isSaving = false,
    this.errorMessage,
    this.questionsFileName,
    this.answersFileName,
    this.isParsing = false,
    this.hasUnsavedData = false,
  });

  ExamEditState copyWith({
    String? title,
    String? description,
    // nullable clearable fields — pakai sentinel
    Object? selectedSubjectId = _keep,
    Object? selectedClassId = _keep,
    Object? selectedExamTypeId = _keep,
    Object? errorMessage = _keep,
    String? examType,
    String? selectedStatus,
    int? duration,
    Object? startTime = _keep,
    Object? endTime = _keep,
    bool? randomizeQuestions,
    bool? showResultsImmediately,
    int? mcWeight,
    List<Map<String, dynamic>>? mcQuestions,
    List<Map<String, dynamic>>? essayQuestions,
    List<Map<String, dynamic>>? subjects,
    List<Map<String, dynamic>>? classes,
    List<Map<String, dynamic>>? examTypes,
    bool? isLoading,
    bool? isSaving,
    Object? questionsFileName = _keep,
    Object? answersFileName = _keep,
    bool? isParsing,
    bool? hasUnsavedData,
  }) {
    return ExamEditState(
      examId: examId,
      title: title ?? this.title,
      description: description ?? this.description,
      selectedSubjectId: selectedSubjectId == _keep
          ? this.selectedSubjectId
          : selectedSubjectId as String?,
      selectedClassId: selectedClassId == _keep
          ? this.selectedClassId
          : selectedClassId as String?,
      selectedExamTypeId: selectedExamTypeId == _keep
          ? this.selectedExamTypeId
          : selectedExamTypeId as String?,
      errorMessage:
          errorMessage == _keep ? this.errorMessage : errorMessage as String?,
      examType: examType ?? this.examType,
      selectedStatus: selectedStatus ?? this.selectedStatus,
      duration: duration ?? this.duration,
      startTime: startTime == _keep ? this.startTime : startTime as DateTime?,
      endTime: endTime == _keep ? this.endTime : endTime as DateTime?,
      randomizeQuestions: randomizeQuestions ?? this.randomizeQuestions,
      showResultsImmediately:
          showResultsImmediately ?? this.showResultsImmediately,
      mcWeight: mcWeight ?? this.mcWeight,
      mcQuestions: mcQuestions ?? this.mcQuestions,
      essayQuestions: essayQuestions ?? this.essayQuestions,
      subjects: subjects ?? this.subjects,
      classes: classes ?? this.classes,
      examTypes: examTypes ?? this.examTypes,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      questionsFileName: questionsFileName == _keep
          ? this.questionsFileName
          : questionsFileName as String?,
      answersFileName: answersFileName == _keep
          ? this.answersFileName
          : answersFileName as String?,
      isParsing: isParsing ?? this.isParsing,
      hasUnsavedData: hasUnsavedData ?? this.hasUnsavedData,
    );
  }
}

// ─── Notifier ─────────────────────────────────────────────────

class AdminExamEditNotifier extends StateNotifier<ExamEditState> {
  final Ref _ref;
  final String _examId;
  static final _supabase = Supabase.instance.client;

  // Private file state untuk import
  File? _questionsFile;
  File? _answersFile;
  Uint8List? _questionsBytes;
  Uint8List? _answersBytes;

  AdminExamEditNotifier(this._ref, this._examId)
      : super(ExamEditState(examId: _examId)) {
    loadInitialData();
  }

  // ── Inisialisasi ─────────────────────────────────────────────

  Future<void> loadInitialData() async {
    debugPrint('=== [ExamEdit] loadInitialData() ===');
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final examResponse = await _supabase.from('exams').select('''
        id, title, description, start_time, end_time, status,
        randomize_questions, show_results_immediately, mc_weight,
        subject_id, class_id, exam_type_id,
        subjects(name), classes(name, grade_level),
        exam_types(name, duration_minutes)
      ''').eq('id', _examId).single();
      debugPrint('[ExamEdit] Exam loaded: ${examResponse['title']}');

      final subjectsResponse = await _supabase
          .from('subjects')
          .select('id, name')
          .order('name');

      final classesResponse = await _supabase
          .from('classes')
          .select('id, name, grade_level')
          .order('grade_level, name');

      final examTypesResponse = await _supabase
          .from('exam_types')
          .select('id, name, duration_minutes')
          .order('name');

      final questionsResponse = await _supabase.from('questions').select('''
        id, question_text, question_type, points, question_number,
        options(id, option_text, is_correct)
      ''').eq('exam_id', _examId).order('question_number');
      debugPrint('[ExamEdit] Questions loaded: ${questionsResponse.length}');

      // Pisahkan soal MC dan Essay
      final mc = <Map<String, dynamic>>[];
      final essay = <Map<String, dynamic>>[];
      for (final q in questionsResponse) {
        if (q['question_type'] == 'Essay') {
          essay.add(Map<String, dynamic>.from(q));
        } else {
          mc.add(Map<String, dynamic>.from(q));
        }
      }

      // Re-derive examType dari soal (bukan dari kolom DB)
      final String examType;
      if (mc.isNotEmpty && essay.isNotEmpty) {
        examType = 'campuran';
      } else if (essay.isNotEmpty) {
        examType = 'essay';
      } else {
        examType = 'multiple_choice';
      }

      if (!mounted) return;
      state = state.copyWith(
        title: examResponse['title'] as String? ?? '',
        description: examResponse['description'] as String? ?? '',
        selectedSubjectId: examResponse['subject_id'] as String?,
        selectedClassId: examResponse['class_id'] as String?,
        selectedExamTypeId: examResponse['exam_type_id'] as String?,
        selectedStatus: examResponse['status'] as String? ?? 'Draft',
        duration: (examResponse['exam_types']?['duration_minutes'] as int?) ?? 60,
        startTime: examResponse['start_time'] != null
            ? DateTime.parse(examResponse['start_time'] as String)
            : null,
        endTime: examResponse['end_time'] != null
            ? DateTime.parse(examResponse['end_time'] as String)
            : null,
        randomizeQuestions: examResponse['randomize_questions'] as bool? ?? false,
        showResultsImmediately: examResponse['show_results_immediately'] as bool? ?? true,
        mcWeight: examResponse['mc_weight'] as int? ?? 50,
        mcQuestions: mc,
        essayQuestions: essay,
        examType: examType,
        subjects: List<Map<String, dynamic>>.from(subjectsResponse),
        classes: List<Map<String, dynamic>>.from(classesResponse),
        examTypes: List<Map<String, dynamic>>.from(examTypesResponse),
        isLoading: false,
        hasUnsavedData: false, // JANGAN set true di sini
      );
      debugPrint('[ExamEdit] loadInitialData() selesai');
    } catch (e) {
      debugPrint('[ExamEdit] loadInitialData() error: $e');
      if (!mounted) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
    }
  }

  // ── Basic Info ────────────────────────────────────────────────

  void updateTitle(String value) {
    state = state.copyWith(title: value, hasUnsavedData: true);
  }

  void updateDescription(String value) {
    state = state.copyWith(description: value, hasUnsavedData: true);
  }

  // ── Konfigurasi ───────────────────────────────────────────────

  void updateSubject(String subjectId) {
    state = state.copyWith(selectedSubjectId: subjectId, hasUnsavedData: true);
  }

  void updateClass(String classId) {
    state = state.copyWith(selectedClassId: classId, hasUnsavedData: true);
  }

  void updateExamType(String examType) {
    state = state.copyWith(examType: examType, hasUnsavedData: true);
  }

  void updateExamTypeId(String examTypeId) {
    // Auto-sync duration dari exam_types
    final examType = state.examTypes.where((t) => t['id'] == examTypeId).firstOrNull;
    final duration = examType?['duration_minutes'] as int? ?? state.duration;
    state = state.copyWith(
      selectedExamTypeId: examTypeId,
      duration: duration,
      hasUnsavedData: true,
    );
  }

  void updateStatus(String status) {
    if (status == 'Inactive') {
      state = state.copyWith(
        selectedStatus: status,
        endTime: DateTime.now().toUtc(),
        hasUnsavedData: true,
      );
    } else {
      state = state.copyWith(
        selectedStatus: status,
        hasUnsavedData: true,
      );
    }
  }

  void updateDuration(int duration) {
    state = state.copyWith(duration: duration, hasUnsavedData: true);
  }

  // ── Jadwal ────────────────────────────────────────────────────

  void updateStartTime(DateTime wibDateTime) {
    final utc = _convertWibToUtc(wibDateTime);
    state = state.copyWith(startTime: utc, hasUnsavedData: true);
  }

  void updateEndTime(DateTime wibDateTime) {
    final utc = _convertWibToUtc(wibDateTime);
    state = state.copyWith(endTime: utc, hasUnsavedData: true);
  }

  DateTime _convertWibToUtc(DateTime wib) =>
      wib.subtract(const Duration(hours: 7));

  DateTime toWib(DateTime utc) => utc.add(const Duration(hours: 7));

  // ── Pengaturan ────────────────────────────────────────────────

  void updateRandomizeQuestions(bool value) {
    state = state.copyWith(randomizeQuestions: value, hasUnsavedData: true);
  }

  void updateShowResultsImmediately(bool value) {
    state = state.copyWith(showResultsImmediately: value, hasUnsavedData: true);
  }

  void updateMcWeight(int value) {
    state = state.copyWith(mcWeight: value, hasUnsavedData: true);
  }

  // ── Soal ──────────────────────────────────────────────────────

  void addMcQuestion(Map<String, dynamic> question) {
    state = state.copyWith(
      mcQuestions: [...state.mcQuestions, question],
      hasUnsavedData: true,
    );
  }

  void updateMcQuestion(int index, Map<String, dynamic> question) {
    final updated = [...state.mcQuestions];
    updated[index] = question;
    state = state.copyWith(mcQuestions: updated, hasUnsavedData: true);
  }

  void deleteMcQuestion(int index) {
    final updated = [...state.mcQuestions]..removeAt(index);
    state = state.copyWith(mcQuestions: updated, hasUnsavedData: true);
  }

  void addEssayQuestion(Map<String, dynamic> question) {
    state = state.copyWith(
      essayQuestions: [...state.essayQuestions, question],
      hasUnsavedData: true,
    );
  }

  void updateEssayQuestion(int index, Map<String, dynamic> question) {
    final updated = [...state.essayQuestions];
    updated[index] = question;
    state = state.copyWith(essayQuestions: updated, hasUnsavedData: true);
  }

  void deleteEssayQuestion(int index) {
    final updated = [...state.essayQuestions]..removeAt(index);
    state = state.copyWith(essayQuestions: updated, hasUnsavedData: true);
  }

  void clearAllQuestions() {
    state = state.copyWith(
      mcQuestions: [],
      essayQuestions: [],
      hasUnsavedData: true,
    );
  }

  // ── Import File ───────────────────────────────────────────────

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
    } catch (e) {
      debugPrint('[AdminExamEdit] ERROR pickQuestionsFile: $e');
    }
  }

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
    } catch (e) {
      debugPrint('[AdminExamEdit] ERROR pickAnswersFile: $e');
    }
  }

  // Parse file → REPLACE soal yang sudah ada (bukan append)
  Future<void> parseFiles() async {
    if (state.questionsFileName == null) {
      state = state.copyWith(errorMessage: 'Pilih file soal terlebih dahulu');
      return;
    }
    debugPrint('=== [AdminExamEdit] parseFiles() ===');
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
      debugPrint('[AdminExamEdit] Parsed ${parsed['mc']?.length ?? 0} soal MC');
      debugPrint('[AdminExamEdit] Parsed ${parsed['essay']?.length ?? 0} soal Essay');

      // REPLACE — soal lama diganti dengan hasil import
      state = state.copyWith(
        mcQuestions: parsed['mc'] ?? [],
        essayQuestions: parsed['essay'] ?? [],
        hasUnsavedData: true,
      );
      debugPrint('=== [AdminExamEdit] parseFiles() SELESAI ===');
    } catch (e, stackTrace) {
      debugPrint('[AdminExamEdit] ERROR parseFiles: $e');
      debugPrint('[AdminExamEdit] StackTrace: $stackTrace');
      if (!mounted) return;
      state = state.copyWith(errorMessage: 'Gagal memproses file: $e');
    } finally {
      if (mounted) state = state.copyWith(isParsing: false);
    }
  }

  // ── Submit ────────────────────────────────────────────────────

  Future<bool> submit() async {
    debugPrint('=== [ExamEdit] submit() ===');
    state = state.copyWith(isSaving: true);

    try {
      // Validasi bisnis
      if (state.startTime != null &&
          state.endTime != null &&
          !state.startTime!.isBefore(state.endTime!)) {
        _ref.read(notificationProvider.notifier)
            .showError('Waktu mulai harus sebelum waktu selesai');
        return false;
      }

      // Hitung mc_weight final
      final int finalMcWeight;
      if (state.mcQuestions.isNotEmpty && state.essayQuestions.isEmpty) {
        finalMcWeight = 100;
      } else if (state.mcQuestions.isEmpty && state.essayQuestions.isNotEmpty) {
        finalMcWeight = 0;
      } else if (state.mcQuestions.isEmpty && state.essayQuestions.isEmpty) {
        finalMcWeight = 50;
      } else {
        finalMcWeight = state.mcWeight;
      }

      await _supabase.from('exams').update({
        'title': state.title.trim(),
        'description': state.description.trim(),
        'subject_id': state.selectedSubjectId,
        'class_id': state.selectedClassId,
        'exam_type_id': state.selectedExamTypeId,
        'start_time': state.startTime?.toIso8601String(),
        'end_time': state.endTime?.toIso8601String(),
        'status': state.selectedStatus,
        'randomize_questions': state.randomizeQuestions,
        'show_results_immediately': state.showResultsImmediately,
        'mc_weight': finalMcWeight,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', _examId);
      debugPrint('[ExamEdit] Exam updated');

      await _updateQuestions();
      debugPrint('[ExamEdit] Questions updated');

      if (mounted) {
        state = state.copyWith(hasUnsavedData: false);
        _ref.read(notificationProvider.notifier)
            .showSuccess('Ujian berhasil diperbarui!');
      }
      return true;
    } catch (e) {
      debugPrint('[ExamEdit] submit() error: $e');
      if (mounted) {
        _ref.read(notificationProvider.notifier)
            .showError('Gagal memperbarui ujian: ${e.toString()}');
      }
      return false;
    } finally {
      if (mounted) {
        state = state.copyWith(isSaving: false);
        debugPrint('[ExamEdit] submit() selesai');
      }
    }
  }

  Future<void> _updateQuestions() async {
    debugPrint('[ExamEdit] _updateQuestions() mulai');

    // Step 1: Fetch id + question_number dari DB
    final existingQuestions = await _supabase
        .from('questions')
        .select('id, question_number')
        .eq('exam_id', _examId);

    // Step 2: currentIds = semua id dari state (yang punya id)
    final currentIds = {
      ...state.mcQuestions
          .where((q) => q['id'] != null)
          .map((q) => q['id'] as String),
      ...state.essayQuestions
          .where((q) => q['id'] != null)
          .map((q) => q['id'] as String),
    };

    // Step 3: toDelete = DB ids yang tidak ada di currentIds
    final toDelete = existingQuestions
        .map((q) => q['id'] as String)
        .where((id) => !currentIds.contains(id))
        .toList();

    // Step 4: Soft-remove (hapus options, set exam_id = null)
    debugPrint('[ExamEdit] toDelete: ${toDelete.length}');
    for (final id in toDelete) {
      await _supabase.from('options').delete().eq('question_id', id);
      await _supabase.from('questions').update({'exam_id': null}).eq('id', id);
    }

    // Step 5: existingMaxNumber — exclude toDelete
    final surviving = existingQuestions
        .where((q) => !toDelete.contains(q['id'] as String))
        .toList();
    final existingMaxNumber = surviving.isEmpty
        ? 0
        : surviving
            .map((q) => q['question_number'] as int? ?? 0)
            .reduce((a, b) => a > b ? a : b);
    debugPrint('[ExamEdit] existingMaxNumber (after exclude toDelete): $existingMaxNumber');

    // Step 6-9: Process questions
    final startNumber = existingMaxNumber + 1;
    await _processQuestionList(state.mcQuestions, 'MultipleChoice',
        startNumber: startNumber);

    final essayStartNumber = startNumber + state.mcQuestions.length;
    await _processQuestionList(state.essayQuestions, 'Essay',
        startNumber: essayStartNumber);

    debugPrint('[ExamEdit] _updateQuestions() selesai');
  }

  Future<void> _processQuestionList(
    List<Map<String, dynamic>> questions,
    String questionType, {
    int startNumber = 1,
  }) async {
    if (questions.isEmpty) return;
    debugPrint('[ExamEdit] Processing ${questions.length} $questionType questions');

    for (int i = 0; i < questions.length; i++) {
      final question = questions[i];

      if (question['id'] != null) {
        // UPDATE existing
        await _supabase.from('questions').update({
          'question_text': question['question_text'],
          'question_type': question['question_type'],
          'points': question['points'],
        }).eq('id', question['id']);

        final options = question['options'] as List?;
        if (options != null && options.isNotEmpty) {
          await _supabase.from('options').delete().eq('question_id', question['id']);
          for (final opt in options) {
            await _supabase.from('options').insert({
              'question_id': question['id'],
              'option_text': opt['option_text'],
              'is_correct': opt['is_correct'],
            });
          }
        }
        debugPrint('[ExamEdit]   Updated $questionType #${i + 1} (id: ${question['id']})');
      } else {
        // INSERT new
        final created = await _supabase.from('questions').insert({
          'exam_id': _examId,
          'question_text': question['question_text'],
          'question_type': question['question_type'],
          'points': question['points'],
          'question_number': startNumber + i,
        }).select().single();

        final options = question['options'] as List? ?? [];
        for (final opt in options) {
          await _supabase.from('options').insert({
            'question_id': created['id'],
            'option_text': opt['option_text'],
            'is_correct': opt['is_correct'],
          });
        }
        debugPrint('[ExamEdit]   Inserted $questionType #${i + 1} (question_number: ${startNumber + i})');
      }
    }
  }
}

// ─── Provider ─────────────────────────────────────────────────

final adminExamEditProvider = StateNotifierProvider.autoDispose
    .family<AdminExamEditNotifier, ExamEditState, String>(
  (ref, examId) => AdminExamEditNotifier(ref, examId),
);
