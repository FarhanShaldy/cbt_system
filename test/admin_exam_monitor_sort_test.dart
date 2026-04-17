// test/admin_exam_monitor_sort_test.dart
// Unit test untuk sortActiveSessions() di AdminExamMonitorNotifier
// Tidak butuh Supabase — method adalah pure logic

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cbt_system/screens/admin/exam_monitor/exam_monitor_notifier.dart';

void main() {
  late AdminExamMonitorNotifier notifier;

  setUp(() {
    final container = ProviderContainer();
    notifier = container.read(adminExamMonitorProvider('test-exam').notifier);
    addTearDown(container.dispose);
  });

  test('flagged sessions muncul di atas non-flagged', () {
    final sessions = [
      {'id': '1', 'is_flagged': false, 'violation_count': 0, 'start_time': '2026-01-01T08:00:00'},
      {'id': '2', 'is_flagged': true, 'violation_count': 1, 'start_time': '2026-01-01T09:00:00'},
      {'id': '3', 'is_flagged': false, 'violation_count': 0, 'start_time': '2026-01-01T07:00:00'},
    ];
    final sorted = notifier.sortActiveSessions(sessions);
    expect(sorted[0]['id'], '2');      // flagged pertama
    expect(sorted[1]['id'], '3');      // non-flagged, start_time lebih awal
    expect(sorted[2]['id'], '1');
  });

  test('multiple flagged diurutkan violation_count desc', () {
    final sessions = [
      {'id': '1', 'is_flagged': true, 'violation_count': 2, 'start_time': '2026-01-01T08:00:00'},
      {'id': '2', 'is_flagged': true, 'violation_count': 5, 'start_time': '2026-01-01T09:00:00'},
      {'id': '3', 'is_flagged': true, 'violation_count': 1, 'start_time': '2026-01-01T07:00:00'},
    ];
    final sorted = notifier.sortActiveSessions(sessions);
    expect(sorted[0]['id'], '2');  // violation_count 5
    expect(sorted[1]['id'], '1');  // violation_count 2
    expect(sorted[2]['id'], '3');  // violation_count 1
  });
}
