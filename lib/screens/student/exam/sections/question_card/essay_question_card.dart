// ══════════════════════════════════════════════════════════════
// FILE   : essay_question_card.dart
// SECTION: Essay Question Card
// Fungsi : Menampilkan soal essay + badge + TextFormField auto-save
// State  : ExamState via examProvider(examId)
// Methods: saveEssayAnswer()
// Note   : TextEditingController berasal dari screen (lifecycle terikat screen)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../theme/app_theme.dart';
import '../../exam_notifier.dart';

class EssayQuestionCard extends ConsumerWidget {
  final String examId;
  final int questionIndex;
  final TextEditingController controller;

  const EssayQuestionCard({
    super.key,
    required this.examId,
    required this.questionIndex,
    required this.controller,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examProvider(examId));
    final notifier = ref.read(examProvider(examId).notifier);

    if (questionIndex >= state.questions.length) {
      return const SizedBox.shrink();
    }

    final question = state.questions[questionIndex];
    final questionId = question['id'].toString();

    // Inisialisasi controller dari state (jawaban yang sudah ada)
    final existingAnswer = state.answers
        .where((a) => a['question_id'] == questionId)
        .map((a) => a['answer_text'] as String?)
        .firstOrNull;
    if (existingAnswer != null && controller.text.isEmpty) {
      controller.text = existingAnswer;
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Question header card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.materialBlack.withValues(alpha: 0.05),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Soal ${questionIndex + 1}',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            color: AppTheme.primaryBlue,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.orange.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'Essay',
                        style: TextStyle(
                          color: Colors.orange[700],
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  question['question_text'] as String? ?? 'Teks soal tidak tersedia',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                        height: 1.5,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Poin: ${question['points'] ?? 1}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Essay answer input
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainer,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Theme.of(context)
                    .colorScheme
                    .outline
                    .withValues(alpha: 0.3),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Jawaban Essay Anda:',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: controller,
                  decoration: InputDecoration(
                    hintText: 'Tulis jawaban Anda di sini...',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    filled: true,
                    fillColor: Theme.of(context).colorScheme.surface,
                  ),
                  maxLines: 8,
                  onChanged: (value) =>
                      notifier.saveEssayAnswer(questionId, value),
                ),
                const SizedBox(height: 8),
                Text(
                  'Jawaban akan disimpan secara otomatis',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color:
                            Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
