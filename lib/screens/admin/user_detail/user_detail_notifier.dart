// ══════════════════════════════════════════════════════════════
// FILE   : user_detail_notifier.dart
// Fungsi : State management dan business logic untuk UserDetailScreen
// Provider: userDetailProvider (autoDispose.family — key: userId)
// ══════════════════════════════════════════════════════════════

import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../providers/notification_provider.dart';
import '../../../services/admin/admin_user_detail_service.dart';

// ══════════════════════════════════════════════════════════════
// STATE
// ══════════════════════════════════════════════════════════════

class UserDetailState {
  final Map<String, dynamic>? userData;
  final Map<String, dynamic>? teacherData;
  final Map<String, dynamic>? studentData;
  final List<Map<String, dynamic>> classes;
  final bool isLoading;

  const UserDetailState({
    this.userData,
    this.teacherData,
    this.studentData,
    this.classes = const [],
    this.isLoading = true,
  });

  UserDetailState copyWith({
    Map<String, dynamic>? userData,
    Map<String, dynamic>? teacherData,
    Map<String, dynamic>? studentData,
    List<Map<String, dynamic>>? classes,
    bool? isLoading,
    bool clearStudentData = false,
  }) {
    return UserDetailState(
      userData: userData ?? this.userData,
      teacherData: teacherData ?? this.teacherData,
      studentData: clearStudentData ? null : (studentData ?? this.studentData),
      classes: classes ?? this.classes,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

// ══════════════════════════════════════════════════════════════
// NOTIFIER
// ══════════════════════════════════════════════════════════════

class UserDetailNotifier extends StateNotifier<UserDetailState> {
  final Ref _ref;
  final String _userId;

  UserDetailNotifier(this._ref, this._userId) : super(const UserDetailState()) {
    loadUserDetails();
  }

  // ========= GROUP: Inisialisasi =========

  // Memuat detail user dan data role-specific via AdminUserDetailService
  // Dipanggil otomatis saat notifier dibuat dan saat tombol Refresh ditekan
  Future<void> loadUserDetails() async {
    debugPrint('=== [UserDetail] loadUserDetails() dipanggil ===');
    state = state.copyWith(isLoading: true);
    try {
      final result = await AdminUserDetailService.getUserDetail(_userId);
      final users = Map<String, dynamic>.from(result[0]);
      Map<String, dynamic>? roleSpecificData;

      if (users['role'] == 'Student') {
        try {
          roleSpecificData = await AdminUserDetailService.getStudentData(_userId);
        } catch (e) {
          debugPrint('[UserDetail] Student data not found: $e');
          roleSpecificData = null;
        }
      } else if (users['role'] == 'Teacher') {
        final teachingClassesCount =
            await AdminUserDetailService.countTeachingClasses(_userId);
        roleSpecificData = {
          'role': 'Teacher',
          'teaching_classes_count': teachingClassesCount,
        };
      }

      state = state.copyWith(
        userData: users,
        studentData: roleSpecificData,
        isLoading: false,
      );
      debugPrint('[UserDetail] Data berhasil dimuat: ${users['full_name']}');
    } catch (e, st) {
      debugPrint('[UserDetail] ERROR loadUserDetails: $e');
      debugPrint('[UserDetail] StackTrace: $st');
      state = state.copyWith(isLoading: false);
      _ref.read(notificationProvider.notifier).showError(
            'Gagal memuat detail user: $e',
          );
    }
  }

  // ========= GROUP: Load Classes =========

  // Memuat daftar kelas yang tersedia (untuk dropdown di dialog)
  // Dipanggil oleh: CreateStudentProfileDialog saat dibuka
  Future<void> loadClasses() async {
    debugPrint('=== [UserDetail] loadClasses() dipanggil ===');
    try {
      final result = await AdminUserDetailService.loadClassesForDropdown();
      state = state.copyWith(classes: result);
      debugPrint('[UserDetail] ${state.classes.length} kelas dimuat');
    } catch (e, st) {
      debugPrint('[UserDetail] ERROR loadClasses: $e');
      debugPrint('[UserDetail] StackTrace: $st');
    }
  }

  // ========= GROUP: Update User =========

  // Memperbarui data user (nama, telepon, role) via AdminUserDetailService
  // Dipanggil oleh: edit_user_dialog.dart → tombol Simpan
  // Return: true jika berhasil, false jika gagal
  Future<bool> updateUser({
    required String fullName,
    required String phone,
    required String role,
  }) async {
    debugPrint('=== [UserDetail] updateUser() dipanggil ===');
    try {
      await AdminUserDetailService.updateUserProfile(
        userId: _userId,
        fullName: fullName,
        phone: phone,
        role: role,
      );
      _ref.read(notificationProvider.notifier).showSuccess('Data user berhasil diperbarui');
      debugPrint('=== [UserDetail] updateUser() SELESAI ===');
      await loadUserDetails();
      return true;
    } catch (e, st) {
      debugPrint('[UserDetail] ERROR updateUser: $e');
      debugPrint('[UserDetail] StackTrace: $st');
      _ref.read(notificationProvider.notifier).showError('Gagal memperbarui data: $e');
      return false;
    }
  }

  // ========= GROUP: Student Profile =========

  // Generate nomor induk siswa otomatis
  // Dipanggil oleh: create_student_profile_dialog.dart
  String generateStudentNumber() {
    final random = Random();
    final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
    final last4 = timestamp.substring(timestamp.length - 4);
    final rand3 = (random.nextInt(900) + 100).toString();
    return 'STD$last4$rand3';
  }

  // Membuat profil siswa baru untuk user yang sudah ada via AdminUserDetailService
  // Dipanggil oleh: create_student_profile_dialog.dart → tombol Buat
  // Return: true jika berhasil, false jika gagal
  Future<bool> createStudentProfile({
    required String studentNumber,
    required String classId,
  }) async {
    debugPrint('=== [UserDetail] createStudentProfile() dipanggil ===');
    try {
      await AdminUserDetailService.createStudentProfile(
        userId: _userId,
        classId: classId,
        studentNumber: studentNumber,
      );
      _ref.read(notificationProvider.notifier).showSuccess('Profil siswa berhasil dibuat');
      debugPrint('=== [UserDetail] createStudentProfile() SELESAI ===');
      await loadUserDetails();
      return true;
    } catch (e, st) {
      debugPrint('[UserDetail] ERROR createStudentProfile: $e');
      debugPrint('[UserDetail] StackTrace: $st');
      _ref.read(notificationProvider.notifier).showError('Gagal membuat profil siswa: $e');
      return false;
    }
  }

  // Memperbarui data siswa (kelas) via AdminUserDetailService
  // Dipanggil oleh: edit_student_dialog.dart → tombol Simpan
  // Return: true jika berhasil, false jika gagal
  Future<bool> updateStudent({required String classId}) async {
    debugPrint('=== [UserDetail] updateStudent() dipanggil ===');
    try {
      await AdminUserDetailService.updateStudent(
        userId: _userId,
        classId: classId,
      );
      _ref.read(notificationProvider.notifier).showSuccess('Data siswa berhasil diperbarui');
      debugPrint('=== [UserDetail] updateStudent() SELESAI ===');
      await loadUserDetails();
      return true;
    } catch (e, st) {
      debugPrint('[UserDetail] ERROR updateStudent: $e');
      debugPrint('[UserDetail] StackTrace: $st');
      _ref.read(notificationProvider.notifier).showError('Gagal memperbarui data siswa: $e');
      return false;
    }
  }

  // ========= GROUP: Delete =========

  // Menghapus user beserta data role-specific terkait via AdminUserDetailService
  // Dipanggil oleh: user_info_section.dart → setelah dialog konfirmasi
  // Return: true jika berhasil, false jika gagal
  Future<bool> deleteUser() async {
    debugPrint('=== [UserDetail] deleteUser() dipanggil ===');
    try {
      await AdminUserDetailService.deleteUserWithProfile(
        userId: _userId,
        hasStudentProfile:
            state.userData?['role'] == 'Student' && state.studentData != null,
      );
      _ref.read(notificationProvider.notifier).showSuccess('User berhasil dihapus');
      debugPrint('=== [UserDetail] deleteUser() SELESAI ===');
      return true;
    } catch (e, st) {
      debugPrint('[UserDetail] ERROR deleteUser: $e');
      debugPrint('[UserDetail] StackTrace: $st');
      _ref.read(notificationProvider.notifier).showError('Gagal menghapus user: $e');
      return false;
    }
  }
}

// ══════════════════════════════════════════════════════════════
// PROVIDER
// ══════════════════════════════════════════════════════════════

final userDetailProvider = StateNotifierProvider.autoDispose
    .family<UserDetailNotifier, UserDetailState, String>(
  (ref, userId) => UserDetailNotifier(ref, userId),
);
