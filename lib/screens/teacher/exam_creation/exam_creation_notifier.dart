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

// Provider definition — autoDispose agar state bersih saat keluar halaman
final examCreationProvider =
    StateNotifierProvider.autoDispose<ExamCreationNotifier, ExamCreationState>(
  (ref) => ExamCreationNotifier(ref),
);
