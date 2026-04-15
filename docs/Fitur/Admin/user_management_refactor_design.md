# Contoh Refactoring: UserManagementScreen
**Tanggal:** 2026-04-15
**File asal:** `lib/screens/admin/user_management_screen.dart` (834 baris)
**Tujuan:** Dokumen ini adalah panduan langkah demi langkah cara merefactor screen ini secara manual. Gunakan sebagai referensi konkret saat membaca `refactoring-manual-blueprint.md`.

---

## Fase 0: Hasil Analisis Screen

### Apa yang ditemukan di file lama

#### setState() yang ditemukan → ini STATE, pindah ke Notifier

```dart
// Baris 42-44 — saat data user berhasil dimuat
setState(() {
  _allUsers = users;       // ← state
  _filteredUsers = users;  // ← state
});

// Baris 52-63 — saat filter berubah
setState(() {
  _filteredUsers = _allUsers.where((user) { ... }).toList();  // ← state
});

// Baris 633 — saat chip role diklik
setState(() {
  _selectedRole = role;   // ← state
  _filterUsers();
});
```

#### Method `_namaMethod()` → ini LOGIC, pindah ke Notifier

```dart
_loadUsers()        → loadUsers() di Notifier
_filterUsers()      → filterUsers() dipanggil dari updateSearch() dan updateRoleFilter()
_createUser()       → createUser() di Notifier
_updateUser()       → updateUser() di Notifier
_performDeleteUser()→ deleteUser() di Notifier
```

#### Method yang TETAP (UI concern, bukan logic bisnis)

```dart
_showAddUserDialog()  → kontennya dipindah ke AddUserDialog (file dialog baru)
_showEditUserDialog() → kontennya dipindah ke EditUserDialog (file dialog baru)
_deleteUser()         → dialog konfirmasi tetap di section
_buildUserCard()      → dipindah ke UserListSection sebagai sub-widget
_getRoleColor()       → helper UI, tetap di section
_getRoleIcon()        → helper UI, tetap di section
_formatDate()         → helper UI, tetap di section
```

#### Blok UI yang berdiri sendiri → ini SECTION

```dart
// build() baris 576-648 — Container dengan search bar + filter chip
Container(
  child: Column(children: [
    TextField(/* search */),
    SingleChildScrollView(/* filter chips */),
  ]),
)
// → SearchFilterSection

// build() baris 649-688 — Expanded dengan ListView + empty state
Expanded(
  child: _filteredUsers.isEmpty ? Center(...) : ListView.builder(...)
)
// → UserListSection

// baris 696 — bottom navigation
bottomNavigationBar: AdminBottomNavigation(currentIndex: 1)
// → BottomNavSection
```

#### showDialog() yang ditemukan → ini DIALOG, pisah ke file

```dart
_showAddUserDialog()  → AddUserDialog  (form panjang: nama, email, password, role)
_showEditUserDialog() → EditUserDialog (form: nama, telepon, role)
// Dialog konfirmasi hapus dibiarkan inline di UserListSection (cukup pendek)
```

#### initState() dan dispose()

```dart
initState() {
  _loadUsers();                              // → pindah ke Notifier (loadInitialData)
  _searchController.addListener(_filterUsers); // → tetap di screen, panggil notifier
}

dispose() {
  _searchController.dispose();  // → tetap di screen (controller milik screen)
}
```

---

### Tabel analisis lengkap

```
SCREEN: UserManagementScreen
Baris : 834 baris

STATE yang ada (pindah ke Notifier):
  - _selectedRole (String)                      → selectedRole
  - _allUsers (List<Map<String, dynamic>>)       → allUsers
  - _filteredUsers (List<Map<String, dynamic>>)  → filteredUsers

UI CONCERN (tetap di screen):
  - _searchController (TextEditingController)    → tetap di screen

SECTION yang teridentifikasi:
  - SearchFilterSection  → sections/search_filter_section.dart
  - UserListSection      → sections/user_list/user_list_section.dart (perlu subfolder)
  - BottomNavSection     → sections/bottom_nav_section.dart

DIALOG yang ada:
  - AddUserDialog  → sections/user_list/add_user_dialog.dart
  - EditUserDialog → sections/user_list/edit_user_dialog.dart

PROVIDER TYPE: Biasa (tidak butuh parameter dari route)

TIMER / SUBSCRIPTION: Tidak ada
```

---

## Fase 1: Struktur Folder Target

Buat folder dan file ini (belum perlu diisi, cukup buat dulu):

```
lib/screens/admin/user_management/
├── user_management_screen.dart
├── user_management_notifier.dart
└── sections/
    ├── search_filter_section.dart
    ├── bottom_nav_section.dart
    └── user_list/                          ← subfolder (punya 2 dialog)
        ├── user_list_section.dart
        ├── add_user_dialog.dart
        └── edit_user_dialog.dart
```

> **Kenapa `user_list/` perlu subfolder?**
> Karena section ini punya 2 file pendukung: `add_user_dialog.dart` dan `edit_user_dialog.dart`.
> Aturan: lebih dari 1 file pendukung → buat subfolder.

---

## Fase 2: Buat Notifier

Buat file `user_management_notifier.dart`. Isinya:

### Bagian 1 — UserManagementState

State adalah kumpulan semua data yang sebelumnya tersebar di variabel `_allUsers`, `_filteredUsers`, `_selectedRole` di widget lama.

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : user_management_notifier.dart
// Fungsi : State management dan business logic untuk Manajemen User
// Provider: userManagementProvider (autoDispose)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../providers/notification_provider.dart';
import '../../../services/admin_service.dart';

// ══════════════════════════════════════════════════════════════
// STATE
// ══════════════════════════════════════════════════════════════

class UserManagementState {
  final List<Map<String, dynamic>> allUsers;      // semua user dari Supabase
  final List<Map<String, dynamic>> filteredUsers; // yang ditampilkan setelah filter
  final String selectedRole;                      // filter role yang aktif
  final String searchQuery;                       // teks pencarian saat ini
  final bool isLoading;

  const UserManagementState({
    this.allUsers = const [],
    this.filteredUsers = const [],
    this.selectedRole = 'All',
    this.searchQuery = '',
    this.isLoading = false,
  });

  // Computed getter — dihitung otomatis, tidak perlu disimpan sebagai field
  bool get isEmpty => allUsers.isEmpty;
  bool get hasFilter => selectedRole != 'All' || searchQuery.isNotEmpty;

  UserManagementState copyWith({
    List<Map<String, dynamic>>? allUsers,
    List<Map<String, dynamic>>? filteredUsers,
    String? selectedRole,
    String? searchQuery,
    bool? isLoading,
  }) {
    return UserManagementState(
      allUsers: allUsers ?? this.allUsers,
      filteredUsers: filteredUsers ?? this.filteredUsers,
      selectedRole: selectedRole ?? this.selectedRole,
      searchQuery: searchQuery ?? this.searchQuery,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}
```

### Bagian 2 — UserManagementNotifier

Notifier berisi semua method yang sebelumnya ada di `_UserManagementScreenState`.

```dart
// ══════════════════════════════════════════════════════════════
// NOTIFIER
// ══════════════════════════════════════════════════════════════

class UserManagementNotifier extends StateNotifier<UserManagementState> {
  final Ref _ref;

  UserManagementNotifier(this._ref) : super(const UserManagementState()) {
    loadUsers(); // otomatis load saat halaman dibuka
  }

  // ========= GROUP: Inisialisasi =========

  // Memuat semua user dari AdminService
  // Dipanggil otomatis saat notifier dibuat dan saat tombol Refresh ditekan
  Future<void> loadUsers() async {
    debugPrint('=== [UserManagement] loadUsers() dipanggil ===');
    state = state.copyWith(isLoading: true);
    try {
      final users = await AdminService.getAllUsers();
      final userList = List<Map<String, dynamic>>.from(users);
      state = state.copyWith(
        allUsers: userList,
        filteredUsers: userList,  // awalnya tampilkan semua
        isLoading: false,
      );
      debugPrint('[UserManagement] Berhasil memuat ${userList.length} user');
    } catch (e, st) {
      debugPrint('[UserManagement] ERROR loadUsers: $e');
      debugPrint('[UserManagement] StackTrace: $st');
      state = state.copyWith(isLoading: false);
      _ref.read(notificationProvider.notifier).showError('Gagal memuat data users: $e');
    }
  }

  // ========= GROUP: Filter & Search =========

  // Memperbarui teks pencarian dan menjalankan filter ulang
  // Dipanggil oleh: search_filter_section.dart → TextField onChanged
  void updateSearch(String query) {
    state = state.copyWith(searchQuery: query);
    _applyFilter();
  }

  // Memperbarui filter role dan menjalankan filter ulang
  // Dipanggil oleh: search_filter_section.dart → FilterChip onSelected
  void updateRoleFilter(String role) {
    state = state.copyWith(selectedRole: role);
    _applyFilter();
  }

  // Menjalankan filter berdasarkan searchQuery dan selectedRole yang aktif
  // Dipanggil internal setiap kali filter berubah
  void _applyFilter() {
    final query = state.searchQuery.toLowerCase();
    final role = state.selectedRole;

    final filtered = state.allUsers.where((user) {
      final matchesSearch =
          user['full_name']?.toString().toLowerCase().contains(query) == true ||
          user['email']?.toString().toLowerCase().contains(query) == true;

      final matchesRole = role == 'All' || user['role']?.toString() == role;

      return matchesSearch && matchesRole;
    }).toList();

    state = state.copyWith(filteredUsers: filtered);
  }

  // ========= GROUP: CRUD User =========

  // Membuat user baru via AdminService
  // Dipanggil oleh: add_user_dialog.dart → tombol Tambah
  // Return: true jika berhasil, false jika gagal
  Future<bool> createUser({
    required String email,
    required String fullName,
    required String password,
    required String role,
    String? phone,
  }) async {
    debugPrint('=== [UserManagement] createUser() dipanggil ===');
    try {
      final result = await AdminService.createUser(
        email: email,
        password: password,
        fullName: fullName,
        role: role,
        phone: phone?.isEmpty == true ? null : phone,
      );

      if (result['success'] != true) {
        throw Exception(result['error'] ?? 'Gagal membuat user');
      }

      _ref.read(notificationProvider.notifier).showSuccess(
        'User berhasil ditambahkan!\nEmail: $email',
      );
      debugPrint('=== [UserManagement] createUser() SELESAI ===');
      await loadUsers(); // refresh daftar
      return true;
    } catch (e, st) {
      debugPrint('[UserManagement] ERROR createUser: $e');
      debugPrint('[UserManagement] StackTrace: $st');
      _ref.read(notificationProvider.notifier).showError('Gagal menambahkan user: $e');
      return false;
    }
  }

  // Memperbarui data user yang sudah ada
  // Dipanggil oleh: edit_user_dialog.dart → tombol Simpan
  // Return: true jika berhasil, false jika gagal
  Future<bool> updateUser({
    required String userId,
    required String fullName,
    required String role,
    String? phone,
  }) async {
    debugPrint('=== [UserManagement] updateUser() dipanggil ===');
    try {
      final result = await AdminService.updateUser(
        userId: userId,
        fullName: fullName,
        role: role,
        phone: phone?.isEmpty == true ? null : phone,
      );

      if (result['success'] != true) {
        throw Exception(result['error'] ?? 'Gagal memperbarui user');
      }

      _ref.read(notificationProvider.notifier).showSuccess('User berhasil diperbarui');
      debugPrint('=== [UserManagement] updateUser() SELESAI ===');
      await loadUsers(); // refresh daftar
      return true;
    } catch (e, st) {
      debugPrint('[UserManagement] ERROR updateUser: $e');
      debugPrint('[UserManagement] StackTrace: $st');
      _ref.read(notificationProvider.notifier).showError('Gagal memperbarui user: $e');
      return false;
    }
  }

  // Menghapus user berdasarkan ID
  // Dipanggil oleh: user_list_section.dart → setelah dialog konfirmasi
  // Return: true jika berhasil, false jika gagal
  Future<bool> deleteUser(String userId) async {
    debugPrint('=== [UserManagement] deleteUser() dipanggil ===');
    try {
      final result = await AdminService.deleteUser(userId);

      if (result['success'] != true) {
        throw Exception(result['error'] ?? 'Gagal menghapus user');
      }

      _ref.read(notificationProvider.notifier).showSuccess('User berhasil dihapus');
      debugPrint('=== [UserManagement] deleteUser() SELESAI ===');
      await loadUsers(); // refresh daftar
      return true;
    } catch (e, st) {
      debugPrint('[UserManagement] ERROR deleteUser: $e');
      debugPrint('[UserManagement] StackTrace: $st');
      _ref.read(notificationProvider.notifier).showError('Gagal menghapus user: $e');
      return false;
    }
  }
}

// ══════════════════════════════════════════════════════════════
// PROVIDER — letakkan di baris paling bawah file
// ══════════════════════════════════════════════════════════════

final userManagementProvider = StateNotifierProvider
    .autoDispose<UserManagementNotifier, UserManagementState>(
  (ref) => UserManagementNotifier(ref),
);
```

---

## Fase 3: Buat Sections

Buat dari yang paling sederhana dulu.

### Section 1 — BottomNavSection (paling simpel)

File: `sections/bottom_nav_section.dart`

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : bottom_nav_section.dart
// SECTION: Bottom Navigation
// Fungsi : Menampilkan AdminBottomNavigation dengan index aktif = 1
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import '../../../../widgets/admin_bottom_navigation.dart';

class BottomNavSection extends StatelessWidget {
  const BottomNavSection({super.key});

  @override
  Widget build(BuildContext context) {
    return AdminBottomNavigation(currentIndex: 1);
  }
}
```

> **Kenapa `StatelessWidget`, bukan `ConsumerWidget`?**
> Section ini tidak butuh state apapun dari Notifier — hanya menampilkan
> navigasi dengan index yang sudah pasti (1). Jadi `StatelessWidget` cukup.

---

### Section 2 — SearchFilterSection

File: `sections/search_filter_section.dart`

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : search_filter_section.dart
// SECTION: Search & Filter
// Fungsi : Menampilkan search bar dan filter chip berdasarkan role
// State  : UserManagementState via userManagementProvider
// Methods: updateSearch(), updateRoleFilter()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../user_management_notifier.dart';

class SearchFilterSection extends ConsumerWidget {
  // controller diterima dari screen — ini UI concern yang valid
  final TextEditingController searchController;

  const SearchFilterSection({
    super.key,
    required this.searchController,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(userManagementProvider);
    final notifier = ref.read(userManagementProvider.notifier);

    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        boxShadow: [
          BoxShadow(
            color: AppTheme.grey500.withValues(alpha: 0.1),
            spreadRadius: 1,
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Search Bar
          TextField(
            controller: searchController,
            decoration: InputDecoration(
              hintText: 'Cari user berdasarkan nama atau email...',
              hintStyle: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant),
              prefixIcon: Icon(Icons.search,
                  color: Theme.of(context).colorScheme.primary),
              suffixIcon: state.searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        searchController.clear();
                        notifier.updateSearch('');
                      },
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                borderSide: BorderSide(color: AppTheme.grey300),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                borderSide: const BorderSide(color: AppTheme.primaryBlue),
              ),
              filled: true,
              fillColor: Theme.of(context).colorScheme.surfaceContainer,
            ),
            onChanged: notifier.updateSearch, // langsung panggil notifier
          ),
          const SizedBox(height: 16),
          // Role Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['All', 'Admin', 'Teacher', 'Student'].map((role) {
                final isSelected = state.selectedRole == role;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(role),
                    selected: isSelected,
                    onSelected: (_) => notifier.updateRoleFilter(role),
                    backgroundColor:
                        Theme.of(context).colorScheme.surfaceContainer,
                    selectedColor:
                        AppTheme.primaryBlue.withValues(alpha: 0.2),
                    checkmarkColor: AppTheme.primaryBlue,
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}
```

---

### Section 3 — Dialog (Add & Edit)

**File: `sections/user_list/add_user_dialog.dart`**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : add_user_dialog.dart
// Fungsi : Dialog form untuk menambah user baru
// State  : UserManagementState via userManagementProvider
// Methods: createUser()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../user_management_notifier.dart';

class AddUserDialog extends ConsumerStatefulWidget {
  const AddUserDialog({super.key});

  @override
  ConsumerState<AddUserDialog> createState() => _AddUserDialogState();
}

class _AddUserDialogState extends ConsumerState<AddUserDialog> {
  // Controller dipegang dialog karena dialog yang "memiliki" form ini
  final _emailController = TextEditingController();
  final _fullNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  String _selectedRole = 'Student';
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _fullNameController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  // Validasi form — dilakukan di widget (bukan notifier) karena ini validasi UI
  String? _validate() {
    if (_emailController.text.trim().isEmpty ||
        _fullNameController.text.trim().isEmpty ||
        _passwordController.text.trim().isEmpty) {
      return 'Email, nama lengkap, dan password wajib diisi';
    }
    if (_passwordController.text.trim().length < 6) {
      return 'Password minimal 6 karakter';
    }
    if (_passwordController.text.trim() != _confirmPasswordController.text.trim()) {
      return 'Password dan konfirmasi password tidak sama';
    }
    return null; // null = valid
  }

  Future<void> _handleSubmit() async {
    final error = _validate();
    if (error != null) {
      // tampilkan error via notifier
      ref.read(userManagementProvider.notifier);
      // atau cukup pakai SnackBar lokal untuk validasi UI
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: Colors.red),
      );
      return;
    }

    final success = await ref.read(userManagementProvider.notifier).createUser(
      email: _emailController.text.trim(),
      fullName: _fullNameController.text.trim(),
      password: _passwordController.text.trim(),
      role: _selectedRole,
      phone: _phoneController.text.trim(),
    );

    if (success && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tambah User Baru'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _fullNameController,
              decoration: const InputDecoration(
                labelText: 'Nama Lengkap',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _emailController,
              decoration: const InputDecoration(
                labelText: 'Email',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 16),
            StatefulBuilder(
              builder: (_, setState) => Column(
                children: [
                  TextField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        icon: Icon(_obscurePassword
                            ? Icons.visibility
                            : Icons.visibility_off),
                        onPressed: () =>
                            setState(() => _obscurePassword = !_obscurePassword),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _confirmPasswordController,
                    obscureText: _obscureConfirmPassword,
                    decoration: InputDecoration(
                      labelText: 'Konfirmasi Password',
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        icon: Icon(_obscureConfirmPassword
                            ? Icons.visibility
                            : Icons.visibility_off),
                        onPressed: () => setState(() =>
                            _obscureConfirmPassword = !_obscureConfirmPassword),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _phoneController,
              decoration: const InputDecoration(
                labelText: 'No. Telepon (Opsional)',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _selectedRole,
              decoration: const InputDecoration(
                labelText: 'Role',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'Student', child: Text('Student')),
                DropdownMenuItem(value: 'Teacher', child: Text('Teacher')),
                DropdownMenuItem(value: 'Admin', child: Text('Admin')),
              ],
              onChanged: (value) => _selectedRole = value!,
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
          child: const Text('Tambah'),
        ),
      ],
    );
  }
}
```

**File: `sections/user_list/edit_user_dialog.dart`**

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : edit_user_dialog.dart
// Fungsi : Dialog form untuk mengedit data user yang sudah ada
// State  : UserManagementState via userManagementProvider
// Methods: updateUser()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../user_management_notifier.dart';

class EditUserDialog extends ConsumerStatefulWidget {
  // Data user yang akan diedit diterima via constructor — ini valid karena
  // data ini adalah "konteks dialog", bukan state yang perlu di-watch
  final Map<String, dynamic> user;

  const EditUserDialog({super.key, required this.user});

  @override
  ConsumerState<EditUserDialog> createState() => _EditUserDialogState();
}

class _EditUserDialogState extends ConsumerState<EditUserDialog> {
  late final TextEditingController _fullNameController;
  late final TextEditingController _phoneController;
  late String _selectedRole;

  @override
  void initState() {
    super.initState();
    // Pre-fill dari data user yang sudah ada
    _fullNameController = TextEditingController(
        text: widget.user['full_name']?.toString() ?? '');
    _phoneController = TextEditingController(
        text: widget.user['phone']?.toString() ?? '');
    _selectedRole = widget.user['role']?.toString() ?? 'Student';
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    final success = await ref.read(userManagementProvider.notifier).updateUser(
      userId: widget.user['id'],
      fullName: _fullNameController.text.trim(),
      role: _selectedRole,
      phone: _phoneController.text.trim(),
    );

    if (success && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Edit User: ${widget.user['full_name']}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _fullNameController,
              decoration: const InputDecoration(
                labelText: 'Nama Lengkap',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _phoneController,
              decoration: const InputDecoration(
                labelText: 'No. Telepon',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _selectedRole,
              decoration: const InputDecoration(
                labelText: 'Role',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'Student', child: Text('Student')),
                DropdownMenuItem(value: 'Teacher', child: Text('Teacher')),
                DropdownMenuItem(value: 'Admin', child: Text('Admin')),
              ],
              onChanged: (value) => _selectedRole = value!,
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
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
```

---

### Section 4 — UserListSection (paling kompleks, buat terakhir)

File: `sections/user_list/user_list_section.dart`

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : user_list_section.dart
// SECTION: User List
// Fungsi : Menampilkan daftar user yang sudah terfilter,
//          termasuk empty state dan aksi edit/hapus per user
// State  : UserManagementState via userManagementProvider
// Methods: deleteUser()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../theme/app_theme.dart';
import '../../user_management_notifier.dart';
import 'add_user_dialog.dart';
import 'edit_user_dialog.dart';

class UserListSection extends ConsumerWidget {
  const UserListSection({super.key});

  // Dialog konfirmasi hapus — cukup pendek, tidak perlu file tersendiri
  Future<void> _confirmDelete(
      BuildContext context, WidgetRef ref, Map<String, dynamic> user) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Hapus User'),
        content: Text(
            'Apakah Anda yakin ingin menghapus user "${user['full_name']}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(userManagementProvider.notifier).deleteUser(user['id']);
    }
  }

  // Helper UI — warna per role (tidak perlu di Notifier karena murni tampilan)
  Color _getRoleColor(String role) {
    switch (role) {
      case 'Admin':
        return AppTheme.accentYellowOrange;
      case 'Teacher':
        return AppTheme.materialGreen;
      case 'Student':
        return AppTheme.primaryBlue;
      default:
        return AppTheme.navyDarkGray;
    }
  }

  IconData _getRoleIcon(String role) {
    switch (role) {
      case 'Admin':
        return Icons.admin_panel_settings;
      case 'Teacher':
        return Icons.school;
      case 'Student':
        return Icons.person;
      default:
        return Icons.person_outline;
    }
  }

  String _formatDate(String? dateString) {
    if (dateString == null) return 'Unknown';
    try {
      final date = DateTime.parse(dateString);
      return '${date.day}/${date.month}/${date.year}';
    } catch (_) {
      return 'Invalid date';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(userManagementProvider);

    if (state.filteredUsers.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.people_outline,
              size: 64,
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            Text(
              state.isEmpty
                  ? 'Tidak ada data user'
                  : 'Tidak ada user yang cocok dengan filter',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            if (state.isEmpty)
              TextButton(
                onPressed: () =>
                    ref.read(userManagementProvider.notifier).loadUsers(),
                child: const Text('Refresh Data'),
              ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      itemCount: state.filteredUsers.length,
      itemBuilder: (context, index) {
        final user = state.filteredUsers[index];
        final role = user['role']?.toString() ?? 'Unknown';
        final roleColor = _getRoleColor(role);

        return Padding(
          padding: const EdgeInsets.only(bottom: AppTheme.spacingMd),
          child: InkWell(
            onTap: () => context.go('/admin/user-detail/${user['id']}'),
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            child: Card(
              elevation: AppTheme.elevationSm,
              color: Theme.of(context).colorScheme.surfaceContainer,
              child: Padding(
                padding: const EdgeInsets.all(AppTheme.spacingMd),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: roleColor,
                          child: Icon(_getRoleIcon(role),
                              color: AppTheme.pureWhite, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user['full_name']?.toString() ?? 'Unknown',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              Text(
                                user['email']?.toString() ?? 'No email',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                    ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: roleColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            role,
                            style: TextStyle(
                              color: roleColor,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.arrow_forward_ios,
                            size: 16, color: AppTheme.navyDarkGray),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (user['phone']?.toString().isNotEmpty == true)
                      Row(
                        children: [
                          Icon(Icons.phone,
                              size: 16,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant),
                          const SizedBox(width: 4),
                          Text(user['phone'].toString(),
                              style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.calendar_today,
                            size: 16,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant),
                        const SizedBox(width: 4),
                        Text(
                          'Dibuat: ${_formatDate(user['created_at'])}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton.icon(
                          onPressed: () => showDialog(
                            context: context,
                            builder: (_) => EditUserDialog(user: user),
                          ),
                          icon: const Icon(Icons.edit, size: 16),
                          label: const Text('Edit'),
                          style: TextButton.styleFrom(
                              foregroundColor: AppTheme.primaryBlue),
                        ),
                        const SizedBox(width: 8),
                        TextButton.icon(
                          onPressed: () =>
                              _confirmDelete(context, ref, user),
                          icon: const Icon(Icons.delete, size: 16),
                          label: const Text('Hapus'),
                          style: TextButton.styleFrom(
                              foregroundColor: AppTheme.materialRed),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
```

---

## Fase 4: Buat Screen Baru

File: `user_management_screen.dart` (yang baru, di dalam folder)

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : user_management_screen.dart
// Fungsi : Entry point halaman Manajemen User
//          Hanya berisi Scaffold, AppBar, dan susunan section
// Provider: userManagementProvider
// Note   : searchController dipegang screen karena merupakan
//          infrastruktur UI, bukan business state
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/responsive_layout_wrapper.dart';
import 'user_management_notifier.dart';
import 'sections/search_filter_section.dart';
import 'sections/bottom_nav_section.dart';
import 'sections/user_list/user_list_section.dart';
import 'sections/user_list/add_user_dialog.dart';

class UserManagementScreen extends ConsumerStatefulWidget {
  const UserManagementScreen({super.key});

  @override
  ConsumerState<UserManagementScreen> createState() =>
      _UserManagementScreenState();
}

class _UserManagementScreenState extends ConsumerState<UserManagementScreen> {
  // Controller milik screen karena ini infrastruktur UI
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Sambungkan controller ke notifier — saat teks berubah, panggil notifier
    _searchController.addListener(() {
      ref.read(userManagementProvider.notifier).updateSearch(_searchController.text);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final layout = Scaffold(
      appBar: AppBar(
        title: const Text('Manajemen User'),
        backgroundColor: AppTheme.primaryBlue,
        foregroundColor: AppTheme.pureWhite,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: () =>
                ref.read(userManagementProvider.notifier).loadUsers(),
          ),
        ],
      ),
      body: Column(
        children: [
          SearchFilterSection(searchController: _searchController),
          const Expanded(child: UserListSection()),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showDialog(
          context: context,
          builder: (_) => const AddUserDialog(),
        ),
        backgroundColor: AppTheme.materialGreen,
        child: const Icon(Icons.add, color: AppTheme.pureWhite),
      ),
      bottomNavigationBar: const BottomNavSection(),
    );

    return ResponsiveLayoutWrapper(
      mobileChild: layout,
      webChild: Scaffold(
        // Web tidak perlu bottom nav
        appBar: AppBar(
          title: const Text('Manajemen User'),
          backgroundColor: AppTheme.primaryBlue,
          foregroundColor: AppTheme.pureWhite,
        ),
        body: Column(
          children: [
            SearchFilterSection(searchController: _searchController),
            const Expanded(child: UserListSection()),
          ],
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () => showDialog(
            context: context,
            builder: (_) => const AddUserDialog(),
          ),
          backgroundColor: AppTheme.materialGreen,
          child: const Icon(Icons.add, color: AppTheme.pureWhite),
        ),
      ),
    );
  }
}
```

---

## Fase 5: Switch Router & Test

Di `app_router.dart`, ganti import:

```dart
// Hapus baris ini:
import 'screens/admin/user_management_screen.dart';

// Ganti dengan:
import 'screens/admin/user_management/user_management_screen.dart';
// (nama class-nya tetap sama: UserManagementScreen)
```

Lakukan **hot restart**, lalu centang checklist:

```
□ Halaman Manajemen User bisa dibuka
□ Daftar user tampil
□ Search berfungsi (filter real-time saat mengetik)
□ Filter chip role berfungsi
□ Tombol Tambah → dialog AddUser muncul → user berhasil dibuat
□ Tombol Edit → dialog EditUser muncul → perubahan tersimpan
□ Tombol Hapus → dialog konfirmasi muncul → user berhasil dihapus
□ Klik kartu user → navigasi ke halaman detail
□ Tombol Refresh → data diload ulang
□ Debug log muncul di console dengan prefix [UserManagement]
```

---

## Fase 6: Cleanup

```bash
# Pastikan tidak ada error
dart analyze lib/screens/admin/user_management/

# Hapus file lama
# (hapus: lib/screens/admin/user_management_screen.dart)

# Verifikasi lagi setelah dihapus
dart analyze

# Commit
git add lib/screens/admin/user_management/
git commit -m "refactor: UserManagementScreen ke folder user_management/"
```

Lalu update tabel riwayat di `refactoring-screen-blueprint.md`:
```
| 2026-04-15 | UserManagementScreen | Admin | docs/Fitur/Admin/user_management_refactor_design.md |
```

---

## Ringkasan: Apa yang Dipindahkan ke Mana

| Dari file lama | Dipindahkan ke |
|---|---|
| `_allUsers`, `_filteredUsers`, `_selectedRole` | `UserManagementState` |
| `_loadUsers()` | `UserManagementNotifier.loadUsers()` |
| `_filterUsers()` | `UserManagementNotifier._applyFilter()` |
| `_createUser()` | `UserManagementNotifier.createUser()` |
| `_updateUser()` | `UserManagementNotifier.updateUser()` |
| `_performDeleteUser()` | `UserManagementNotifier.deleteUser()` |
| Search bar + filter chips (UI) | `SearchFilterSection` |
| `_buildUserCard()` + list (UI) | `UserListSection` |
| `_showAddUserDialog()` konten | `AddUserDialog` |
| `_showEditUserDialog()` konten | `EditUserDialog` |
| `AdminBottomNavigation` | `BottomNavSection` |
| `_searchController` | Tetap di screen |
| `_getRoleColor()`, `_getRoleIcon()`, `_formatDate()` | Tetap di `UserListSection` (helper UI) |
