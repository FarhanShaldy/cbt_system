// ══════════════════════════════════════════════════════════════
// FILE   : exam_edit_notifier.dart
// Fungsi : State management dan business logic untuk halaman Edit Ujian
// Provider: examEditProvider (autoDispose.family<..., String>)
// State  : ExamEditState
// ══════════════════════════════════════════════════════════════

import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import '../../../providers/notification_provider.dart';
import '../../../services/teacher/teacher_exam_service.dart';
import '../../../services/teacher/teacher_question_service.dart';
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
  final bool guardMode;
  final int mcWeight;

  // Soal
  final List<Map<String, dynamic>> mcQuestions;
  final List<Map<String, dynamic>> essayQuestions;

  // Dropdown data dari Supabase
  final List<Map<String, dynamic>> subjects;
  final List<Map<String, dynamic>> classes;
  final List<Map<String, dynamic>> examTypes;

  // Cascading dropdown + out-of-assignment flags
  final Map<String, List<String>> classesBySubject;
  final List<Map<String, dynamic>> filteredClasses;
  final bool subjectOutOfAssignment;
  final bool classOutOfAssignment;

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
    this.guardMode = false,
    this.mcWeight = 50,
    this.mcQuestions = const [],
    this.essayQuestions = const [],
    this.subjects = const [],
    this.classes = const [],
    this.examTypes = const [],
    this.classesBySubject = const {},
    this.filteredClasses = const [],
    this.subjectOutOfAssignment = false,
    this.classOutOfAssignment = false,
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
    bool? guardMode,
    int? mcWeight,
    List<Map<String, dynamic>>? mcQuestions,
    List<Map<String, dynamic>>? essayQuestions,
    List<Map<String, dynamic>>? subjects,
    List<Map<String, dynamic>>? classes,
    List<Map<String, dynamic>>? examTypes,
    Map<String, List<String>>? classesBySubject,
    List<Map<String, dynamic>>? filteredClasses,
    bool? subjectOutOfAssignment,
    bool? classOutOfAssignment,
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
      guardMode: guardMode ?? this.guardMode,
      mcWeight: mcWeight ?? this.mcWeight,
      mcQuestions: mcQuestions ?? this.mcQuestions,
      essayQuestions: essayQuestions ?? this.essayQuestions,
      subjects: subjects ?? this.subjects,
      classes: classes ?? this.classes,
      examTypes: examTypes ?? this.examTypes,
      classesBySubject: classesBySubject ?? this.classesBySubject,
      filteredClasses: filteredClasses ?? this.filteredClasses,
      subjectOutOfAssignment:
          subjectOutOfAssignment ?? this.subjectOutOfAssignment,
      classOutOfAssignment: classOutOfAssignment ?? this.classOutOfAssignment,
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

class ExamEditNotifier extends StateNotifier<ExamEditState> {
  final Ref _ref;
  final String _examId;

  // Private file state untuk import
  File? _questionsFile;
  File? _answersFile;
  Uint8List? _questionsBytes;
  Uint8List? _answersBytes;

  ExamEditNotifier(this._ref, this._examId)
      : super(ExamEditState(examId: _examId)) {
    loadInitialData();
  }

  // ── Inisialisasi ─────────────────────────────────────────────

  Future<void> loadInitialData() async {
    debugPrint('=== [ExamEdit] loadInitialData() ===');
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final examResponse = await TeacherExamService.getExamDetails(_examId);
      debugPrint('[ExamEdit] Exam loaded: ${examResponse['title']}');

      final filterOptions = await TeacherExamService.getFilterOptions();

      final questions =
          await TeacherQuestionService.getQuestionsForExam(_examId);
      debugPrint('[ExamEdit] Questions loaded: ${questions.length}');

      // Pisahkan soal MC dan Essay
      final mc = <Map<String, dynamic>>[];
      final essay = <Map<String, dynamic>>[];
      for (final q in questions) {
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

      // Compute cascading dropdown + out-of-assignment data
      final classesBySubject =
          (filterOptions['classes_by_subject'] as Map<String, dynamic>? ?? {})
              .map((k, v) =>
                  MapEntry(k, List<String>.from(v is List ? v : [])));

      final currentSubjectId = examResponse['subject_id'] as String?;
      final currentClassId = examResponse['class_id'] as String?;

      final subjectIds = (filterOptions['subjects']! as List)
          .map((s) => (s['id'] as String?) ?? '')
          .where((id) => id.isNotEmpty)
          .toList();
      final classIds = (filterOptions['classes']! as List)
          .map((c) => (c['id'] as String?) ?? '')
          .where((id) => id.isNotEmpty)
          .toList();

      final subjectOutOfAssignment =
          currentSubjectId != null && !subjectIds.contains(currentSubjectId);
      final classOutOfAssignment =
          currentClassId != null && !classIds.contains(currentClassId);

      final allClasses =
          List<Map<String, dynamic>>.from(filterOptions['classes']! as List);
      List<Map<String, dynamic>> filteredClasses;
      if (currentSubjectId != null &&
          classesBySubject.containsKey(currentSubjectId)) {
        final allowedClassIds = classesBySubject[currentSubjectId]!;
        filteredClasses = allowedClassIds.isEmpty
            ? allClasses
            : allClasses
                .where((c) =>
                    allowedClassIds.contains((c['id'] as String?) ?? ''))
                .toList();
      } else {
        filteredClasses = allClasses;
      }

      // Include current class even if out of assignment (show warning, don't block)
      if (currentClassId != null &&
          classOutOfAssignment &&
          !filteredClasses.any((c) => c['id'] == currentClassId)) {
        final currentClass = allClasses.firstWhere(
            (c) => c['id'] == currentClassId,
            orElse: () => {
                  'id': currentClassId,
                  'name': 'Kelas Tidak Dikenal',
                  'grade_level': ''
                });
        filteredClasses = [currentClass, ...filteredClasses];
      }

      // If current subject is out of assignment, prepend it so dropdown doesn't render blank
      List<Map<String, dynamic>> displaySubjects =
          List<Map<String, dynamic>>.from(filterOptions['subjects']! as List);
      if (currentSubjectId != null && subjectOutOfAssignment) {
        final currentSubjectInfo = examResponse['subjects'];
        final Map<String, dynamic> subjectEntry;
        if (currentSubjectInfo is Map) {
          subjectEntry = {
            'id': currentSubjectId,
            'name': (currentSubjectInfo['name'] as String?) ?? 'Mapel Tidak Dikenal',
          };
        } else {
          subjectEntry = {'id': currentSubjectId, 'name': 'Mapel Tidak Dikenal'};
        }
        displaySubjects = [subjectEntry, ...displaySubjects];
      }

      if (!mounted) return;
      state = state.copyWith(
        title: examResponse['title'] as String? ?? '',
        description: examResponse['description'] as String? ?? '',
        selectedSubjectId: examResponse['subject_id'] as String?,
        selectedClassId: examResponse['class_id'] as String?,
        selectedExamTypeId: examResponse['exam_type_id'] as String?,
        selectedStatus: examResponse['status'] as String? ?? 'Draft',
        duration:
            (examResponse['exam_types']?['duration_minutes'] as int?) ?? 60,
        startTime: examResponse['start_time'] != null
            ? DateTime.parse(examResponse['start_time'] as String)
            : null,
        endTime: examResponse['end_time'] != null
            ? DateTime.parse(examResponse['end_time'] as String)
            : null,
        randomizeQuestions:
            examResponse['randomize_questions'] as bool? ?? false,
        showResultsImmediately:
            examResponse['show_results_immediately'] as bool? ?? true,
        guardMode: examResponse['guard_mode'] as bool? ?? false,
        mcWeight: examResponse['mc_weight'] as int? ?? 50,
        mcQuestions: mc,
        essayQuestions: essay,
        examType: examType,
        subjects: displaySubjects,
        classes: filterOptions['classes']!,
        examTypes: filterOptions['exam_types']!,
        classesBySubject: classesBySubject,
        filteredClasses: filteredClasses,
        subjectOutOfAssignment: subjectOutOfAssignment,
        classOutOfAssignment: classOutOfAssignment,
        isLoading: false,
        hasUnsavedData: false,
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

  void updateSubject(String? subjectId) {
    if (subjectId == null) {
      state = state.copyWith(
        selectedSubjectId: null,
        selectedClassId: null,
        filteredClasses: state.classes,
        subjectOutOfAssignment: false,
        classOutOfAssignment: false,
        hasUnsavedData: true,
      );
      return;
    }
    final allowedClassIds = state.classesBySubject[subjectId] ?? [];
    final filtered = allowedClassIds.isEmpty
        ? state.classes
        : state.classes
            .where((c) =>
                allowedClassIds.contains((c['id'] as String?) ?? ''))
            .toList();
    final inAssignment =
        state.subjects.any((s) => (s['id'] as String?) == subjectId);
    state = state.copyWith(
      selectedSubjectId: subjectId,
      selectedClassId: null,
      filteredClasses: filtered,
      subjectOutOfAssignment: !inAssignment,
      classOutOfAssignment: false,
      hasUnsavedData: true,
    );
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

  // Dipanggil oleh: settings_section.dart → SwitchListTile Guard Mode
  void toggleGuardMode() =>
      state = state.copyWith(guardMode: !state.guardMode, hasUnsavedData: true);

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
      debugPrint('[ExamEdit] ERROR pickQuestionsFile: $e');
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
      debugPrint('[ExamEdit] ERROR pickAnswersFile: $e');
    }
  }

  // Parse file → REPLACE soal yang sudah ada (bukan append)
  Future<void> parseFiles() async {
    if (state.questionsFileName == null) {
      state = state.copyWith(errorMessage: 'Pilih file soal terlebih dahulu');
      return;
    }
    debugPrint('=== [ExamEdit] parseFiles() ===');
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
      debugPrint('[ExamEdit] Parsed ${parsed['mc']?.length ?? 0} soal MC');
      debugPrint('[ExamEdit] Parsed ${parsed['essay']?.length ?? 0} soal Essay');

      final includeMc = state.examType != 'essay';
      final includeEssay = state.examType != 'multiple_choice';
      // REPLACE — soal lama diganti dengan hasil import
      state = state.copyWith(
        mcQuestions: includeMc ? parsed['mc'] ?? [] : [],
        essayQuestions: includeEssay ? parsed['essay'] ?? [] : [],
        hasUnsavedData: true,
      );
      debugPrint('=== [ExamEdit] parseFiles() SELESAI ===');
    } catch (e, stackTrace) {
      debugPrint('[ExamEdit] ERROR parseFiles: $e');
      debugPrint('[ExamEdit] StackTrace: $stackTrace');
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

      await TeacherExamService.updateExam(_examId, {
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
        'guard_mode': state.guardMode,
        'mc_weight': finalMcWeight,
        'updated_at': DateTime.now().toIso8601String(),
      });
      debugPrint('[ExamEdit] Exam updated');

      await TeacherQuestionService.updateQuestions(
        _examId,
        state.mcQuestions,
        state.essayQuestions,
      );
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

}

// ─── Provider ─────────────────────────────────────────────────

final examEditProvider = StateNotifierProvider.autoDispose
    .family<ExamEditNotifier, ExamEditState, String>(
  (ref, examId) => ExamEditNotifier(ref, examId),
);
