// ══════════════════════════════════════════════════════════════
// FILE   : student_subject_detail_notifier.dart
// Fungsi : State management dan business logic untuk StudentSubjectDetailScreen
// Provider: studentSubjectDetailProvider (autoDispose.family<..., String>)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../services/student/student_progress_service.dart';
import '../../../services/exam_lookup_service.dart';
import '../../../providers/notification_provider.dart';
import '../../../theme/app_theme.dart';

// ══════════════════════════════════════════════════════════════
// STATE
// ══════════════════════════════════════════════════════════════

class StudentSubjectDetailState {
  final String subjectId;
  final String subjectName;
  final String subjectIcon;
  final List<Map<String, dynamic>> exams;
  final bool isLoading;
  final String? errorMessage;

  const StudentSubjectDetailState({
    required this.subjectId,
    this.subjectName = 'Mata Pelajaran',
    this.subjectIcon = 'subject',
    this.exams = const [],
    this.isLoading = true,
    this.errorMessage,
  });

  StudentSubjectDetailState copyWith({
    String? subjectName,
    String? subjectIcon,
    List<Map<String, dynamic>>? exams,
    bool? isLoading,
    String? errorMessage,  // null-passthrough: null = hapus error
  }) {
    return StudentSubjectDetailState(
      subjectId: subjectId,
      subjectName: subjectName ?? this.subjectName,
      subjectIcon: subjectIcon ?? this.subjectIcon,
      exams: exams ?? this.exams,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,  // intentional — tidak pakai ?? this.errorMessage
    );
  }
}

// ══════════════════════════════════════════════════════════════
// NOTIFIER
// ══════════════════════════════════════════════════════════════

class StudentSubjectDetailNotifier
    extends StateNotifier<StudentSubjectDetailState> {
  final Ref? _ref;

  StudentSubjectDetailNotifier(Ref ref, String subjectId)
      : _ref = ref,
        super(StudentSubjectDetailState(subjectId: subjectId)) {
    loadData();
  }

  // Constructor khusus unit test — tidak memanggil loadData(), tidak butuh Supabase
  StudentSubjectDetailNotifier.forTest(String subjectId)
      : _ref = null,
        super(StudentSubjectDetailState(subjectId: subjectId));

  // ========= GROUP: Inisialisasi =========

  // Memuat data subject lalu exams secara sequential
  // Dipanggil otomatis saat notifier dibuat dan dari _buildErrorState retry button
  Future<void> loadData() async {
    assert(_ref != null, 'loadData requires Ref — jangan panggil dari forTest()');
    debugPrint('=== [StudentSubjectDetail] loadData() ===');
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      debugPrint('[StudentSubjectDetail] Loading subject: ${state.subjectId}');
      final subject = await ExamLookupService.getSubjectById(state.subjectId);
      if (subject != null && mounted) {
        state = state.copyWith(
          subjectName: subject['name'] as String? ?? 'Mata Pelajaran',
          subjectIcon: subject['icon'] as String? ?? 'subject',
        );
        debugPrint('[StudentSubjectDetail] Subject loaded: ${state.subjectName}');
      }

      debugPrint('[StudentSubjectDetail] Loading exams for: ${state.subjectId}');
      final exams = await StudentProgressService.getExamsBySubject(state.subjectId);
      debugPrint('[StudentSubjectDetail] Loaded ${exams.length} exams');

      if (mounted) {
        state = state.copyWith(
          exams: exams,
          isLoading: false,
        );
      }
      debugPrint('=== [StudentSubjectDetail] loadData() SELESAI ===');
    } catch (e, stackTrace) {
      debugPrint('[StudentSubjectDetail] ERROR loadData: $e');
      debugPrint('[StudentSubjectDetail] StackTrace: $stackTrace');
      _ref?.read(notificationProvider.notifier).showError('Gagal memuat data mata pelajaran');
      if (mounted) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: e.toString(),
        );
      }
    }
  }

  // Refresh: reload dari Supabase
  // Dipanggil oleh: student_subject_detail_screen.dart → RefreshIndicator + tombol "Coba Lagi"
  Future<void> refresh() async {
    await loadData();
  }

  // ========= GROUP: Helper Static =========

  // Menentukan warna score berdasarkan persentase nilai
  // Dipanggil oleh: completed_exam_card.dart
  static Color getScoreColor(double percentage) {
    if (percentage >= 80) return AppTheme.materialGreen;
    if (percentage >= 60) return AppTheme.accentYellowOrange;
    return AppTheme.materialRed;
  }

  // Format tanggal string UTC ke format dd/MM/yyyy HH:mm WIB
  // Dipanggil oleh: completed_exam_card.dart
  static String formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      final wib = convertUtcToWib(date);
      return '${wib.day.toString().padLeft(2, '0')}/'
             '${wib.month.toString().padLeft(2, '0')}/'
             '${wib.year} '
             '${wib.hour.toString().padLeft(2, '0')}:'
             '${wib.minute.toString().padLeft(2, '0')} WIB';
    } catch (e) {
      return 'Tanggal tidak valid';
    }
  }

  // Konversi DateTime UTC ke WIB (UTC+7)
  // Dipanggil oleh: formatDate()
  static DateTime convertUtcToWib(DateTime utcDateTime) {
    return utcDateTime.add(const Duration(hours: 7));
  }
}

// ══════════════════════════════════════════════════════════════
// PROVIDER
// ══════════════════════════════════════════════════════════════

// autoDispose.family karena butuh subjectId dari route param
final studentSubjectDetailProvider = StateNotifierProvider.autoDispose
    .family<StudentSubjectDetailNotifier, StudentSubjectDetailState, String>(
  (ref, subjectId) => StudentSubjectDetailNotifier(ref, subjectId),
);
