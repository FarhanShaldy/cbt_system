// ══════════════════════════════════════════════════════════════
// FILE   : questions_section.dart
// SECTION: Soal Ujian
// Fungsi : Menampilkan soal MC dan Essay dalam section collapsible
// State  : AdminExamDetailState via adminExamDetailProvider(examId)
// Methods: toggleMcSection(), toggleEssaySection()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../exam_detail_notifier.dart';

class QuestionsSection extends ConsumerWidget {
  final String examId;
  const QuestionsSection({super.key, required this.examId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(adminExamDetailProvider(examId));
    final notifier = ref.read(adminExamDetailProvider(examId).notifier);

    return Card(
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (state.mcQuestions.isNotEmpty) ...[
              _buildSectionHeader(
                context,
                label: 'Soal Pilihan Ganda (${state.mcQuestions.length})',
                icon: Icons.radio_button_checked,
                color: Theme.of(context).colorScheme.primary,
                isExpanded: state.mcSectionExpanded,
                onTap: notifier.toggleMcSection,
              ),
              AnimatedCrossFade(
                firstChild: const SizedBox.shrink(),
                secondChild: Column(
                  children: [
                    const SizedBox(height: AppTheme.spacingSm),
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: state.mcQuestions.length,
                      itemBuilder: (context, index) => _buildQuestionItem(
                          context, state.mcQuestions[index], index + 1),
                    ),
                  ],
                ),
                crossFadeState: state.mcSectionExpanded
                    ? CrossFadeState.showSecond
                    : CrossFadeState.showFirst,
                duration: const Duration(milliseconds: 200),
              ),
              const SizedBox(height: AppTheme.spacingLg),
            ],
            if (state.essayQuestions.isNotEmpty) ...[
              _buildSectionHeader(
                context,
                label: 'Soal Essay (${state.essayQuestions.length})',
                icon: Icons.edit_note,
                color: Theme.of(context).colorScheme.secondary,
                isExpanded: state.essaySectionExpanded,
                onTap: notifier.toggleEssaySection,
              ),
              AnimatedCrossFade(
                firstChild: const SizedBox.shrink(),
                secondChild: Column(
                  children: [
                    const SizedBox(height: AppTheme.spacingSm),
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: state.essayQuestions.length,
                      itemBuilder: (context, index) => _buildQuestionItem(
                          context, state.essayQuestions[index], index + 1),
                    ),
                  ],
                ),
                crossFadeState: state.essaySectionExpanded
                    ? CrossFadeState.showSecond
                    : CrossFadeState.showFirst,
                duration: const Duration(milliseconds: 200),
              ),
            ],
            if (state.questions.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(AppTheme.spacingXl),
                  child: Text('Belum ada soal'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(
    BuildContext context, {
    required String label,
    required IconData icon,
    required Color color,
    required bool isExpanded,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      child: Padding(
        padding: const EdgeInsets.symmetric(
            vertical: AppTheme.spacingSm, horizontal: 4),
        child: Row(
          children: [
            Icon(
              isExpanded ? Icons.expand_less : Icons.expand_more,
              color: color,
            ),
            const SizedBox(width: AppTheme.spacingSm),
            Icon(icon, color: color),
            const SizedBox(width: AppTheme.spacingSm),
            Flexible(
              child: Text(
                label,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuestionItem(
    BuildContext context,
    Map<String, dynamic> question,
    int questionNumber,
  ) {
    final options = question['options'] as List? ?? [];
    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingSm),
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryBlue,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Center(
                    child: Text(
                      '$questionNumber',
                      style: const TextStyle(
                        color: AppTheme.pureWhite,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    question['question_text'] ?? 'Tanpa pertanyaan',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                  ),
                ),
                Text(
                  '${question['points'] ?? 1} poin',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w500,
                      ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spacingSm),
            ...options.map<Widget>((option) {
              final isCorrect = option['is_correct'] == true;
              return Padding(
                padding: const EdgeInsets.only(left: 40, top: 4),
                child: Row(
                  children: [
                    Icon(
                      isCorrect
                          ? Icons.check_circle
                          : Icons.radio_button_unchecked,
                      size: 16,
                      color:
                          isCorrect ? AppTheme.materialGreen : AppTheme.grey500,
                    ),
                    const SizedBox(width: AppTheme.spacingSm),
                    Expanded(
                      child: Text(
                        option['option_text'] ?? 'Tanpa opsi',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: isCorrect ? AppTheme.materialGreen : null,
                              fontWeight:
                                  isCorrect ? FontWeight.w500 : null,
                            ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
