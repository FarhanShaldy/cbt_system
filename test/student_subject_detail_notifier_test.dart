import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:cbt_system/screens/student/student_subject_detail/student_subject_detail_notifier.dart';
import 'package:cbt_system/theme/app_theme.dart';

void main() {
  group('StudentSubjectDetailNotifier.getScoreColor', () {
    test('returns materialGreen for percentage >= 80', () {
      expect(StudentSubjectDetailNotifier.getScoreColor(80), AppTheme.materialGreen);
      expect(StudentSubjectDetailNotifier.getScoreColor(100), AppTheme.materialGreen);
      expect(StudentSubjectDetailNotifier.getScoreColor(80.1), AppTheme.materialGreen);
    });

    test('returns accentYellowOrange for percentage >= 60 and < 80', () {
      expect(StudentSubjectDetailNotifier.getScoreColor(60), AppTheme.accentYellowOrange);
      expect(StudentSubjectDetailNotifier.getScoreColor(79.9), AppTheme.accentYellowOrange);
    });

    test('returns materialRed for percentage < 60', () {
      expect(StudentSubjectDetailNotifier.getScoreColor(59.9), AppTheme.materialRed);
      expect(StudentSubjectDetailNotifier.getScoreColor(0), AppTheme.materialRed);
    });
  });

  group('StudentSubjectDetailNotifier.formatDate', () {
    test('returns formatted WIB date string for valid UTC input', () {
      // UTC 00:00 → WIB 07:00
      final result = StudentSubjectDetailNotifier.formatDate('2026-04-10T00:00:00.000Z');
      expect(result, '10/04/2026 07:00 WIB');
    });

    test('returns Tanggal tidak valid for invalid date string', () {
      final result = StudentSubjectDetailNotifier.formatDate('invalid-date');
      expect(result, 'Tanggal tidak valid');
    });

    test('pads day and month with leading zero', () {
      final result = StudentSubjectDetailNotifier.formatDate('2026-01-05T00:00:00.000Z');
      expect(result, '05/01/2026 07:00 WIB');
    });
  });

  group('StudentSubjectDetailState via forTest()', () {
    test('initializes with subjectId and default values', () {
      final notifier = StudentSubjectDetailNotifier.forTest('subject-abc');
      expect(notifier.state.subjectId, 'subject-abc');
      expect(notifier.state.subjectName, 'Mata Pelajaran');
      expect(notifier.state.subjectIcon, 'subject');
      expect(notifier.state.exams, isEmpty);
      expect(notifier.state.isLoading, true);
      expect(notifier.state.errorMessage, isNull);
    });

    test('copyWith clears errorMessage when passed null (null-passthrough)', () {
      final notifier = StudentSubjectDetailNotifier.forTest('subject-abc');
      final stateWithError = notifier.state.copyWith(errorMessage: 'gagal');
      expect(stateWithError.errorMessage, 'gagal');
      final cleared = stateWithError.copyWith(errorMessage: null);
      expect(cleared.errorMessage, isNull);
    });

    test('copyWith preserves existing values when not overridden', () {
      final notifier = StudentSubjectDetailNotifier.forTest('subject-abc');
      final updated = notifier.state.copyWith(subjectName: 'Matematika');
      expect(updated.subjectName, 'Matematika');
      expect(updated.subjectId, 'subject-abc'); // tidak berubah
      expect(updated.subjectIcon, 'subject');   // tidak berubah
    });
  });
}
