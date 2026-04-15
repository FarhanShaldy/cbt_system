// ══════════════════════════════════════════════════════════════
// FILE   : student_course_notifier.dart
// Fungsi : State management dan business logic untuk StudentCourseScreen
// Provider: studentCourseProvider (autoDispose)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../services/student/student_progress_service.dart';
import '../../../services/exam_lookup_service.dart';
import '../../../providers/notification_provider.dart';

// ══════════════════════════════════════════════════════════════
// STATE
// ══════════════════════════════════════════════════════════════

class StudentCourseState {
  final List<Map<String, dynamic>> subjects;
  final Map<String, Map<String, dynamic>> subjectProgress;
  final bool isLoading;
  final String? errorMessage;

  const StudentCourseState({
    this.subjects = const [],
    this.subjectProgress = const {},
    this.isLoading = false,
    this.errorMessage,
  });

  StudentCourseState copyWith({
    List<Map<String, dynamic>>? subjects,
    Map<String, Map<String, dynamic>>? subjectProgress,
    bool? isLoading,
    String? errorMessage,         // null-passthrough: null = hapus error
  }) {
    return StudentCourseState(
      subjects: subjects ?? this.subjects,
      subjectProgress: subjectProgress ?? this.subjectProgress,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage, // intentional — tidak pakai ?? this.errorMessage
    );
  }
}

// ══════════════════════════════════════════════════════════════
// NOTIFIER
// ══════════════════════════════════════════════════════════════

class StudentCourseNotifier extends StateNotifier<StudentCourseState> {
  final Ref _ref;

  StudentCourseNotifier(this._ref) : super(const StudentCourseState()) {
    loadSubjects();
  }

  // ========= GROUP: Inisialisasi =========

  // Memuat subjects dan progress secara paralel, lalu sort alphabetically
  // Dipanggil otomatis saat notifier dibuat
  Future<void> loadSubjects() async {
    debugPrint('=== [StudentCourse] loadSubjects() ===');
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final results = await Future.wait([
        ExamLookupService.getSubjects(),
        StudentProgressService.getSubjectProgressSummary(),
      ]);
      // Dart infers List<Map<String, dynamic>> — no cast needed (homogeneous Future.wait)
      final subjects = results[0];
      final progressList = results[1];

      subjects.sort((a, b) {
        final aName = (a['name'] as String).toLowerCase();
        final bName = (b['name'] as String).toLowerCase();
        return aName.compareTo(bName);
      });

      final progressMap = <String, Map<String, dynamic>>{};
      for (final progress in progressList) {
        progressMap[progress['subject_id'] as String] = progress;
      }

      debugPrint('[StudentCourse] Loaded ${subjects.length} subjects');
      debugPrint('[StudentCourse] Loaded ${progressList.length} progress data');

      state = state.copyWith(
        subjects: subjects,
        subjectProgress: progressMap,
        isLoading: false,
      );

      debugPrint('=== [StudentCourse] loadSubjects() SELESAI ===');
    } catch (e, stackTrace) {
      debugPrint('[StudentCourse] ERROR loadSubjects: $e');
      debugPrint('[StudentCourse] StackTrace: $stackTrace');
      _ref.read(notificationProvider.notifier).showError('Gagal memuat mata pelajaran');
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
    }
  }

  // ========= GROUP: Actions =========

  // Refresh: reload data dari Supabase
  // Dipanggil oleh: student_course_screen.dart → RefreshIndicator + tombol "Coba Lagi"
  Future<void> refresh() async {
    await loadSubjects();
  }
}

// ══════════════════════════════════════════════════════════════
// PROVIDER
// ══════════════════════════════════════════════════════════════

final studentCourseProvider =
    StateNotifierProvider.autoDispose<StudentCourseNotifier, StudentCourseState>(
  (ref) => StudentCourseNotifier(ref),
);
