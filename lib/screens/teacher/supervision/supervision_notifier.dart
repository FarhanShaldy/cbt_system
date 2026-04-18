// ══════════════════════════════════════════════════════════════
// FILE   : supervision_notifier.dart
// Fungsi : State management untuk Halaman Pengawas Ujian
// Provider: supervisionProvider (autoDispose)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../services/teacher/teacher_supervision_service.dart';

// ─── State ───────────────────────────────────────────────────

class SupervisionState {
  final List<Map<String, dynamic>> supervisedExams;
  final bool isLoading;
  final String? errorMessage;

  const SupervisionState({
    this.supervisedExams = const [],
    this.isLoading = false,
    this.errorMessage,
  });

  SupervisionState copyWith({
    List<Map<String, dynamic>>? supervisedExams,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return SupervisionState(
      supervisedExams: supervisedExams ?? this.supervisedExams,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

// ─── Notifier ─────────────────────────────────────────────────

class SupervisionNotifier extends StateNotifier<SupervisionState> {
  SupervisionNotifier() : super(const SupervisionState()) {
    loadData();
  }

  Future<void> loadData() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final supervised =
          await TeacherSupervisionService.getMySupervisedExams();
      if (!mounted) return;
      state = state.copyWith(
        supervisedExams: supervised,
        isLoading: false,
      );
    } catch (e) {
      debugPrint('[Supervision] loadData error: $e');
      if (!mounted) return;
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<void> refresh() => loadData();
}

// ─── Provider ─────────────────────────────────────────────────

final supervisionProvider =
    StateNotifierProvider.autoDispose<SupervisionNotifier, SupervisionState>(
  (_) => SupervisionNotifier(),
);
