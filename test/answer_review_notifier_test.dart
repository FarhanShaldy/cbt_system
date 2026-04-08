import 'package:flutter_test/flutter_test.dart';
import 'package:cbt_system/screens/student/answer_review/answer_review_notifier.dart';

void main() {
  // ─── AnswerReviewState: default values ───

  group('AnswerReviewState — default values', () {
    test('default state memiliki nilai awal yang benar', () {
      const state = AnswerReviewState();
      expect(state.isLoading, true);
      expect(state.currentQuestionIndex, 0);
      expect(state.questions, isEmpty);
      expect(state.studentAnswers, isEmpty);
      expect(state.result, null);
      expect(state.examDetails, null);
      expect(state.errorMessage, null);
    });
  });

  // ─── AnswerReviewState: copyWith ───

  group('AnswerReviewState — copyWith', () {
    test('copyWith mempertahankan nilai lama jika parameter tidak diberikan', () {
      const state = AnswerReviewState(
        currentQuestionIndex: 3,
        isLoading: false,
      );
      final updated = state.copyWith(questions: [
        {'id': 'q1', 'question_type': 'MultipleChoice'}
      ]);
      expect(updated.currentQuestionIndex, 3);
      expect(updated.isLoading, false);
      expect(updated.questions.length, 1);
    });

    test('copyWith mengubah currentQuestionIndex dengan benar', () {
      const state = AnswerReviewState(currentQuestionIndex: 0);
      final updated = state.copyWith(currentQuestionIndex: 5);
      expect(updated.currentQuestionIndex, 5);
    });

    test('copyWith errorMessage — null-passthrough: null menghapus error', () {
      const state = AnswerReviewState(errorMessage: 'Ada error');
      final updated = state.copyWith(errorMessage: null);
      expect(updated.errorMessage, null);
    });

    test('copyWith errorMessage — bisa di-set ke value baru', () {
      const state = AnswerReviewState();
      final updated = state.copyWith(errorMessage: 'Error baru');
      expect(updated.errorMessage, 'Error baru');
    });
  });

  // ─── AnswerReviewState: getStudentAnswer ───

  group('AnswerReviewState — getStudentAnswer()', () {
    final answers = [
      {'question_id': 'q1', 'selected_option_id': 'opt-a'},
      {'question_id': 'q2', 'answer_text': 'Jawaban essay'},
    ];

    test('mengembalikan answer yang sesuai dengan questionId', () {
      final state = AnswerReviewState(studentAnswers: answers);
      final result = state.getStudentAnswer('q1');
      expect(result, isNotNull);
      expect(result!['selected_option_id'], 'opt-a');
    });

    test('mengembalikan null jika questionId tidak ditemukan', () {
      final state = AnswerReviewState(studentAnswers: answers);
      final result = state.getStudentAnswer('q99');
      expect(result, null);
    });

    test('mengembalikan null jika studentAnswers kosong', () {
      const state = AnswerReviewState();
      expect(state.getStudentAnswer('q1'), null);
    });
  });

  // ─── AnswerReviewNotifier.parseKeywords ───

  group('AnswerReviewNotifier.parseKeywords()', () {
    test('parse JSON array dengan benar', () {
      final result = AnswerReviewNotifier.parseKeywords('["fotosintesis", "klorofil"]');
      expect(result, ['fotosintesis', 'klorofil']);
    });

    test('plain text mengembalikan single item list', () {
      final result = AnswerReviewNotifier.parseKeywords('fotosintesis');
      expect(result, ['fotosintesis']);
    });

    test('null mengembalikan list kosong', () {
      expect(AnswerReviewNotifier.parseKeywords(null), isEmpty);
    });

    test('empty string mengembalikan list kosong', () {
      expect(AnswerReviewNotifier.parseKeywords(''), isEmpty);
    });
  });

  // ─── AnswerReviewNotifier.isEssayAnswerCorrect ───

  group('AnswerReviewNotifier.isEssayAnswerCorrect()', () {
    final question = {
      'question_type': 'Essay',
      'options': [
        {'option_text': '["fotosintesis", "klorofil", "cahaya"]'},
      ],
    };

    test('mengembalikan false jika answer null', () {
      expect(AnswerReviewNotifier.isEssayAnswerCorrect(null, question), false);
    });

    test('mengembalikan false jika answer_text kosong', () {
      final answer = {'answer_text': ''};
      expect(AnswerReviewNotifier.isEssayAnswerCorrect(answer, question), false);
    });

    test('benar jika >= 50% keyword cocok (2 dari 3)', () {
      final answer = {'answer_text': 'Fotosintesis menggunakan klorofil'};
      expect(AnswerReviewNotifier.isEssayAnswerCorrect(answer, question), true);
    });

    test('salah jika < 50% keyword cocok (1 dari 3)', () {
      final answer = {'answer_text': 'Proses yang melibatkan fotosintesis'};
      expect(AnswerReviewNotifier.isEssayAnswerCorrect(answer, question), false);
    });

    test('benar jika semua keyword cocok', () {
      final answer = {
        'answer_text': 'fotosintesis menggunakan klorofil dan cahaya matahari'
      };
      expect(AnswerReviewNotifier.isEssayAnswerCorrect(answer, question), true);
    });
  });

  // ─── AnswerReviewNotifier.isStudentAnswerCorrect ───

  group('AnswerReviewNotifier.isStudentAnswerCorrect()', () {
    test('mengembalikan false jika answer null', () {
      final question = {'question_type': 'MultipleChoice', 'options': []};
      expect(AnswerReviewNotifier.isStudentAnswerCorrect(null, question), false);
    });

    test('MC — benar jika selected option is_correct = true', () {
      final question = {
        'question_type': 'MultipleChoice',
        'options': [
          {'id': 'opt-a', 'is_correct': true},
          {'id': 'opt-b', 'is_correct': false},
        ],
      };
      final answer = {'selected_option_id': 'opt-a'};
      expect(AnswerReviewNotifier.isStudentAnswerCorrect(answer, question), true);
    });

    test('MC — salah jika selected option is_correct = false', () {
      final question = {
        'question_type': 'MultipleChoice',
        'options': [
          {'id': 'opt-a', 'is_correct': true},
          {'id': 'opt-b', 'is_correct': false},
        ],
      };
      final answer = {'selected_option_id': 'opt-b'};
      expect(AnswerReviewNotifier.isStudentAnswerCorrect(answer, question), false);
    });

    test('Essay — mendelegasikan ke isEssayAnswerCorrect', () {
      final question = {
        'question_type': 'Essay',
        'options': [
          {'option_text': '["fotosintesis"]'},
        ],
      };
      final answer = {'answer_text': 'proses fotosintesis'};
      expect(AnswerReviewNotifier.isStudentAnswerCorrect(answer, question), true);
    });
  });
}
