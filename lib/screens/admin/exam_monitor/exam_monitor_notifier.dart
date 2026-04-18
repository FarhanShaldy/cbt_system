// ══════════════════════════════════════════════════════════════
// FILE   : exam_monitor_notifier.dart  (admin)
// Fungsi : State management monitoring ujian untuk Admin
// Provider: adminExamMonitorProvider (autoDispose.family<..., String>)
// Perbedaan dari teacher: query via AdminExamDetailService (no created_by filter)
// ══════════════════════════════════════════════════════════════

import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../providers/notification_provider.dart';
import '../../../services/admin/admin_exam_detail_service.dart';
import '../../../services/teacher/teacher_session_service.dart';

// ─── State ───────────────────────────────────────────────────

class AdminExamMonitorState {
  final Map<String, dynamic>? exam;
  final List<Map<String, dynamic>> activeSessions;
  final List<Map<String, dynamic>> completedSessions;
  final List<Map<String, dynamic>> allSessions;
  final bool isLoading;
  final String? errorMessage;

  const AdminExamMonitorState({
    this.exam,
    this.activeSessions = const [],
    this.completedSessions = const [],
    this.allSessions = const [],
    this.isLoading = false,
    this.errorMessage,
  });

  AdminExamMonitorState copyWith({
    Map<String, dynamic>? exam,
    List<Map<String, dynamic>>? activeSessions,
    List<Map<String, dynamic>>? completedSessions,
    List<Map<String, dynamic>>? allSessions,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AdminExamMonitorState(
      exam: exam ?? this.exam,
      activeSessions: activeSessions ?? this.activeSessions,
      completedSessions: completedSessions ?? this.completedSessions,
      allSessions: allSessions ?? this.allSessions,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

// ─── Notifier ─────────────────────────────────────────────────

class AdminExamMonitorNotifier extends StateNotifier<AdminExamMonitorState> {
  final Ref _ref;
  final String _examId;
  Timer? _pollingTimer;

  AdminExamMonitorNotifier(Ref ref, String examId)
      : _ref = ref,
        _examId = examId,
        super(const AdminExamMonitorState()) {
    loadExamData();
    _pollingTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted) loadExamData();
    });
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  // ========= GROUP: Inisialisasi =========

  // Memuat data exam dan semua sesi dari Supabase (tanpa filter created_by)
  Future<void> loadExamData() async {
    debugPrint('=== [AdminExamMonitor] loadExamData() dipanggil ===');
    try {
      state = state.copyWith(isLoading: true, clearError: true);

      final exam = await AdminExamDetailService.getExamWithDetails(_examId);
      final sessions = await AdminExamDetailService.getExamSessions(_examId);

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
      debugPrint('[AdminExamMonitor] Data dimuat: ${sessions.length} sesi');
    } catch (e, stackTrace) {
      debugPrint('[AdminExamMonitor] ERROR loadExamData: $e');
      debugPrint('[AdminExamMonitor] StackTrace: $stackTrace');
      if (!mounted) return;
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  // ========= GROUP: Aksi =========

  // Terminasi paksa sesi siswa — hapus jawaban, score=0
  // Dipanggil oleh: ActiveSessionCard via onTerminate callback
  Future<void> terminateStudentSession(String sessionId) async {
    debugPrint('=== [AdminExamMonitor] terminateStudentSession() $sessionId ===');
    try {
      await TeacherSessionService.terminateStudentSession(sessionId);
      _ref
          .read(notificationProvider.notifier)
          .showSuccess('Sesi berhasil dihentikan. Nilai 0 telah diberikan.');
      await loadExamData();
    } catch (e, stackTrace) {
      debugPrint('[AdminExamMonitor] ERROR terminateStudentSession: $e');
      debugPrint('[AdminExamMonitor] StackTrace: $stackTrace');
      _ref
          .read(notificationProvider.notifier)
          .showError('Gagal menghentikan sesi: $e');
    }
  }

  // Akhiri sesi siswa secara normal — status='Completed', hitung nilai
  // Dipanggil oleh: ActiveSessionCard via onEnd callback
  Future<void> endStudentSession(String sessionId) async {
    debugPrint('=== [AdminExamMonitor] endStudentSession() $sessionId ===');
    try {
      await TeacherSessionService.endStudentSession(sessionId);
      _ref
          .read(notificationProvider.notifier)
          .showSuccess('Sesi berhasil diakhiri');
      await loadExamData();
    } catch (e, stackTrace) {
      debugPrint('[AdminExamMonitor] ERROR endStudentSession: $e');
      debugPrint('[AdminExamMonitor] StackTrace: $stackTrace');
      _ref
          .read(notificationProvider.notifier)
          .showError('Gagal mengakhiri sesi: $e');
    }
  }

  // ========= GROUP: Utilities =========

  // Urutkan: flagged (violation_count desc) di atas, lalu non-flagged (start_time asc)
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
}

// ─── Provider ─────────────────────────────────────────────────

final adminExamMonitorProvider = StateNotifierProvider.autoDispose
    .family<AdminExamMonitorNotifier, AdminExamMonitorState, String>(
  (ref, examId) => AdminExamMonitorNotifier(ref, examId),
);
