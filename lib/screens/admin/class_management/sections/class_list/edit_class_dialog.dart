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

  String? _selectedJurusanId;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.cls['name']?.toString() ?? '');
    _descriptionController =
        TextEditingController(text: widget.cls['description']?.toString() ?? '');
    _gradeLevelController =
        TextEditingController(text: widget.cls['grade_level']?.toString() ?? '');
    _selectedJurusanId = widget.cls['jurusan_id'] as String?;
  }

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

    final success = await ref.read(classManagementProvider.notifier).updateClass(
          classId: widget.cls['id'],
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
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
