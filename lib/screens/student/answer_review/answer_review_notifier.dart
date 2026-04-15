// ══════════════════════════════════════════════════════════════
// FILE   : answer_review_notifier.dart
// Fungsi : State management dan business logic untuk AnswerReview
// Provider: answerReviewProvider (autoDispose.family — key: resultId)
// ══════════════════════════════════════════════════════════════

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../services/student/student_result_service.dart';
import '../../../services/student/student_session_service.dart';
import '../../../services/exam_lookup_service.dart';

// ─────────────────────────────────────────
// State
// ─────────────────────────────────────────

class AnswerReviewState {
  final Map<String, dynamic>? result;
  final Map<String, dynamic>? examDetails;
  final List<Map<String, dynamic>> questions;
  final List<Map<String, dynamic>> studentAnswers;
  final int currentQuestionIndex;
  final bool isLoading;
  final String? errorMessage;

  const AnswerReviewState({
    this.result,
    this.examDetails,
    this.questions = const [],
    this.studentAnswers = const [],
    this.currentQuestionIndex = 0,
    this.isLoading = true,
    this.errorMessage,
  });

  // Computed getter — lookup jawaban siswa untuk soal tertentu
  Map<String, dynamic>? getStudentAnswer(String questionId) {
    try {
      return studentAnswers.firstWhere((a) => a['question_id'] == questionId);
    } catch (_) {
      return null;
    }
  }

  AnswerReviewState copyWith({
    Map<String, dynamic>? result,
    Map<String, dynamic>? examDetails,
    List<Map<String, dynamic>>? questions,
    List<Map<String, dynamic>>? studentAnswers,
    int? currentQuestionIndex,
    bool? isLoading,
    String? errorMessage, // null-passthrough: null = hapus error (INTENTIONAL)
  }) {
    return AnswerReviewState(
      result: result ?? this.result,
      examDetails: examDetails ?? this.examDetails,
      questions: questions ?? this.questions,
      studentAnswers: studentAnswers ?? this.studentAnswers,
      currentQuestionIndex: currentQuestionIndex ?? this.currentQuestionIndex,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage, // intentional null-passthrough
    );
  }
}

// ─────────────────────────────────────────
// Notifier
// ─────────────────────────────────────────

class AnswerReviewNotifier extends StateNotifier<AnswerReviewState> {
  final String _resultId;

  AnswerReviewNotifier(Ref ref, this._resultId) : super(const AnswerReviewState()) {
    loadReviewData();
  }

  // ========= GROUP: Inisialisasi =========

  // Memuat data review: result, exam details, student answers
  // Validasi apakah review sudah tersedia (setelah end_time atau exam Inactive)
  // Dipanggil otomatis saat notifier dibuat
  Future<void> loadReviewData() async {
    debugPrint('=== [AnswerReview] loadReviewData() dipanggil ===');
    state = state.copyWith(isLoading: true);

    try {
      final result = await StudentResultService.getExamResultById(_resultId);
      if (!mounted) return;

      if (result == null) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: 'Hasil ujian tidak ditemukan',
        );
        return;
      }

      final endTime = DateTime.parse(result['exams']['end_time']);
      final examStatus = result['exams']['status'] ?? 'Active';
      final isReviewAvailable =
          DateTime.now().isAfter(endTime) || examStatus == 'Inactive';

      if (!isReviewAvailable) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: 'Review tersedia setelah ujian berakhir',
        );
        return;
      }

      debugPrint('[AnswerReview] Result dimuat: ${result['exams']['title']}');

      final examDetails =
          await ExamLookupService.getExamDetails(result['exam_id'].toString());
      final answers =
          await StudentSessionService.getStudentAnswers(result['exam_id'].toString());
      if (!mounted) return;

      final questions = (examDetails['questions'] as List)
          .map((item) => Map<String, dynamic>.from(item))
          .toList();

      debugPrint('[AnswerReview] ${answers.length} jawaban dimuat');

      state = state.copyWith(
        result: result,
        examDetails: examDetails,
        questions: questions,
        studentAnswers: answers,
        isLoading: false,
        errorMessage: null,
      );

      debugPrint('=== [AnswerReview] loadReviewData() SELESAI ===');
    } catch (e, stackTrace) {
      debugPrint('[AnswerReview] ERROR loadReviewData: $e');
      debugPrint('[AnswerReview] StackTrace: $stackTrace');
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  // ========= GROUP: Navigasi =========

  // Pindah ke soal berdasarkan index
  // Dipanggil oleh: navigation_buttons_section.dart, question_navigator_dialog.dart
  void goToQuestion(int index) {
    if (index < 0 || index >= state.questions.length) return;
    state = state.copyWith(currentQuestionIndex: index);
  }

  // ========= GROUP: Logic (Static) =========

  // Cek apakah jawaban siswa benar (MC atau Essay)
  // Dipanggil oleh: question_card_section.dart, question_navigator_dialog.dart
  static bool isStudentAnswerCorrect(
    Map<String, dynamic>? answer,
    Map<String, dynamic> question,
  ) {
    if (answer == null) return false;

    if (question['question_type'] == 'MultipleChoice') {
      final selectedOptionId = answer['selected_option_id'];
      final options = question['options'] as List;
      try {
        final selectedOption =
            options.firstWhere((opt) => opt['id'] == selectedOptionId);
        return selectedOption['is_correct'] == true;
      } catch (_) {
        return false;
      }
    }

    return isEssayAnswerCorrect(answer, question);
  }

  // Cek apakah jawaban essay benar berdasarkan keyword threshold 50%
  // Dipanggil oleh: essay_question_card.dart, isStudentAnswerCorrect()
  static bool isEssayAnswerCorrect(
    Map<String, dynamic>? answer,
    Map<String, dynamic> question,
  ) {
    if (answer == null) return false;

    final studentText = (answer['answer_text'] as String? ?? '').toLowerCase();
    if (studentText.isEmpty) return false;

    final keywords = <String>[];
    final options = question['options'] as List?;
    if (options != null) {
      for (final o in options) {
        final optionText = o['option_text'];
        if (optionText != null) keywords.addAll(parseKeywords(optionText));
      }
    }

    if (keywords.isEmpty) return false;

    int matchCount = 0;
    for (final keyword in keywords) {
      if (studentText.contains(keyword.toLowerCase())) matchCount++;
    }

    return matchCount >= (keywords.length * 0.5).ceil();
  }

  // Parse JSON array atau plain text menjadi list keyword
  // Format: ["keyword1", "keyword2"] atau plain string
  // Dipanggil oleh: isEssayAnswerCorrect(), essay_question_card.dart
  static List<String> parseKeywords(dynamic optionText) {
    if (optionText == null || optionText.toString().isEmpty) return [];

    final text = optionText.toString().trim();
    try {
      final decoded = jsonDecode(text);
      if (decoded is List) return decoded.map((e) => e.toString()).toList();
    } catch (_) {}

    return [text];
  }
}

// ─────────────────────────────────────────
// Provider
// ─────────────────────────────────────────

final answerReviewProvider = StateNotifierProvider.autoDispose
    .family<AnswerReviewNotifier, AnswerReviewState, String>(
  (ref, resultId) => AnswerReviewNotifier(ref, resultId),
);
