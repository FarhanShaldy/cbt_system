// ══════════════════════════════════════════════════════════════
// FILE   : question_navigator_dialog.dart
// Fungsi : Dialog grid navigasi soal
//          Biru = soal saat ini, Hijau = sudah dijawab, Abu = belum
// Methods: showQuestionNavigatorDialog()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../../theme/app_theme.dart';
import '../../../exam_notifier.dart';

void showQuestionNavigatorDialog(
  BuildContext context,
  WidgetRef ref,
  String examId,
) {
  final state = ref.read(examProvider(examId));

  showDialog(
    context: context,
    builder: (ctx) => Dialog(
      child: Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Navigasi Soal',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: List.generate(state.questions.length, (index) {
                final question = state.questions[index];
                final hasAnswer = state.answers
                    .any((a) => a['question_id'] == question['id']);
                final isCurrent = index == state.currentQuestionIndex;

                return InkWell(
                  onTap: () {
                    Navigator.pop(ctx);
                    ref
                        .read(examProvider(examId).notifier)
                        .navigateToQuestion(index);
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: isCurrent
                          ? AppTheme.primaryBlue
                          : hasAnswer
                              ? AppTheme.materialGreen
                              : Theme.of(context).scaffoldBackgroundColor,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isCurrent
                            ? AppTheme.primaryBlue
                            : hasAnswer
                                ? AppTheme.materialGreen
                                : Theme.of(context)
                                    .colorScheme
                                    .onSurface
                                    .withValues(alpha: 0.5),
                      ),
                    ),
                    child: Center(
                      child: Text(
                        '${index + 1}',
                        style: TextStyle(
                          color: isCurrent || hasAnswer
                              ? AppTheme.pureWhite
                              : Theme.of(context).colorScheme.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tutup'),
            ),
          ],
        ),
      ),
    ),
  );
}
