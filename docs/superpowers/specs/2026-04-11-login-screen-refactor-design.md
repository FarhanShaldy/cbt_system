# LoginScreen Refactor Design

**Tanggal:** 2026-04-11
**Screen:** LoginScreen
**Role:** Auth
**Branch:** refactor/login-screen

---

## Struktur Folder

```
lib/screens/auth/login/
├── login_screen.dart              # Scaffold + Form + layout + _handleLogin()
├── login_notifier.dart            # LoginState + LoginNotifier + loginProvider
└── sections/
    ├── login_header_section.dart      # Logo card (icon + "CBT System" + subtitle)
    ├── login_form_section.dart        # Card form (email, password, forgot link, login button, demo accounts, register link)
    └── forgot_password_dialog.dart    # Fungsi showForgotPasswordDialog()
```

File lama `lib/screens/auth/login_screen.dart` dihapus setelah router diupdate.

---

## State

| Field | Type | Default | Keterangan |
|---|---|---|---|
| `email` | `String` | `''` | Nilai email field via `onChanged` |
| `password` | `String` | `''` | Nilai password field via `onChanged` |
| `obscurePassword` | `bool` | `true` | Toggle visibility password |
| `isLoading` | `bool` | `false` | Saat proses login berlangsung |

---

## Notifier Methods

| Group | Method | Dipanggil dari |
|---|---|---|
| Form Fields | `updateEmail(String)` | `login_form_section.dart` → `onChanged` |
| Form Fields | `updatePassword(String)` | `login_form_section.dart` → `onChanged` |
| Form Fields | `toggleObscurePassword()` | `login_form_section.dart` → suffixIcon |
| Form Fields | `fillDemoAccount(String email)` | `login_form_section.dart` → `ActionChip.onPressed` |
| Submit | `signIn()` → `bool` | `login_screen.dart` → `_handleLogin()` |
| Reset Password | `resetPassword(String email)` → `bool` | `forgot_password_dialog.dart` |

---

## Keputusan Desain

### State via `onChanged`, bukan TextEditingController
Konsisten dengan pola `register_screen`. Email dan password disimpan di `LoginState`.

### Controller lokal di `login_form_section.dart` hanya untuk sync `fillDemoAccount`
`TextFormField` tidak bisa di-set ulang secara programatik tanpa controller. Dua controller (`_emailController`, `_passwordController`) tetap ada di `login_form_section.dart` sebagai `ConsumerStatefulWidget`, dipakai hanya saat `fillDemoAccount` dipanggil untuk sync teks ke field. Nilai aktual tetap dibaca dari state via `onChanged`.

### `forgot_password_dialog.dart` sebagai fungsi top-level
Dialog punya `TextEditingController` lokal dan async call sendiri (`resetPassword`). Dipisah ke file tersendiri agar `login_form_section.dart` tidak membengkak dan mengikuti blueprint rule tentang dialog.

### Tidak ada `PopScope` di login screen
Login adalah halaman root auth — tidak ada navigasi back yang perlu dikonfirmasi, dan tidak ada konsep "unsaved data".

### Demo info container inline di screen
Container "Info Demo" di bawah form hanya ~10 baris murni UI statis. Tidak cukup kompleks untuk jadi file section tersendiri.

### AuthProvider tetap digunakan
`LoginNotifier` memanggil `ref.read(authProviderProvider).signIn()` dan `.resetPassword()` — tidak menggantikan `AuthProvider`, hanya membungkusnya. Konsisten dengan pola `RegisterNotifier`.

---

## Flow Submit

```
_handleLogin() di login_screen.dart
  → formKey.currentState!.validate()       // cek email format + password min 6 char
  → notifier.signIn()                      // notifier baca state.email & state.password
  → jika true: navigasi ditangani AuthProvider/router (redirect otomatis)
  → jika false: notifier sudah showError() via notificationProvider
```

## Flow Reset Password

```
showForgotPasswordDialog(context, ref)
  → user isi email → tekan "Kirim"
  → notifier.resetPassword(email)          // panggil authProviderProvider.resetPassword()
  → jika true: Navigator.pop() + showSuccess()
  → jika false: notifier sudah showError()
```

---

## Estimasi Ukuran File

| File | Estimasi Baris |
|---|---|
| `login_screen.dart` | ~90 baris |
| `login_notifier.dart` | ~130 baris |
| `login_header_section.dart` | ~50 baris |
| `login_form_section.dart` | ~130 baris |
| `forgot_password_dialog.dart` | ~60 baris |
