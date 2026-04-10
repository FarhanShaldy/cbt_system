# RegisterScreen Refactor Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Refactor `lib/screens/auth/register_screen.dart` (299 baris) menggunakan blueprint screen refactoring — pisahkan state/logika ke notifier dan UI ke section widgets terpisah.

**Architecture:** Screen tidak punya controller atau setState; semua form values (`name`, `email`, `password`, `selectedRole`) dan UI state (`obscurePassword`, `obscureConfirmPassword`, `isLoading`) hidup di `RegisterState`. Sections menggunakan `onChanged` untuk push nilai ke notifier, dan `ref.watch` untuk reaktivitas. Submit button dan login link tetap di screen (bukan section) sesuai blueprint rule 1. Tidak ada prop drilling — sections akses state langsung via `ref`.

**Tech Stack:** Flutter, flutter_riverpod (StateNotifier + autoDispose), go_router, AuthProvider (ChangeNotifier yang sudah ada)

---

## File Structure

**Dibuat:**
- `lib/screens/auth/register/register_notifier.dart` — RegisterState + RegisterNotifier + registerProvider
- `lib/screens/auth/register/sections/personal_info_section.dart` — Field nama, email, dan role dropdown
- `lib/screens/auth/register/sections/password_section.dart` — Field password + konfirmasi password (cross-validation internal)
- `lib/screens/auth/register/register_screen.dart` — Scaffold, Form, susunan sections, submit button, login link

**Dimodifikasi:**
- `lib/app_router.dart` — Update import dari `screens/auth/register_screen.dart` ke `screens/auth/register/register_screen.dart`
- `docs/superpowers/Blueprints/refactoring-screen-blueprint.md` — Tambah baris di tabel Riwayat Implementasi

**Dihapus:**
- `lib/screens/auth/register_screen.dart` — File lama

**Dokumentasi baru:**
- `docs/Fitur/Auth/register_refactor_design.md`

---

## Task 1: Buat Folder Struktur

**Files:**
- Create: `lib/screens/auth/register/` (folder)
- Create: `lib/screens/auth/register/sections/` (folder)

- [ ] **Step 1: Buat folder**

```bash
mkdir -p lib/screens/auth/register/sections
```

- [ ] **Step 2: Verifikasi**

```bash
ls lib/screens/auth/register/
ls lib/screens/auth/register/sections/
```

Expected: kedua folder ada (kosong).

---

## Task 2: Buat `register_notifier.dart`

**Files:**
- Create: `lib/screens/auth/register/register_notifier.dart`

- [ ] **Step 1: Buat file notifier**

```dart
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
      final success = await _ref.read(authProviderProvider).signUp(
            email: state.email.trim(),
            password: state.password,
            fullName: state.name.trim(),
            role: state.selectedRole,
          );
      if (!success) {
        // AuthProvider menyimpan pesan error di errorMessage
        final errorMessage =
            _ref.read(authProviderProvider).errorMessage ?? 'Registrasi gagal';
        _ref.read(notificationProvider.notifier).showError(errorMessage);
      }
      debugPrint('=== [Register] register() SELESAI: success=$success ===');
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
```

- [ ] **Step 2: Verifikasi syntax**

```bash
dart analyze lib/screens/auth/register/register_notifier.dart
```

Expected: tidak ada error.

---

## Task 3: Buat `personal_info_section.dart`

**Files:**
- Create: `lib/screens/auth/register/sections/personal_info_section.dart`

- [ ] **Step 1: Buat file section**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : personal_info_section.dart
// SECTION: Personal Info
// Fungsi : Menampilkan field nama lengkap, email, dan pilihan peran
// State  : RegisterState via registerProvider
// Methods: updateName(), updateEmail(), updateRole()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../providers/auth_provider.dart';
import '../register_notifier.dart';

class PersonalInfoSection extends ConsumerWidget {
  const PersonalInfoSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(registerProvider);
    final notifier = ref.read(registerProvider.notifier);

    return Column(
      children: [
        // Nama Lengkap
        TextFormField(
          decoration: const InputDecoration(
            labelText: 'Nama Lengkap',
            hintText: 'Masukkan nama lengkap',
            prefixIcon: Icon(Icons.person_outline),
          ),
          enabled: !state.isLoading,
          onChanged: notifier.updateName,
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Nama lengkap tidak boleh kosong';
            }
            return null;
          },
        ),

        const SizedBox(height: 16),

        // Email
        TextFormField(
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: 'Email',
            hintText: 'masukkan@email.com',
            prefixIcon: Icon(Icons.email_outlined),
          ),
          enabled: !state.isLoading,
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
        ),

        const SizedBox(height: 16),

        // Peran
        DropdownButtonFormField<UserRole>(
          value: state.selectedRole,
          decoration: const InputDecoration(
            labelText: 'Peran',
            prefixIcon: Icon(Icons.school_outlined),
          ),
          items: const [
            DropdownMenuItem(
              value: UserRole.student,
              child: Text('Siswa'),
            ),
            DropdownMenuItem(
              value: UserRole.teacher,
              child: Text('Guru'),
            ),
          ],
          onChanged: state.isLoading
              ? null
              : (UserRole? value) {
                  if (value != null) notifier.updateRole(value);
                },
        ),
      ],
    );
  }
}
```

- [ ] **Step 2: Verifikasi syntax**

```bash
dart analyze lib/screens/auth/register/sections/personal_info_section.dart
```

Expected: tidak ada error.

---

## Task 4: Buat `password_section.dart`

**Files:**
- Create: `lib/screens/auth/register/sections/password_section.dart`

- [ ] **Step 1: Buat file section**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : password_section.dart
// SECTION: Password
// Fungsi : Menampilkan field password dan konfirmasi password
//          Cross-validation: konfirmasi harus cocok dengan password di state
// State  : RegisterState via registerProvider
// Methods: updatePassword(), toggleObscurePassword(), toggleObscureConfirmPassword()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../register_notifier.dart';

class PasswordSection extends ConsumerWidget {
  const PasswordSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(registerProvider);
    final notifier = ref.read(registerProvider.notifier);

    return Column(
      children: [
        // Password
        TextFormField(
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
              onPressed: state.isLoading ? null : notifier.toggleObscurePassword,
            ),
          ),
          enabled: !state.isLoading,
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
        ),

        const SizedBox(height: 16),

        // Konfirmasi Password
        // Cross-validation: bandingkan value dengan state.password (bukan controller)
        // state.password selalu up-to-date karena section ini watches registerProvider
        TextFormField(
          obscureText: state.obscureConfirmPassword,
          decoration: InputDecoration(
            labelText: 'Konfirmasi Password',
            hintText: 'Masukkan kembali password',
            prefixIcon: const Icon(Icons.lock_outline),
            suffixIcon: IconButton(
              icon: Icon(
                state.obscureConfirmPassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
              onPressed:
                  state.isLoading ? null : notifier.toggleObscureConfirmPassword,
            ),
          ),
          enabled: !state.isLoading,
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Konfirmasi password tidak boleh kosong';
            }
            if (value != state.password) {
              return 'Password tidak cocok';
            }
            return null;
          },
        ),
      ],
    );
  }
}
```

- [ ] **Step 2: Verifikasi syntax**

```bash
dart analyze lib/screens/auth/register/sections/password_section.dart
```

Expected: tidak ada error.

---

## Task 5: Buat `register_screen.dart` (baru, dalam folder)

**Files:**
- Create: `lib/screens/auth/register/register_screen.dart`

- [ ] **Step 1: Buat file screen baru**

```dart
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
```

- [ ] **Step 2: Verifikasi syntax**

```bash
dart analyze lib/screens/auth/register/register_screen.dart
```

Expected: tidak ada error.

---

## Task 6: Update Router & Verifikasi Manual

**Files:**
- Modify: `lib/app_router.dart` — baris 7 (import) dan baris 133 (builder tetap sama, hanya import yang berubah)

- [ ] **Step 1: Update import di app_router.dart**

Di `lib/app_router.dart`, ubah baris:
```dart
import 'screens/auth/register_screen.dart';
```
menjadi:
```dart
import 'screens/auth/register/register_screen.dart';
```

- [ ] **Step 2: Verifikasi tidak ada error**

```bash
dart analyze lib/app_router.dart
```

Expected: tidak ada error (class `RegisterScreen` tetap sama namanya).

- [ ] **Step 3: Verifikasi seluruh project**

```bash
dart analyze lib/
```

Expected: tidak ada error baru.

- [ ] **Step 4: Test manual checklist**

```
□ Halaman register bisa dibuka dari halaman login
□ Semua field bisa diisi (nama, email, role dropdown, password, konfirmasi)
□ Validasi muncul saat field kosong → submit
□ Password toggle (visibility) berfungsi di kedua field
□ Validasi "Password tidak cocok" muncul saat konfirmasi berbeda
□ Role dropdown bisa diganti antara Siswa dan Guru
□ Submit berhasil → notifikasi sukses → navigasi ke /auth/login
□ Submit gagal → pesan error dari AuthProvider muncul
□ Back dengan form terisi → dialog konfirmasi muncul
□ Back tanpa isi apa-apa → langsung kembali
```

---

## Task 7: Hapus File Lama & Dokumentasi

**Files:**
- Delete: `lib/screens/auth/register_screen.dart`
- Create: `docs/Fitur/Auth/register_refactor_design.md`
- Modify: `docs/superpowers/Blueprints/refactoring-screen-blueprint.md` (tabel riwayat)

- [ ] **Step 1: Pastikan tidak ada import ke file lama**

```bash
grep -r "auth/register_screen.dart" lib/
```

Expected: tidak ada output (sudah tidak ada yang mengimport file lama).

- [ ] **Step 2: Hapus file lama**

```bash
rm lib/screens/auth/register_screen.dart
```

- [ ] **Step 3: Verifikasi project masih bersih**

```bash
dart analyze lib/
```

Expected: tidak ada error.

- [ ] **Step 4: Buat dokumentasi fitur**

Buat file `docs/Fitur/Auth/register_refactor_design.md`:

```markdown
# RegisterScreen Refactor Design

**Tanggal:** 2026-04-10
**Screen:** RegisterScreen
**Role:** Auth

## Struktur Folder

```
lib/screens/auth/register/
├── register_screen.dart          # Scaffold + Form + submit button + login link
├── register_notifier.dart        # RegisterState + RegisterNotifier + registerProvider
└── sections/
    ├── personal_info_section.dart  # Field nama, email, role dropdown
    └── password_section.dart       # Field password + konfirmasi (cross-validation)
```

## Keputusan Desain

### Tidak ada TextEditingController
Semua nilai form (`name`, `email`, `password`) disimpan di `RegisterState` via `onChanged`.
Tidak ada controller di mana pun — lebih simpel dan konsisten dengan blueprint.

### Cross-validation Konfirmasi Password
`PasswordSection` menggunakan `state.password` (bukan controller) untuk validasi apakah
konfirmasi cocok. Karena section watches `registerProvider`, `state.password` selalu
up-to-date saat `validate()` dipanggil.

### Submit button tetap di Screen
Sesuai blueprint rule 1: tombol submit adalah infrastruktur UI screen, bukan section.

### AuthProvider tetap digunakan
`RegisterNotifier` memanggil `ref.read(authProviderProvider).signUp()` — tidak
mereplace AuthProvider yang sudah ada, hanya membungkusnya.

## State

| Field | Type | Default | Keterangan |
|---|---|---|---|
| `name` | `String` | `''` | Nilai dari field nama |
| `email` | `String` | `''` | Nilai dari field email |
| `password` | `String` | `''` | Nilai dari field password (untuk cross-val) |
| `selectedRole` | `UserRole` | `student` | Peran yang dipilih |
| `obscurePassword` | `bool` | `true` | Toggle visibility password |
| `obscureConfirmPassword` | `bool` | `true` | Toggle visibility konfirmasi |
| `isLoading` | `bool` | `false` | Saat proses register berlangsung |

## Flow Submit

```
_handleRegister()
  → formKey.currentState!.validate()    // cek semua field (nama, email, password, konfirmasi)
  → notifier.register()                 // panggil authProviderProvider.signUp()
  → jika berhasil: notifikasi sukses + context.go('/auth/login')
  → jika gagal: notifier ambil errorMessage dari authProviderProvider + showError()
```
```

- [ ] **Step 5: Update tabel riwayat di blueprint**

Di `docs/superpowers/Blueprints/refactoring-screen-blueprint.md`, tambah baris baru di tabel Riwayat Implementasi:

```markdown
| 2026-04-10 | RegisterScreen | Auth | `docs/Fitur/Auth/register_refactor_design.md` |
```

- [ ] **Step 6: Commit**

```bash
git add lib/screens/auth/register/ lib/app_router.dart docs/
git rm lib/screens/auth/register_screen.dart
git commit -m "refactor: pisahkan RegisterScreen ke folder register/ sesuai blueprint"
```

---

## Checklist Akhir

```
□ dart analyze lib/ tanpa error atau warning baru
□ Semua fitur screen lama berjalan di screen baru
□ File lama sudah dihapus
□ Route sudah mengarah ke file baru (dalam folder)
□ Dokumentasi fitur sudah ditulis di docs/Fitur/Auth/
□ Tabel riwayat di blueprint sudah diupdate
□ Commit sudah dibuat
```
