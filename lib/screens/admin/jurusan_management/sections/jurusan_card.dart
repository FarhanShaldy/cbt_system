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
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor:
                      AppTheme.primaryBlue.withValues(alpha: 0.1),
                  child: Icon(Icons.school_outlined,
                      color: AppTheme.primaryBlue),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        jurusan['name'] as String,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      if (jurusan['description'] != null &&
                          (jurusan['description'] as String).isNotEmpty)
                        Text(
                          jurusan['description'] as String,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.materialGreen.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${subjects.length} mapel',
                    style: const TextStyle(
                      color: AppTheme.materialGreen,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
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
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Edit'),
                  onPressed: () => showDialog(
                    context: context,
                    builder: (_) => AddEditJurusanDialog(jurusan: jurusan),
                  ),
                ),
                const SizedBox(width: 4),
                TextButton.icon(
                  icon: Icon(Icons.delete_outline,
                      size: 16, color: AppTheme.materialRed),
                  label: Text('Hapus',
                      style: TextStyle(color: AppTheme.materialRed)),
                  onPressed: () => _confirmDelete(context, ref),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
