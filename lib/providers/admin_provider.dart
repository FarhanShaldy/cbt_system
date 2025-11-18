import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/admin_service.dart';

class AdminStatistics {
  final int totalStudents;
  final int totalTeachers;
  final int totalClasses;
  final int totalExams;
  final bool isLoading;
  final String? error;

  AdminStatistics({
    required this.totalStudents,
    required this.totalTeachers,
    required this.totalClasses,
    required this.totalExams,
    this.isLoading = false,
    this.error,
  });

  factory AdminStatistics.initial() {
    return AdminStatistics(
      totalStudents: 0,
      totalTeachers: 0,
      totalClasses: 0,
      totalExams: 0,
      isLoading: true,
    );
  }

  AdminStatistics copyWith({
    int? totalStudents,
    int? totalTeachers,
    int? totalClasses,
    int? totalExams,
    bool? isLoading,
    String? error,
  }) {
    return AdminStatistics(
      totalStudents: totalStudents ?? this.totalStudents,
      totalTeachers: totalTeachers ?? this.totalTeachers,
      totalClasses: totalClasses ?? this.totalClasses,
      totalExams: totalExams ?? this.totalExams,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class AdminProvider extends StateNotifier<AsyncValue<AdminStatistics>> {
  AdminProvider() : super(const AsyncValue.loading()) {
    _loadStatistics();
  }

  Future<void> _loadStatistics() async {
    try {
      state = const AsyncValue.loading();

      final statistics = await AdminService.getSystemStatistics();

      state = AsyncValue.data(AdminStatistics(
        totalStudents: statistics['totalStudents'] ?? 0,
        totalTeachers: statistics['totalTeachers'] ?? 0,
        totalClasses: statistics['totalClasses'] ?? 0,
        totalExams: statistics['totalExams'] ?? 0,
      ));
    } catch (e, stackTrace) {
      state = AsyncValue.error(e, stackTrace);
    }
  }

  Future<void> refreshStatistics() async {
    await _loadStatistics();
  }
}

// Provider for admin statistics
final adminProvider = StateNotifierProvider<AdminProvider, AsyncValue<AdminStatistics>>((ref) {
  return AdminProvider();
});

// Provider for recent activities
final recentActivitiesProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  return await AdminService.getSystemActivities();
});

// Provider for exam statistics
final examStatisticsProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  return await AdminService.getExamStatistics();
});