// ══════════════════════════════════════════════════════════════
// FILE   : add_class_dialog.dart
// DIALOG : Tambah Kelas Baru
// Fungsi : Form dialog untuk membuat kelas baru
// Methods: classManagementProvider.notifier.createClass()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../class_management_notifier.dart';

class AddClassDialog extends ConsumerStatefulWidget {
  const AddClassDialog({super.key});

  @override
  ConsumerState<AddClassDialog> createState() => _AddClassDialogState();
}

class _AddClassDialogState extends ConsumerState<AddClassDialog> {
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _gradeLevelController = TextEditingController();

  String? _selectedJurusanId;

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _gradeLevelController.dispose();
    super.dispose();
  }

  Widget _buildSubjectPreview(
      List<Map<String, dynamic>> jurusanList, String jurusanId) {
    final jurusan =
        jurusanList.firstWhere((j) => j['id'] == jurusanId, orElse: () => {});
    final rawSubjects = jurusan['jurusan_subjects'] as List? ?? [];
    final subjects = rawSubjects
        .map((js) => js['subjects']?['name'] as String?)
        .whereType<String>()
        .toList();
    if (subjects.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: subjects
          .map((name) => Chip(
                label: Text(name, style: const TextStyle(fontSize: 11)),
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ))
          .toList(),
    );
  }

  Future<void> _submit() async {
    if (_nameController.text.trim().isEmpty ||
        _gradeLevelController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nama kelas dan tingkat kelas wajib diisi')),
      );
      return;
    }

    final gradeLevel = int.tryParse(_gradeLevelController.text.trim());
    if (gradeLevel == null || gradeLevel < 1 || gradeLevel > 13) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tingkat kelas harus angka antara 1-13')),
      );
      return;
    }

    final success = await ref.read(classManagementProvider.notifier).createClass(
          name: _nameController.text.trim(),
          description: _descriptionController.text.trim(),
          gradeLevel: gradeLevel,
          jurusanId: _selectedJurusanId,
        );

    if (success && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tambah Kelas Baru'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Nama Kelas *',
                border: OutlineInputBorder(),
                hintText: 'Contoh: 10A, 11B, 12C',
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Deskripsi',
                border: OutlineInputBorder(),
                hintText: 'Deskripsi kelas (opsional)',
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _gradeLevelController,
              decoration: const InputDecoration(
                labelText: 'Tingkat Kelas *',
                border: OutlineInputBorder(),
                hintText: 'Contoh: 10, 11, 12',
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 16),
            Consumer(
              builder: (context, ref, _) {
                final jurusanList =
                    ref.watch(classManagementProvider).allJurusan;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DropdownButtonFormField<String?>(
                      initialValue: _selectedJurusanId,
                      decoration: const InputDecoration(
                        labelText: 'Jurusan',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('-- Tanpa Jurusan --'),
                        ),
                        ...jurusanList.map(
                          (j) => DropdownMenuItem<String?>(
                            value: j['id'] as String,
                            child: Text(j['name'] as String),
                          ),
                        ),
                      ],
                      onChanged: (v) => setState(() => _selectedJurusanId = v),
                    ),
                    if (_selectedJurusanId != null) ...[
                      const SizedBox(height: 8),
                      _buildSubjectPreview(jurusanList, _selectedJurusanId!),
                    ],
                  ],
                );
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: _submit,
          child: const Text('Tambah'),
        ),
      ],
    );
  }
}
