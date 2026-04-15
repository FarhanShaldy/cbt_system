// ══════════════════════════════════════════════════════════════
// FILE   : edit_class_dialog.dart
// DIALOG : Edit Kelas
// Fungsi : Form dialog untuk mengubah data kelas
// Methods: classDetailProvider(classId).notifier.updateClass()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../class_detail_notifier.dart';

class EditClassDialog extends ConsumerStatefulWidget {
  final String classId;
  final Map<String, dynamic> classData;

  const EditClassDialog({
    super.key,
    required this.classId,
    required this.classData,
  });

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
    _nameController =
        TextEditingController(text: widget.classData['name']?.toString() ?? '');
    _descriptionController = TextEditingController(
        text: widget.classData['description']?.toString() ?? '');
    _gradeLevelController = TextEditingController(
        text: widget.classData['grade_level']?.toString() ?? '');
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
        const SnackBar(
            content: Text('Nama kelas dan tingkat kelas wajib diisi')),
      );
      return;
    }

    final gradeLevel = int.tryParse(_gradeLevelController.text.trim());
    if (gradeLevel == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tingkat kelas harus berupa angka')),
      );
      return;
    }

    final success =
        await ref.read(classDetailProvider(widget.classId).notifier).updateClass(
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
      title: const Text('Edit Kelas'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Nama Kelas',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _gradeLevelController,
              decoration: const InputDecoration(
                labelText: 'Tingkat Kelas',
                border: OutlineInputBorder(),
                hintText: 'Contoh: 10, 11, 12',
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Deskripsi Kelas',
                border: OutlineInputBorder(),
                hintText: 'Deskripsi kelas (opsional)',
              ),
              maxLines: 3,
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
