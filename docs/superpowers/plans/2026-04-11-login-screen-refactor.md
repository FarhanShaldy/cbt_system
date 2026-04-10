# LoginScreen Refactor Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Refactor `lib/screens/auth/login_screen.dart` (440 baris, monolitik) ke struktur folder `lib/screens/auth/login/` mengikuti screen refactoring blueprint.

**Architecture:** LoginNotifier mengelola semua state (email, password, obscurePassword, isLoading) dan business logic (signIn, resetPassword, fillDemoAccount). Screen hanya berisi Scaffold, Form, tombol submit, dan susunan section. Section widgets baca/tulis state langsung via `ref.watch/read(loginProvider)` tanpa prop drilling.

**Tech Stack:** Flutter, Riverpod (StateNotifierProvider.autoDispose), go_router

---

## File Map

| Aksi | Path | Tanggung Jawab |
|---|---|---|
| Create | `lib/screens/auth/login/login_notifier.dart` | LoginState + LoginNotifier + loginProvider |
| Create | `lib/screens/auth/login/sections/login_header_section.dart` | Logo card (icon + title + subtitle) |
| Create | `lib/screens/auth/login/sections/login_form_section.dart` | Email field + password field + forgot link |
| Create | `lib/screens/auth/login/sections/forgot_password_dialog.dart` | showForgotPasswordDialog() |
| Create | `lib/screens/auth/login/login_screen.dart` | Scaffold + Form + submit button + demo accounts + register link + demo info |
| Modify | `lib/app_router.dart` baris 6 + 128 | Ganti import + builder ke file baru |
| Delete | `lib/screens/auth/login_screen.dart` | File lama dihapus setelah router diupdate |

---

## Task 1: Buat `login_notifier.dart`

**Files:**
- Create: `lib/screens/auth/login/login_notifier.dart`

- [ ] **Step 1: Buat folder dan file notifier**

```bash
mkdir -p lib/screens/auth/login/sections
```

Buat file `lib/screens/auth/login/login_notifier.dart` dengan isi:

```dart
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
```

- [ ] **Step 2: Verifikasi dart analyze**

```bash
dart analyze lib/screens/auth/login/login_notifier.dart
```

Expected: tidak ada error atau warning baru.

- [ ] **Step 3: Commit**

```bash
git add lib/screens/auth/login/login_notifier.dart
git commit -m "feat: add LoginNotifier and LoginState for login screen refactor"
```

---

## Task 2: Buat `login_header_section.dart`

**Files:**
- Create: `lib/screens/auth/login/sections/login_header_section.dart`

- [ ] **Step 1: Buat file section**

Buat file `lib/screens/auth/login/sections/login_header_section.dart`:

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : login_header_section.dart
// SECTION: Header
// Fungsi : Menampilkan logo, nama aplikasi, dan subtitle
// State  : -
// Methods: -
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';

class LoginHeaderSection extends ConsumerWidget {
  const LoginHeaderSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingXl),
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(
            Icons.quiz_outlined,
            size: 80,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: AppTheme.spacingMd),
          Text(
            'CBT System',
            style: theme.textTheme.headlineLarge?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: AppTheme.spacingSm),
          Text(
            'Computer-Based Test System',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 2: Verifikasi dart analyze**

```bash
dart analyze lib/screens/auth/login/sections/login_header_section.dart
```

Expected: tidak ada error.

- [ ] **Step 3: Commit**

```bash
git add lib/screens/auth/login/sections/login_header_section.dart
git commit -m "feat: add LoginHeaderSection for login screen refactor"
```

---

## Task 3: Buat `login_form_section.dart` dan `forgot_password_dialog.dart`

**Files:**
- Create: `lib/screens/auth/login/sections/login_form_section.dart`
- Create: `lib/screens/auth/login/sections/forgot_password_dialog.dart`

- [ ] **Step 1: Buat `forgot_password_dialog.dart`**

Buat file `lib/screens/auth/login/sections/forgot_password_dialog.dart`:

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : forgot_password_dialog.dart
// Fungsi : Dialog reset password — input email, kirim via notifier
// State  : loginProvider (resetPassword)
// Methods: resetPassword()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../login_notifier.dart';

void showForgotPasswordDialog(BuildContext context, WidgetRef ref) {
  final emailController = TextEditingController();

  showDialog(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Reset Password'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Masukkan email Anda untuk menerima link reset password.',
          ),
          const SizedBox(height: 16),
          TextField(
            controller: emailController,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'Email',
              hintText: 'masukkan@email.com',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: () async {
            final email = emailController.text.trim();
            if (email.isNotEmpty) {
              final success =
                  await ref.read(loginProvider.notifier).resetPassword(email);
              if (success && context.mounted) {
                Navigator.pop(dialogContext);
                // success notification ditangani oleh caller setelah dialog ditutup
              }
            }
          },
          child: const Text('Kirim'),
        ),
      ],
    ),
  );
}
```

- [ ] **Step 2: Buat `login_form_section.dart`**

Buat file `lib/screens/auth/login/sections/login_form_section.dart`:

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : login_form_section.dart
// SECTION: Form Login
// Fungsi : Menampilkan email field, password field, dan
//          tombol "Lupa password?"
// State  : LoginState via loginProvider
// Methods: updateEmail(), updatePassword(), toggleObscurePassword()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../login_notifier.dart';
import 'forgot_password_dialog.dart';

class LoginFormSection extends ConsumerStatefulWidget {
  const LoginFormSection({super.key});

  @override
  ConsumerState<LoginFormSection> createState() => LoginFormSectionState();
}

// State class dibuat public (tanpa _) agar login_screen.dart bisa mengaksesnya
// via GlobalKey<LoginFormSectionState> untuk sync controller saat fillDemoAccount.
class LoginFormSectionState extends ConsumerState<LoginFormSection> {
  // Controllers dipakai hanya untuk sync teks saat fillDemoAccount dipanggil
  // dari screen. Nilai aktual tetap dibaca dari state via onChanged.
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // Expose controllers agar screen bisa sync teks saat fillDemoAccount.
  // Dipanggil oleh: login_screen.dart → _onFillDemoAccount()
  TextEditingController get emailController => _emailController;
  TextEditingController get passwordController => _passwordController;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = ref.watch(loginProvider);
    final notifier = ref.read(loginProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Email field
        TextFormField(
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: 'Email',
            hintText: 'masukkan@email.com',
            prefixIcon: Icon(Icons.email_outlined),
          ),
          onChanged: notifier.updateEmail,
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Email tidak boleh kosong';
            }
            if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$')
                .hasMatch(value.trim())) {
              return 'Format email tidak valid';
            }
            return null;
          },
          enabled: !state.isLoading,
        ),

        const SizedBox(height: 16),

        // Password field
        TextFormField(
          controller: _passwordController,
          obscureText: state.obscurePassword,
          decoration: InputDecoration(
            labelText: 'Password',
            hintText: 'Masukkan password',
            prefixIcon: const Icon(Icons.lock_outline),
            suffixIcon: IconButton(
              icon: Icon(
                state.obscurePassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
              onPressed:
                  state.isLoading ? null : notifier.toggleObscurePassword,
            ),
          ),
          onChanged: notifier.updatePassword,
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Password tidak boleh kosong';
            }
            if (value.length < 6) {
              return 'Password minimal 6 karakter';
            }
            return null;
          },
          enabled: !state.isLoading,
        ),

        const SizedBox(height: 8),

        // Forgot password link
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: state.isLoading
                ? null
                : () => showForgotPasswordDialog(context, ref),
            child: Text(
              'Lupa password?',
              style: TextStyle(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
```

- [ ] **Step 3: Verifikasi dart analyze**

```bash
dart analyze lib/screens/auth/login/sections/
```

Expected: tidak ada error.

- [ ] **Step 4: Commit**

```bash
git add lib/screens/auth/login/sections/login_form_section.dart lib/screens/auth/login/sections/forgot_password_dialog.dart
git commit -m "feat: add LoginFormSection and ForgotPasswordDialog for login screen refactor"
```

---

## Task 4: Buat `login_screen.dart` (file baru di folder)

**Files:**
- Create: `lib/screens/auth/login/login_screen.dart`

- [ ] **Step 1: Buat file screen**

Buat file `lib/screens/auth/login/login_screen.dart`:

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : login_screen.dart
// Fungsi : Entry point halaman Login
//          Hanya berisi Scaffold, Form, susunan section,
//          tombol submit, demo accounts, register link, demo info
// Provider: loginProvider
// Note   : formKey dideklarasikan di sini karena merupakan
//          infrastruktur UI, bukan business state
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../theme/app_theme.dart';
import 'login_notifier.dart';
import 'sections/login_header_section.dart';
import 'sections/login_form_section.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _formSectionKey = GlobalKey<LoginFormSectionState>();

  static const Map<String, String> _demoAccounts = {
    'Siswa': 'siswa1@gmail.com',
    'Guru': 'guru1@gmail.com',
    'Admin': 'admin1@gmail.com',
  };

  // Validasi form dulu, lalu serahkan ke Notifier
  // Dipanggil oleh: tombol "Masuk" onPressed
  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;
    await ref.read(loginProvider.notifier).signIn();
    // Navigasi ditangani otomatis oleh GoRouter redirect saat auth state berubah
  }

  // Isi form dengan akun demo — update state + sync controller di section
  // Dipanggil oleh: ActionChip.onPressed
  void _onFillDemoAccount(String email) {
    ref.read(loginProvider.notifier).fillDemoAccount(email);
    _formSectionKey.currentState?.emailController.text = email;
    _formSectionKey.currentState?.passwordController.text = 'test123';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = ref.watch(loginProvider);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppTheme.spacingLg),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Logo dan judul aplikasi
                  const LoginHeaderSection(),

                  const SizedBox(height: AppTheme.spacingXxl),

                  // Card form login
                  Card(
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
                            'Masuk',
                            style: theme.textTheme.headlineMedium?.copyWith(
                              color: theme.colorScheme.onSurface,
                              fontWeight: FontWeight.w600,
                            ),
                            textAlign: TextAlign.center,
                          ),

                          const SizedBox(height: AppTheme.spacingXl),

                          // Email + password + forgot link
                          LoginFormSection(key: _formSectionKey),

                          const SizedBox(height: AppTheme.spacingLg),

                          // Tombol login — tetap di screen sesuai blueprint rule 1
                          ElevatedButton(
                            onPressed: state.isLoading ? null : _handleLogin,
                            style: ElevatedButton.styleFrom(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 16),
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
                                    'Masuk',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                          ),

                          const SizedBox(height: AppTheme.spacingLg),

                          // Demo accounts
                          Container(
                            padding: const EdgeInsets.all(AppTheme.spacingMd),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary
                                  .withOpacity(0.05),
                              borderRadius:
                                  BorderRadius.circular(AppTheme.radiusMd),
                              border: Border.all(
                                color: theme.colorScheme.primary
                                    .withOpacity(0.2),
                                width: 1,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  'Akun Demo',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: AppTheme.spacingSm),
                                Wrap(
                                  spacing: 8.0,
                                  runSpacing: 4.0,
                                  alignment: WrapAlignment.center,
                                  children:
                                      _demoAccounts.entries.map((entry) {
                                    return ActionChip(
                                      label: Text(
                                        '${entry.key}: ${entry.value.split('@')[0]}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      backgroundColor: theme.cardTheme.color,
                                      side: BorderSide(
                                        color: theme.colorScheme.primary
                                            .withValues(alpha: 0.3),
                                      ),
                                      onPressed: state.isLoading
                                          ? null
                                          : () => _onFillDemoAccount(
                                              entry.value),
                                    );
                                  }).toList(),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Password: test123',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color:
                                        theme.colorScheme.onSurfaceVariant,
                                    fontSize: 11,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: AppTheme.spacingLg),

                          // Link ke halaman register
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Belum punya akun? ',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                              TextButton(
                                onPressed: state.isLoading
                                    ? null
                                    : () => context.go('/auth/register'),
                                style: TextButton.styleFrom(
                                  padding: EdgeInsets.zero,
                                  minimumSize: const Size(0, 0),
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: Text(
                                  'Daftar',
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

                  const SizedBox(height: AppTheme.spacingLg),

                  // Info demo
                  Container(
                    padding: const EdgeInsets.all(AppTheme.spacingMd),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.secondary.withOpacity(0.1),
                      borderRadius:
                          BorderRadius.circular(AppTheme.radiusMd),
                      border: Border.all(
                        color: theme.colorScheme.secondary.withOpacity(0.3),
                      ),
                    ),
                    child: Column(
                      children: [
                        Text(
                          'Info Demo',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: AppTheme.spacingSm),
                        Text(
                          'Gunakan akun demo untuk mencoba aplikasi',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.8),
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
```

> **Catatan:** `LoginFormSection` diberi `key: _formSectionKey` agar screen bisa mengakses controller-nya saat `_onFillDemoAccount` dipanggil. `LoginFormSectionState` dibuat public (tanpa `_`) khusus untuk keperluan ini. Ini satu-satunya penggunaan key di seluruh screen ini.

- [ ] **Step 2: Verifikasi dart analyze**

```bash
dart analyze lib/screens/auth/login/
```

Expected: tidak ada error atau warning baru.

- [ ] **Step 3: Commit**

```bash
git add lib/screens/auth/login/login_screen.dart
git commit -m "feat: add new LoginScreen in login/ folder per refactoring blueprint"
```

---

## Task 5: Update Router dan Hapus File Lama

**Files:**
- Modify: `lib/app_router.dart` baris 6 dan 128
- Delete: `lib/screens/auth/login_screen.dart`

- [ ] **Step 1: Update import di `app_router.dart`**

Di `lib/app_router.dart` baris 6, ganti:
```dart
import 'screens/auth/login_screen.dart';
```
menjadi:
```dart
import 'screens/auth/login/login_screen.dart';
```

- [ ] **Step 2: Verifikasi dart analyze**

```bash
dart analyze lib/app_router.dart
```

Expected: tidak ada error (class `LoginScreen` masih sama namanya, hanya path berubah).

- [ ] **Step 3: Hapus file lama**

```bash
dart analyze lib/screens/auth/login_screen.dart
```

Pastikan tidak ada file lain yang mengimport `lib/screens/auth/login_screen.dart`, lalu hapus:

```bash
rm lib/screens/auth/login_screen.dart
```

- [ ] **Step 4: Verifikasi final dart analyze**

```bash
dart analyze lib/
```

Expected: tidak ada error atau warning baru.

- [ ] **Step 5: Commit**

```bash
git add lib/app_router.dart
git rm lib/screens/auth/login_screen.dart
git commit -m "refactor: switch router to new LoginScreen in login/ folder, remove old file"
```

---

## Task 6: Dokumentasi & Update Blueprint

**Files:**
- Create: `docs/Fitur/Auth/login_refactor_design.md`
- Modify: `docs/superpowers/Blueprints/refactoring-screen-blueprint.md` (tambah baris di tabel riwayat)

- [ ] **Step 1: Buat dokumentasi fitur**

Buat file `docs/Fitur/Auth/login_refactor_design.md`:

```markdown
# LoginScreen Refactor Design

**Tanggal:** 2026-04-11
**Screen:** LoginScreen
**Role:** Auth

## Struktur Folder

\`\`\`
lib/screens/auth/login/
├── login_screen.dart              # Scaffold + Form + submit + demo accounts + register link + demo info
├── login_notifier.dart            # LoginState + LoginNotifier + loginProvider
└── sections/
    ├── login_header_section.dart      # Logo card (icon + "CBT System" + subtitle)
    ├── login_form_section.dart        # Email field + password field + forgot link
    └── forgot_password_dialog.dart    # showForgotPasswordDialog()
\`\`\`

## Keputusan Desain

### State via `onChanged`, bukan TextEditingController
Konsisten dengan pola register_screen. Email dan password disimpan di LoginState.

### Controller lokal di `login_form_section.dart` hanya untuk sync `fillDemoAccount`
`TextFormField` tidak bisa di-set ulang secara programatik tanpa controller.
Dua controller tetap ada di section sebagai `ConsumerStatefulWidget`, diakses
oleh screen via `GlobalKey<_LoginFormSectionState>` hanya saat demo account dipilih.

### `forgot_password_dialog.dart` sebagai fungsi top-level
Dialog punya controller lokal dan async call sendiri. Dipisah agar section tidak membengkak.

### Tidak ada `PopScope`
Login adalah halaman root auth — tidak ada navigasi back yang perlu dikonfirmasi.

### Demo accounts dan register link inline di screen
Sesuai blueprint rule 1: tombol submit dan navigasi tetap di screen.
Demo accounts (~30 baris) juga di screen karena mengandung `fillDemoAccount` trigger.

## State

| Field | Type | Default | Keterangan |
|---|---|---|---|
| `email` | `String` | `''` | Nilai email field |
| `password` | `String` | `''` | Nilai password field |
| `obscurePassword` | `bool` | `true` | Toggle visibility |
| `isLoading` | `bool` | `false` | Saat signIn berlangsung |

## Flow Submit

\`\`\`
_handleLogin() → formKey.validate() → notifier.signIn()
  → AuthProvider.signIn() → GoRouter redirect otomatis saat auth state berubah
\`\`\`
```

- [ ] **Step 2: Update tabel riwayat di blueprint**

Di `docs/superpowers/Blueprints/refactoring-screen-blueprint.md`, tambahkan baris baru di tabel Riwayat Implementasi (setelah baris RegisterScreen):

```
| 2026-04-11 | LoginScreen | Auth | `docs/Fitur/Auth/login_refactor_design.md` |
```

- [ ] **Step 3: Commit**

```bash
git add docs/Fitur/Auth/login_refactor_design.md docs/superpowers/Blueprints/refactoring-screen-blueprint.md
git commit -m "docs: add LoginScreen refactor design doc and update blueprint history"
```

---

## Checklist Manual Test (lakukan setelah Task 5)

```
□ Hot restart — halaman login bisa dibuka
□ Email kosong → validasi "Email tidak boleh kosong"
□ Email format salah → validasi "Format email tidak valid"
□ Password kosong → validasi "Password tidak boleh kosong"
□ Password < 6 char → validasi "Password minimal 6 karakter"
□ Klik chip "Siswa" → email dan password terisi otomatis
□ Klik chip "Guru" → email dan password terisi otomatis
□ Klik chip "Admin" → email dan password terisi otomatis
□ Klik "Lupa password?" → dialog muncul
□ Dialog "Kirim" dengan email valid → dialog menutup
□ Login berhasil → navigasi ke halaman sesuai role
□ Login gagal → pesan error muncul (notifikasi)
□ Selama loading → semua tombol disabled
□ Link "Daftar" → navigasi ke halaman register
```
