// ══════════════════════════════════════════════════════════════
// FILE   : essay_question_dialog.dart
// Fungsi : Dialog tambah dan edit soal essay
//          editIndex null = mode tambah, int = mode edit
// Validasi: question_text tidak boleh kosong,
//           keywords tidak boleh kosong
// State  : ExamEditState via adminExamEditProvider(examId)
// Methods: addEssayQuestion(), updateEssayQuestion()
// Keyword encoding: disimpan sebagai options rows, is_correct = true
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../exam_edit_notifier.dart';

class EssayQuestionDialog extends ConsumerStatefulWidget {
  final String examId;
  final int? editIndex;

  const EssayQuestionDialog({
    super.key,
    required this.examId,
    this.editIndex,
  });

  @override
  ConsumerState<EssayQuestionDialog> createState() =>
      _EssayQuestionDialogState();
}

class _EssayQuestionDialogState extends ConsumerState<EssayQuestionDialog> {
  final _questionController = TextEditingController();
  final _keywordController = TextEditingController();
  int _points = 1;

  @override
  void initState() {
    super.initState();
    if (widget.editIndex != null) {
      final question = ref.read(adminExamEditProvider(widget.examId))
          .essayQuestions[widget.editIndex!];
      _questionController.text = question['question_text'] as String? ?? '';
      _points = (question['points'] as int?) ?? 1;

      // Baca keywords dari field 'keywords' (state lokal) atau dari 'options' (DB)
      final keywords = question['keywords'];
      if (keywords != null) {
        _keywordController.text =
            (keywords as List).map((k) => k.toString()).join(', ');
      } else if (question['options'] != null) {
        final opts = question['options'] as List;
        final kws = opts
            .where((o) => o['is_correct'] == true)
            .map((o) => o['option_text'].toString())
            .toList();
        _keywordController.text = kws.join(', ');
      }
    }
  }

  @override
  void dispose() {
    _questionController.dispose();
    _keywordController.dispose();
    super.dispose();
  }

  void _save() {
    if (_questionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pertanyaan tidak boleh kosong')));
      return;
    }
    if (_keywordController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Kata kunci tidak boleh kosong')));
      return;
    }

    final keywords = _keywordController.text
        .split(',')
        .map((k) => k.trim())
        .where((k) => k.isNotEmpty)
        .toList();

    final notifier = ref.read(adminExamEditProvider(widget.examId).notifier);
    final question = {
      if (widget.editIndex != null)
        'id': ref.read(adminExamEditProvider(widget.examId))
            .essayQuestions[widget.editIndex!]['id'],
      'question_text': _questionController.text.trim(),
      'question_type': 'Essay',
      'points': _points,
      'keywords': keywords,
      'options': keywords
          .map((k) => {'option_text': k, 'is_correct': true})
          .toList(),
    };

    if (widget.editIndex == null) {
      notifier.addEssayQuestion(question);
    } else {
      notifier.updateEssayQuestion(widget.editIndex!, question);
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return StatefulBuilder(
      builder: (_, setState) => AlertDialog(
        title: Text(widget.editIndex == null
            ? 'Tambah Soal Essay'
            : 'Edit Soal Essay'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _questionController,
                decoration: const InputDecoration(
                    labelText: 'Pertanyaan Essay',
                    border: OutlineInputBorder()),
                maxLines: 4,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _keywordController,
                decoration: const InputDecoration(
                  labelText: 'Kata Kunci (pisahkan dengan koma)',
                  hintText: 'contoh: fotosintesis, klorofil, cahaya',
                  border: OutlineInputBorder(),
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 12),
              Row(children: [
                const Text('Poin: '),
                IconButton(
                  icon: const Icon(Icons.remove),
                  onPressed:
                      _points > 1 ? () => setState(() => _points--) : null,
                ),
                Text('$_points'),
                IconButton(
                  icon: const Icon(Icons.add),
                  onPressed: () => setState(() => _points++),
                ),
              ]),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal')),
          ElevatedButton(
              onPressed: _save,
              child: Text(
                  widget.editIndex == null ? 'Tambah' : 'Simpan')),
        ],
      ),
    );
  }
}
