// ══════════════════════════════════════════════════════════════
// FILE   : class_assessment_notifier.dart
// Fungsi : State management untuk ClassAssessmentScreen
// Provider: classAssessmentProvider (family + autoDispose)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../services/teacher/teacher_assessment_service.dart';

// ─── Params ──────────────────────────────────────────────────

class ClassAssessmentParams {
  final String subjectId;
  final String classId;

  const ClassAssessmentParams({
    required this.subjectId,
    required this.classId,
  });

  @override
  bool operator ==(Object other) =>
      other is ClassAssessmentParams &&
      other.subjectId == subjectId &&
      other.classId == classId;

  @override
  int get hashCode => Object.hash(subjectId, classId);
}

// ─── State ───────────────────────────────────────────────────

class ClassAssessmentState {
  final List<Map<String, dynamic>> exams;
  final double? overallAverage;
  final int totalExams;
  final int totalStudents;
  final bool isLoading;
  final String? errorMessage;

  const ClassAssessmentState({
    this.exams = const [],
    this.overallAverage,
    this.totalExams = 0,
    this.totalStudents = 0,
    this.isLoading = false,
    this.errorMessage,
  });

  ClassAssessmentState copyWith({
    List<Map<String, dynamic>>? exams,
    double? overallAverage,
    int? totalExams,
    int? totalStudents,
    bool? isLoading,
    String? errorMessage,
  }) {
    return ClassAssessmentState(
      exams: exams ?? this.exams,
      overallAverage: overallAverage ?? this.overallAverage,
      totalExams: totalExams ?? this.totalExams,
      totalStudents: totalStudents ?? this.totalStudents,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }
}

// ─── Notifier ─────────────────────────────────────────────────

class ClassAssessmentNotifier
    extends StateNotifier<ClassAssessmentState> {
  final ClassAssessmentParams _params;

  ClassAssessmentNotifier(this._params)
      : super(const ClassAssessmentState()) {
    loadData();
  }

  Future<void> loadData() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final result = await TeacherAssessmentService.getClassAssessment(
        subjectId: _params.subjectId,
        classId: _params.classId,
      );
      if (!mounted) return;
      state = ClassAssessmentState(
        exams: List<Map<String, dynamic>>.from(result['exams'] as List),
        overallAverage: (result['overall_average'] as num?)?.toDouble(),
        totalExams: (result['total_exams'] as int?) ?? 0,
        totalStudents: (result['total_students'] as int?) ?? 0,
        isLoading: false,
      );
      debugPrint('[ClassAssessment] Loaded: ${state.totalExams} exams');
      debugPrint('[ClassAssessment] Overall Avg: ${state.overallAverage}');
      debugPrint('[ClassAssessment] Total Students: ${state.totalStudents}');
    } catch (e, st) {
      debugPrint('[ClassAssessment] ERROR: $e\n$st');
      if (!mounted) return;
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<void> refresh() async => loadData();
}

// ─── Provider ─────────────────────────────────────────────────

final classAssessmentProvider = StateNotifierProvider.autoDispose
    .family<ClassAssessmentNotifier, ClassAssessmentState,
        ClassAssessmentParams>(
  (ref, params) => ClassAssessmentNotifier(params),
);
