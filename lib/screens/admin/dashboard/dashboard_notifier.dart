// ══════════════════════════════════════════════════════════════
// FILE   : dashboard_notifier.dart
// Fungsi : State management dan business logic untuk Admin Dashboard
// Provider: adminDashboardProvider (autoDispose)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../services/admin/admin_stats_service.dart';
import '../../../providers/notification_provider.dart';

// ========= STATE =========

class AdminDashboardState {
  final Map<String, int>? statistics;
  final List<Map<String, dynamic>> recentActivities;
  final bool isLoading;
  final String? errorMessage;

  const AdminDashboardState({
    this.statistics,
    this.recentActivities = const [],
    this.isLoading = false,
    this.errorMessage,
  });

  AdminDashboardState copyWith({
    Map<String, int>? statistics,
    List<Map<String, dynamic>>? recentActivities,
    bool? isLoading,
    String? errorMessage,
  }) {
    return AdminDashboardState(
      statistics: statistics ?? this.statistics,
      recentActivities: recentActivities ?? this.recentActivities,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage, // null → clear error (intentional)
    );
  }
}

// ========= NOTIFIER =========

class AdminDashboardNotifier extends StateNotifier<AdminDashboardState> {
  final Ref _ref;

  AdminDashboardNotifier(this._ref) : super(const AdminDashboardState()) {
    loadDashboardData();
  }

  // ========= GROUP: Inisialisasi =========

  // Memuat stats dan activities secara paralel dari AdminService
  // Dipanggil otomatis saat notifier dibuat, dan oleh refresh()
  Future<void> loadDashboardData() async {
    debugPrint('=== [AdminDashboard] loadDashboardData() dipanggil ===');
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final statsFuture = AdminStatsService.getSystemStatistics();
      final activitiesFuture = AdminStatsService.getSystemActivities();
      final stats = await statsFuture;
      final activities = await activitiesFuture;

      if (mounted) {
        state = state.copyWith(
          statistics: stats,
          recentActivities: activities,
          isLoading: false,
        );
        debugPrint('[AdminDashboard] Data berhasil dimuat');
      }
    } catch (e, stackTrace) {
      debugPrint('[AdminDashboard] ERROR loadDashboardData: $e');
      debugPrint('[AdminDashboard] StackTrace: $stackTrace');
      if (mounted) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: e.toString(),
        );
        _ref.read(notificationProvider.notifier).showError('Gagal memuat data dashboard');
      }
    }
    debugPrint('=== [AdminDashboard] loadDashboardData() SELESAI ===');
  }

  // ========= GROUP: Refresh =========

  // Refresh semua data dashboard
  // Dipanggil oleh: dashboard_screen.dart → RefreshIndicator.onRefresh
  Future<void> refresh() async {
    debugPrint('=== [AdminDashboard] refresh() dipanggil ===');
    await loadDashboardData();
  }
}

// ========= PROVIDER =========

final adminDashboardProvider =
    StateNotifierProvider.autoDispose<AdminDashboardNotifier, AdminDashboardState>(
  (ref) => AdminDashboardNotifier(ref),
);
