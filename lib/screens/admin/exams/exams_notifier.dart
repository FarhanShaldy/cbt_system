import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../services/admin/admin_exam_service.dart';

class AdminExamsState {
  final List<Map<String, dynamic>> allExams;
  final List<Map<String, dynamic>> filteredExams;
  final List<Map<String, dynamic>> subjects;
  final List<Map<String, dynamic>> classes;
  final bool isLoading;
  final String selectedSubject;
  final String selectedClass;
  final String selectedStatus;
  final String searchQuery;

  const AdminExamsState({
    this.allExams = const [],
    this.filteredExams = const [],
    this.subjects = const [],
    this.classes = const [],
    this.isLoading = false,
    this.selectedSubject = 'Semua',
    this.selectedClass = 'Semua',
    this.selectedStatus = 'Semua',
    this.searchQuery = '',
  });

  AdminExamsState copyWith({
    List<Map<String, dynamic>>? allExams,
    List<Map<String, dynamic>>? filteredExams,
    List<Map<String, dynamic>>? subjects,
    List<Map<String, dynamic>>? classes,
    bool? isLoading,
    String? selectedSubject,
    String? selectedClass,
    String? selectedStatus,
    String? searchQuery,
  }) {
    return AdminExamsState(
      allExams: allExams ?? this.allExams,
      filteredExams: filteredExams ?? this.filteredExams,
      subjects: subjects ?? this.subjects,
      classes: classes ?? this.classes,
      isLoading: isLoading ?? this.isLoading,
      selectedSubject: selectedSubject ?? this.selectedSubject,
      selectedClass: selectedClass ?? this.selectedClass,
      selectedStatus: selectedStatus ?? this.selectedStatus,
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }
}

class AdminExamsNotifier extends StateNotifier<AdminExamsState> {
  AdminExamsNotifier() : super(const AdminExamsState()) {
    loadData();
  }

  Future<void> loadData() async {
    state = state.copyWith(isLoading: true);

    try {
      final exams = await AdminExamService.getAllExams();
      final subjects = await AdminExamService.getAllSubjects();
      final classes = await AdminExamService.getAllClasses();

      state = state.copyWith(
        allExams: exams,
        filteredExams: exams,
        subjects: subjects,
        classes: classes,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false);
      rethrow;
    }
  }

  void updateSearch(String query) {
    state = state.copyWith(searchQuery: query);
    _applyFilters();
  }

  void updateSubjectFilter(String subject) {
    state = state.copyWith(selectedSubject: subject);
    _applyFilters();
  }

  void updateClassFilter(String className) {
    state = state.copyWith(selectedClass: className);
    _applyFilters();
  }

  void updateStatusFilter(String status) {
    state = state.copyWith(selectedStatus: status);
    _applyFilters();
  }

  void resetFilters() {
    state = state.copyWith(
      selectedSubject: 'Semua',
      selectedClass: 'Semua',
      selectedStatus: 'Semua',
      searchQuery: '',
    );
    _applyFilters();
  }

  void _applyFilters() {
    final query = state.searchQuery.toLowerCase();
    final filtered = state.allExams.where((exam) {
      final matchesSearch = query.isEmpty ||
          exam['title'].toString().toLowerCase().contains(query) ||
          exam['subject_name']?.toString().toLowerCase().contains(query) == true ||
          exam['class_name']?.toString().toLowerCase().contains(query) == true;

      final matchesSubject = state.selectedSubject == 'Semua' ||
          exam['subject_name'] == state.selectedSubject;

      final matchesClass = state.selectedClass == 'Semua' ||
          exam['class_name'] == state.selectedClass;

      final matchesStatus = state.selectedStatus == 'Semua' ||
          exam['status'] == state.selectedStatus;

      return matchesSearch && matchesSubject && matchesClass && matchesStatus;
    }).toList();

    state = state.copyWith(filteredExams: filtered);
  }
}

final adminExamsProvider =
    StateNotifierProvider.autoDispose<AdminExamsNotifier, AdminExamsState>(
  (ref) => AdminExamsNotifier(),
);
