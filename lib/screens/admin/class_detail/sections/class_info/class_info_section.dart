// ══════════════════════════════════════════════════════════════
// FILE   : class_info_section.dart
// SECTION: Informasi Kelas
// Fungsi : Menampilkan detail kelas, tombol Edit, dan tombol Hapus Kelas
// State  : ClassDetailState via classDetailProvider(classId)
// Methods: updateClass() via EditClassDialog, deleteClass() via dialog konfirmasi
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../../theme/app_theme.dart';
import '../../class_detail_notifier.dart';
import 'edit_class_dialog.dart';

class ClassInfoSection extends ConsumerWidget {
  final String classId;

  const ClassInfoSection({super.key, required this.classId});

  String _formatDate(String? dateString) {
    if (dateString == null ||
        dateString.isEmpty ||
        dateString.toLowerCase() == 'null') {
      return 'NULL';
    }
    try {
      final date = DateTime.parse(dateString);
      return '${date.day}/${date.month}/${date.year} '
          '${date.hour.toString().padLeft(2, '0')}:'
          '${date.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return 'Invalid Date';
    }
  }

  Widget _buildInfoRow(BuildContext context, String label, String value) {
    final isEmpty = value.isEmpty || value.toLowerCase() == 'null';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const Text(': '),
          Expanded(
            child: Text(
              isEmpty ? 'NULL' : value,
              style: TextStyle(
                color: isEmpty
                    ? Theme.of(context).colorScheme.onSurfaceVariant
                    : Theme.of(context).colorScheme.onSurface,
                fontStyle: isEmpty ? FontStyle.italic : FontStyle.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref,
      Map<String, dynamic> classData, int studentCount) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Kelas'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
                'Apakah Anda yakin ingin menghapus kelas "${classData['name'] ?? 'NULL'}"?'),
            if (studentCount > 0)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  '⚠️ Peringatan: Kelas ini memiliki $studentCount siswa. '
                  'Siswa harus dipindahkan terlebih dahulu.',
                  style: TextStyle(
                    color: Theme.of(ctx).colorScheme.error,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final success =
          await ref.read(classDetailProvider(classId).notifier).deleteClass();
      if (success && context.mounted) {
        context.go('/admin/classes');
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(classDetailProvider(classId));
    final classData = state.classData;

    if (classData == null) {
      return Card(
        elevation: AppTheme.elevationSm,
        color: Theme.of(context).colorScheme.surfaceContainer,
        child: const Padding(
          padding: EdgeInsets.all(AppTheme.spacingMd),
          child: Text('Data kelas tidak ditemukan'),
        ),
      );
    }

    return Column(
      children: [
        // ── Kartu Informasi Kelas ──
        Card(
          elevation: AppTheme.elevationSm,
          color: Theme.of(context).colorScheme.surfaceContainer,
          child: Padding(
            padding: const EdgeInsets.all(AppTheme.spacingMd),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Informasi Kelas',
                      style:
                          Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                                color:
                                    Theme.of(context).colorScheme.onSurface,
                              ),
                    ),
                    ElevatedButton.icon(
                      onPressed: () => showDialog(
                        context: context,
                        builder: (_) => EditClassDialog(
                          classId: classId,
                          classData: classData,
                        ),
                      ),
                      icon: const Icon(Icons.edit),
                      label: const Text('Edit Kelas'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            Theme.of(context).colorScheme.primary,
                        foregroundColor:
                            Theme.of(context).colorScheme.onPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppTheme.spacingMd),
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: AppTheme.materialGreen,
                      radius: 30,
                      child: Text(
                        classData['grade_level']?.toString() ?? '?',
                        style: const TextStyle(
                          color: AppTheme.pureWhite,
                          fontWeight: FontWeight.bold,
                          fontSize: 20,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            classData['name'] ?? 'NULL',
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          if (classData['description']
                                  ?.toString()
                                  .isNotEmpty ==
                              true)
                            Text(
                              classData['description'].toString(),
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildInfoRow(
                    context, 'Class ID', classData['id']?.toString() ?? 'NULL'),
                _buildInfoRow(
                    context, 'Nama Kelas', classData['name']?.toString() ?? 'NULL'),
                _buildInfoRow(context, 'Tingkat Kelas',
                    classData['grade_level']?.toString() ?? 'NULL'),
                _buildInfoRow(context, 'Deskripsi',
                    classData['description']?.toString() ?? 'NULL'),
                _buildInfoRow(context, 'Jumlah Siswa',
                    state.students.length.toString()),
                _buildInfoRow(context, 'Dibuat',
                    _formatDate(classData['created_at']?.toString())),
                _buildInfoRow(context, 'Diperbarui',
                    _formatDate(classData['updated_at']?.toString())),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppTheme.spacingLg),

        // ── Tombol Hapus Kelas ──
        ElevatedButton.icon(
          onPressed: () =>
              _confirmDelete(context, ref, classData, state.students.length),
          icon: const Icon(Icons.delete),
          label: const Text('Hapus Kelas'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
            foregroundColor: Theme.of(context).colorScheme.onError,
            minimumSize: const Size(double.infinity, 48),
          ),
        ),
      ],
    );
  }
}
