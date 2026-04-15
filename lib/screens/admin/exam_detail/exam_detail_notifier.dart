// ══════════════════════════════════════════════════════════════
// FILE   : exam_detail_notifier.dart
// Fungsi : State management dan business logic untuk Detail Ujian (Admin)
// Provider: adminExamDetailProvider (autoDispose.family<..., String>)
// State  : AdminExamDetailState
// Perbedaan dari teacher:
//   - Query exam menyertakan users!inner(full_name) untuk "Dibuat oleh"
//   - Ada kalkulasi stats (totalSessions, completedSessions, avg%, rate%)
//   - deleteExam() navigasi ditangani di screen dengan route /admin/exams
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../providers/notification_provider.dart';

// ─── State ───────────────────────────────────────────────────

class AdminExamDetailState {
  final Map<String, dynamic>? exam;
  final List<Map<String, dynamic>> questions;
  final List<Map<String, dynamic>> mcQuestions;
  final List<Map<String, dynamic>> essayQuestions;
  final List<Map<String, dynamic>> examSessions;
  final Map<String, dynamic> examStats;
  final bool mcSectionExpanded;
  final bool essaySectionExpanded;
  final bool isLoading;
  final String? errorMessage;

  const AdminExamDetailState({
    this.exam,
    this.questions = const [],
    this.mcQuestions = const [],
    this.essayQuestions = const [],
    this.examSessions = const [],
    this.examStats = const {},
    this.mcSectionExpanded = true,
    this.essaySectionExpanded = true,
    this.isLoading = false,
    this.errorMessage,
  });

  AdminExamDetailState copyWith({
    Map<String, dynamic>? exam,
    List<Map<String, dynamic>>? questions,
    List<Map<String, dynamic>>? mcQuestions,
    List<Map<String, dynamic>>? essayQuestions,
    List<Map<String, dynamic>>? examSessions,
    Map<String, dynamic>? examStats,
    bool? mcSectionExpanded,
    bool? essaySectionExpanded,
    bool? isLoading,
    String? errorMessage,
  }) {
    return AdminExamDetailState(
      exam: exam ?? this.exam,
      questions: questions ?? this.questions,
      mcQuestions: mcQuestions ?? this.mcQuestions,
      essayQuestions: essayQuestions ?? this.essayQuestions,
      examSessions: examSessions ?? this.examSessions,
      examStats: examStats ?? this.examStats,
      mcSectionExpanded: mcSectionExpanded ?? this.mcSectionExpanded,
      essaySectionExpanded: essaySectionExpanded ?? this.essaySectionExpanded,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage, // null → clear error (intentional)
    );
  }
}

// ─── Notifier ─────────────────────────────────────────────────

class AdminExamDetailNotifier extends StateNotifier<AdminExamDetailState> {
  final Ref _ref;
  final String _examId;
  static final _supabase = Supabase.instance.client;

  AdminExamDetailNotifier(this._ref, this._examId)
      : super(const AdminExamDetailState()) {
    loadExamDetails();
  }

  // ========= GROUP: Inisialisasi =========

  // Memuat data exam, questions, sessions, dan stats dari Supabase
  // Dipanggil otomatis saat notifier dibuat dan saat refresh
  Future<void> loadExamDetails() async {
    debugPrint('=== [AdminExamDetail] loadExamDetails() dipanggil ===');
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      // Query exam + created_by user (admin perlu tahu siapa pembuat soal)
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
            updated_at,
            subjects(name),
            classes(name, grade_level),
            exam_types(name, duration_minutes),
            users!inner(full_name)
          ''')
          .eq('id', _examId)
          .single();
      debugPrint('[AdminExamDetail] Exam loaded: ${examResponse['title']}');

      // Query questions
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
      debugPrint(
          '[AdminExamDetail] Questions loaded: ${questionsResponse.length}');

      // Query sessions (dengan student_results join untuk skor)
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
      debugPrint(
          '[AdminExamDetail] Sessions loaded: ${sessionsResponse.length}');

      // Hitung stats dari student_results
      final statsResponse = await _supabase
          .from('student_results')
          .select('score, percentage')
          .eq('exam_id', _examId);

      final totalSessions = sessionsResponse.length;
      final completedSessions = (sessionsResponse as List)
          .where((s) =>
              (s['status']?.toString().toLowerCase() ?? '') == 'completed')
          .length;

      final double averagePercentage = statsResponse.isNotEmpty
          ? (statsResponse as List)
                  .map((r) => (r['percentage'] as num?)?.toDouble() ?? 0.0)
                  .reduce((a, b) => a + b) /
              statsResponse.length
          : 0.0;

      final examStats = {
        'totalSessions': totalSessions,
        'completedSessions': completedSessions,
        'averagePercentage': averagePercentage,
        'completionRate':
            totalSessions > 0 ? (completedSessions / totalSessions * 100) : 0.0,
      };

      // Pisahkan MC dan Essay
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
        examStats: examStats,
        isLoading: false,
      );
      debugPrint('=== [AdminExamDetail] loadExamDetails() SELESAI ===');
    } catch (e, stackTrace) {
      debugPrint('[AdminExamDetail] ERROR loadExamDetails: $e');
      debugPrint('[AdminExamDetail] StackTrace: $stackTrace');
      if (!mounted) return;
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  // ========= GROUP: Aksi =========

  // Refresh — delegate ke loadExamDetails
  Future<void> refresh() => loadExamDetails();

  // Toggle expand/collapse MC section
  void toggleMcSection() =>
      state = state.copyWith(mcSectionExpanded: !state.mcSectionExpanded);

  // Toggle expand/collapse Essay section
  void toggleEssaySection() =>
      state = state.copyWith(essaySectionExpanded: !state.essaySectionExpanded);

  // Hapus ujian dari Supabase
  // Return: true jika berhasil, navigasi ke /admin/exams ditangani di screen
  Future<bool> deleteExam() async {
    debugPrint('=== [AdminExamDetail] deleteExam() dipanggil ===');
    try {
      await _supabase.from('exams').delete().eq('id', _examId);
      if (!mounted) return false;
      _ref
          .read(notificationProvider.notifier)
          .showSuccess('Ujian berhasil dihapus');
      debugPrint('=== [AdminExamDetail] deleteExam() SELESAI ===');
      return true;
    } catch (e, stackTrace) {
      debugPrint('[AdminExamDetail] ERROR deleteExam: $e');
      debugPrint('[AdminExamDetail] StackTrace: $stackTrace');
      if (!mounted) return false;
      _ref
          .read(notificationProvider.notifier)
          .showError('Gagal menghapus ujian: $e');
      return false;
    }
  }

  // ========= GROUP: Helpers =========

  // Format tanggal UTC → 'dd/MM/yyyy HH:mm WIB'
  String formatDateTime(String? dateTimeStr, {bool convertToWib = true}) {
    if (dateTimeStr == null) return 'N/A';
    final dateTime = DateTime.parse(dateTimeStr);
    final displayTime =
        convertToWib ? dateTime.add(const Duration(hours: 7)) : dateTime;
    return '${displayTime.day.toString().padLeft(2, '0')}/'
        '${displayTime.month.toString().padLeft(2, '0')}/'
        '${displayTime.year} '
        '${displayTime.hour.toString().padLeft(2, '0')}:'
        '${displayTime.minute.toString().padLeft(2, '0')} WIB';
  }
}

// ─── Provider ─────────────────────────────────────────────────

final adminExamDetailProvider = StateNotifierProvider.autoDispose
    .family<AdminExamDetailNotifier, AdminExamDetailState, String>(
  (ref, examId) => AdminExamDetailNotifier(ref, examId),
);
