// ══════════════════════════════════════════════════════════════
// FILE   : create_student_profile_dialog.dart
// Fungsi : Dialog form untuk membuat profil siswa baru
// State  : UserDetailState via userDetailProvider
// Methods: loadClasses(), generateStudentNumber(), createStudentProfile()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../user_detail_notifier.dart';

class CreateStudentProfileDialog extends ConsumerStatefulWidget {
  final String userId;

  const CreateStudentProfileDialog({super.key, required this.userId});

  @override
  ConsumerState<CreateStudentProfileDialog> createState() =>
      _CreateStudentProfileDialogState();
}

class _CreateStudentProfileDialogState
    extends ConsumerState<CreateStudentProfileDialog> {
  late final TextEditingController _studentNumberController;
  String? _selectedClassId;

  @override
  void initState() {
    super.initState();
    final notifier =
        ref.read(userDetailProvider(widget.userId).notifier);
    _studentNumberController =
        TextEditingController(text: notifier.generateStudentNumber());
    // Load daftar kelas ke state Notifier
    notifier.loadClasses();
  }

  @override
  void dispose() {
    _studentNumberController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    if (_studentNumberController.text.trim().isEmpty ||
        _selectedClassId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nomor induk dan kelas wajib diisi'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final success = await ref
        .read(userDetailProvider(widget.userId).notifier)
        .createStudentProfile(
          studentNumber: _studentNumberController.text.trim(),
          classId: _selectedClassId!,
        );

    if (success && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(userDetailProvider(widget.userId));

    return AlertDialog(
      title: const Text('Buat Profil Siswa'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _studentNumberController,
                    readOnly: true,
                    decoration: const InputDecoration(
                      labelText: 'Nomor Induk Siswa',
                      border: OutlineInputBorder(),
                      hintText: 'STD1234567',
                      suffixIcon: Icon(Icons.auto_awesome),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: () {
                    _studentNumberController.text = ref
                        .read(userDetailProvider(widget.userId).notifier)
                        .generateStudentNumber();
                  },
                  icon: const Icon(Icons.refresh),
                  tooltip: 'Generate Ulang',
                  style: IconButton.styleFrom(
                    backgroundColor:
                        Theme.of(context).colorScheme.primary,
                    foregroundColor:
                        Theme.of(context).colorScheme.onPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              decoration: const InputDecoration(
                labelText: 'Pilih Kelas',
                border: OutlineInputBorder(),
              ),
              hint: const Text('Pilih kelas'),
              items: state.classes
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
          child: const Text('Buat'),
        ),
      ],
    );
  }
}
