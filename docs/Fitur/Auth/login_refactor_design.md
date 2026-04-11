# LoginScreen Refactor Design

**Tanggal:** 2026-04-11
**Screen:** LoginScreen
**Role:** Auth

## Struktur Folder

```
lib/screens/auth/login/
├── login_screen.dart              # Scaffold + Form + submit + demo accounts + register link + demo info
├── login_notifier.dart            # LoginState + LoginNotifier + loginProvider
└── sections/
    ├── login_header_section.dart      # Logo card (icon + "CBT System" + subtitle)
    ├── login_form_section.dart        # Email field + password field + forgot link
    └── forgot_password_dialog.dart    # _ForgotPasswordDialog StatefulWidget + showForgotPasswordDialog()
```

## Keputusan Desain

### State via `onChanged`, bukan TextEditingController
Konsisten dengan pola register_screen. Email dan password disimpan di LoginState.

### Controller lokal di `login_form_section.dart` hanya untuk sync `fillDemoAccount`
`TextFormField` tidak bisa di-set ulang secara programatik tanpa controller.
Dua controller tetap ada di section sebagai `ConsumerStatefulWidget`, diakses
oleh screen via `GlobalKey<LoginFormSectionState>` hanya saat demo account dipilih.
`LoginFormSectionState` dibuat public (tanpa underscore) khusus untuk keperluan ini.

### `forgot_password_dialog.dart` sebagai `StatefulWidget` privat
Dialog diextract ke `_ForgotPasswordDialog` StatefulWidget (bukan fungsi sederhana) agar:
- `TextEditingController` di-dispose dengan benar saat dialog ditutup
- Ada `_isLoading` lokal untuk mencegah double-tap saat mengirim reset email
- `mounted` check menggunakan context widget sendiri (bukan caller's context)

### Tidak ada `PopScope`
Login adalah halaman root auth — tidak ada navigasi back yang perlu dikonfirmasi.

### Demo accounts dan register link inline di screen
Sesuai blueprint rule 1: tombol submit dan elemen navigasi tetap di screen.
Demo accounts (~40 baris) juga di screen karena mengandung `fillDemoAccount` trigger.

### `login_header_section.dart` menggunakan `StatelessWidget`
Tidak ada provider reads di section ini, sehingga `StatelessWidget` lebih tepat
daripada `ConsumerWidget`.

### AuthProvider tetap digunakan
`LoginNotifier` memanggil `ref.read(authProviderProvider).signIn()` dan `.resetPassword()`.
Tidak menggantikan AuthProvider, hanya membungkusnya. Konsisten dengan RegisterNotifier.

## State

| Field | Type | Default | Keterangan |
|---|---|---|---|
| `email` | `String` | `''` | Nilai email field |
| `password` | `String` | `''` | Nilai password field |
| `obscurePassword` | `bool` | `true` | Toggle visibility |
| `isLoading` | `bool` | `false` | Saat signIn berlangsung |

## Flow Submit

```
_handleLogin() → formKey.validate() → notifier.signIn()
  → AuthProvider.signIn() → GoRouter redirect otomatis saat auth state berubah
```

## Flow Reset Password

```
showForgotPasswordDialog(context, ref)
  → _ForgotPasswordDialog._handleSend()
  → notifier.resetPassword(email)
  → jika berhasil: Navigator.pop() + showSuccess()
  → jika gagal: notifier sudah showError() via notificationProvider
```
