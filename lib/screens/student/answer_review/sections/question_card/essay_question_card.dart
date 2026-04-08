// ══════════════════════════════════════════════════════════════
// FILE   : essay_question_card.dart
// SECTION: Essay Question Card
// Fungsi : Menampilkan soal essay, jawaban siswa (border hijau/merah),
//          dan keyword yang diharapkan (hanya jika jawaban salah)
// Note   : StatelessWidget — data diterima via constructor,
//          logic didelegasikan ke static methods AnswerReviewNotifier
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import '../../../../../theme/app_theme.dart';
import '../../answer_review_notifier.dart';

class EssayQuestionCard extends StatelessWidget {
  final Map<String, dynamic> question;
  final Map<String, dynamic>? studentAnswer;

  const EssayQuestionCard({
    super.key,
    required this.question,
    required this.studentAnswer,
  });

  @override
  Widget build(BuildContext context) {
    final studentText = studentAnswer?['answer_text'] as String? ?? '';
    final hasAnswer = studentText.isNotEmpty;
    final isCorrect =
        AnswerReviewNotifier.isEssayAnswerCorrect(studentAnswer, question);

    // Parse keywords untuk ditampilkan jika jawaban salah
    final keywords = <String>[];
    final options = question['options'] as List?;
    if (options != null) {
      for (final o in options) {
        final optionText = o['option_text'];
        if (optionText != null) {
          keywords.addAll(AnswerReviewNotifier.parseKeywords(optionText));
        }
      }
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header soal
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
                      'Soal ${question['question_number']}',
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
                        color: AppTheme.materialOrange.withValues(alpha: 0.1),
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
                  question['question_text'] ?? 'Teks soal tidak tersedia',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                        height: 1.5,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Poin: ${question['points'] ?? 1}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color:
                            Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Jawaban siswa
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainer,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: hasAnswer
                    ? (isCorrect
                        ? AppTheme.materialGreen
                        : AppTheme.materialRed)
                    : AppTheme.grey400.withValues(alpha: 0.3),
                width: hasAnswer ? 2 : 1,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Jawaban Siswa:',
                        style:
                            Theme.of(context).textTheme.titleSmall?.copyWith(
                                  color:
                                      Theme.of(context).colorScheme.onSurface,
                                  fontWeight: FontWeight.w600,
                                ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        studentText.isNotEmpty ? studentText : 'Tidak dijawab',
                        style:
                            Theme.of(context).textTheme.bodyLarge?.copyWith(
                                  color: studentText.isNotEmpty
                                      ? Theme.of(context).colorScheme.onSurface
                                      : Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                  fontStyle: studentText.isNotEmpty
                                      ? FontStyle.normal
                                      : FontStyle.italic,
                                ),
                      ),
                    ],
                  ),
                ),
                if (hasAnswer)
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Icon(
                      isCorrect ? Icons.check_circle : Icons.cancel,
                      color: isCorrect
                          ? AppTheme.materialGreen
                          : AppTheme.materialRed,
                      size: 28,
                    ),
                  ),
              ],
            ),
          ),

          // Keyword yang diharapkan (hanya tampil jika jawaban salah)
          if (!isCorrect && keywords.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.materialBlue.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppTheme.materialBlue.withValues(alpha: 0.2),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Kata Kunci Jawaban (diharapkan):',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: AppTheme.primaryBlue,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: keywords.map((keyword) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppTheme.materialBlue.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          keyword,
                          style: TextStyle(
                            color: AppTheme.primaryBlue,
                            fontSize: 14,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Catatan: Jawaban essay dinilai berdasarkan kecocokan kata kunci (50% threshold).',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color:
                              Theme.of(context).colorScheme.onSurfaceVariant,
                          fontStyle: FontStyle.italic,
                        ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
