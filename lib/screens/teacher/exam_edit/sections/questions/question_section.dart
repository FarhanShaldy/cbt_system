// ══════════════════════════════════════════════════════════════
// FILE   : question_section.dart
// SECTION: Soal
// Fungsi : Orchestrator yang merender daftar soal sesuai examType
//          - 'multiple_choice' → daftar MC saja
//          - 'essay'           → daftar Essay saja
//          - 'campuran'        → keduanya + input bobot PG
// State  : ExamEditState via examEditProvider(examId)
// Methods: deleteMcQuestion(), deleteEssayQuestion(), updateMcWeight()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../exam_edit_notifier.dart';
import 'mc_question_dialog.dart';
import 'essay_question_dialog.dart';

class QuestionSection extends ConsumerWidget {
  final String examId;
  const QuestionSection({super.key, required this.examId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examEditProvider(examId));

    return Column(
      children: [
        if (state.examType == 'multiple_choice' ||
            state.examType == 'campuran')
          _QuestionList(
            examId: examId,
            title: 'Soal Pilihan Ganda',
            icon: Icons.radio_button_checked,
            questions: state.mcQuestions,
            isMC: true,
            showWeight: state.examType == 'campuran',
            weight: state.mcWeight,
          ),
        if (state.examType == 'campuran') const SizedBox(height: 16),
        if (state.examType == 'essay' || state.examType == 'campuran')
          _QuestionList(
            examId: examId,
            title: 'Soal Essay',
            icon: Icons.edit_note,
            questions: state.essayQuestions,
            isMC: false,
            showWeight: state.examType == 'campuran',
            weight: 100 - state.mcWeight,
            isWeightReadOnly: true,
          ),
      ],
    );
  }
}

// CATATAN: _QuestionList adalah ConsumerWidget biasa — JANGAN tambahkan
// `final WidgetRef ref` sebagai field constructor. ConsumerWidget sudah
// menerima `ref` segar di setiap build(). Menyimpan WidgetRef lama di
// constructor menyebabkan compile error dan Riverpod anti-pattern.
class _QuestionList extends ConsumerWidget {
  final String examId;
  final String title;
  final IconData icon;
  final List<Map<String, dynamic>> questions;
  final bool isMC;
  final bool showWeight;
  final int weight;
  final bool isWeightReadOnly;

  const _QuestionList({
    required this.examId,
    required this.title,
    required this.icon,
    required this.questions,
    required this.isMC,
    required this.showWeight,
    required this.weight,
    this.isWeightReadOnly = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void openAddDialog() => showDialog(
          context: context,
          builder: (_) => isMC
              ? MCQuestionDialog(examId: examId)
              : EssayQuestionDialog(examId: examId),
        );

    void openEditDialog(int index) => showDialog(
          context: context,
          builder: (_) => isMC
              ? MCQuestionDialog(examId: examId, editIndex: index)
              : EssayQuestionDialog(examId: examId, editIndex: index),
        );

    void delete(int index) {
      final notifier = ref.read(examEditProvider(examId).notifier);
      if (isMC) {
        notifier.deleteMcQuestion(index);
      } else {
        notifier.deleteEssayQuestion(index);
      }
    }

    void onWeightChanged(int value) {
      ref.read(examEditProvider(examId).notifier).updateMcWeight(value);
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Icon(icon, size: 20),
                const SizedBox(width: 8),
                Text(title,
                    style: Theme.of(context).textTheme.headlineSmall),
                const Spacer(),
                TextButton.icon(
                  onPressed: openAddDialog,
                  icon: const Icon(Icons.add),
                  label: const Text('Tambah'),
                ),
              ],
            ),

            // Weight input (campuran mode)
            if (showWeight) ...[
              const SizedBox(height: 8),
              if (isWeightReadOnly)
                Text('Bobot Essay: $weight%',
                    style: Theme.of(context).textTheme.bodyMedium)
              else
                Row(
                  children: [
                    const Text('Bobot PG (%): '),
                    SizedBox(
                      width: 80,
                      child: TextFormField(
                        key: ValueKey('mcweight_$weight'),
                        initialValue: weight.toString(),
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          contentPadding:
                              EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        ),
                        onChanged: (v) {
                          final parsed = int.tryParse(v);
                          if (parsed != null &&
                              parsed >= 0 &&
                              parsed <= 100) {
                            onWeightChanged(parsed);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                          'Essay: ${100 - weight}%',
                          style: Theme.of(context).textTheme.bodySmall),
                    ),
                  ],
                ),
            ],

            const SizedBox(height: 8),

            // Daftar soal
            if (questions.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: Text('Belum ada soal')),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: questions.length,
                separatorBuilder: (_, __) =>
                    const Divider(height: 1),
                itemBuilder: (context, index) {
                  final q = questions[index];
                  return ListTile(
                    leading: CircleAvatar(child: Text('${index + 1}')),
                    title: Text(
                      q['question_text'] as String? ?? '',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                        '${q['points'] ?? 1} poin',
                        style: Theme.of(context).textTheme.bodySmall),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit, size: 20),
                          onPressed: () => openEditDialog(index),
                          tooltip: 'Edit',
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, size: 20),
                          onPressed: () => delete(index),
                          tooltip: 'Hapus',
                        ),
                      ],
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
