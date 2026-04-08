// ══════════════════════════════════════════════════════════════
// FILE   : navigation_buttons_section.dart
// SECTION: Navigation Buttons
// Fungsi : Tombol Sebelumnya / Selanjutnya / Selesai
//          Selesai → navigasi ke /student/courses
// State  : AnswerReviewState via answerReviewProvider(resultId)
// Methods: goToQuestion()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../theme/app_theme.dart';
import '../answer_review_notifier.dart';

class NavigationButtonsSection extends ConsumerWidget {
  final String resultId;

  const NavigationButtonsSection({super.key, required this.resultId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(answerReviewProvider(resultId));
    final notifier = ref.read(answerReviewProvider(resultId).notifier);

    final isFirst = state.currentQuestionIndex == 0;
    final isLast = state.currentQuestionIndex == state.questions.length - 1;

    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          top: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
      ),
      child: SafeArea(
        child: Row(
          children: [
            // Tombol Sebelumnya
            Expanded(
              child: ElevatedButton.icon(
                onPressed: isFirst
                    ? null
                    : () => notifier.goToQuestion(
                          state.currentQuestionIndex - 1,
                        ),
                icon: const Icon(Icons.navigate_before),
                label: const Text('Sebelumnya'),
                style: ElevatedButton.styleFrom(
                  disabledForegroundColor: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.38),
                ),
              ),
            ),
            const SizedBox(width: AppTheme.spacingMd),

            // Tombol Selanjutnya / Selesai
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () {
                  if (isLast) {
                    context.go('/student/courses');
                  } else {
                    notifier.goToQuestion(state.currentQuestionIndex + 1);
                  }
                },
                icon: Icon(isLast ? Icons.check_circle : Icons.navigate_next),
                label: Text(isLast ? 'Selesai' : 'Selanjutnya'),
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      isLast ? AppTheme.materialGreen : AppTheme.primaryBlue,
                  foregroundColor: AppTheme.pureWhite,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
