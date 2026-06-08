// ══════════════════════════════════════════════════════════════
// FILE   : subjects_notifier.dart
// Fungsi : State management untuk SubjectsScreen
// Provider: subjectsProvider (autoDispose)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../services/teacher/teacher_subject_service.dart';
import '../../../services/teacher/teacher_assessment_service.dart';

class SubjectsState {
  final List<Map<String, dynamic>> subjects;
  final bool isLoading;
  final String? errorMessage;
  final String searchQuery;

  const SubjectsState({
    this.subjects = const [],
    this.isLoading = false,
    this.errorMessage,
    this.searchQuery = '',
  });

  

  List<Map<String, dynamic>> get filteredSubjects {
    if (searchQuery.isEmpty) return subjects;
    final q = searchQuery.toLowerCase();
    return subjects.where((s) {
      final name = (s['name'] as String? ?? '').toLowerCase();
      // juga cocokkan nama kelas
      final classes = s['classes'] as List<Map<String, dynamic>>? ?? [];
      final classMatch = classes.any((c) =>
          ((c['name'] as String?) ?? '').toLowerCase().contains(q) ||
          (c['grade_level']?.toString() ?? '').contains(q));
      return name.contains(q) || classMatch;
    }).toList();
  }

  bool get isEmpty => subjects.isEmpty;

  SubjectsState copyWith({
    List<Map<String, dynamic>>? subjects,
    bool? isLoading,
    String? errorMessage,
    String? searchQuery,
  }) {
    return SubjectsState(
      subjects: subjects ?? this.subjects,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage, // null = hapus error
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }
}

class SubjectsNotifier extends StateNotifier<SubjectsState> {
  SubjectsNotifier() : super(const SubjectsState()) {
    loadData();
  }

  // ========= GROUP: Inisialisasi =========

  Future<void> loadData() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final subjects = await TeacherSubjectService.getTeacherSubjects();
      if (!mounted) return;
      state = state.copyWith(
        subjects: subjects,
        isLoading: false,
        errorMessage: null,
      );
      debugPrint('[Subjects] Berhasil dimuat: ${subjects.length} mapel');
    } catch (e, st) {
      debugPrint('[Subjects] ERROR loadData: $e\n$st');
      if (!mounted) return;
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  // ========= GROUP: Search =========

  void updateSearch(String query) {
    state = SubjectsState(
      subjects: state.subjects,
      isLoading: state.isLoading,
      searchQuery: query,
    );
  }

  // ========= GROUP: Refresh =========

  Future<void> refresh() async => loadData();
}

final subjectsProvider =
    StateNotifierProvider.autoDispose<SubjectsNotifier, SubjectsState>(
  (_) => SubjectsNotifier(),
);
