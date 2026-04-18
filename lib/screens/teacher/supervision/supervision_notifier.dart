// ══════════════════════════════════════════════════════════════
// FILE   : supervision_notifier.dart
// Fungsi : State management untuk Halaman Pengawas Ujian
// Provider: supervisionProvider (autoDispose)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../providers/notification_provider.dart';
import '../../../services/teacher/teacher_supervision_service.dart';

// ─── State ───────────────────────────────────────────────────

class SupervisionState {
  final List<Map<String, dynamic>> supervisedExams;
  final List<Map<String, dynamic>> availableExams;
  final bool isLoading;
  final bool isActionLoading;
  final String? errorMessage;

  const SupervisionState({
    this.supervisedExams = const [],
    this.availableExams = const [],
    this.isLoading = false,
    this.isActionLoading = false,
    this.errorMessage,
  });

  SupervisionState copyWith({
    List<Map<String, dynamic>>? supervisedExams,
    List<Map<String, dynamic>>? availableExams,
    bool? isLoading,
    bool? isActionLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return SupervisionState(
      supervisedExams: supervisedExams ?? this.supervisedExams,
      availableExams: availableExams ?? this.availableExams,
      isLoading: isLoading ?? this.isLoading,
      isActionLoading: isActionLoading ?? this.isActionLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

// ─── Notifier ─────────────────────────────────────────────────

class SupervisionNotifier extends StateNotifier<SupervisionState> {
  final Ref _ref;

  SupervisionNotifier(this._ref) : super(const SupervisionState()) {
    loadData();
  }

  Future<void> loadData() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final results = await Future.wait([
        TeacherSupervisionService.getMySupervisedExams(),
        TeacherSupervisionService.getAvailableExamsForSupervision(),
      ]);

      if (!mounted) return;
      state = state.copyWith(
        supervisedExams: results[0],
        availableExams: results[1],
        isLoading: false,
      );
    } catch (e) {
      debugPrint('[Supervision] loadData error: $e');
      if (!mounted) return;
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<void> refresh() => loadData();

  // Daftar sebagai pengawas
  Future<void> register(String examId) async {
    state = state.copyWith(isActionLoading: true);
    try {
      await TeacherSupervisionService.registerAsSupervisor(examId);
      _ref.read(notificationProvider.notifier).showSuccess(
            'Berhasil mendaftar sebagai pengawas',
          );
      await loadData();
    } catch (e) {
      debugPrint('[Supervision] register error: $e');
      _ref.read(notificationProvider.notifier).showError(e.toString());
      if (!mounted) return;
      state = state.copyWith(isActionLoading: false);
    }
  }

  // Batalkan pendaftaran pengawas
  Future<void> unregister(String examId) async {
    state = state.copyWith(isActionLoading: true);
    try {
      await TeacherSupervisionService.unregisterAsSupervisor(examId);
      _ref.read(notificationProvider.notifier).showSuccess(
            'Pendaftaran pengawas dibatalkan',
          );
      await loadData();
    } catch (e) {
      debugPrint('[Supervision] unregister error: $e');
      _ref.read(notificationProvider.notifier).showError(e.toString());
      if (!mounted) return;
      state = state.copyWith(isActionLoading: false);
    }
  }
}

// ─── Provider ─────────────────────────────────────────────────

final supervisionProvider =
    StateNotifierProvider.autoDispose<SupervisionNotifier, SupervisionState>(
  (ref) => SupervisionNotifier(ref),
);
