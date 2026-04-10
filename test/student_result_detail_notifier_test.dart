import 'package:flutter_test/flutter_test.dart';
import 'package:cbt_system/screens/student/student_result_detail/student_result_detail_notifier.dart';
import 'package:cbt_system/theme/app_theme.dart';

void main() {
  group('StudentResultDetailNotifier.getScoreColor', () {
    test('returns materialGreen for percentage >= 80', () {
      expect(StudentResultDetailNotifier.getScoreColor(80), AppTheme.materialGreen);
      expect(StudentResultDetailNotifier.getScoreColor(100), AppTheme.materialGreen);
      expect(StudentResultDetailNotifier.getScoreColor(80.5), AppTheme.materialGreen);
    });

    test('returns accentYellowOrange for percentage >= 75 and < 80', () {
      expect(StudentResultDetailNotifier.getScoreColor(75), AppTheme.accentYellowOrange);
      expect(StudentResultDetailNotifier.getScoreColor(79.9), AppTheme.accentYellowOrange);
    });

    test('returns materialRed for percentage < 75', () {
      expect(StudentResultDetailNotifier.getScoreColor(74.9), AppTheme.materialRed);
      expect(StudentResultDetailNotifier.getScoreColor(0), AppTheme.materialRed);
      expect(StudentResultDetailNotifier.getScoreColor(50), AppTheme.materialRed);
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
}
