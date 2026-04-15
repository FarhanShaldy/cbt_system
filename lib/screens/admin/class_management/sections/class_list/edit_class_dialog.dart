// ══════════════════════════════════════════════════════════════
// FILE   : edit_class_dialog.dart
// DIALOG : Edit Kelas
// Fungsi : Form dialog untuk mengubah data kelas yang sudah ada
// Methods: classManagementProvider.notifier.updateClass()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../class_management_notifier.dart';

class EditClassDialog extends ConsumerStatefulWidget {
  final Map<String, dynamic> cls;

  const EditClassDialog({super.key, required this.cls});

  @override
  ConsumerState<EditClassDialog> createState() => _EditClassDialogState();
}

class _EditClassDialogState extends ConsumerState<EditClassDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _gradeLevelController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.cls['name']?.toString() ?? '');
    _descriptionController =
        TextEditingController(text: widget.cls['description']?.toString() ?? '');
    _gradeLevelController =
        TextEditingController(text: widget.cls['grade_level']?.toString() ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _gradeLevelController.dispose();
    super.dispose();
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

    final success = await ref.read(classManagementProvider.notifier).updateClass(
          classId: widget.cls['id'],
          name: _nameController.text.trim(),
          description: _descriptionController.text.trim(),
          gradeLevel: gradeLevel,
        );

    if (success && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Edit Kelas: ${widget.cls['name']}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Nama Kelas *',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Deskripsi',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _gradeLevelController,
              decoration: const InputDecoration(
                labelText: 'Tingkat Kelas *',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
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
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
