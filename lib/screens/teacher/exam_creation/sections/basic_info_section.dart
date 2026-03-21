// ══════════════════════════════════════════════════════════════
// FILE   : basic_info_section.dart
// SECTION: Informasi Dasar
// Fungsi : Form input judul dan deskripsi ujian
// State  : ExamCreationState via examCreationProvider
// Methods: updateTitle(), updateDescription()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../exam_creation_notifier.dart';

class BasicInfoSection extends ConsumerWidget {
  const BasicInfoSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(examCreationProvider.notifier);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Informasi Dasar',
                style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 16),
            // CATATAN trade-off: TextFormField ini menggunakan initialValue (bukan
            // TextEditingController). Artinya jika widget di-rebuild dari nol
            // (misal setelah orientation change), teks yang sudah diketik tidak
            // hilang selama state Notifier masih ada — tapi initialValue hanya
            // dibaca sekali saat widget pertama dibuat.
            // Untuk screen creation (bukan edit), ini adalah trade-off yang acceptable.
            // JANGAN tambahkan TextEditingController di sini tanpa alasan kuat.
            TextFormField(
              decoration: const InputDecoration(
                labelText: 'Judul Ujian',
                border: OutlineInputBorder(),
              ),
              onChanged: notifier.updateTitle,
              validator: (value) =>
                  (value == null || value.trim().isEmpty)
                      ? 'Judul ujian harus diisi'
                      : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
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
