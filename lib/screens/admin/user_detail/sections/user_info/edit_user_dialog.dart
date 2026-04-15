// ══════════════════════════════════════════════════════════════
// FILE   : edit_user_dialog.dart
// Fungsi : Dialog form untuk mengedit data user (nama, telepon, role)
// State  : UserDetailState via userDetailProvider
// Methods: updateUser()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../providers/notification_provider.dart';
import '../../user_detail_notifier.dart';

class EditUserDialog extends ConsumerStatefulWidget {
  final String userId;
  final Map<String, dynamic> userData;

  const EditUserDialog({
    super.key,
    required this.userId,
    required this.userData,
  });

  @override
  ConsumerState<EditUserDialog> createState() => _EditUserDialogState();
}

class _EditUserDialogState extends ConsumerState<EditUserDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late String _selectedRole;
  final List<String> _roles = ['Student', 'Teacher', 'Admin'];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
        text: widget.userData['full_name']?.toString() ?? '');
    _emailController = TextEditingController(
        text: widget.userData['email']?.toString() ?? '');
    _phoneController = TextEditingController(
        text: widget.userData['phone']?.toString() ?? '');
    _selectedRole = widget.userData['role']?.toString() ?? 'Student';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    if (_nameController.text.trim().isEmpty) {
      ref
          .read(notificationProvider.notifier)
          .showError('Nama lengkap tidak boleh kosong');
      return;
    }

    final success = await ref
        .read(userDetailProvider(widget.userId).notifier)
        .updateUser(
          fullName: _nameController.text.trim(),
          phone: _phoneController.text.trim(),
          role: _selectedRole,
        );

    if (success && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit User'),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Nama Lengkap',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.person),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _emailController,
              readOnly: true,
              decoration: const InputDecoration(
                labelText: 'Email (tidak dapat diubah)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.email),
                helperText: 'Email tidak dapat diubah setelah pendaftaran',
              ),
              style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _phoneController,
              decoration: const InputDecoration(
                labelText: 'No. Telepon',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.phone),
              ),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _selectedRole,
              decoration: const InputDecoration(
                labelText: 'Role',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.admin_panel_settings),
              ),
              items: _roles
                  .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                  .toList(),
              onChanged: (v) => _selectedRole = v ?? _selectedRole,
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
