// ══════════════════════════════════════════════════════════════
// FILE   : mc_question_dialog.dart
// Fungsi : Dialog tambah dan edit soal pilihan ganda
//          editIndex null = mode tambah, int = mode edit
// Validasi: question_text tidak boleh kosong,
//           minimal satu option tidak boleh kosong
// State  : ExamEditState via adminExamEditProvider(examId)
// Methods: addMcQuestion(), updateMcQuestion()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../exam_edit_notifier.dart';

class MCQuestionDialog extends ConsumerStatefulWidget {
  final String examId;
  final int? editIndex;

  const MCQuestionDialog({
    super.key,
    required this.examId,
    this.editIndex,
  });

  @override
  ConsumerState<MCQuestionDialog> createState() => _MCQuestionDialogState();
}

class _MCQuestionDialogState extends ConsumerState<MCQuestionDialog> {
  final _questionController = TextEditingController();
  final _optionControllers = List.generate(4, (_) => TextEditingController());
  int _correctOption = 0;

  @override
  void initState() {
    super.initState();
    if (widget.editIndex != null) {
      final question = ref.read(adminExamEditProvider(widget.examId))
          .mcQuestions[widget.editIndex!];
      _questionController.text = question['question_text'] as String? ?? '';
      final options = question['options'] as List? ?? [];
      for (int i = 0; i < options.length && i < 4; i++) {
        _optionControllers[i].text =
            options[i]['option_text'] as String? ?? '';
        if (options[i]['is_correct'] == true) _correctOption = i;
      }
    }
  }

  @override
  void dispose() {
    _questionController.dispose();
    for (final c in _optionControllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    if (_questionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pertanyaan tidak boleh kosong')));
      return;
    }
    final hasOption =
        _optionControllers.any((c) => c.text.trim().isNotEmpty);
    if (!hasOption) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Setidaknya satu opsi harus diisi')));
      return;
    }

    final notifier = ref.read(adminExamEditProvider(widget.examId).notifier);
    final question = {
      if (widget.editIndex != null)
        'id': ref.read(adminExamEditProvider(widget.examId))
            .mcQuestions[widget.editIndex!]['id'],
      'question_text': _questionController.text.trim(),
      'question_type': 'MultipleChoice',
      'points': widget.editIndex != null
          ? (ref.read(adminExamEditProvider(widget.examId))
                  .mcQuestions[widget.editIndex!]['points'] as int? ??
              1)
          : 1,
      'options': List.generate(4, (i) => {
            'option_text': _optionControllers[i].text.trim(),
            'is_correct': i == _correctOption,
          }),
    };

    if (widget.editIndex == null) {
      notifier.addMcQuestion(question);
    } else {
      notifier.updateMcQuestion(widget.editIndex!, question);
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title:
          Text(widget.editIndex == null ? 'Tambah Soal PG' : 'Edit Soal PG'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _questionController,
              decoration: const InputDecoration(
                  labelText: 'Pertanyaan', border: OutlineInputBorder()),
              maxLines: 3,
            ),
            const SizedBox(height: 12),
            const Text('Opsi Jawaban:'),
            ...List.generate(4, (i) => Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(children: [
                    Expanded(
                      child: TextFormField(
                        controller: _optionControllers[i],
                        decoration: InputDecoration(
                          labelText:
                              'Opsi ${String.fromCharCode(65 + i)}',
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatefulBuilder(
                      builder: (_, setState) => IconButton(
                        icon: Icon(
                          _correctOption == i
                              ? Icons.radio_button_checked
                              : Icons.radio_button_unchecked,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        onPressed: () =>
                            setState(() => _correctOption = i),
                      ),
                    ),
                  ]),
                )),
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
    );
  }
}
