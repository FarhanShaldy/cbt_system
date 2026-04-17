// ══════════════════════════════════════════════════════════════
// FILE   : settings_section.dart
// SECTION: Pengaturan
// Fungsi : Toggle acak soal dan tampilkan hasil langsung
// State  : ExamEditState via adminExamEditProvider(examId)
// Methods: updateRandomizeQuestions(), updateShowResultsImmediately()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../exam_edit_notifier.dart';

class SettingsSection extends ConsumerWidget {
  final String examId;
  const SettingsSection({super.key, required this.examId});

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
            Text('Pengaturan',
                style: Theme.of(context).textTheme.headlineSmall),
            SwitchListTile(
              title: const Text('Acak Soal'),
              subtitle: const Text('Mengacak urutan soal secara acak'),
              value: state.randomizeQuestions,
              onChanged: notifier.updateRandomizeQuestions,
            ),
            SwitchListTile(
              title: const Text('Tampilkan Hasil Langsung'),
              subtitle: const Text('Siswa bisa melihat hasil setelah selesai'),
              value: state.showResultsImmediately,
              onChanged: notifier.updateShowResultsImmediately,
            ),
            SwitchListTile(
              secondary: const Icon(Icons.shield_outlined),
              title: const Text('Guard Mode'),
              subtitle: const Text(
                'Aktifkan keamanan anti-kecurangan. Siswa tidak dapat keluar dari layar ujian.',
              ),
              value: state.guardMode,
              onChanged: (_) => notifier.toggleGuardMode(),
            ),
          ],
        ),
      ),
    );
  }
}
