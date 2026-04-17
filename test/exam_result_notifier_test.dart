import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cbt_system/screens/student/exam_result/exam_result_notifier.dart';
import 'package:cbt_system/theme/app_theme.dart';

void main() {
  group('ExamResultNotifier.getScoreColor', () {
    test('returns materialGreen when passed = true', () {
      expect(ExamResultNotifier.getScoreColor(true), AppTheme.materialGreen);
    });

    test('returns materialRed when passed = false', () {
      expect(ExamResultNotifier.getScoreColor(false), AppTheme.materialRed);
    });

    test('returns grey when passed = null', () {
      expect(ExamResultNotifier.getScoreColor(null), Colors.grey);
    });
  });

  group('ExamResultNotifier.getScoreMessage', () {
    test('returns lulus message when passed = true', () {
      expect(
        ExamResultNotifier.getScoreMessage(true),
        'Selamat! Anda lulus ujian ini.',
      );
    });

    test('returns perbaikan message when passed = false', () {
      expect(
        ExamResultNotifier.getScoreMessage(false),
        'Perlu perbaikan. Jangan menyerah dan terus semangat belajar!',
      );
    });

    test('returns empty string when passed = null', () {
      expect(ExamResultNotifier.getScoreMessage(null), '');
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
      final data = {'percentage': 85.0, 'passed': true, 'correct_answers': 17, 'total_questions': 20};
      final updated = state.copyWith(examResult: data);
      expect(updated.examResult, data);
      expect(updated.isLoading, false);
    });

    test('copyWith dengan null examResult membersihkan examResult', () {
      final data = {'percentage': 85.0, 'passed': true, 'correct_answers': 17, 'total_questions': 20};
      final state = ExamResultState(examResult: data);
      final cleared = state.copyWith(examResult: null);
      expect(cleared.examResult, null);
    });
  });
}
