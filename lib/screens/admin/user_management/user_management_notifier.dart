// ══════════════════════════════════════════════════════════════
// FILE   : user_management_notifier.dart
// Fungsi : State management dan business logic untuk Manajemen User
// Provider: userManagementProvider (autoDispose)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../providers/notification_provider.dart';
import '../../../services/admin/admin_user_service.dart';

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
      final users = await AdminUserService.getAllUsers();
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
      final result = await AdminUserService.createUser(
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
      final result = await AdminUserService.updateUser(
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
      final result = await AdminUserService.deleteUser(userId);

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