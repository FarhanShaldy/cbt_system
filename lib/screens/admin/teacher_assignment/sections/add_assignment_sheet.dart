// ══════════════════════════════════════════════════════════════
// FILE   : add_assignment_sheet.dart
// Fungsi : Bottom sheet tambah penugasan baru
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../teacher_assignment_notifier.dart';

class AddAssignmentSheet extends ConsumerStatefulWidget {
  // preFilledTeacherId: set ketika dibuka dari tombol "Tambah" di edit sheet
  final String? preFilledTeacherId;

  const AddAssignmentSheet({super.key, this.preFilledTeacherId});

  @override
  ConsumerState<AddAssignmentSheet> createState() =>
      _AddAssignmentSheetState();
}

class _AddAssignmentSheetState extends ConsumerState<AddAssignmentSheet> {
  String? _selectedTeacherId;
  String? _selectedClassId;
  List<Map<String, dynamic>> _availableSubjects = [];
  Set<String> _selectedSubjectIds = {};
  bool _loadingSubjects = false;

  @override
  void initState() {
    super.initState();
    if (widget.preFilledTeacherId != null) {
      _selectedTeacherId = widget.preFilledTeacherId;
    }
  }

  Future<void> _onClassChanged(String? classId) async {
    setState(() {
      _selectedClassId = classId;
      _availableSubjects = [];
      _selectedSubjectIds = {};
      _loadingSubjects = classId != null;
    });
    if (classId == null) return;

    final subjects = await ref
        .read(teacherAssignmentProvider.notifier)
        .getSubjectsForClass(classId);
    if (mounted) {
      setState(() {
        _availableSubjects = subjects;
        _loadingSubjects = false;
      });
    }
  }

  Future<void> _submit() async {
    if (_selectedTeacherId == null ||
        _selectedClassId == null ||
        _selectedSubjectIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Pilih guru, kelas, dan minimal 1 mata pelajaran'),
        ),
      );
      return;
    }

    final success = await ref
        .read(teacherAssignmentProvider.notifier)
        .addAssignments(
          teacherId: _selectedTeacherId!,
          classId: _selectedClassId!,
          subjectIds: _selectedSubjectIds.toList(),
        );

    if (success && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(teacherAssignmentProvider);

    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 16, 16, MediaQuery.of(context).viewInsets.bottom + 16),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tambah Penugasan',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),

            // 1. Pilih Guru
            DropdownButtonFormField<String>(
              initialValue: _selectedTeacherId,
              decoration: const InputDecoration(
                labelText: 'Pilih Guru *',
                border: OutlineInputBorder(),
              ),
              items: state.allTeachers
                  .map((t) => DropdownMenuItem<String>(
                        value: (t['id'] as String?) ?? '',
                        child: Text((t['full_name'] as String?) ?? '(tanpa nama)'),
                      ))
                  .toList(),
              onChanged: widget.preFilledTeacherId != null
                  ? null // locked jika pre-filled
                  : (v) => setState(() {
                        _selectedTeacherId = v;
                        _selectedClassId = null;
                        _availableSubjects = [];
                        _selectedSubjectIds = {};
                      }),
            ),
            const SizedBox(height: 16),

            // 2. Pilih Kelas
            DropdownButtonFormField<String>(
              initialValue: _selectedClassId,
              decoration: const InputDecoration(
                labelText: 'Pilih Kelas *',
                border: OutlineInputBorder(),
              ),
              items: state.allClasses
                  .map((c) => DropdownMenuItem<String>(
                        value: (c['id'] as String?) ?? '',
                        child: Row(
                          children: [
                            Text(
                                '${c['grade_level']} ${c['name']}'),
                            if (c['jurusan'] != null) ...[
                              const SizedBox(width: 8),
                              Chip(
                                label: Text(
                                    (c['jurusan'] as Map?)?['name'] as String? ?? '',
                                    style: const TextStyle(
                                        fontSize: 10)),
                                visualDensity: VisualDensity.compact,
                                padding: EdgeInsets.zero,
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                              ),
                            ],
                          ],
                        ),
                      ))
                  .toList(),
              onChanged: _selectedTeacherId == null
                  ? null
                  : _onClassChanged,
            ),
            const SizedBox(height: 16),

            // 3. Pilih Mata Pelajaran (multi-select)
            Text('Mata Pelajaran *',
                style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            if (_loadingSubjects)
              const Center(
                  child: Padding(
                padding: EdgeInsets.all(8),
                child: CircularProgressIndicator(),
              ))
            else if (_selectedClassId == null)
              Text('Pilih kelas terlebih dahulu',
                  style: Theme.of(context).textTheme.bodySmall)
            else if (_availableSubjects.isEmpty)
              Text('Tidak ada mata pelajaran tersedia',
                  style: Theme.of(context).textTheme.bodySmall)
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 200),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _availableSubjects.length,
                  itemBuilder: (_, i) {
                    final s = _availableSubjects[i];
                    final id = (s['id'] as String?) ?? '';
                    return CheckboxListTile(
                      dense: true,
                      title: Text((s['name'] as String?) ?? ''),
                      value: _selectedSubjectIds.contains(id),
                      onChanged: (checked) => setState(() {
                        if (checked == true) {
                          _selectedSubjectIds.add(id);
                        } else {
                          _selectedSubjectIds.remove(id);
                        }
                      }),
                    );
                  },
                ),
              ),

            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _submit,
                child: const Text('Tambah Penugasan'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
