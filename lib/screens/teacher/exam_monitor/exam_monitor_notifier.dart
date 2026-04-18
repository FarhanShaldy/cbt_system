// ══════════════════════════════════════════════════════════════
// FILE   : exam_monitor_notifier.dart
// Fungsi : State management dan business logic untuk Monitoring Ujian
// Provider: examMonitorProvider (autoDispose.family<..., String>)
// State  : ExamMonitorState
// ══════════════════════════════════════════════════════════════

import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../providers/notification_provider.dart';
import '../../../services/teacher/teacher_exam_service.dart';
import '../../../services/teacher/teacher_session_service.dart';

// ─── State ───────────────────────────────────────────────────

class ExamMonitorState {
  final Map<String, dynamic>? exam;
  final List<Map<String, dynamic>> activeSessions;
  final List<Map<String, dynamic>> completedSessions;
  final List<Map<String, dynamic>> allSessions;
  final bool isLoading;
  final String? errorMessage;

  const ExamMonitorState({
    this.exam,
    this.activeSessions = const [],
    this.completedSessions = const [],
    this.allSessions = const [],
    this.isLoading = false,
    this.errorMessage,
  });

  ExamMonitorState copyWith({
    Map<String, dynamic>? exam,
    List<Map<String, dynamic>>? activeSessions,
    List<Map<String, dynamic>>? completedSessions,
    List<Map<String, dynamic>>? allSessions,
    bool? isLoading,
    String? errorMessage,
    bool clearExam = false,
    bool clearError = false,
  }) {
    return ExamMonitorState(
      exam: clearExam ? null : (exam ?? this.exam),
      activeSessions: activeSessions ?? this.activeSessions,
      completedSessions: completedSessions ?? this.completedSessions,
      allSessions: allSessions ?? this.allSessions,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

// ─── Notifier ─────────────────────────────────────────────────

class ExamMonitorNotifier extends StateNotifier<ExamMonitorState> {
  final Ref? _ref;
  final String _examId;
  Timer? _pollingTimer;

  ExamMonitorNotifier(Ref ref, String examId)
      : _ref = ref,
        _examId = examId,
        super(const ExamMonitorState()) {
    loadExamData();
    _pollingTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted) loadExamData();
    });
  }

  // Constructor khusus untuk unit test — tidak start polling, tidak butuh Supabase
  ExamMonitorNotifier.forTest()
      : _ref = null,
        _examId = 'test',
        super(const ExamMonitorState());

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  // ========= GROUP: Inisialisasi =========

  // Memuat data exam dan semua sesi dari Supabase
  // Dipanggil otomatis saat notifier dibuat dan setiap 5 detik (polling)
  Future<void> loadExamData() async {
    debugPrint('=== [ExamMonitor] loadExamData() dipanggil ===');
    try {
      state = state.copyWith(isLoading: true, clearError: true);

      final exam = await TeacherExamService.getExamDetails(_examId);
      final sessions = await TeacherSessionService.getExamSessions(_examId);

      if (!mounted) return;
      state = state.copyWith(
        exam: exam,
        allSessions: sessions,
        activeSessions: sortActiveSessions(
          sessions.where((s) => s['status'] == 'In Progress').toList(),
        ),
        completedSessions: sessions
            .where((s) =>
                s['status'] == 'Completed' || s['status'] == 'Terminated')
            .toList(),
        isLoading: false,
      );
      debugPrint('[ExamMonitor] Data berhasil dimuat: ${sessions.length} sesi');
    } catch (e, stackTrace) {
      debugPrint('[ExamMonitor] ERROR loadExamData: $e');
      debugPrint('[ExamMonitor] StackTrace: $stackTrace');
      if (!mounted) return;
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  // ========= GROUP: Aksi =========

  // Mengakhiri sesi ujian siswa — set status ke 'completed' dan end_time ke sekarang
  // Dipanggil oleh: end_session_dialog.dart
  Future<void> endStudentSession(String sessionId) async {
    if (_ref == null) {
      debugPrint('[ExamMonitor] endStudentSession() skipped — test mode');
      return;
    }
    debugPrint('=== [ExamMonitor] endStudentSession() dipanggil: $sessionId ===');
    try {
      await TeacherSessionService.endStudentSession(sessionId);
      _ref.read(notificationProvider.notifier).showSuccess('Sesi berhasil diakhiri');
      await loadExamData();
      debugPrint('=== [ExamMonitor] endStudentSession() SELESAI ===');
    } catch (e, stackTrace) {
      debugPrint('[ExamMonitor] ERROR endStudentSession: $e');
      debugPrint('[ExamMonitor] StackTrace: $stackTrace');
      _ref.read(notificationProvider.notifier).showError('Gagal mengakhiri sesi: $e');
    }
  }

  // Terminasi paksa sesi siswa — hapus jawaban, score=0, kick dari ujian
  // Dipanggil oleh: terminate_session_dialog.dart
  Future<void> terminateStudentSession(String sessionId) async {
    if (_ref == null) return;
    debugPrint('=== [ExamMonitor] terminateStudentSession() $sessionId ===');
    try {
      await TeacherSessionService.terminateStudentSession(sessionId);
      _ref.read(notificationProvider.notifier)
          .showSuccess('Sesi berhasil dihentikan. Nilai 0 telah diberikan.');
      await loadExamData();
    } catch (e, stackTrace) {
      debugPrint('[ExamMonitor] ERROR terminateStudentSession: $e');
      debugPrint('[ExamMonitor] StackTrace: $stackTrace');
      _ref.read(notificationProvider.notifier)
          .showError('Gagal menghentikan sesi: $e');
    }
  }

  // Urutkan: flagged (is_flagged=true, violation_count desc) di atas,
  // lalu non-flagged (start_time asc)
  List<Map<String, dynamic>> sortActiveSessions(
      List<Map<String, dynamic>> sessions) {
    final flagged = sessions.where((s) => s['is_flagged'] == true).toList()
      ..sort((a, b) {
        final aCount = (a['violation_count'] as int?) ?? 0;
        final bCount = (b['violation_count'] as int?) ?? 0;
        return bCount.compareTo(aCount);
      });
    final normal = sessions.where((s) => s['is_flagged'] != true).toList()
      ..sort((a, b) {
        final aTime = a['start_time']?.toString() ?? '';
        final bTime = b['start_time']?.toString() ?? '';
        return aTime.compareTo(bTime);
      });
    return [...flagged, ...normal];
  }

  // ========= GROUP: Utilities =========

  // Format datetime string ke format tampilan dd/MM/yyyy HH:mm WIB
  // Dipanggil oleh: completed_session_card.dart
  // Catatan: DB menyimpan WIB time dengan UTC timezone indicator —
  //          komponen waktu dipakai langsung tanpa konversi timezone
  String formatDateTime(String? dateTimeStr) {
    if (dateTimeStr == null) return 'N/A';
    final dt = DateTime.parse(dateTimeStr);
    final d = dt.isUtc
        ? DateTime(dt.year, dt.month, dt.day, dt.hour, dt.minute)
        : dt;
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year} '
        '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')} WIB';
  }

  // Format detik ke string Xj Ym Zd
  // Dipanggil oleh: active_session_card.dart
  String formatDuration(dynamic seconds) {
    if (seconds == null) return '0d';
    int s;
    if (seconds is int) {
      s = seconds;
    } else if (seconds is double) {
      s = seconds.toInt();
    } else if (seconds is String) {
      s = int.tryParse(seconds) ?? 0;
    } else {
      s = 0;
    }
    if (s <= 0) return '0d';
    final h = s ~/ 3600;
    final m = (s % 3600) ~/ 60;
    final sec = s % 60;
    if (h > 0) return '${h}j ${m}m ${sec}d';
    if (m > 0) return '${m}m ${sec}d';
    return '${sec}d';
  }

  // Hitung durasi sesi aktif dari start_time hingga sekarang (dalam detik)
  // Dipanggil oleh: active_session_card.dart
  int getSessionDurationSeconds(Map<String, dynamic> session) {
    if (session['start_time'] == null) return 0;
    try {
      final startStr = session['start_time'].toString();
      // Parse tanpa timezone agar tidak ada konversi otomatis
      final localStart = DateTime.parse(startStr.split('.')[0]);
      final duration = DateTime.now().difference(localStart).inSeconds;
      return duration > 0 ? duration : 0;
    } catch (_) {
      return 0;
    }
  }
}

// ─── Provider ─────────────────────────────────────────────────

final examMonitorProvider = StateNotifierProvider.autoDispose
    .family<ExamMonitorNotifier, ExamMonitorState, String>(
  (ref, examId) => ExamMonitorNotifier(ref, examId),
);
