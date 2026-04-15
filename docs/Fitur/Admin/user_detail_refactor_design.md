# Contoh Refactoring: UserDetailScreen
**Tanggal:** 2026-04-15
**File asal:** `lib/screens/admin/user_detail_screen.dart` (1063 baris)

---

## Teknik Scanning: Cara Membaca File Besar

Saat membuka file yang besar dan membingungkan, gunakan **sistem label** ini.
Baca file dari atas ke bawah, dan setiap kali menemukan sesuatu, tempel label:

```
[S]  = STATE      → pindah ke Notifier sebagai field di State
[N]  = NOTIFIER   → pindah ke Notifier sebagai method
[U]  = UI         → copy-paste ke Section atau Dialog
[D]  = DIALOG     → pisah ke file dialog tersendiri
[=]  = SUDAH PISAH → class yang sudah berdiri sendiri, tinggal pindahkan
```

Tidak perlu hapal semua aturan. Cukup tanya **3 pertanyaan** untuk setiap baris:

```
1. Apakah ini menyimpan DATA?         → [S] STATE
2. Apakah ini memanggil Supabase/API? → [N] NOTIFIER
3. Apakah ini menampilkan UI?         → [U] UI / [D] DIALOG
```

---

## Hasil Scanning: user_detail_screen.dart

Di bawah ini adalah seluruh isi file yang sudah diberi label.
Baca dari atas ke bawah, ikuti labelnya.

---

### Variabel di dalam class `_UserDetailScreenState`

```dart
// Baris 24-26
Map<String, dynamic>? _userData;    // [S] DATA user → pindah ke State
Map<String, dynamic>? _studentData; // [S] DATA siswa → pindah ke State
bool _isLoading = true;             // [S] DATA status loading → pindah ke State
```

> **Catatan Provider Type:**
> Screen ini menerima `widget.userId` dari luar (dari router).
> Ini berarti Notifier butuh parameter → gunakan **provider family**.

---

### `initState()`

```dart
void initState() {
  super.initState();
  _loadUserDetails(); // [N] memanggil logic fetch → dipanggil dari constructor Notifier
}
```

---

### `_loadUserDetails()` — baris 34–101

```dart
Future<void> _loadUserDetails() async {  // [N] Supabase call → pindah ke Notifier
  try {
    final result = await Supabase.instance.client   // [N] Supabase
        .rpc('get_user_detail_for_admin', ...);

    final users = Map<String, dynamic>.from(result[0]);

    if (users['role'] == 'Student') {
      final students = await Supabase.instance.client  // [N] Supabase
          .from('students').select(...).maybeSingle();
      roleSpecificData = students;
    } else if (users['role'] == 'Teacher') {
      roleSpecificData = { 'role': 'Teacher', ... };  // [N] logika bisnis
    }

    setState(() {           // ← GANTI dengan state = state.copyWith(...)
      _userData = users;    // [S]
      _studentData = roleSpecificData; // [S]
      _isLoading = false;   // [S]
    });
  } catch (e) {
    setState(() {           // ← GANTI dengan state = state.copyWith(...)
      _isLoading = false;   // [S]
    });
    _showError('...');      // ← GANTI dengan _ref.read(notificationProvider...)
  }
}
```

---

### `_showError()` dan `_showSuccess()` — baris 103–110

```dart
void _showError(String message) {   // [N] dipindah, tapi tidak jadi method tersendiri
  ref.read(notificationProvider.notifier).showError(message);
  // → Di Notifier, tulis langsung: _ref.read(notificationProvider.notifier).showError(...)
}

void _showSuccess(String message) { // [N] sama seperti di atas
  ref.read(notificationProvider.notifier).showSuccess(message);
}
```

> Kedua method ini **tidak perlu dipindahkan sebagai method tersendiri**.
> Di Notifier, cukup panggil langsung `_ref.read(notificationProvider.notifier).showError(...)`.

---

### Helper UI — baris 112–201

```dart
Color _getRoleColor(String? role) { ... }  // [U] helper UI → tetap di Section
IconData _getRoleIcon(String? role) { ... } // [U] helper UI → tetap di Section
```

---

### `_buildInfoCard()` dan `_buildInfoRow()` — baris 138–201

```dart
Widget _buildInfoCard(String title, List<Widget> children, {Widget? action}) {
  return Card( ... ); // [U] UI builder → copy-paste ke Section sebagai method privat
}

Widget _buildInfoRow(String label, String value) {
  return Padding( ... ); // [U] UI builder → copy-paste ke Section sebagai method privat
}
```

---

### `_buildUserSection()` — baris 203–285

```dart
Widget _buildUserSection() {    // [U] blok UI → jadi UserInfoSection
  return _buildInfoCard(
    'Informasi User',
    [ CircleAvatar(...), _buildInfoRow(...), ... ],
    action: ElevatedButton(...), // tombol Edit User
  );
}
```

---

### `_buildRoleSpecificSection()` — baris 287–391

```dart
Widget _buildRoleSpecificSection() { // [U] blok UI → jadi RoleSpecificSection
  if (userRole == 'Student') {
    return _buildInfoCard('Informasi Siswa', [...]);
  }
  if (userRole == 'Teacher') {
    return _buildInfoCard('Informasi Guru', [...]);
  }
}
```

---

### `_generateStudentNumber()` — baris 394–400

```dart
String _generateStudentNumber() {  // [N] logika bisnis (generate nomor) → pindah ke Notifier
  final random = Random();
  ...
  return 'STD$last4Digits$random3Digits';
}
```

---

### `_showCreateStudentProfileDialog()` — baris 402–502

```dart
Future<void> _showCreateStudentProfileDialog() async {
  // Baris 407–411: Supabase call untuk load kelas
  final classes = await Supabase.instance.client  // [N] → pindah ke Notifier.loadClasses()
      .from('classes').select(...);

  // Baris 415–501: showDialog + AlertDialog
  await showDialog(                               // [D] → pisah ke CreateStudentProfileDialog
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Buat Profil Siswa'),
      content: ...,
      actions: [...],
    ),
  );
}
```

---

### `_createStudentProfile()` — baris 504–515

```dart
Future<void> _createStudentProfile(...) async {  // [N] Supabase insert → pindah ke Notifier
  await Supabase.instance.client.from('students').insert({...});
}
```

---

### `_formatDate()` — baris 517–527

```dart
String _formatDate(String? dateString) { ... } // [U] helper UI → tetap di Section
```

---

### `build()` — baris 529–612

```dart
Widget build(BuildContext context) {
  // [U] Scaffold, AppBar, body → ini SCREEN baru
  // body berisi:
  //   _isLoading ? CircularProgressIndicator() → loading state di screen
  //   _buildUserSection()      → UserInfoSection()
  //   _buildRoleSpecificSection() → RoleSpecificSection()
  //   ElevatedButton 'Hapus User' → tetap di screen atau dipindah ke DangerSection
  //   AdminBottomNavigation    → BottomNavSection()
}
```

---

### `_showEditUserDialog()` — baris 615–646

```dart
Future<void> _showEditUserDialog() async {
  final result = await showDialog(         // [D] → panggil EditUserDialog
    builder: (context) => _EditUserDialog(userData: _userData!),
  );

  if (result != null) {
    await Supabase.instance.client         // [N] Supabase update → pindah ke Notifier.updateUser()
        .from('users').update({...}).eq('id', widget.userId);
    _showSuccess('...');
    _loadUserDetails();
  }
}
```

---

### `_showEditStudentDialog()` — baris 648–689

```dart
Future<void> _showEditStudentDialog() async {
  final result = await showDialog(         // [D] → panggil EditStudentDialog
    builder: (context) => _EditStudentDialog(studentData: _studentData!),
  );

  if (result != null) {
    await Supabase.instance.client         // [N] Supabase update → pindah ke Notifier.updateStudent()
        .from('students').update({...}).eq('user_id', widget.userId);
    _showSuccess('...');
    _loadUserDetails();
  }
}
```

---

### `_showDeleteConfirmationDialog()` — baris 691–749

```dart
Future<void> _showDeleteConfirmationDialog() async {
  final confirmed = await showDialog<bool>(   // [D] dialog konfirmasi → inline di Section (cukup pendek)
    builder: (context) => AlertDialog(
      title: const Text('Hapus User'),
      content: ...,
      actions: [...],
    ),
  );

  if (confirmed == true) {
    await _deleteUser();   // [N] → panggil Notifier.deleteUser()
    _showSuccess('...');
    context.go('/admin/users');
  }
}
```

---

### `_deleteUser()` — baris 751–775

```dart
Future<void> _deleteUser() async {  // [N] Supabase delete → pindah ke Notifier
  await Supabase.instance.client.from('students').delete()...;
  await Supabase.instance.client.from('users').delete()...;
}
```

---

### `_getClasses()` — baris 777–788

```dart
Future<List<Map<String, dynamic>>> _getClasses() async { // [N] Supabase call → pindah ke Notifier
  final classes = await Supabase.instance.client
      .from('classes').select(...);
  return List<Map<String, dynamic>>.from(classes);
}
```

---

### `_EditUserDialog` — baris 792–926

```dart
class _EditUserDialog extends ConsumerStatefulWidget { // [=] sudah pisah → tinggal pindah ke file
  ...
}
// → Rename jadi EditUserDialog (hapus underscore _)
// → Pindah ke: sections/user_info/edit_user_dialog.dart
```

---

### `_EditStudentDialog` — baris 929–1064

```dart
class _EditStudentDialog extends ConsumerStatefulWidget { // [=] sudah pisah → tinggal pindah ke file
  ...
  Future<void> _loadClasses() async {
    setState(() { _classes = ...; }); // ini setState di dalam dialog — ini OK, biarkan saja
  }
}
// → Rename jadi EditStudentDialog (hapus underscore _)
// → Pindah ke: sections/user_info/edit_student_dialog.dart
```

> **Catatan penting:** `setState()` di dalam dialog (`_EditStudentDialog._loadClasses()`)
> **tidak perlu diubah ke Notifier**. Dialog punya state internal-nya sendiri yang pendek
> (hanya untuk loading list kelas). Ini normal dan diperbolehkan.

---

## Tabel Analisis Lengkap

```
SCREEN: UserDetailScreen
Baris : 1063 baris

STATE yang ada (pindah ke Notifier):
  - _userData (Map<String, dynamic>?)   → userData
  - _studentData (Map<String, dynamic>?)→ studentData
  - _isLoading (bool)                   → isLoading

  + tambahan yang dibutuhkan Notifier:
  - classes (List) untuk dialog buat profil siswa

UI CONCERN (tetap di screen):
  - Tidak ada controller di screen ini (read-only screen)

PROVIDER TYPE: Family (butuh userId dari route)
  → StateNotifierProvider.autoDispose.family<..., String>

TIMER / SUBSCRIPTION: Tidak ada

SECTION yang teridentifikasi:
  - UserInfoSection      → sections/user_info/user_info_section.dart
  - RoleSpecificSection  → sections/role_specific_section.dart
  - BottomNavSection     → sections/bottom_nav_section.dart

DIALOG yang ada:
  - _EditUserDialog    [=] sudah pisah → sections/user_info/edit_user_dialog.dart
  - _EditStudentDialog [=] sudah pisah → sections/user_info/edit_student_dialog.dart
  - CreateStudentProfileDialog [D] → sections/user_info/create_student_profile_dialog.dart
  - Dialog konfirmasi hapus → inline di UserInfoSection (cukup pendek)
```

---

## Struktur Folder Target

```
lib/screens/admin/user_detail/
├── user_detail_screen.dart
├── user_detail_notifier.dart
└── sections/
    ├── role_specific_section.dart
    ├── bottom_nav_section.dart
    └── user_info/                           ← subfolder (punya 3 dialog)
        ├── user_info_section.dart
        ├── edit_user_dialog.dart            ← rename dari _EditUserDialog
        ├── edit_student_dialog.dart         ← rename dari _EditStudentDialog
        └── create_student_profile_dialog.dart ← ekstrak dari _showCreateStudentProfileDialog
```

---

## Apa yang Berubah vs Copy-Paste

| Kode | Yang dilakukan |
|---|---|
| Variabel `_userData`, `_studentData`, `_isLoading` | Jadi fields di `UserDetailState` |
| `setState(() { _userData = ...; })` | Ganti → `state = state.copyWith(userData: ...)` |
| `_showError(...)` | Ganti → `_ref.read(notificationProvider.notifier).showError(...)` |
| `_loadUserDetails()` isi logic | Copy-paste ke Notifier, ganti setState |
| `_createStudentProfile()` | Copy-paste ke Notifier |
| `_deleteUser()` | Copy-paste ke Notifier |
| `_getClasses()` | Copy-paste ke Notifier |
| `_generateStudentNumber()` | Copy-paste ke Notifier |
| `_buildInfoCard()`, `_buildInfoRow()` | Copy-paste ke Section sebagai method privat |
| `_buildUserSection()` UI-nya | Copy-paste ke `UserInfoSection.build()` |
| `_buildRoleSpecificSection()` UI-nya | Copy-paste ke `RoleSpecificSection.build()` |
| `_EditUserDialog` class | Copy-paste ke file baru, hapus `_` dari nama class |
| `_EditStudentDialog` class | Copy-paste ke file baru, hapus `_` dari nama class |
| Dialog buat profil siswa | Copy-paste konten `AlertDialog`-nya ke `CreateStudentProfileDialog` |
| `build()` Scaffold | Tulis ulang (lebih pendek, susun sections) |

---

## Pola Perubahan yang Terjadi (hanya 3 pola)

### Pola 1 — Ganti `setState`

```dart
// SEBELUM:
setState(() {
  _userData = users;
  _studentData = roleSpecificData;
  _isLoading = false;
});

// SESUDAH (di Notifier):
state = state.copyWith(
  userData: users,
  studentData: roleSpecificData,
  isLoading: false,
);
```

### Pola 2 — Ganti akses `_userData` / `_studentData` / `_isLoading` di UI

```dart
// SEBELUM (di build/section lama):
if (_isLoading) return CircularProgressIndicator();
Text(_userData!['full_name'])
Text(_studentData!['student_number'])

// SESUDAH (di Section baru, pakai ref.watch):
final state = ref.watch(userDetailProvider(userId));
if (state.isLoading) return CircularProgressIndicator();
Text(state.userData!['full_name'])
Text(state.studentData!['student_number'])
```

### Pola 3 — Ganti `widget.userId` di Notifier

```dart
// SEBELUM (di screen lama):
await Supabase.instance.client.rpc('...', params: {
  'p_user_id': widget.userId  // ← akses dari widget
});

// SESUDAH (di Notifier):
// userId sudah diterima di constructor:
class UserDetailNotifier extends StateNotifier<UserDetailState> {
  final String _userId; // ← simpan di sini

  UserDetailNotifier(this._ref, this._userId) : super(...);

  Future<void> loadUserDetails() async {
    await Supabase.instance.client.rpc('...', params: {
      'p_user_id': _userId  // ← akses dari field
    });
  }
}
```

---

## Catatan Khusus Screen Ini

### 1. `_EditUserDialog` dan `_EditStudentDialog` sudah setengah jalan

Dua class ini sudah dipisah dari widget utama (ada di baris 792 dan 929).
Yang perlu dilakukan **hanya**:
- Hapus `_` dari nama class: `_EditUserDialog` → `EditUserDialog`
- Pindahkan ke file terpisah
- Update import di tempat yang memanggilnya

### 2. `setState` di dalam `_EditStudentDialog` — jangan diubah

```dart
// Di _EditStudentDialogState._loadClasses():
setState(() {
  _classes = List<Map<String, dynamic>>.from(classes);
});
```

Ini `setState` milik dialog itu sendiri (bukan screen utama).
Dialog boleh punya state internal sendiri untuk hal-hal lokal seperti loading list kelas.
**Jangan dipindah ke Notifier.**

### 3. Screen ini read-only — tidak ada `_handleBack()` dengan konfirmasi

Tidak ada form yang bisa di-edit langsung di screen. Semua edit lewat dialog.
Jadi `_handleBack()` cukup `context.go('/admin/users')` tanpa dialog konfirmasi.

### 4. Provider family — cara deklarasi dan cara pakai

```dart
// Deklarasi provider (di bagian bawah notifier file):
final userDetailProvider = StateNotifierProvider
    .autoDispose
    .family<UserDetailNotifier, UserDetailState, String>(
  (ref, userId) => UserDetailNotifier(ref, userId),
);

// Cara pakai di Screen (userId dari widget parameter):
final state = ref.watch(userDetailProvider(widget.userId));

// Cara pakai di Section (userId diterima via constructor):
class UserInfoSection extends ConsumerWidget {
  final String userId;
  const UserInfoSection({super.key, required this.userId});

  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(userDetailProvider(userId));
    ...
  }
}
```
