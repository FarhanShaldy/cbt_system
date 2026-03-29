import 'package:flutter_test/flutter_test.dart';
import 'package:cbt_system/screens/student/exam_result/exam_result_notifier.dart';
import 'package:cbt_system/theme/app_theme.dart';

void main() {
  group('ExamResultNotifier.getScoreColor', () {
    test('returns materialGreen for score >= 81', () {
      expect(ExamResultNotifier.getScoreColor(81), AppTheme.materialGreen);
      expect(ExamResultNotifier.getScoreColor(100), AppTheme.materialGreen);
      expect(ExamResultNotifier.getScoreColor(81.5), AppTheme.materialGreen);
    });

    test('returns primaryBlue for score >= 75 and < 81', () {
      expect(ExamResultNotifier.getScoreColor(75), AppTheme.primaryBlue);
      expect(ExamResultNotifier.getScoreColor(80), AppTheme.primaryBlue);
      expect(ExamResultNotifier.getScoreColor(75.5), AppTheme.primaryBlue);
    });

    test('returns materialRed for score < 75', () {
      expect(ExamResultNotifier.getScoreColor(74), AppTheme.materialRed);
      expect(ExamResultNotifier.getScoreColor(0), AppTheme.materialRed);
      expect(ExamResultNotifier.getScoreColor(50), AppTheme.materialRed);
    });
  });

  group('ExamResultNotifier.getScoreMessage', () {
    test('returns Sangat Baik for score >= 81', () {
      expect(
        ExamResultNotifier.getScoreMessage(81),
        'Sangat Baik! Pertahankan prestasi Anda!',
      );
      expect(
        ExamResultNotifier.getScoreMessage(100),
        'Sangat Baik! Pertahankan prestasi Anda!',
      );
    });

    test('returns Baik for score >= 75 and < 81', () {
      expect(
        ExamResultNotifier.getScoreMessage(75),
        'Baik! Terus tingkatkan belajar Anda!',
      );
      expect(
        ExamResultNotifier.getScoreMessage(80),
        'Baik! Terus tingkatkan belajar Anda!',
      );
    });

    test('returns Perlu perbaikan for score < 75', () {
      expect(
        ExamResultNotifier.getScoreMessage(74),
        'Perlu perbaikan. Jangan menyerah dan terus semangat belajar!',
      );
      expect(
        ExamResultNotifier.getScoreMessage(0),
        'Perlu perbaikan. Jangan menyerah dan terus semangat belajar!',
      );
    });
  });

  group('ExamResultState', () {
    test('default state memiliki isLoading false dan examResult null', () {
      const state = ExamResultState();
      expect(state.isLoading, false);
      expect(state.examResult, null);
    });

    test('copyWith isLoading mengubah isLoading saja', () {
      const state = ExamResultState();
      final updated = state.copyWith(isLoading: true);
      expect(updated.isLoading, true);
      expect(updated.examResult, null);
    });

    test('copyWith examResult mengubah examResult saja', () {
      const state = ExamResultState();
      final data = {'percentage': 85.0, 'correct_answers': 17, 'total_questions': 20};
      final updated = state.copyWith(examResult: data);
      expect(updated.examResult, data);
      expect(updated.isLoading, false);
    });

    test('copyWith dengan null examResult membersihkan examResult', () {
      final data = {'percentage': 85.0, 'correct_answers': 17, 'total_questions': 20};
      final state = ExamResultState(examResult: data);
      final cleared = state.copyWith(examResult: null);
      expect(cleared.examResult, null);
    });
  });
}
