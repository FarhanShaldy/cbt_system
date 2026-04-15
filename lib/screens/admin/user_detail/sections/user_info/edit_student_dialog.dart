// ══════════════════════════════════════════════════════════════
// FILE   : edit_student_dialog.dart
// Fungsi : Dialog form untuk mengedit profil siswa (kelas)
// State  : UserDetailState via userDetailProvider
// Methods: updateStudent()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../../providers/notification_provider.dart';
import '../../user_detail_notifier.dart';

class EditStudentDialog extends ConsumerStatefulWidget {
  final String userId;
  final Map<String, dynamic> studentData;

  const EditStudentDialog({
    super.key,
    required this.userId,
    required this.studentData,
  });

  @override
  ConsumerState<EditStudentDialog> createState() => _EditStudentDialogState();
}

class _EditStudentDialogState extends ConsumerState<EditStudentDialog> {
  late final TextEditingController _studentNumberController;
  String? _selectedClassId;
  List<Map<String, dynamic>> _classes = [];

  @override
  void initState() {
    super.initState();
    _studentNumberController = TextEditingController(
      text: widget.studentData['student_number']?.toString() ?? '',
    );
    _selectedClassId = widget.studentData['class_id']?.toString();
    _loadClasses();
  }

  @override
  void dispose() {
    _studentNumberController.dispose();
    super.dispose();
  }

  // setState di sini OK — ini state internal dialog untuk list kelas
  Future<void> _loadClasses() async {
    try {
      final result = await Supabase.instance.client
          .from('classes')
          .select('id, name, grade_level')
          .order('grade_level', ascending: true)
          .order('name', ascending: true);
      if (mounted) {
        setState(() {
          _classes = List<Map<String, dynamic>>.from(result);
        });
      }
    } catch (e) {
      debugPrint('[EditStudentDialog] ERROR loadClasses: $e');
    }
  }

  Future<void> _handleSubmit() async {
    if (_selectedClassId == null) {
      ref
          .read(notificationProvider.notifier)
          .showError('Kelas harus dipilih');
      return;
    }

    final success = await ref
        .read(userDetailProvider(widget.userId).notifier)
        .updateStudent(classId: _selectedClassId!);

    if (success && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit Profil Siswa'),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _studentNumberController,
              readOnly: true,
              decoration: const InputDecoration(
                labelText: 'Nomor Induk Siswa',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.numbers),
                helperText: 'Nomor induk tidak dapat diubah',
              ),
              style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _selectedClassId,
              decoration: const InputDecoration(
                labelText: 'Kelas',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.class_outlined),
              ),
              items: _classes
                  .map((c) => DropdownMenuItem(
                        value: c['id'].toString(),
                        child: Text(c['name'].toString()),
                      ))
                  .toList(),
              onChanged: (v) => setState(() => _selectedClassId = v),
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
          onPressed: _handleSubmit,
          style: ElevatedButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.primary,
            foregroundColor: Theme.of(context).colorScheme.onPrimary,
          ),
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
