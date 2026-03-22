import 'package:flutter_test/flutter_test.dart';
import 'package:cbt_system/screens/teacher/exam_monitor/exam_monitor_notifier.dart';

void main() {
  group('ExamMonitorState.copyWith', () {
    test('clearExam: true → exam menjadi null meskipun nilai baru dikirim', () {
      final initial = ExamMonitorState(exam: {'title': 'Ujian A'});
      final result = initial.copyWith(clearExam: true);
      expect(result.exam, isNull);
    });

    test('clearError: true → errorMessage menjadi null', () {
      final initial = ExamMonitorState(errorMessage: 'Error!');
      final result = initial.copyWith(clearError: true);
      expect(result.errorMessage, isNull);
    });

    test('tanpa flag → nilai lama dipertahankan jika tidak dikirim', () {
      final initial = ExamMonitorState(
        exam: {'title': 'A'},
        isLoading: false,
        errorMessage: 'err',
      );
      final result = initial.copyWith(isLoading: true);
      expect(result.exam, equals({'title': 'A'}));
      expect(result.errorMessage, equals('err'));
      expect(result.isLoading, isTrue);
    });

    test('activeSessions diupdate dengan list baru', () {
      final sessions = [{'id': '1', 'status': 'In Progress'}];
      final result = const ExamMonitorState().copyWith(activeSessions: sessions);
      expect(result.activeSessions, equals(sessions));
    });
  });

  group('ExamMonitorNotifier.formatDuration', () {
    late ExamMonitorNotifier notifier;

    setUp(() {
      notifier = ExamMonitorNotifier.forTest();
    });

    tearDown(() {
      notifier.dispose();
    });

    test('null → "0d"', () => expect(notifier.formatDuration(null), '0d'));
    test('0 → "0d"', () => expect(notifier.formatDuration(0), '0d'));
    test('30 → "30d"', () => expect(notifier.formatDuration(30), '30d'));
    test('90 → "1m 30d"', () => expect(notifier.formatDuration(90), '1m 30d'));
    test('3661 → "1j 1m 1d"', () => expect(notifier.formatDuration(3661), '1j 1m 1d'));
    test('double 90.5 → "1m 30d"', () => expect(notifier.formatDuration(90.5), '1m 30d'));
    test('string "60" → "1m 0d"', () => expect(notifier.formatDuration('60'), '1m 0d'));
    test('string tidak valid → "0d"', () => expect(notifier.formatDuration('abc'), '0d'));
  });

  group('ExamMonitorNotifier.formatDateTime', () {
    late ExamMonitorNotifier notifier;

    setUp(() {
      notifier = ExamMonitorNotifier.forTest();
    });

    tearDown(() {
      notifier.dispose();
    });

    test('null → "N/A"', () => expect(notifier.formatDateTime(null), 'N/A'));

    test('UTC string → format dd/MM/yyyy HH:mm WIB', () {
      final result = notifier.formatDateTime('2026-03-23T08:30:00.000Z');
      expect(result, equals('23/03/2026 08:30 WIB'));
    });
  });

  group('ExamMonitorNotifier.getSessionDurationSeconds', () {
    late ExamMonitorNotifier notifier;

    setUp(() {
      notifier = ExamMonitorNotifier.forTest();
    });

    tearDown(() {
      notifier.dispose();
    });

    test('start_time null → 0', () {
      expect(notifier.getSessionDurationSeconds({}), 0);
    });

    test('start_time valid → durasi positif', () {
      final oneMinuteAgo = DateTime.now().subtract(const Duration(minutes: 1));
      final session = {
        'start_time': oneMinuteAgo.toIso8601String().split('.')[0],
      };
      final result = notifier.getSessionDurationSeconds(session);
      expect(result, greaterThan(50));
      expect(result, lessThan(70));
    });
  });
}
