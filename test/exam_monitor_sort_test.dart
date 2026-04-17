// test/exam_monitor_sort_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:cbt_system/screens/teacher/exam_monitor/exam_monitor_notifier.dart';

void main() {
  group('ExamMonitorNotifier sorting', () {
    late ExamMonitorNotifier notifier;

    setUp(() {
      notifier = ExamMonitorNotifier.forTest();
    });

    test('flagged sessions appear before non-flagged', () {
      final sessions = [
        {'id': '1', 'is_flagged': false, 'violation_count': 0, 'start_time': '2026-04-17T08:00:00'},
        {'id': '2', 'is_flagged': true, 'violation_count': 1, 'start_time': '2026-04-17T08:05:00'},
        {'id': '3', 'is_flagged': false, 'violation_count': 0, 'start_time': '2026-04-17T08:01:00'},
      ];

      final sorted = notifier.sortActiveSessions(sessions);

      expect(sorted.first['id'], equals('2')); // flagged first
      expect(sorted[1]['id'], equals('1'));     // then non-flagged by start_time
      expect(sorted[2]['id'], equals('3'));
    });

    test('multiple flagged sorted by violation_count descending', () {
      final sessions = [
        {'id': 'a', 'is_flagged': true, 'violation_count': 1, 'start_time': '2026-04-17T08:00:00'},
        {'id': 'b', 'is_flagged': true, 'violation_count': 3, 'start_time': '2026-04-17T08:01:00'},
        {'id': 'c', 'is_flagged': true, 'violation_count': 2, 'start_time': '2026-04-17T08:02:00'},
      ];

      final sorted = notifier.sortActiveSessions(sessions);

      expect(sorted[0]['id'], equals('b')); // highest violation first
      expect(sorted[1]['id'], equals('c'));
      expect(sorted[2]['id'], equals('a'));
    });
  });
}
