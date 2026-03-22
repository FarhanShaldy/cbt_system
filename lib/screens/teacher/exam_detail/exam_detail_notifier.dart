// ══════════════════════════════════════════════════════════════
// FILE   : exam_detail_notifier.dart
// Fungsi : State management dan business logic untuk Detail Ujian
// Provider: examDetailProvider (autoDispose.family<..., String>)
// State  : ExamDetailState
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../providers/notification_provider.dart';

// ─── State ───────────────────────────────────────────────────

class ExamDetailState {
  final Map<String, dynamic>? exam;
  final List<Map<String, dynamic>> questions;
  final List<Map<String, dynamic>> mcQuestions;
  final List<Map<String, dynamic>> essayQuestions;
  final List<Map<String, dynamic>> examSessions;
  final bool mcSectionExpanded;
  final bool essaySectionExpanded;
  final bool isLoading;
  final String? errorMessage;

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
      errorMessage: errorMessage, // null → clear error (intentional)
    );
  }
}

// ─── Notifier ─────────────────────────────────────────────────

class ExamDetailNotifier extends StateNotifier<ExamDetailState> {
  final Ref _ref;
  final String _examId;
  static final _supabase = Supabase.instance.client;

  ExamDetailNotifier(this._ref, this._examId) : super(const ExamDetailState()) {
    loadExamDetails();
  }

  // ========= GROUP: Inisialisasi =========

  // Memuat data exam, questions, dan sessions dari Supabase
  // Dipanggil otomatis saat notifier dibuat
  Future<void> loadExamDetails() async {
    debugPrint('=== [ExamDetail] loadExamDetails() dipanggil ===');
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      debugPrint('[ExamDetail] Fetching exam data...');
      final examResponse = await _supabase
          .from('exams')
          .select('''
            id,
            title,
            description,
            start_time,
            end_time,
            status,
            randomize_questions,
            show_results_immediately,
            max_attempts,
            created_at,
            subjects(name),
            classes(name, grade_level),
            exam_types(name, duration_minutes)
          ''')
          .eq('id', _examId)
          .single();
      debugPrint('[ExamDetail] Exam loaded: ${examResponse['title']}');

      debugPrint('[ExamDetail] Fetching questions...');
      final questionsResponse = await _supabase
          .from('questions')
          .select('''
            id,
            question_text,
            question_type,
            points,
            question_number,
            options(id, option_text, is_correct)
          ''')
          .eq('exam_id', _examId)
          .order('question_number');
      debugPrint('[ExamDetail] Questions loaded: ${questionsResponse.length}');

      debugPrint('[ExamDetail] Fetching sessions...');
      final sessionsResponse = await _supabase
          .from('student_exam_sessions')
          .select('''
            id,
            student_id,
            start_time,
            end_time,
            status,
            remaining_time,
            users!inner(full_name),
            student_results(score)
          ''')
          .eq('exam_id', _examId)
          .order('start_time', ascending: false);
      debugPrint('[ExamDetail] Sessions loaded: ${sessionsResponse.length}');

      final mcQuestions = <Map<String, dynamic>>[];
      final essayQuestions = <Map<String, dynamic>>[];
      for (final q in questionsResponse) {
        if (q['question_type'] == 'Essay') {
          essayQuestions.add(q);
        } else {
          mcQuestions.add(q);
        }
      }

      if (!mounted) return;
      state = state.copyWith(
        exam: examResponse,
        questions: List<Map<String, dynamic>>.from(questionsResponse),
        mcQuestions: List<Map<String, dynamic>>.from(mcQuestions),
        essayQuestions: List<Map<String, dynamic>>.from(essayQuestions),
        examSessions: List<Map<String, dynamic>>.from(sessionsResponse),
        isLoading: false,
      );
      debugPrint('=== [ExamDetail] loadExamDetails() SELESAI ===');
    } catch (e, stackTrace) {
      debugPrint('[ExamDetail] ERROR loadExamDetails: $e');
      debugPrint('[ExamDetail] StackTrace: $stackTrace');
      if (!mounted) return;
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  // ========= GROUP: Aksi =========

  // Refresh data — delegate ke loadExamDetails
  // Dipanggil oleh: exam_detail_screen.dart → RefreshIndicator.onRefresh
  Future<void> refresh() => loadExamDetails();

  // Toggle expand/collapse MC section
  // Dipanggil oleh: questions_section.dart → InkWell.onTap
  void toggleMcSection() {
    state = state.copyWith(mcSectionExpanded: !state.mcSectionExpanded);
  }

  // Toggle expand/collapse Essay section
  // Dipanggil oleh: questions_section.dart → InkWell.onTap
  void toggleEssaySection() {
    state = state.copyWith(essaySectionExpanded: !state.essaySectionExpanded);
  }

  // Hapus ujian dari Supabase
  // Dipanggil oleh: exam_detail_screen.dart → _handleDelete() (setelah konfirmasi)
  // Return: true jika berhasil, false jika gagal
  Future<bool> deleteExam() async {
    debugPrint('=== [ExamDetail] deleteExam() dipanggil ===');
    try {
      await _supabase.from('exams').delete().eq('id', _examId);
      debugPrint('=== [ExamDetail] deleteExam() SELESAI ===');
      if (!mounted) return false;
      _ref.read(notificationProvider.notifier).showSuccess('Ujian berhasil dihapus');
      return true;
    } catch (e, stackTrace) {
      debugPrint('[ExamDetail] ERROR deleteExam: $e');
      debugPrint('[ExamDetail] StackTrace: $stackTrace');
      if (!mounted) return false;
      _ref.read(notificationProvider.notifier).showError('Gagal menghapus ujian: $e');
      return false;
    }
  }

  // ========= GROUP: Helpers =========

  // Format tanggal untuk tampilan — hasilkan string 'dd/MM/yyyy HH:mm WIB'
  // Dipanggil oleh: exam_info_section.dart (convertToWib: true, default)
  //                 sessions_section.dart (convertToWib: false)
  String formatDateTime(String? dateTimeStr, {bool convertToWib = true}) {
    if (dateTimeStr == null) return 'N/A';
    final dateTime = DateTime.parse(dateTimeStr);
    final displayTime = convertToWib ? _convertUtcToWib(dateTime) : dateTime;
    return '${displayTime.day.toString().padLeft(2, '0')}/'
        '${displayTime.month.toString().padLeft(2, '0')}/'
        '${displayTime.year} '
        '${displayTime.hour.toString().padLeft(2, '0')}:'
        '${displayTime.minute.toString().padLeft(2, '0')} WIB';
  }

  // Konversi UTC ke WIB (UTC+7)
  DateTime _convertUtcToWib(DateTime utcDateTime) {
    return utcDateTime.add(const Duration(hours: 7));
  }
}

// ─── Provider ─────────────────────────────────────────────────

final examDetailProvider = StateNotifierProvider.autoDispose
    .family<ExamDetailNotifier, ExamDetailState, String>(
  (ref, examId) => ExamDetailNotifier(ref, examId),
);
