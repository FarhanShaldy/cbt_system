// ══════════════════════════════════════════════════════════════
// FILE   : basic_info_section.dart
// SECTION: Informasi Dasar
// Fungsi : Form input judul dan deskripsi ujian (pre-populated dari state)
// State  : ExamEditState via adminExamEditProvider(examId)
// Methods: updateTitle(), updateDescription()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../exam_edit_notifier.dart';

class BasicInfoSection extends ConsumerWidget {
  final String examId;
  const BasicInfoSection({super.key, required this.examId});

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
            Text('Informasi Dasar',
                style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 16),
            // initialValue hanya dibaca sekali saat widget pertama dibuat.
            // Section ini hanya di-mount setelah isLoading == false,
            // sehingga state.title sudah berisi data dari DB.
            TextFormField(
              initialValue: state.title,
              decoration: const InputDecoration(
                labelText: 'Judul Ujian',
                border: OutlineInputBorder(),
              ),
              onChanged: notifier.updateTitle,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Judul ujian harus diisi' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              initialValue: state.description,
              decoration: const InputDecoration(
                labelText: 'Deskripsi (Opsional)',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
              onChanged: notifier.updateDescription,
            ),
          ],
        ),
      ),
    );
  }
}
