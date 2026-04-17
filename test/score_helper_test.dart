import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:cbt_system/utils/score_helper.dart';
import 'package:cbt_system/theme/app_theme.dart';

void main() {
  group('ScoreHelper.getColor', () {
    test('returns materialGreen when passed is true', () {
      expect(ScoreHelper.getColor(true), AppTheme.materialGreen);
    });
    test('returns materialRed when passed is false', () {
      expect(ScoreHelper.getColor(false), AppTheme.materialRed);
    });
    test('returns grey when passed is null', () {
      expect(ScoreHelper.getColor(null), Colors.grey);
    });
  });

  group('ScoreHelper.formatScore', () {
    test('integer-like double returns without decimal', () {
      expect(ScoreHelper.formatScore(80.0), '80');
    });
    test('plain int returns without decimal', () {
      expect(ScoreHelper.formatScore(100), '100');
    });
    test('decimal value returns with 1 decimal place', () {
      expect(ScoreHelper.formatScore(75.5), '75.5');
    });
    test('zero returns 0', () {
      expect(ScoreHelper.formatScore(0), '0');
    });
    test('null returns Belum', () {
      expect(ScoreHelper.formatScore(null), 'Belum');
    });
  });

  group('ScoreHelper.getMessage', () {
    test('passed true returns success message', () {
      expect(ScoreHelper.getMessage(true), 'Selamat! Anda lulus ujian ini.');
    });
    test('passed false returns encouragement message', () {
      expect(
        ScoreHelper.getMessage(false),
        'Perlu perbaikan. Jangan menyerah dan terus semangat belajar!',
      );
    });
    test('passed null returns empty string', () {
      expect(ScoreHelper.getMessage(null), '');
    });
  });
}
