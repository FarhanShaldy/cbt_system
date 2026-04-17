// ══════════════════════════════════════════════════════════════
// FILE   : add_edit_jurusan_dialog.dart
// DIALOG : Tambah / Edit Jurusan
// Fungsi : Form dengan nama, deskripsi, multi-select mata pelajaran
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../jurusan_management_notifier.dart';

class AddEditJurusanDialog extends ConsumerStatefulWidget {
  // null = mode tambah, non-null = mode edit
  final Map<String, dynamic>? jurusan;

  const AddEditJurusanDialog({super.key, this.jurusan});

  @override
  ConsumerState<AddEditJurusanDialog> createState() =>
      _AddEditJurusanDialogState();
}

class _AddEditJurusanDialogState extends ConsumerState<AddEditJurusanDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  final TextEditingController _subjectSearchController =
      TextEditingController();

  late Set<String> _selectedSubjectIds;
  String _subjectSearchQuery = '';

  bool get _isEdit => widget.jurusan != null;

  @override
  void initState() {
    super.initState();
    _nameController =
        TextEditingController(text: widget.jurusan?['name'] ?? '');
    _descriptionController =
        TextEditingController(text: widget.jurusan?['description'] ?? '');

    // Pre-fill selected subjects dari jurusan yang di-edit
    if (_isEdit) {
      final rawSubjects =
          widget.jurusan!['jurusan_subjects'] as List? ?? [];
      _selectedSubjectIds = rawSubjects
          .map((js) => js['subject_id'] as String)
          .toSet();
    } else {
      _selectedSubjectIds = {};
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _subjectSearchController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nama jurusan wajib diisi')),
      );
      return;
    }
    if (_selectedSubjectIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih minimal 1 mata pelajaran')),
      );
      return;
    }

    final notifier = ref.read(jurusanManagementProvider.notifier);
    bool success;

    if (_isEdit) {
      success = await notifier.updateJurusan(
        jurusanId: widget.jurusan!['id'] as String,
        name: name,
        description: _descriptionController.text.trim(),
        subjectIds: _selectedSubjectIds.toList(),
      );
    } else {
      success = await notifier.createJurusan(
        name: name,
        description: _descriptionController.text.trim(),
        subjectIds: _selectedSubjectIds.toList(),
      );
    }

    if (success && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final allSubjects =
        ref.watch(jurusanManagementProvider).allSubjects;
    final filteredSubjects = _subjectSearchQuery.isEmpty
        ? allSubjects
        : allSubjects
            .where((s) => s['name']
                .toString()
                .toLowerCase()
                .contains(_subjectSearchQuery.toLowerCase()))
            .toList();

    return AlertDialog(
      title: Text(_isEdit ? 'Edit Jurusan' : 'Tambah Jurusan'),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Nama Jurusan *',
                  border: OutlineInputBorder(),
                  hintText: 'Contoh: IPA, IPS, Teknik Informatika',
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi',
                  border: OutlineInputBorder(),
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 16),
              Text(
                'Mata Pelajaran *',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _subjectSearchController,
                decoration: const InputDecoration(
                  hintText: 'Cari mata pelajaran...',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onChanged: (v) =>
                    setState(() => _subjectSearchQuery = v),
              ),
              const SizedBox(height: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 240),
                child: filteredSubjects.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('Tidak ada mata pelajaran ditemukan'),
                      )
                    : ListView.builder(
                        shrinkWrap: true,
                        itemCount: filteredSubjects.length,
                        itemBuilder: (context, i) {
                          final subject = filteredSubjects[i];
                          final id = subject['id'] as String;
                          return CheckboxListTile(
                            dense: true,
                            title: Text(subject['name'] as String),
                            value: _selectedSubjectIds.contains(id),
                            onChanged: (checked) {
                              setState(() {
                                if (checked == true) {
                                  _selectedSubjectIds.add(id);
                                } else {
                                  _selectedSubjectIds.remove(id);
                                }
                              });
                            },
                          );
                        },
                      ),
              ),
              if (_selectedSubjectIds.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  '${_selectedSubjectIds.length} mata pelajaran dipilih',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: _submit,
          child: Text(_isEdit ? 'Simpan' : 'Tambah'),
        ),
      ],
    );
  }
}
