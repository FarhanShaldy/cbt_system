// ══════════════════════════════════════════════════════════════
// FILE   : register_notifier.dart
// Fungsi : State management dan business logic untuk RegisterScreen
// Provider: registerProvider (autoDispose)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/notification_provider.dart';

// ══════════════════════════════════════════════════════════════
// STATE
// ══════════════════════════════════════════════════════════════

class RegisterState {
  final String name;
  final String email;
  final String password;
  final UserRole selectedRole;
  final bool obscurePassword;
  final bool obscureConfirmPassword;
  final bool isLoading;

  const RegisterState({
    this.name = '',
    this.email = '',
    this.password = '',
    this.selectedRole = UserRole.student,
    this.obscurePassword = true,
    this.obscureConfirmPassword = true,
    this.isLoading = false,
  });

  // Getter: apakah user sudah mengisi minimal satu field (untuk konfirmasi back)
  bool get hasUnsavedData =>
      name.isNotEmpty || email.isNotEmpty || password.isNotEmpty;

  RegisterState copyWith({
    String? name,
    String? email,
    String? password,
    UserRole? selectedRole,
    bool? obscurePassword,
    bool? obscureConfirmPassword,
    bool? isLoading,
  }) {
    return RegisterState(
      name: name ?? this.name,
      email: email ?? this.email,
      password: password ?? this.password,
      selectedRole: selectedRole ?? this.selectedRole,
      obscurePassword: obscurePassword ?? this.obscurePassword,
      obscureConfirmPassword: obscureConfirmPassword ?? this.obscureConfirmPassword,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

// ══════════════════════════════════════════════════════════════
// NOTIFIER
// ══════════════════════════════════════════════════════════════

class RegisterNotifier extends StateNotifier<RegisterState> {
  final Ref _ref;

  RegisterNotifier(this._ref) : super(const RegisterState());

  // ========= GROUP: Form Fields =========

  // Update nama lengkap di state
  // Dipanggil oleh: personal_info_section.dart → TextFormField onChanged
  void updateName(String value) {
    state = state.copyWith(name: value);
  }

  // Update email di state
  // Dipanggil oleh: personal_info_section.dart → TextFormField onChanged
  void updateEmail(String value) {
    state = state.copyWith(email: value);
  }

  // Update password di state — dibutuhkan juga oleh password_section
  // untuk cross-validation konfirmasi password
  // Dipanggil oleh: password_section.dart → TextFormField onChanged
  void updatePassword(String value) {
    state = state.copyWith(password: value);
  }

  // Update role yang dipilih
  // Dipanggil oleh: personal_info_section.dart → DropdownButtonFormField onChanged
  void updateRole(UserRole value) {
    state = state.copyWith(selectedRole: value);
  }

  // Toggle visibilitas password
  // Dipanggil oleh: password_section.dart → suffixIcon onPressed
  void toggleObscurePassword() {
    state = state.copyWith(obscurePassword: !state.obscurePassword);
  }

  // Toggle visibilitas konfirmasi password
  // Dipanggil oleh: password_section.dart → suffixIcon onPressed
  void toggleObscureConfirmPassword() {
    state = state.copyWith(
      obscureConfirmPassword: !state.obscureConfirmPassword,
    );
  }

  // Reset semua field form ke nilai awal
  // Catatan: autoDispose sudah menangani cleanup otomatis saat user keluar halaman.
  // Method ini tersedia untuk reset eksplisit jika diperlukan di masa depan.
  void clearForm() {
    state = const RegisterState();
  }

  // ========= GROUP: Submit =========

  // Validasi bisnis dan kirim registrasi ke Supabase via AuthProvider
  // Dipanggil oleh: register_screen.dart → _handleRegister()
  //                 (setelah formKey.currentState!.validate() = true)
  // Return: true jika berhasil, false jika gagal
  Future<bool> register() async {
    debugPrint('=== [Register] register() dipanggil ===');
    debugPrint('[Register] email: ${state.email}, role: ${state.selectedRole}');
    state = state.copyWith(isLoading: true);
    try {
      final authNotifier = _ref.read(authProviderProvider);
      final success = await authNotifier.signUp(
            email: state.email.trim(),
            password: state.password, // intentionally not trimmed — spaces in passwords are valid
            fullName: state.name.trim(),
            role: state.selectedRole,
          );
      if (!success) {
        // AuthProvider menyimpan pesan error di errorMessage
        final errorMessage =
            authNotifier.errorMessage ?? 'Registrasi gagal';
        _ref.read(notificationProvider.notifier).showError(errorMessage);
      }
      if (success) {
        debugPrint('=== [Register] register() BERHASIL ===');
      } else {
        debugPrint('=== [Register] register() GAGAL (handled) ===');
      }
      return success;
    } catch (e, stackTrace) {
      debugPrint('=== [Register] ERROR di register() ===');
      debugPrint('[Register] Error: $e');
      debugPrint('[Register] StackTrace: $stackTrace');
      _ref.read(notificationProvider.notifier).showError('Registrasi gagal: $e');
      return false;
    } finally {
      if (mounted) state = state.copyWith(isLoading: false);
    }
  }
}

// Provider definition — autoDispose agar state bersih saat user keluar halaman
final registerProvider =
    StateNotifierProvider.autoDispose<RegisterNotifier, RegisterState>(
  (ref) => RegisterNotifier(ref),
);
