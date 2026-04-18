// ══════════════════════════════════════════════════════════════
// FILE   : manual_review_notifier.dart
// Fungsi : State management untuk halaman Review Manual
// Provider: manualReviewProvider (autoDispose.family — key: resultId)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../services/teacher/teacher_manual_review_service.dart';

// ─── State ───────────────────────────────────────────────────

class ManualReviewState {
  final Map<String, dynamic>? result;
  final List<Map<String, dynamic>> questions;
  final List<Map<String, dynamic>> answers;
  // Map<questionId, isCorrect> — override yang akan disubmit
  final Map<String, bool> overrides;
  final int currentQuestionIndex;
  final bool isLoading;
  final bool isSubmitting;
  final bool isSubmitted;
  final bool accessDenied;
  final String? errorMessage;

  const ManualReviewState({
    this.result,
    this.questions = const [],
    this.answers = const [],
    this.overrides = const {},
    this.currentQuestionIndex = 0,
    this.isLoading = true,
    this.isSubmitting = false,
    this.isSubmitted = false,
    this.accessDenied = false,
    this.errorMessage,
  });

  // Jawaban siswa untuk soal tertentu
  Map<String, dynamic>? getStudentAnswer(String questionId) {
    try {
      return answers.firstWhere((a) => a['question_id'] == questionId);
    } catch (_) {
      return null;
    }
  }

  // Status benar/salah untuk soal: cek override dulu, lalu hitung otomatis
  bool? getIsCorrect(String questionId, Map<String, dynamic> question) {
    if (overrides.containsKey(questionId)) return overrides[questionId];
    return _computeAutoCorrect(questionId, question);
  }

  bool? _computeAutoCorrect(String questionId, Map<String, dynamic> question) {
    final answer = getStudentAnswer(questionId);
    if (answer == null) return false;

    if (question['question_type'] == 'MultipleChoice') {
      final selectedId = answer['selected_option_id'] as String?;
      if (selectedId == null) return false;
      final options = question['options'] as List? ?? [];
      try {
        final opt = options.firstWhere((o) => o['id'] == selectedId);
        return opt['is_correct'] as bool? ?? false;
      } catch (_) {
        return false;
      }
    }

    // Essay: tampilkan sebagai null (tidak bisa dihitung otomatis secara visual)
    return null;
  }

  ManualReviewState copyWith({
    Map<String, dynamic>? result,
    List<Map<String, dynamic>>? questions,
    List<Map<String, dynamic>>? answers,
    Map<String, bool>? overrides,
    int? currentQuestionIndex,
    bool? isLoading,
    bool? isSubmitting,
    bool? isSubmitted,
    bool? accessDenied,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ManualReviewState(
      result: result ?? this.result,
      questions: questions ?? this.questions,
      answers: answers ?? this.answers,
      overrides: overrides ?? this.overrides,
      currentQuestionIndex: currentQuestionIndex ?? this.currentQuestionIndex,
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      isSubmitted: isSubmitted ?? this.isSubmitted,
      accessDenied: accessDenied ?? this.accessDenied,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

// ─── Notifier ─────────────────────────────────────────────────

class ManualReviewNotifier extends StateNotifier<ManualReviewState> {
  final String _resultId;
  final String _examId;

  ManualReviewNotifier(this._resultId, this._examId)
      : super(const ManualReviewState()) {
    _load();
  }

  Future<void> _load() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      // Cek akses
      final canReview =
          await TeacherManualReviewService.canReviewExam(_examId);
      if (!mounted) return;
      if (!canReview) {
        state = state.copyWith(isLoading: false, accessDenied: true);
        return;
      }

      final data =
          await TeacherManualReviewService.getReviewData(_resultId);
      if (!mounted) return;

      // Bangun map override dari data yang sudah ada
      final existingOverrides = <String, bool>{};
      for (final o in data['overrides'] as List<Map<String, dynamic>>) {
        existingOverrides[o['question_id'] as String] =
            o['is_correct'] as bool;
      }

      state = state.copyWith(
        result: data['result'] as Map<String, dynamic>,
        questions: data['questions'] as List<Map<String, dynamic>>,
        answers: data['answers'] as List<Map<String, dynamic>>,
        overrides: existingOverrides,
        isLoading: false,
      );
    } catch (e) {
      debugPrint('[ManualReview] _load error: $e');
      if (!mounted) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  void goToQuestion(int index) {
    if (index < 0 || index >= state.questions.length) return;
    state = state.copyWith(currentQuestionIndex: index);
  }

  // Toggle override untuk soal tertentu
  void toggleOverride(String questionId, bool isCorrect) {
    final updated = Map<String, bool>.from(state.overrides);
    // Jika override sama dengan nilai saat ini → hapus override (kembali ke auto)
    if (updated[questionId] == isCorrect) {
      updated.remove(questionId);
    } else {
      updated[questionId] = isCorrect;
    }
    state = state.copyWith(overrides: updated);
  }

  Future<void> submit() async {
    if (state.isSubmitting) return;
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      await TeacherManualReviewService.submitReview(
          _resultId, state.overrides);
      if (!mounted) return;
      state = state.copyWith(isSubmitting: false, isSubmitted: true);
    } catch (e) {
      debugPrint('[ManualReview] submit error: $e');
      if (!mounted) return;
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }
}

// ─── Provider ─────────────────────────────────────────────────

final manualReviewProvider = StateNotifierProvider.autoDispose.family<
    ManualReviewNotifier, ManualReviewState, (String, String)>(
  (ref, args) => ManualReviewNotifier(args.$1, args.$2),
);
