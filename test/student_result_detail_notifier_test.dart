import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cbt_system/screens/student/student_result_detail/student_result_detail_notifier.dart';
import 'package:cbt_system/theme/app_theme.dart';

void main() {
  group('StudentResultDetailNotifier.getScoreColor', () {
    test('returns materialGreen when passed is true', () {
      expect(StudentResultDetailNotifier.getScoreColor(true), AppTheme.materialGreen);
    });

    test('returns materialRed when passed is false', () {
      expect(StudentResultDetailNotifier.getScoreColor(false), AppTheme.materialRed);
    });

    test('returns grey when passed is null', () {
      expect(StudentResultDetailNotifier.getScoreColor(null), Colors.grey);
    });
  });

  group('StudentResultDetailNotifier.formatTimeUntil', () {
    test('returns days + hours message for duration > 24h with remaining hours', () {
      expect(
        StudentResultDetailNotifier.formatTimeUntil(const Duration(hours: 50)),
        '2 hari dan 2 jam lagi',
      );
    });

    test('returns days-only message for duration exactly 48h (no remaining hours)', () {
      expect(
        StudentResultDetailNotifier.formatTimeUntil(const Duration(hours: 48)),
        '2 hari lagi',
      );
    });

    test('returns hours message for duration < 24h', () {
      expect(
        StudentResultDetailNotifier.formatTimeUntil(const Duration(hours: 5)),
        '5 jam lagi',
      );
    });

    test('returns minutes message for duration < 1h', () {
      expect(
        StudentResultDetailNotifier.formatTimeUntil(const Duration(minutes: 30)),
        '30 menit lagi',
      );
    });
  });

  group('StudentResultDetailNotifier.formatTimeUntil edge cases', () {
    test('returns sebentar lagi for Duration.zero', () {
      expect(
        StudentResultDetailNotifier.formatTimeUntil(Duration.zero),
        'sebentar lagi',
      );
    });

    test('returns sebentar lagi for negative Duration', () {
      expect(
        StudentResultDetailNotifier.formatTimeUntil(const Duration(minutes: -5)),
        'sebentar lagi',
      );
    });
  });

  group('StudentResultDetailState initialization via forTest()', () {
    test('initializes with correct resultId and default state', () {
      final notifier = StudentResultDetailNotifier.forTest('result-123');
      expect(notifier.state.resultId, 'result-123');
      expect(notifier.state.isLoading, true);
      expect(notifier.state.result, isNull);
      expect(notifier.state.errorMessage, isNull);
      expect(notifier.state.answers, isEmpty);
    });

    test('copyWith clears errorMessage when passed null (null-passthrough pattern)', () {
      final notifier = StudentResultDetailNotifier.forTest('result-123');
      // Simulasikan state dengan error
      final stateWithError = notifier.state.copyWith(errorMessage: 'some error');
      expect(stateWithError.errorMessage, 'some error');
      // Clear error dengan null — ini adalah intentional pattern di project ini
      final cleared = stateWithError.copyWith(errorMessage: null);
      expect(cleared.errorMessage, isNull);
    });
  });
}
