// ══════════════════════════════════════════════════════════════
// FILE   : register_screen.dart
// Fungsi : Entry point halaman Registrasi
//          Hanya berisi Scaffold, Form, susunan section,
//          submit button, dan login link
// Provider: registerProvider
// Note   : formKey dideklarasikan di sini karena merupakan
//          infrastruktur UI, bukan business state
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../theme/app_theme.dart';
import '../../../providers/notification_provider.dart';
import 'register_notifier.dart';
import 'sections/personal_info_section.dart';
import 'sections/password_section.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  // formKey di sini karena milik UI, bukan state Notifier
  final _formKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = ref.watch(registerProvider);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppTheme.spacingLg),
              child: Form(
                key: _formKey,
                child: Card(
                  elevation: AppTheme.elevationSm,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(AppTheme.spacingLg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Daftar Akun',
                          style: theme.textTheme.headlineMedium?.copyWith(
                            color: theme.colorScheme.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                          textAlign: TextAlign.center,
                        ),

                        const SizedBox(height: AppTheme.spacingXl),

                        const PersonalInfoSection(),

                        const SizedBox(height: AppTheme.spacingMd),

                        const PasswordSection(),

                        const SizedBox(height: AppTheme.spacingXl),

                        // Submit button — tetap di screen sesuai blueprint rule 1
                        ElevatedButton(
                          onPressed: state.isLoading ? null : _handleRegister,
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            backgroundColor: theme.colorScheme.primary,
                            foregroundColor: theme.colorScheme.onPrimary,
                          ),
                          child: state.isLoading
                              ? SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      theme.colorScheme.onPrimary,
                                    ),
                                  ),
                                )
                              : const Text(
                                  'Daftar',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                        ),

                        const SizedBox(height: AppTheme.spacingLg),

                        // Link ke halaman login
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Sudah punya akun? ',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            TextButton(
                              onPressed: state.isLoading
                                  ? null
                                  : () => context.go('/auth/login'),
                              style: TextButton.styleFrom(
                                padding: EdgeInsets.zero,
                                minimumSize: const Size(0, 0),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: Text(
                                'Masuk',
                                style: TextStyle(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Validasi form dulu, lalu serahkan ke Notifier
  // Dipanggil oleh: submit button onPressed
  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) return;
    final success = await ref.read(registerProvider.notifier).register();
    if (success && mounted) {
      ref.read(notificationProvider.notifier).showSuccess(
        'Registrasi berhasil! Silakan cek email untuk verifikasi.',
      );
      context.go('/auth/login');
    }
  }

  // Cek apakah user sudah mengisi form sebelum kembali
  // Dipanggil oleh: PopScope onPopInvokedWithResult
  void _handleBack() {
    final hasData = ref.read(registerProvider).hasUnsavedData;

    if (!hasData) {
      context.pop();
      return;
    }

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Keluar halaman?'),
        content: const Text('Data yang sudah diisi tidak akan tersimpan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Lanjut Isi'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context); // tutup dialog
              context.pop();          // kembali ke halaman sebelumnya
            },
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
  }
}
