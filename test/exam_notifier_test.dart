import 'package:flutter_test/flutter_test.dart';
import 'package:cbt_system/screens/student/exam/exam_notifier.dart';

void main() {
  group('ExamState — default values', () {
    test('default state memiliki nilai awal yang benar', () {
      const state = ExamState();
      expect(state.isLoading, true);
      expect(state.isSubmitting, false);
      expect(state.examCompleted, false);
      expect(state.isWarningTime, false);
      expect(state.currentQuestionIndex, 0);
      expect(state.remainingTime, Duration.zero);
      expect(state.questions, isEmpty);
      expect(state.answers, isEmpty);
      expect(state.examDetails, null);
      expect(state.examSession, null);
    });
  });

  group('ExamState — copyWith', () {
    test('copyWith mempertahankan nilai lama jika parameter tidak diberikan', () {
      const state = ExamState(
        currentQuestionIndex: 3,
        isLoading: false,
        isWarningTime: true,
      );
      final updated = state.copyWith(isSubmitting: true);
      expect(updated.currentQuestionIndex, 3);
      expect(updated.isLoading, false);
      expect(updated.isWarningTime, true);
      expect(updated.isSubmitting, true);
    });

    test('copyWith mengubah currentQuestionIndex dengan benar', () {
      const state = ExamState(currentQuestionIndex: 0);
      final updated = state.copyWith(currentQuestionIndex: 5);
      expect(updated.currentQuestionIndex, 5);
    });

    test('copyWith mengubah answers list dengan benar', () {
      const state = ExamState();
      final newAnswers = [
        {'question_id': 'q1', 'selected_option_id': 'opt1'}
      ];
      final updated = state.copyWith(answers: newAnswers);
      expect(updated.answers.length, 1);
      expect(updated.answers.first['question_id'], 'q1');
    });

    test('copyWith mengubah examCompleted tanpa mempengaruhi field lain', () {
      const state = ExamState(isSubmitting: true, currentQuestionIndex: 2);
      final updated = state.copyWith(examCompleted: true);
      expect(updated.examCompleted, true);
      expect(updated.isSubmitting, true);
      expect(updated.currentQuestionIndex, 2);
    });
  });

  group('ExamState — computed getters', () {
    test('answeredCount mengembalikan jumlah jawaban', () {
      final state = ExamState(answers: [
        {'question_id': 'q1', 'selected_option_id': 'o1'},
        {'question_id': 'q2', 'selected_option_id': 'o2'},
      ]);
      expect(state.answeredCount, 2);
    });

    test('unansweredCount = questions.length - answeredCount', () {
      final state = ExamState(
        questions: [
          {'id': 'q1'},
          {'id': 'q2'},
          {'id': 'q3'},
        ],
        answers: [
          {'question_id': 'q1', 'selected_option_id': 'o1'},
        ],
      );
      expect(state.unansweredCount, 2);
    });

    test('answeredCount = 0 jika answers kosong', () {
      const state = ExamState();
      expect(state.answeredCount, 0);
    });

    test('examTitle mengembalikan null jika examDetails null', () {
      const state = ExamState();
      expect(state.examTitle, null);
    });

    test('examTitle mengembalikan title dari examDetails', () {
      final state = ExamState(examDetails: {'title': 'Ujian Matematika'});
      expect(state.examTitle, 'Ujian Matematika');
    });
  });

  group('ExamState — formattedTime getter', () {
    test('format MM:SS untuk waktu kurang dari 1 jam', () {
      final state = ExamState(remainingTime: const Duration(minutes: 45, seconds: 30));
      expect(state.formattedTime, '45:30');
    });

    test('format MM:SS dengan padding nol untuk detik < 10', () {
      final state = ExamState(remainingTime: const Duration(minutes: 5, seconds: 7));
      expect(state.formattedTime, '05:07');
    });

    test('format HH:MM:SS untuk waktu >= 1 jam', () {
      final state = ExamState(remainingTime: const Duration(hours: 1, minutes: 30, seconds: 0));
      expect(state.formattedTime, '01:30:00');
    });

    test('format HH:MM:SS dengan padding untuk jam < 10', () {
      final state = ExamState(remainingTime: const Duration(hours: 2, minutes: 5, seconds: 9));
      expect(state.formattedTime, '02:05:09');
    });

    test('format 00:00 untuk Duration.zero', () {
      const state = ExamState();
      expect(state.formattedTime, '00:00');
    });
  });
}
