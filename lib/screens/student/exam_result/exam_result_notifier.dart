// ══════════════════════════════════════════════════════════════
// FILE   : exam_result_notifier.dart
// Fungsi : State management dan business logic untuk ExamResult
// Provider: examResultProvider (autoDispose.family — key: examId)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../providers/notification_provider.dart';
import '../../../services/student/student_result_service.dart';
import '../../../services/student/student_session_service.dart';
import '../../../theme/app_theme.dart';

// ─────────────────────────────────────────
// State
// ─────────────────────────────────────────

class ExamResultState {
  final Map<String, dynamic>? examResult;
  final bool isLoading;
  final bool terminatedByProctor;

  const ExamResultState({
    this.examResult,
    this.isLoading = false,
    this.terminatedByProctor = false,
  });

  ExamResultState copyWith({
    Map<String, dynamic>? examResult,
    bool? isLoading,
    bool? terminatedByProctor,
  }) {
    return ExamResultState(
      examResult: examResult,          // null berarti clear — INTENTIONAL, sesuai blueprint
      isLoading: isLoading ?? this.isLoading,
      terminatedByProctor: terminatedByProctor ?? this.terminatedByProctor,
    );
  }
}

// ─────────────────────────────────────────
// Notifier
// ─────────────────────────────────────────

class ExamResultNotifier extends StateNotifier<ExamResultState> {
  final Ref _ref;
  final String _examId;

  ExamResultNotifier(this._ref, this._examId) : super(const ExamResultState()) {
    loadExamResult();
  }

  // ========= GROUP: Inisialisasi =========

  // Memuat hasil ujian dari server berdasarkan examId
  // Dipanggil otomatis saat notifier dibuat
  Future<void> loadExamResult() async {
    debugPrint('=== [ExamResult] loadExamResult() dipanggil ===');
    state = state.copyWith(isLoading: true, examResult: state.examResult);
    try {
      final result = await StudentResultService.getExamResult(_examId);
      debugPrint('[ExamResult] Data berhasil dimuat');
      // Cek apakah sesi diterminasi oleh guru
      final sessionStatus = await StudentSessionService.checkSessionStatus(_examId);
      final isTerminated = sessionStatus == 'Terminated';
      state = state.copyWith(examResult: result, isLoading: false, terminatedByProctor: isTerminated);
      debugPrint('=== [ExamResult] loadExamResult() SELESAI ===');
    } catch (e, stackTrace) {
      debugPrint('[ExamResult] ERROR loadExamResult: $e');
      debugPrint('[ExamResult] StackTrace: $stackTrace');
      if (mounted) {
        state = state.copyWith(isLoading: false);
        _ref.read(notificationProvider.notifier).showError('Gagal memuat hasil: ${e.toString()}');
      }
    }
  }

  // ========= GROUP: Helper =========

  // Menentukan warna lingkaran skor berdasarkan threshold nilai
  // Dipanggil oleh: score_card_section.dart
  static Color getScoreColor(double percentage) {
    if (percentage >= 81) return AppTheme.materialGreen;
    if (percentage >= 75) return AppTheme.primaryBlue;
    return AppTheme.materialRed;
  }

  // Menentukan pesan motivasi berdasarkan threshold nilai
  // Dipanggil oleh: score_card_section.dart
  static String getScoreMessage(double percentage) {
    if (percentage >= 81) return 'Sangat Baik! Pertahankan prestasi Anda!';
    if (percentage >= 75) return 'Baik! Terus tingkatkan belajar Anda!';
    return 'Perlu perbaikan. Jangan menyerah dan terus semangat belajar!';
  }
}

// ─────────────────────────────────────────
// Provider
// ─────────────────────────────────────────

final examResultProvider = StateNotifierProvider.autoDispose
    .family<ExamResultNotifier, ExamResultState, String>(
  (ref, examId) => ExamResultNotifier(ref, examId),
);
