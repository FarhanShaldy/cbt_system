// ══════════════════════════════════════════════════════════════
// FILE   : student_exam_service.dart
// DOMAIN : Student — daftar ujian yang tersedia
// Methods: getAvailableExams
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../auth_service.dart';

class StudentExamService {
  static final _supabase = Supabase.instance.client;

  // Fetch semua ujian untuk kelas siswa, diurutkan berdasarkan prioritas
  // Ongoing → Completed → Upcoming, masing-masing dengan sort tersendiri
  static Future<List<Map<String, dynamic>>> getAvailableExams() async {
    debugPrint('StudentExamService: Getting available exams...');

    final userRole = await AuthService.getUserRole();
    debugPrint('StudentExamService: User role = $userRole');

    if (userRole != 'Student') {
      throw Exception('Only students can access exams');
    }

    final studentClass = await AuthService.getStudentClass();
    debugPrint('StudentExamService: Student class = $studentClass');

    if (studentClass == null) {
      debugPrint('Student not assigned to any class - returning empty exam list');
      return [];
    }

    final classId = studentClass['id'];
    debugPrint('StudentExamService: Querying exams for class_id = $classId');

    final response = await _supabase
        .from('exams')
        .select('''
          *,
          subjects(name),
          exam_types(name, duration_minutes)
        ''')
        .eq('class_id', classId);

    debugPrint('StudentExamService: Found ${response.length} exams before sorting');

    final sorted = _sortExamsByPriority(response);
    debugPrint('StudentExamService: Sorted ${sorted.length} exams');
    return sorted;
  }

  // Sort: Ongoing (alphabetical) → Completed (newest first) → Upcoming (soonest first)
  static List<Map<String, dynamic>> _sortExamsByPriority(List<dynamic> exams) {
    final now = DateTime.now();

    final ongoing = <Map<String, dynamic>>[];
    final completed = <Map<String, dynamic>>[];
    final upcoming = <Map<String, dynamic>>[];

    for (final exam in exams) {
      final startTime = DateTime.parse(exam['start_time'] as String);
      final endTime = DateTime.parse(exam['end_time'] as String);

      if (now.isAfter(startTime) && now.isBefore(endTime)) {
        ongoing.add(exam as Map<String, dynamic>);
      } else if (now.isAfter(endTime)) {
        completed.add(exam as Map<String, dynamic>);
      } else {
        upcoming.add(exam as Map<String, dynamic>);
      }
    }

    ongoing.sort((a, b) =>
        (a['title'] as String).compareTo(b['title'] as String));

    completed.sort((a, b) {
      final aEnd = DateTime.parse(a['end_time'] as String);
      final bEnd = DateTime.parse(b['end_time'] as String);
      return bEnd.compareTo(aEnd);
    });

    upcoming.sort((a, b) {
      final aStart = DateTime.parse(a['start_time'] as String);
      final bStart = DateTime.parse(b['start_time'] as String);
      return aStart.compareTo(bStart);
    });

    return [...ongoing, ...completed, ...upcoming];
  }
}
