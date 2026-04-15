// ══════════════════════════════════════════════════════════════
// FILE   : class_detail_notifier.dart
// Fungsi : State management dan business logic untuk ClassDetailScreen
// Provider: classDetailProvider (autoDispose.family — key: classId)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../providers/notification_provider.dart';
import '../../../services/admin/admin_class_service.dart';

// ══════════════════════════════════════════════════════════════
// STATE
// ══════════════════════════════════════════════════════════════

class ClassDetailState {
  final Map<String, dynamic>? classData;
  final List<Map<String, dynamic>> students;
  final bool isLoading;

  const ClassDetailState({
    this.classData,
    this.students = const [],
    this.isLoading = true,
  });

  ClassDetailState copyWith({
    Map<String, dynamic>? classData,
    List<Map<String, dynamic>>? students,
    bool? isLoading,
  }) {
    return ClassDetailState(
      classData: classData ?? this.classData,
      students: students ?? this.students,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

// ══════════════════════════════════════════════════════════════
// NOTIFIER
// ══════════════════════════════════════════════════════════════

class ClassDetailNotifier extends StateNotifier<ClassDetailState> {
  final Ref _ref;
  final String classId;

  ClassDetailNotifier(this._ref, this.classId) : super(const ClassDetailState()) {
    loadClassDetails();
  }

  // ========= GROUP: Inisialisasi =========

  // Memuat data kelas dan daftar siswa via AdminClassService
  // Dipanggil otomatis saat notifier dibuat dan saat tombol Refresh ditekan
  Future<void> loadClassDetails() async {
    debugPrint('=== [ClassDetail] loadClassDetails() dipanggil ===');
    state = state.copyWith(isLoading: true);
    try {
      final classData = await AdminClassService.getClassDetail(classId);
      final students = await AdminClassService.getClassStudents(classId);

      state = state.copyWith(
        classData: classData,
        students: students,
        isLoading: false,
      );
      debugPrint('[ClassDetail] Data berhasil dimuat: ${students.length} siswa');
    } catch (e, st) {
      debugPrint('[ClassDetail] ERROR loadClassDetails: $e');
      debugPrint('[ClassDetail] StackTrace: $st');
      state = state.copyWith(isLoading: false);
      _ref.read(notificationProvider.notifier).showError('Gagal memuat detail kelas: $e');
    }
  }

  // ========= GROUP: CRUD Kelas =========

  // Memperbarui data kelas via AdminClassService
  // Dipanggil oleh: edit_class_dialog.dart → tombol Simpan
  // Return: true jika berhasil, false jika gagal
  Future<bool> updateClass({
    required String name,
    required String description,
    required int gradeLevel,
  }) async {
    debugPrint('=== [ClassDetail] updateClass() dipanggil ===');
    try {
      await AdminClassService.updateClass(
        classId: classId,
        name: name,
        gradeLevel: gradeLevel,
        description: description.isEmpty ? null : description,
      );
      _ref.read(notificationProvider.notifier).showSuccess('Kelas berhasil diperbarui');
      debugPrint('=== [ClassDetail] updateClass() SELESAI ===');
      await loadClassDetails();
      return true;
    } catch (e, st) {
      debugPrint('[ClassDetail] ERROR updateClass: $e');
      debugPrint('[ClassDetail] StackTrace: $st');
      _ref.read(notificationProvider.notifier).showError('Gagal memperbarui kelas: $e');
      return false;
    }
  }

  // Menghapus kelas via AdminClassService
  // Dipanggil oleh: class_info_section.dart → setelah dialog konfirmasi hapus
  // Return: true jika berhasil, false jika gagal
  Future<bool> deleteClass() async {
    debugPrint('=== [ClassDetail] deleteClass() dipanggil ===');
    if (state.students.isNotEmpty) {
      _ref.read(notificationProvider.notifier).showError(
        'Tidak dapat menghapus kelas yang memiliki siswa. Pindahkan siswa terlebih dahulu.',
      );
      return false;
    }
    try {
      await AdminClassService.deleteClass(classId);
      _ref.read(notificationProvider.notifier).showSuccess('Kelas berhasil dihapus');
      debugPrint('=== [ClassDetail] deleteClass() SELESAI ===');
      return true;
    } catch (e, st) {
      debugPrint('[ClassDetail] ERROR deleteClass: $e');
      debugPrint('[ClassDetail] StackTrace: $st');
      _ref.read(notificationProvider.notifier).showError('Gagal menghapus kelas: $e');
      return false;
    }
  }
}

// ══════════════════════════════════════════════════════════════
// PROVIDER
// ══════════════════════════════════════════════════════════════

final classDetailProvider = StateNotifierProvider.autoDispose
    .family<ClassDetailNotifier, ClassDetailState, String>(
  (ref, classId) => ClassDetailNotifier(ref, classId),
);
