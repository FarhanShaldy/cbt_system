import 'package:flutter_test/flutter_test.dart';
import 'package:cbt_system/screens/admin/dashboard/dashboard_notifier.dart';

void main() {
  group('AdminDashboardState.copyWith', () {
    test('isLoading diupdate, field lain dipertahankan', () {
      final initial = AdminDashboardState(
        statistics: {'totalStudents': 10, 'totalTeachers': 5, 'totalClasses': 3, 'totalExams': 8},
        isLoading: false,
      );
      final result = initial.copyWith(isLoading: true);
      expect(result.isLoading, isTrue);
      expect(result.statistics, equals(initial.statistics));
      expect(result.recentActivities, equals(initial.recentActivities));
    });

    test('errorMessage: null → dihapus (null-passthrough intentional)', () {
      const initial = AdminDashboardState(errorMessage: 'Ada error');
      final result = initial.copyWith(errorMessage: null);
      expect(result.errorMessage, isNull);
    });

    test('statistics dipertahankan saat copyWith() tanpa parameter (pola ?? intentional)', () {
      final initial = AdminDashboardState(
        statistics: {'totalStudents': 5, 'totalTeachers': 2, 'totalClasses': 1, 'totalExams': 4},
      );
      final result = initial.copyWith();
      expect(result.statistics, equals(initial.statistics));
    });

    test('recentActivities diupdate dengan list baru', () {
      const initial = AdminDashboardState();
      final newList = [
        {'type': 'exam_created', 'title': 'Ujian Baru', 'subtitle': 'Oleh Guru A', 'timeAgo': '5 menit lalu', 'color': 'blue'},
      ];
      final result = initial.copyWith(recentActivities: newList);
      expect(result.recentActivities, equals(newList));
    });

    test('tanpa parameter → semua field dipertahankan kecuali errorMessage', () {
      final initial = AdminDashboardState(
        statistics: {'totalStudents': 10, 'totalTeachers': 5, 'totalClasses': 3, 'totalExams': 8},
        recentActivities: [{'type': 'exam_created'}],
        isLoading: false,
        errorMessage: 'err',
      );
      final result = initial.copyWith();
      expect(result.statistics, equals(initial.statistics));
      expect(result.recentActivities, equals(initial.recentActivities));
      expect(result.isLoading, isFalse);
      expect(result.errorMessage, isNull); // null-passthrough untuk errorMessage
    });
  });
}
