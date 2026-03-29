import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cbt_system/screens/student/dashboard/dashboard_notifier.dart';
import 'package:cbt_system/theme/app_theme.dart';

void main() {
  group('DashboardState.copyWith', () {
    test('isLoading diupdate, field lain dipertahankan', () {
      final initial = const DashboardState(
        availableExams: [
          {'id': '1', 'title': 'Ujian A'}
        ],
        isLoading: false,
      );
      final result = initial.copyWith(isLoading: true);
      expect(result.isLoading, isTrue);
      expect(result.availableExams, equals(initial.availableExams));
    });

    test('errorMessage: null → dihapus (pola intentional tanpa ??)', () {
      final initial = const DashboardState(errorMessage: 'Ada error');
      final result = initial.copyWith(errorMessage: null);
      expect(result.errorMessage, isNull);
    });

    test('studentClass: null → di-reset (pola intentional)', () {
      final initial = DashboardState(studentClass: {'name': 'X IPA 1'});
      final result = initial.copyWith(studentClass: null);
      expect(result.studentClass, isNull);
    });

    test('completedExamResultIds diupdate dengan map baru', () {
      const initial = DashboardState();
      final newMap = {'exam-1': 'result-1', 'exam-2': 'result-2'};
      final result = initial.copyWith(completedExamResultIds: newMap);
      expect(result.completedExamResultIds, equals(newMap));
    });

    test('tanpa parameter → non-nullable dipertahankan, nullable di-reset ke null', () {
      final initial = DashboardState(
        availableExams: [
          {'id': '1'}
        ],
        recentResults: [
          {'id': 'r1'}
        ],
        completedExamResultIds: {'e1': 'r1'},
        isLoading: false,
        errorMessage: 'err',
        studentClass: {'name': 'X IPA 1'},
        studentProgress: {'average_score': '80'},
      );
      final result = initial.copyWith();
      expect(result.availableExams, equals(initial.availableExams));
      expect(result.recentResults, equals(initial.recentResults));
      expect(result.completedExamResultIds, equals(initial.completedExamResultIds));
      expect(result.isLoading, isFalse);
      expect(result.errorMessage, isNull);
      expect(result.studentClass, isNull);
      expect(result.studentProgress, isNull);
    });

    test('studentProgress: null → di-reset (pola intentional)', () {
      final initial = DashboardState(studentProgress: {'average_score': '80'});
      final result = initial.copyWith(studentProgress: null);
      expect(result.studentProgress, isNull);
    });
  });

  group('DashboardNotifier helpers', () {
    late DashboardNotifier notifier;

    setUp(() => notifier = DashboardNotifier.forTest());
    tearDown(() => notifier.dispose());

    group('getGreeting', () {
      test('jam 6 → Selamat Pagi', () {
        expect(notifier.getGreeting(DateTime(2026, 1, 1, 6)), 'Selamat Pagi,');
      });
      test('jam 12 → Selamat Siang', () {
        expect(notifier.getGreeting(DateTime(2026, 1, 1, 12)), 'Selamat Siang,');
      });
      test('jam 15 → Selamat Sore', () {
        expect(notifier.getGreeting(DateTime(2026, 1, 1, 15)), 'Selamat Sore,');
      });
      test('jam 20 → Selamat Malam', () {
        expect(notifier.getGreeting(DateTime(2026, 1, 1, 20)), 'Selamat Malam,');
      });
      test('jam 0 → Selamat Malam', () {
        expect(notifier.getGreeting(DateTime(2026, 1, 1, 0)), 'Selamat Malam,');
      });
    });

    group('formatDate', () {
      test('UTC string dikonversi ke WIB dd/MM/yyyy', () {
        expect(notifier.formatDate('2026-03-29T00:00:00Z'), '29/03/2026');
      });
      test('string tidak valid → "Tanggal tidak valid"', () {
        expect(notifier.formatDate('bukan-tanggal'), 'Tanggal tidak valid');
      });
      test('UTC 20:00 crossing → WIB next day', () {
        // 2026-03-28 20:00 UTC = 2026-03-29 03:00 WIB → tanggal 29
        expect(notifier.formatDate('2026-03-28T20:00:00Z'), '29/03/2026');
      });
    });

    group('getUserClass', () {
      test('studentClass null → "Loading..."', () {
        expect(notifier.getUserClass(), 'Loading...');
      });
      test('studentClass ada → kembalikan name', () {
        notifier.state = notifier.state.copyWith(
          studentClass: {'name': 'X IPA 1'},
        );
        expect(notifier.getUserClass(), 'X IPA 1');
      });
    });

    group('getAverageScoreColor', () {
      test('studentProgress null → materialRed', () {
        expect(notifier.getAverageScoreColor(), AppTheme.materialRed);
      });
      test('score 80 → materialGreen', () {
        notifier.state = notifier.state.copyWith(
          studentProgress: {'average_score': '80'},
        );
        expect(notifier.getAverageScoreColor(), AppTheme.materialGreen);
      });
      test('score 75 → accentYellowOrange', () {
        notifier.state = notifier.state.copyWith(
          studentProgress: {'average_score': '75'},
        );
        expect(notifier.getAverageScoreColor(), AppTheme.accentYellowOrange);
      });
      test('score 74 → materialRed', () {
        notifier.state = notifier.state.copyWith(
          studentProgress: {'average_score': '74'},
        );
        expect(notifier.getAverageScoreColor(), AppTheme.materialRed);
      });
    });
  });
}
