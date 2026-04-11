// ══════════════════════════════════════════════════════════════
// FILE   : login_notifier.dart
// Fungsi : State management dan business logic untuk LoginScreen
// Provider: loginProvider (autoDispose)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/notification_provider.dart';

// ══════════════════════════════════════════════════════════════
// STATE
// ══════════════════════════════════════════════════════════════

class LoginState {
  final String email;
  final String password;
  final bool obscurePassword;
  final bool isLoading;

  const LoginState({
    this.email = '',
    this.password = '',
    this.obscurePassword = true,
    this.isLoading = false,
  });

  LoginState copyWith({
    String? email,
    String? password,
    bool? obscurePassword,
    bool? isLoading,
  }) {
    return LoginState(
      email: email ?? this.email,
      password: password ?? this.password,
      obscurePassword: obscurePassword ?? this.obscurePassword,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

// ══════════════════════════════════════════════════════════════
// NOTIFIER
// ══════════════════════════════════════════════════════════════

class LoginNotifier extends StateNotifier<LoginState> {
  final Ref _ref;

  LoginNotifier(this._ref) : super(const LoginState());

  // ========= GROUP: Form Fields =========

  // Update email di state
  // Dipanggil oleh: login_form_section.dart → TextFormField onChanged
  void updateEmail(String value) {
    state = state.copyWith(email: value);
  }

  // Update password di state
  // Dipanggil oleh: login_form_section.dart → TextFormField onChanged
  void updatePassword(String value) {
    state = state.copyWith(password: value);
  }

  // Toggle visibilitas password
  // Dipanggil oleh: login_form_section.dart → suffixIcon onPressed
  void toggleObscurePassword() {
    state = state.copyWith(obscurePassword: !state.obscurePassword);
  }

  // Set email dan password dengan nilai akun demo
  // Dipanggil oleh: login_screen.dart → ActionChip.onPressed
  void fillDemoAccount(String email) {
    state = state.copyWith(email: email, password: 'test123');
  }

  // ========= GROUP: Submit =========

  // Login dengan email dan password dari state
  // Dipanggil oleh: login_screen.dart → _handleLogin() (setelah form valid)
  // Return: true jika berhasil, false jika gagal
  Future<bool> signIn() async {
    debugPrint('=== [Login] signIn() dipanggil ===');
    debugPrint('[Login] email: ${state.email}');
    state = state.copyWith(isLoading: true);
    try {
      final authNotifier = _ref.read(authProviderProvider);
      final success = await authNotifier.signIn(
        email: state.email.trim(),
        password: state.password,
      );
      if (!success) {
        final errorMessage = authNotifier.errorMessage ?? 'Login gagal';
        _ref.read(notificationProvider.notifier).showError(
          'Login Gagal! $errorMessage',
        );
        debugPrint('=== [Login] signIn() GAGAL (handled) ===');
      } else {
        debugPrint('=== [Login] signIn() BERHASIL ===');
      }
      return success;
    } catch (e, stackTrace) {
      debugPrint('=== [Login] ERROR di signIn() ===');
      debugPrint('[Login] Error: $e');
      debugPrint('[Login] StackTrace: $stackTrace');
      _ref.read(notificationProvider.notifier).showError('Login gagal: $e');
      return false;
    } finally {
      if (mounted) state = state.copyWith(isLoading: false);
    }
  }

  // ========= GROUP: Reset Password =========

  // Kirim email reset password
  // Dipanggil oleh: forgot_password_dialog.dart → button onPressed
  // Return: true jika berhasil, false jika gagal
  Future<bool> resetPassword(String email) async {
    debugPrint('=== [Login] resetPassword() dipanggil ===');
    try {
      final authNotifier = _ref.read(authProviderProvider);
      final success = await authNotifier.resetPassword(email);
      if (success) {
        debugPrint('=== [Login] resetPassword() BERHASIL ===');
      } else {
        final errorMessage =
            authNotifier.errorMessage ?? 'Gagal mengirim email reset';
        _ref.read(notificationProvider.notifier).showError(errorMessage);
        debugPrint('=== [Login] resetPassword() GAGAL (handled) ===');
      }
      return success;
    } catch (e, stackTrace) {
      debugPrint('=== [Login] ERROR di resetPassword() ===');
      debugPrint('[Login] Error: $e');
      debugPrint('[Login] StackTrace: $stackTrace');
      _ref
          .read(notificationProvider.notifier)
          .showError('Gagal mengirim email reset: $e');
      return false;
    }
  }
}

// Provider definition — autoDispose agar state bersih saat user keluar halaman
final loginProvider =
    StateNotifierProvider.autoDispose<LoginNotifier, LoginState>(
  (ref) => LoginNotifier(ref),
);
