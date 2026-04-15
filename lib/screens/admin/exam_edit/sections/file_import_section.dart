// ══════════════════════════════════════════════════════════════
// FILE   : file_import_section.dart
// SECTION: Import File Soal
// Fungsi : Upload file soal (.txt/.docx) dan file kunci jawaban,
//          parsing lalu REPLACE soal yang sudah ada di exam
// State  : ExamEditState via adminExamEditProvider(examId)
// Methods: pickQuestionsFile(), pickAnswersFile(), parseFiles()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../exam_edit_notifier.dart';

class FileImportSection extends ConsumerWidget {
  final String examId;
  const FileImportSection({super.key, required this.examId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(adminExamEditProvider(examId));
    final notifier = ref.read(adminExamEditProvider(examId).notifier);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Import Soal dari File',
                style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 4),
            Text(
              'Soal yang ada akan diganti dengan hasil import.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 16),

            // File Soal
            _FilePickerCard(
              title: 'Pilih File Soal (.txt / .docx)',
              icon: Icons.description,
              fileName: state.questionsFileName,
              onPick: notifier.pickQuestionsFile,
            ),
            const SizedBox(height: 12),

            // File Kunci Jawaban
            _FilePickerCard(
              title: 'Pilih File Kunci Jawaban (opsional)',
              icon: Icons.key,
              fileName: state.answersFileName,
              onPick: notifier.pickAnswersFile,
            ),
            const SizedBox(height: 16),

            // Download Template
            OutlinedButton.icon(
              onPressed: () => _showTemplateDialog(context),
              icon: const Icon(Icons.download),
              label: const Text('Download Template'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
              ),
            ),
            const SizedBox(height: 8),

            // Import & Ganti Soal
            FilledButton.icon(
              onPressed: state.isParsing ? null : notifier.parseFiles,
              icon: state.isParsing
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.upload_file),
              label:
                  Text(state.isParsing ? 'Memproses...' : 'Import & Ganti Soal'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
              ),
            ),

            // Error message
            if (state.errorMessage != null) ...[
              const SizedBox(height: 8),
              Text(
                state.errorMessage!,
                style: TextStyle(
                    color: Theme.of(context).colorScheme.error, fontSize: 12),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showTemplateDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Download Template'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Gunakan template berikut untuk membuat soal:'),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.description),
              title: const Text('questions.txt'),
              subtitle: const Text('File soal'),
              trailing: const Icon(Icons.download),
              onTap: () {
                Navigator.pop(context);
                _showTemplateContent(context, 'questions');
              },
            ),
            ListTile(
              leading: const Icon(Icons.key),
              title: const Text('answers.txt'),
              subtitle: const Text('File kunci jawaban'),
              trailing: const Icon(Icons.download),
              onTap: () {
                Navigator.pop(context);
                _showTemplateContent(context, 'answers');
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  void _showTemplateContent(BuildContext context, String type) {
    final content = type == 'questions'
        ? '''Format 1 — Dua seksi (disarankan):

A. Pilihan Ganda

1. Pertanyaan pertama?
   a. Opsi A
   b. Opsi B
   c. Opsi C
   d. Opsi D

B. Uraian

1. Pertanyaan essay pertama?
2. Pertanyaan essay kedua?

---
Format 2 — Satu seksi campuran (auto-detect):

SOAL

1. Pertanyaan pilihan ganda?
   a. Opsi A
   b. Opsi B
   c. Opsi C
   d. Opsi D

2. Pertanyaan essay? (tanpa pilihan = otomatis essay)

---
Catatan: Format lama ---MULTIPLE CHOICE--- dan ---ESSAY---
masih didukung.'''
        : '''Format 1 — Dua seksi:

A. Pilihan Ganda
1. a
2. c
3. b

B. Uraian
1. keyword1, keyword2, keyword3
2. keyword4, keyword5

---
Catatan: Penomoran per seksi dimulai dari 1.
Format lama ---MULTIPLE CHOICE--- dan ---ESSAY--- masih didukung.''';

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title:
            Text('Template ${type == 'questions' ? 'Soal' : 'Kunci Jawaban'}'),
        content: SingleChildScrollView(
          child: SelectableText(
            content,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }
}

class _FilePickerCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final String? fileName;
  final Future<void> Function() onPick;

  const _FilePickerCard({
    required this.title,
    required this.icon,
    required this.fileName,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPick,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(color: Theme.of(context).colorScheme.outline),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                fileName ?? title,
                style: TextStyle(
                  color: fileName != null
                      ? Theme.of(context).colorScheme.onSurface
                      : Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const Icon(Icons.upload_file),
          ],
        ),
      ),
    );
  }
}
