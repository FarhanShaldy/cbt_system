// ══════════════════════════════════════════════════════════════
// FILE   : question_card_section.dart
// SECTION: Question Card Dispatcher
// Fungsi : Memilih MCQuestionCard atau EssayQuestionCard
//          berdasarkan question_type dari soal saat ini
// State  : AnswerReviewState via answerReviewProvider(resultId)
// Note   : questionIndex diterima dari PageView.builder di screen
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../answer_review_notifier.dart';
import 'mc_question_card.dart';
import 'essay_question_card.dart';

class QuestionCardSection extends ConsumerWidget {
  final String resultId;
  final int questionIndex;

  const QuestionCardSection({
    super.key,
    required this.resultId,
    required this.questionIndex,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(answerReviewProvider(resultId));

    if (questionIndex >= state.questions.length) {
      return const SizedBox.shrink();
    }

    final question = state.questions[questionIndex];
    final studentAnswer =
        state.getStudentAnswer(question['id'] as String);
    final questionType = question['question_type'] as String?;

    if (questionType == 'Essay') {
      return EssayQuestionCard(
        question: question,
        studentAnswer: studentAnswer,
      );
    }

    // Multiple Choice
    final isAnswerCorrect =
        AnswerReviewNotifier.isStudentAnswerCorrect(studentAnswer, question);
    final options = (question['options'] as List)
        .map((item) => Map<String, dynamic>.from(item))
        .toList();

    return MCQuestionCard(
      question: question,
      studentAnswer: studentAnswer,
      isAnswerCorrect: isAnswerCorrect,
      options: options,
    );
  }
}
