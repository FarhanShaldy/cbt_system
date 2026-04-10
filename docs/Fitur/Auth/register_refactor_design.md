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
