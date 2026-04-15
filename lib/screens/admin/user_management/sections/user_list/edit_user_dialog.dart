// ══════════════════════════════════════════════════════════════
// FILE   : edit_user_dialog.dart
// Fungsi : Dialog form untuk mengedit data user yang sudah ada
// State  : UserManagementState via userManagementProvider
// Methods: updateUser()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../user_management_notifier.dart';

class EditUserDialog extends ConsumerStatefulWidget {
  // Data user yang akan diedit diterima via constructor — ini valid karena
  // data ini adalah "konteks dialog", bukan state yang perlu di-watch
  final Map<String, dynamic> user;

  const EditUserDialog({super.key, required this.user});

  @override
  ConsumerState<EditUserDialog> createState() => _EditUserDialogState();
}

class _EditUserDialogState extends ConsumerState<EditUserDialog> {
  late final TextEditingController _fullNameController;
  late final TextEditingController _phoneController;
  late String _selectedRole;

  @override
  void initState() {
    super.initState();
    // Pre-fill dari data user yang sudah ada
    _fullNameController = TextEditingController(
        text: widget.user['full_name']?.toString() ?? '');
    _phoneController = TextEditingController(
        text: widget.user['phone']?.toString() ?? '');
    _selectedRole = widget.user['role']?.toString() ?? 'Student';
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    final success = await ref.read(userManagementProvider.notifier).updateUser(
      userId: widget.user['id'],
      fullName: _fullNameController.text.trim(),
      role: _selectedRole,
      phone: _phoneController.text.trim(),
    );

    if (success && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Edit User: ${widget.user['full_name']}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _fullNameController,
              decoration: const InputDecoration(
                labelText: 'Nama Lengkap',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _phoneController,
              decoration: const InputDecoration(
                labelText: 'No. Telepon',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _selectedRole,
              decoration: const InputDecoration(
                labelText: 'Role',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'Student', child: Text('Student')),
                DropdownMenuItem(value: 'Teacher', child: Text('Teacher')),
                DropdownMenuItem(value: 'Admin', child: Text('Admin')),
              ],
              onChanged: (value) => _selectedRole = value!,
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
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}