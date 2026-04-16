// ══════════════════════════════════════════════════════════════
// FILE   : dashboard_notifier.dart
// Fungsi : State management dan business logic untuk Teacher Dashboard
// Provider: dashboardProvider (autoDispose)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../services/teacher/teacher_dashboard_service.dart';
import '../../../providers/notification_provider.dart';

// ========= STATE =========

class DashboardState {
  final Map<String, dynamic>? dashboardStats;
  final List<Map<String, dynamic>> recentActivities;
  final bool isLoading;
  final String? errorMessage;

  const DashboardState({
    this.dashboardStats,
    this.recentActivities = const [],
    this.isLoading = false,
    this.errorMessage,
  });

  DashboardState copyWith({
    Map<String, dynamic>? dashboardStats,
    List<Map<String, dynamic>>? recentActivities,
    bool? isLoading,
    String? errorMessage,
  }) {
    return DashboardState(
      dashboardStats: dashboardStats ?? this.dashboardStats,
      recentActivities: recentActivities ?? this.recentActivities,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage, // null → clear error (intentional)
    );
  }
}

// ========= NOTIFIER =========

class DashboardNotifier extends StateNotifier<DashboardState> {
  final Ref _ref;

  DashboardNotifier(this._ref) : super(const DashboardState()) {
    loadDashboardData();
  }

  // ========= GROUP: Inisialisasi =========

  // Memuat data dashboard dari ExamService
  // Dipanggil otomatis saat notifier dibuat, dan oleh refresh()
  Future<void> loadDashboardData() async {
    debugPrint('=== [TeacherDashboard] loadDashboardData() dipanggil ===');
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final stats = await TeacherDashboardService.getDashboardStats();
      final activities = await TeacherDashboardService.getSystemActivities();

      if (mounted) {
        state = state.copyWith(
          dashboardStats: stats,
          recentActivities: activities,
          isLoading: false,
        );
        debugPrint('[TeacherDashboard] Data berhasil dimuat');
      }
    } catch (e, stackTrace) {
      debugPrint('[TeacherDashboard] ERROR loadDashboardData: $e');
      debugPrint('[TeacherDashboard] StackTrace: $stackTrace');
      if (mounted) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: e.toString(),
        );
        _ref.read(notificationProvider.notifier).showError('Gagal memuat data dashboard');
      }
    }
    debugPrint('=== [TeacherDashboard] loadDashboardData() SELESAI ===');
  }

  // ========= GROUP: Refresh =========

  // Refresh semua data dashboard
  // Dipanggil oleh: dashboard_screen.dart → RefreshIndicator.onRefresh
  Future<void> refresh() async {
    debugPrint('=== [TeacherDashboard] refresh() dipanggil ===');
    await loadDashboardData();
  }
}

// ========= PROVIDER =========

final dashboardProvider =
    StateNotifierProvider.autoDispose<DashboardNotifier, DashboardState>(
  (ref) => DashboardNotifier(ref),
);
