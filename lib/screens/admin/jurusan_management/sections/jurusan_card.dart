// ══════════════════════════════════════════════════════════════
// FILE   : jurusan_card.dart
// Fungsi : Card widget untuk satu jurusan di list
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../jurusan_management_notifier.dart';
import 'add_edit_jurusan_dialog.dart';

class JurusanCard extends ConsumerWidget {
  final Map<String, dynamic> jurusan;

  const JurusanCard({super.key, required this.jurusan});

  List<Map<String, dynamic>> _getSubjects() {
    final rawList = jurusan['jurusan_subjects'] as List? ?? [];
    return rawList
        .map((js) => js['subjects'] as Map<String, dynamic>? ?? {})
        .where((s) => s['name'] != null)
        .toList();
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Hapus Jurusan'),
        content: Text(
          'Hapus "${jurusan['name']}"?\n\n'
          'Kelas yang menggunakan jurusan ini akan kehilangan penjurusannya. '
          'Penugasan guru yang terkait tidak ikut terhapus.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.materialRed,
              foregroundColor: AppTheme.pureWhite,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await ref
          .read(jurusanManagementProvider.notifier)
          .deleteJurusan(jurusan['id'] as String);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subjects = _getSubjects();

    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
      elevation: AppTheme.elevationSm,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    jurusan['name'] as String,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  tooltip: 'Edit',
                  onPressed: () => showDialog(
                    context: context,
                    builder: (_) => AddEditJurusanDialog(jurusan: jurusan),
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.delete_outline,
                      color: AppTheme.materialRed),
                  tooltip: 'Hapus',
                  onPressed: () => _confirmDelete(context, ref),
                ),
              ],
            ),
            if (jurusan['description'] != null &&
                (jurusan['description'] as String).isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                jurusan['description'] as String,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 8),
            if (subjects.isEmpty)
              Text(
                'Belum ada mata pelajaran',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontStyle: FontStyle.italic,
                    ),
              )
            else
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: subjects
                    .map((s) => Chip(
                          label: Text(s['name'] as String),
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                        ))
                    .toList(),
              ),
          ],
        ),
      ),
    );
  }
}
