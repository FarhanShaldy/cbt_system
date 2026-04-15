// ══════════════════════════════════════════════════════════════
// FILE   : question_section.dart
// SECTION: Soal
// Fungsi : Orchestrator yang merender daftar soal sesuai examType
//          - 'multiple_choice' → daftar MC saja
//          - 'essay'           → daftar Essay saja
//          - 'campuran'        → keduanya + input bobot PG
// State  : ExamEditState via adminExamEditProvider(examId)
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

  void _confirmClear(BuildContext context, WidgetRef ref) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus semua soal?'),
        content: const Text(
            'Semua soal akan dihapus. Tindakan ini tidak bisa dibatalkan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              Navigator.pop(ctx);
              ref.read(adminExamEditProvider(examId).notifier).clearAllQuestions();
            },
            child: const Text('Hapus Semua'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(adminExamEditProvider(examId));
    final bool hasQuestions =
        state.mcQuestions.isNotEmpty || state.essayQuestions.isNotEmpty;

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
        if (hasQuestions) ...[
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => _confirmClear(context, ref),
            icon: const Icon(Icons.delete_sweep, color: Colors.red),
            label: const Text(
              'Bersihkan Semua Soal',
              style: TextStyle(color: Colors.red),
            ),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Colors.red),
            ),
          ),
        ],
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
      final notifier = ref.read(adminExamEditProvider(examId).notifier);
      if (isMC) {
        notifier.deleteMcQuestion(index);
      } else {
        notifier.deleteEssayQuestion(index);
      }
    }

    void onWeightChanged(int value) {
      ref.read(adminExamEditProvider(examId).notifier).updateMcWeight(value);
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header — judul + jumlah soal + weight field (inline, campuran mode)
            Row(children: [
              Expanded(
                child: Text('$title (${questions.length})',
                    style: Theme.of(context).textTheme.headlineSmall),
              ),
              if (showWeight) ...[
                const SizedBox(width: 8),
                SizedBox(
                  width: 85,
                  child: TextFormField(
                    key: ValueKey('weight_${isMC}_$weight'),
                    initialValue: weight.toString(),
                    readOnly: isWeightReadOnly,
                    textAlign: TextAlign.center,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      isDense: true,
                      suffixText: '%',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: isWeightReadOnly ? null : (v) {
                      final parsed = int.tryParse(v);
                      if (parsed != null) onWeightChanged(parsed);
                    },
                  ),
                ),
              ],
            ]),

            const SizedBox(height: 12),

            // Daftar soal
            if (questions.isEmpty)
              Center(
                child: Column(children: [
                  Icon(icon, size: 48, color: Colors.grey),
                  const SizedBox(height: 8),
                  Text('Belum ada $title'),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: openAddDialog,
                    icon: const Icon(Icons.add),
                    label: const Text('Tambah'),
                  ),
                ]),
              )
            else ...[
              ...questions.asMap().entries.map((e) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: CircleAvatar(child: Text('${e.key + 1}')),
                  title: Text('Soal ${e.key + 1}'),
                  subtitle: Text(
                    e.value['question_text'] as String? ?? '',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(
                      icon: const Icon(Icons.edit),
                      onPressed: () => openEditDialog(e.key),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () => delete(e.key),
                    ),
                  ]),
                ),
              )),
              const SizedBox(height: 8),
              ElevatedButton.icon(
                onPressed: openAddDialog,
                icon: const Icon(Icons.add),
                label: Text('Tambah $title'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
