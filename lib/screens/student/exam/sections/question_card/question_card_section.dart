// ══════════════════════════════════════════════════════════════
// FILE   : question_card_section.dart
// SECTION: Question Card Dispatcher
// Fungsi : Memilih MCQuestionCard atau EssayQuestionCard
//          berdasarkan question_type
// State  : ExamState via examProvider(examId)
// Note   : essayController null untuk soal MC
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../exam_notifier.dart';
import 'mc_question_card.dart';
import 'essay_question_card.dart';

class QuestionCardSection extends ConsumerWidget {
  final String examId;
  final int questionIndex;
  final TextEditingController? essayController;

  const QuestionCardSection({
    super.key,
    required this.examId,
    required this.questionIndex,
    this.essayController,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examProvider(examId));

    if (questionIndex >= state.questions.length) {
      return const SizedBox.shrink();
    }

    final question = state.questions[questionIndex];
    final questionType = question['question_type'] as String?;

    if (questionType == 'Essay') {
      return EssayQuestionCard(
        examId: examId,
        questionIndex: questionIndex,
        controller: essayController!,
      );
    }

    return MCQuestionCard(
      examId: examId,
      questionIndex: questionIndex,
    );
  }
}
