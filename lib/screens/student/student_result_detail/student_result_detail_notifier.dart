// ══════════════════════════════════════════════════════════════
// FILE   : student_result_detail_notifier.dart
// Fungsi : State management dan business logic untuk StudentResultDetailScreen
// Provider: studentResultDetailProvider (autoDispose.family<..., String>)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../providers/notification_provider.dart';
import '../../../services/student/student_result_service.dart';
import '../../../services/student/student_session_service.dart';
import '../../../theme/app_theme.dart';

// ══════════════════════════════════════════════════════════════
// STATE
// ══════════════════════════════════════════════════════════════

class StudentResultDetailState {
  final String resultId;
  final Map<String, dynamic>? result;
  final List<Map<String, dynamic>> answers;
  final bool isLoading;
  final String? errorMessage;

  const StudentResultDetailState({
    required this.resultId,
    this.result,
    this.answers = const [],
    this.isLoading = true,
    this.errorMessage,
  });

  StudentResultDetailState copyWith({
    Map<String, dynamic>? result,
    List<Map<String, dynamic>>? answers,
    bool? isLoading,
    String? errorMessage,
  }) {
    return StudentResultDetailState(
      resultId: resultId,
      result: result ?? this.result,
      answers: answers ?? this.answers,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage, // null-passthrough: null = hapus error
    );
  }

  // Getter untuk navigasi back — menghindari raw map traversal di screen layer
  String? get subjectId =>
      (result?['exams'] as Map<String, dynamic>?)?['subject_id']?.toString();
}

// ══════════════════════════════════════════════════════════════
// NOTIFIER
// ══════════════════════════════════════════════════════════════

class StudentResultDetailNotifier
    extends StateNotifier<StudentResultDetailState> {
  final Ref? _ref;

  StudentResultDetailNotifier(Ref ref, String resultId)
      : _ref = ref,
        super(StudentResultDetailState(resultId: resultId)) {
    loadResultDetails();
  }

  // Constructor khusus unit test — tidak memanggil loadResultDetails(), tidak butuh Supabase
  StudentResultDetailNotifier.forTest(String resultId)
      : _ref = null,
        super(StudentResultDetailState(resultId: resultId));

  // ========= GROUP: Inisialisasi =========

  // Memuat data hasil ujian dari ExamService
  // Dipanggil otomatis saat notifier dibuat dan dari _buildErrorState retry button
  Future<void> loadResultDetails() async {
    assert(_ref != null, 'loadResultDetails requires Ref — jangan panggil dari forTest()');
    debugPrint('=== [StudentResultDetail] loadResultDetails() ===');
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      debugPrint('[StudentResultDetail] Fetching result for: ${state.resultId}');
      final result = await StudentResultService.getExamResultById(state.resultId);

      // Null result bisa berarti data tidak ada ATAU ExamService menelan exception internal.
      // Dalam kedua kasus, screen akan tampilkan _buildNotFoundState() — bukan blank.
      if (result == null) {
        debugPrint('[StudentResultDetail] Result not found (data tidak ada atau service error)');
        state = state.copyWith(isLoading: false);
        return;
      }

      debugPrint('[StudentResultDetail] Result loaded: ${result['exams']['title']}');
      final answers =
          await StudentSessionService.getStudentAnswers(result['exam_id'].toString());
      debugPrint('[StudentResultDetail] Loaded ${answers.length} answers');

      state = state.copyWith(
        result: result,
        answers: answers,
        isLoading: false,
      );
      debugPrint('=== [StudentResultDetail] loadResultDetails() SELESAI ===');
    } catch (e, stackTrace) {
      debugPrint('[StudentResultDetail] ERROR loadResultDetails: $e');
      debugPrint('[StudentResultDetail] StackTrace: $stackTrace');
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
    }
  }

  // ========= GROUP: Review =========

  // Cek apakah review jawaban tersedia (setelah end_time atau exam Inactive)
  // Dipanggil oleh: answer_review_section.dart → ElevatedButton.onPressed
  // Return: true jika tersedia (section langsung navigasi), false jika belum tersedia
  Future<bool> checkReviewAvailability() async {
    assert(_ref != null, 'checkReviewAvailability requires Ref');
    debugPrint('=== [StudentResultDetail] checkReviewAvailability() ===');

    if (state.result == null || state.result!['exams'] == null) {
      _ref!.read(notificationProvider.notifier).showError('Data ujian tidak tersedia');
      return false;
    }

    try {
      final endTime = DateTime.parse(state.result!['exams']['end_time']);
      final examStatus = state.result!['exams']['status'] ?? 'Active';
      final now = DateTime.now();
      final isReviewAvailable =
          now.isAfter(endTime) || examStatus == 'Inactive';

      debugPrint('[StudentResultDetail] isReviewAvailable: $isReviewAvailable');

      if (!isReviewAvailable) {
        final timeUntilEnd = endTime.difference(now);
        final timeMessage = formatTimeUntil(timeUntilEnd);
        _ref!.read(notificationProvider.notifier).showWarning(
          'Review tersedia setelah ujian berakhir: $timeMessage',
        );
      }

      return isReviewAvailable;
    } catch (e, stackTrace) {
      debugPrint('[StudentResultDetail] ERROR checkReviewAvailability: $e');
      debugPrint('[StudentResultDetail] StackTrace: $stackTrace');
      _ref!.read(notificationProvider.notifier).showError(
        'Gagal mengecek ketersediaan review: ${e.toString()}',
      );
      return false;
    }
  }

  // ========= GROUP: Aksi =========

  // Berbagi hasil ujian (fitur akan dikembangkan)
  // Dipanggil oleh: student_result_detail_screen.dart → AppBar IconButton
  void shareResult() {
    assert(_ref != null, 'shareResult requires Ref');
    _ref!.read(notificationProvider.notifier).showInfo(
      'Fitur berbagi akan segera tersedia',
    );
  }

  // ========= GROUP: Helper Static =========

  // Menentukan warna score berdasarkan persentase nilai
  // Dipanggil oleh: score_overview_section.dart
  static Color getScoreColor(double percentage) {
    if (percentage >= 80) return AppTheme.materialGreen;
    if (percentage >= 75) return AppTheme.accentYellowOrange;
    return AppTheme.materialRed;
  }

  // Hitung teks waktu tersisa hingga review tersedia
  // Dipanggil oleh: checkReviewAvailability()
  static String formatTimeUntil(Duration timeUntilEnd) {
    if (timeUntilEnd.isNegative || timeUntilEnd == Duration.zero) {
      return 'sebentar lagi';
    }
    final daysUntilEnd = timeUntilEnd.inDays;
    final remainingHours = timeUntilEnd.inHours % 24;

    if (daysUntilEnd > 0) {
      final hoursSuffix =
          remainingHours > 0 ? ' dan $remainingHours jam' : '';
      return '$daysUntilEnd hari$hoursSuffix lagi';
    } else if (remainingHours > 0) {
      return '$remainingHours jam lagi';
    } else {
      return '${timeUntilEnd.inMinutes} menit lagi';
    }
  }
}

// Provider definition — autoDispose.family karena butuh resultId dari route param
final studentResultDetailProvider = StateNotifierProvider.autoDispose
    .family<StudentResultDetailNotifier, StudentResultDetailState, String>(
  (ref, resultId) => StudentResultDetailNotifier(ref, resultId),
);
