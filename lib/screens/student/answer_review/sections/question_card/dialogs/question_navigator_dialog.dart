// ══════════════════════════════════════════════════════════════
// FILE   : question_navigator_dialog.dart
// Fungsi : Dialog grid navigasi soal dengan warna correctness
//          Hijau = benar, Merah = salah, Abu = tidak dijawab
// Methods: showAnswerReviewNavigatorDialog()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../../theme/app_theme.dart';
import '../../../answer_review_notifier.dart';

void showAnswerReviewNavigatorDialog(
  BuildContext context,
  WidgetRef ref,
  String resultId,
) {
  final state = ref.read(answerReviewProvider(resultId));

  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Navigasi Soal'),
      content: SizedBox(
        width: double.maxFinite,
        child: GridView.builder(
          shrinkWrap: true,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 5,
            childAspectRatio: 1,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
          ),
          itemCount: state.questions.length,
          itemBuilder: (context, index) {
            final question = state.questions[index];
            final studentAnswer =
                state.getStudentAnswer(question['id'] as String);
            final wasAnswered = studentAnswer != null;
            final isCorrect = wasAnswered
                ? AnswerReviewNotifier.isStudentAnswerCorrect(
                    studentAnswer,
                    question,
                  )
                : false;

            final Color backgroundColor;
            if (!wasAnswered) {
              backgroundColor = Colors.grey.shade300;
            } else if (isCorrect) {
              backgroundColor = AppTheme.materialGreen;
            } else {
              backgroundColor = AppTheme.materialRed;
            }

            return InkWell(
              onTap: () {
                Navigator.pop(ctx);
                ref
                    .read(answerReviewProvider(resultId).notifier)
                    .goToQuestion(index);
              },
              borderRadius: BorderRadius.circular(8),
              child: Container(
                decoration: BoxDecoration(
                  color: backgroundColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: Text(
                  '${index + 1}',
                  style: TextStyle(
                    color:
                        wasAnswered ? Colors.white : Colors.grey.shade600,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Tutup'),
        ),
      ],
    ),
  );
}
