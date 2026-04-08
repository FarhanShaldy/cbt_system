// ══════════════════════════════════════════════════════════════
// FILE   : progress_bar_section.dart
// SECTION: Progress Bar
// Fungsi : Menampilkan progress soal saat ini (Soal X dari Y)
//          dan LinearProgressIndicator
// State  : AnswerReviewState via answerReviewProvider(resultId)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../answer_review_notifier.dart';

class ProgressBarSection extends ConsumerWidget {
  final String resultId;

  const ProgressBarSection({super.key, required this.resultId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(answerReviewProvider(resultId));

    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Soal ${state.currentQuestionIndex + 1} dari ${state.questions.length}',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 4),
                LinearProgressIndicator(
                  value: state.questions.isEmpty
                      ? 0
                      : (state.currentQuestionIndex + 1) /
                          state.questions.length,
                  backgroundColor:
                      Theme.of(context).colorScheme.surfaceContainerHighest,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                      AppTheme.primaryBlue),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
