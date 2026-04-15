// ══════════════════════════════════════════════════════════════
// FILE   : student_exam_service.dart
// DOMAIN : Student — mengerjakan ujian & melihat hasil
// Methods: getAvailableExams, startExam, submitAnswer,
//          submitEssayAnswer, getStudentAnswers, finishExam,
//          getExamResult, getCompletedExamResultIds,
//          getExamResultById, getStudentResults,
//          getRecentStudentResults, getExamsBySubject,
//          getStudentProgress, getSubjectProgressSummary
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'auth_service.dart';

class StudentExamService {
  static final SupabaseClient _supabase = Supabase.instance.client;

  // Get available exams for student
  static Future<List<Map<String, dynamic>>> getAvailableExams() async {
    try {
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

      List<Map<String, dynamic>> sortedExams = _sortExamsByPriority(response);

      debugPrint('StudentExamService: Sorted ${sortedExams.length} exams');
      return sortedExams;
    } catch (e) {
      debugPrint('Error getting available exams: $e');
      return [];
    }
  }

  // Sort exams with priority: Ongoing > Completed > Upcoming
  static List<Map<String, dynamic>> _sortExamsByPriority(List<dynamic> exams) {
    final now = DateTime.now();

    List<Map<String, dynamic>> ongoingExams = [];
    List<Map<String, dynamic>> completedExams = [];
    List<Map<String, dynamic>> upcomingExams = [];

    for (var exam in exams) {
      final startTime = DateTime.parse(exam['start_time']);
      final endTime = DateTime.parse(exam['end_time']);

      if (now.isAfter(startTime) && now.isBefore(endTime)) {
        ongoingExams.add(exam as Map<String, dynamic>);
      } else if (now.isAfter(endTime)) {
        completedExams.add(exam as Map<String, dynamic>);
      } else {
        upcomingExams.add(exam as Map<String, dynamic>);
      }
    }

    ongoingExams.sort((a, b) =>
        (a['title'] as String).compareTo(b['title'] as String));

    completedExams.sort((a, b) {
      final aEndTime = DateTime.parse(a['end_time']);
      final bEndTime = DateTime.parse(b['end_time']);
      return bEndTime.compareTo(aEndTime);
    });

    upcomingExams.sort((a, b) {
      final aStartTime = DateTime.parse(a['start_time']);
      final bStartTime = DateTime.parse(b['start_time']);
      return aStartTime.compareTo(bStartTime);
    });

    return [...ongoingExams, ...completedExams, ...upcomingExams];
  }

  // Start exam — create student exam session
  static Future<Map<String, dynamic>> startExam(String examId) async {
    try {
      final userId = AuthService.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      final existingSession = await _supabase
          .from('student_exam_sessions')
          .select()
          .eq('student_id', userId)
          .eq('exam_id', examId)
          .maybeSingle();

      if (existingSession != null) {
        return existingSession;
      }

      final response = await _supabase
          .from('student_exam_sessions')
          .insert({
            'student_id': userId,
            'exam_id': examId,
            'start_time': DateTime.now().toIso8601String(),
            'end_time': null,
            'status': 'In Progress',
            'is_flagged': false,
          })
          .select()
          .single();

      return response;
    } catch (e) {
      debugPrint('Error starting exam: $e');
      throw Exception('Gagal memulai ujian');
    }
  }

  // Submit multiple-choice answer
  static Future<void> submitAnswer({
    required String examId,
    required String questionId,
    required String optionId,
  }) async {
    try {
      final userId = AuthService.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      debugPrint('StudentExamService: Submitting answer - User: $userId, Exam: $examId, Question: $questionId, Option: $optionId');

      await _supabase.from('student_answers').upsert({
        'student_id': userId,
        'exam_id': examId,
        'question_id': questionId,
        'selected_option_id': optionId,
        'answer_time': DateTime.now().toIso8601String(),
      }, onConflict: 'student_id,exam_id,question_id');

      debugPrint('StudentExamService: Answer submitted successfully');
    } catch (e) {
      debugPrint('Error submitting answer: $e');
      throw Exception('Gagal menyimpan jawaban: ${e.toString()}');
    }
  }

  // Submit essay answer
  static Future<void> submitEssayAnswer({
    required String examId,
    required String questionId,
    required String answerText,
  }) async {
    try {
      final userId = AuthService.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      debugPrint('StudentExamService: Submitting essay answer - User: $userId, Exam: $examId, Question: $questionId');

      await _supabase.from('student_answers').upsert({
        'student_id': userId,
        'exam_id': examId,
        'question_id': questionId,
        'answer_text': answerText,
        'answer_time': DateTime.now().toIso8601String(),
      }, onConflict: 'student_id,exam_id,question_id');

      debugPrint('StudentExamService: Essay answer submitted successfully');
    } catch (e) {
      debugPrint('Error submitting essay answer: $e');
      throw Exception('Gagal menyimpan jawaban essay: ${e.toString()}');
    }
  }

  // Get student's answers for an exam
  static Future<List<Map<String, dynamic>>> getStudentAnswers(String examId) async {
    try {
      final userId = AuthService.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      final response = await _supabase
          .from('student_answers')
          .select('''
            *,
            questions(question_number),
            options(option_text, is_correct)
          ''')
          .eq('student_id', userId)
          .eq('exam_id', examId);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error getting student answers: $e');
      return [];
    }
  }

  // Finish exam
  static Future<void> finishExam(String examId) async {
    try {
      final userId = AuthService.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      await _supabase
          .from('student_exam_sessions')
          .update({
            'end_time': DateTime.now().toIso8601String(),
            'status': 'Completed',
          })
          .eq('student_id', userId)
          .eq('exam_id', examId);

      await _supabase.rpc('auto_store_exam_results', params: {
        'p_student_id': userId,
        'p_exam_id': examId,
      });
    } catch (e) {
      debugPrint('Error finishing exam: $e');
      throw Exception('Gagal menyelesaikan ujian');
    }
  }

  // Get exam result for student
  static Future<Map<String, dynamic>?> getExamResult(String examId) async {
    try {
      final userId = AuthService.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      final response = await _supabase
          .from('student_results')
          .select('''
            *,
            exams(title, subjects(name))
          ''')
          .eq('student_id', userId)
          .eq('exam_id', examId)
          .maybeSingle();

      return response;
    } catch (e) {
      debugPrint('Error getting exam result: $e');
      return null;
    }
  }

  // Batch-check exam mana saja yang sudah dikerjakan
  // Return: Map examId → resultId
  static Future<Map<String, String>> getCompletedExamResultIds(
      List<String> examIds) async {
    try {
      if (examIds.isEmpty) return {};

      final userId = AuthService.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      debugPrint('=== [StudentExamService] getCompletedExamResultIds() ===');
      debugPrint('[StudentExamService] Checking ${examIds.length} exam IDs');

      final response = await _supabase
          .from('student_results')
          .select('id, exam_id')
          .eq('student_id', userId)
          .inFilter('exam_id', examIds);

      final resultMap = <String, String>{
        for (final row in response as List<dynamic>)
          row['exam_id'] as String: row['id'] as String,
      };

      debugPrint('[StudentExamService] Completed exams: ${resultMap.length}');
      return resultMap;
    } catch (e, stackTrace) {
      debugPrint('[StudentExamService] ERROR getCompletedExamResultIds: $e');
      debugPrint('[StudentExamService] StackTrace: $stackTrace');
      return {};
    }
  }

  // Get exam result by result ID
  static Future<Map<String, dynamic>?> getExamResultById(String resultId) async {
    try {
      final userId = AuthService.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      final response = await _supabase
          .from('student_results')
          .select('''
            *,
            exams(title, subject_id, end_time, status, subjects(name))
          ''')
          .eq('id', resultId)
          .eq('student_id', userId)
          .maybeSingle();

      debugPrint('🔍 [RESULT] Loaded exam result - has end_time: ${response?['exams']?['end_time'] != null}');
      return response;
    } catch (e) {
      debugPrint('Error getting exam result by ID: $e');
      return null;
    }
  }

  // Get all results for current student (for results page)
  static Future<List<Map<String, dynamic>>> getStudentResults() async {
    try {
      final userId = AuthService.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      final response = await _supabase
          .from('student_results')
          .select('''
            *,
            exams!inner(
              title,
              end_time,
              subjects!inner(name),
              exam_types!inner(name),
              exam_type_id
            )
          ''')
          .eq('student_id', userId)
          .order('completion_time', ascending: false);

      List<Map<String, dynamic>> flattenedResults = [];
      for (var result in response) {
        final flattenedResult = Map<String, dynamic>.from(result);
        if (result['exams'] != null) {
          flattenedResult['exam_title'] = result['exams']['title'];
          flattenedResult['subject_name'] = result['exams']['subjects']['name'];
          flattenedResult['exam_type_name'] = result['exams']['exam_types']['name'];
        }
        flattenedResults.add(flattenedResult);
      }

      debugPrint('Student results: ${flattenedResults.length} total');
      return flattenedResults;
    } catch (e) {
      debugPrint('Error getting student results: $e');
      return [];
    }
  }

  // Get recent results (last 3 days — for dashboard)
  static Future<List<Map<String, dynamic>>> getRecentStudentResults() async {
    try {
      final userId = AuthService.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      final response = await _supabase
          .from('student_results')
          .select('''
            *,
            exams!inner(
              title,
              end_time,
              subjects!inner(name),
              exam_types!inner(name),
              exam_type_id
            )
          ''')
          .eq('student_id', userId)
          .order('completion_time', ascending: false);

      final now = DateTime.now();
      final threeDaysAgo = now.subtract(const Duration(days: 3));

      List<Map<String, dynamic>> flattenedResults = [];
      for (var result in response) {
        try {
          final endTime = DateTime.parse(result['exams']['end_time']);
          if (endTime.isAfter(threeDaysAgo)) {
            final flattenedResult = Map<String, dynamic>.from(result);
            if (result['exams'] != null) {
              flattenedResult['exam_title'] = result['exams']['title'];
              flattenedResult['subject_name'] = result['exams']['subjects']['name'];
              flattenedResult['exam_type_name'] = result['exams']['exam_types']['name'];
            }
            flattenedResults.add(flattenedResult);
          } else {
            debugPrint('Filtering out result - ended more than 3 days ago');
          }
        } catch (e) {
          debugPrint('Error parsing end_time: $e');
          final flattenedResult = Map<String, dynamic>.from(result);
          if (result['exams'] != null) {
            flattenedResult['exam_title'] = result['exams']['title'];
            flattenedResult['subject_name'] = result['exams']['subjects']['name'];
            flattenedResult['exam_type_name'] = result['exams']['exam_types']['name'];
          }
          flattenedResults.add(flattenedResult);
        }
      }

      debugPrint('Recent results: ${response.length} total, ${flattenedResults.length} after 3-day filter');
      return flattenedResults;
    } catch (e) {
      debugPrint('Error getting recent student results: $e');
      return [];
    }
  }

  // Get exams by subject for student course view
  static Future<List<Map<String, dynamic>>> getExamsBySubject(String subjectId) async {
    try {
      debugPrint('📚 [COURSES] Getting exams for subject: $subjectId');

      final user = _supabase.auth.currentUser;
      if (user == null) {
        debugPrint('❌ [COURSES] User not authenticated');
        throw Exception('User not authenticated');
      }

      debugPrint('🔍 [COURSES] Getting student class...');
      final studentData = await _supabase
          .from('students')
          .select('class_id')
          .eq('user_id', user.id)
          .maybeSingle();

      if (studentData == null) {
        debugPrint('⚠️ [COURSES] Student not assigned to any class');
        return [];
      }

      final classId = studentData['class_id'];
      debugPrint('✅ [COURSES] Student class_id: $classId');

      debugPrint('🔍 [COURSES] Querying exams...');
      final examsData = await _supabase
          .from('exams')
          .select('''
            id,
            title,
            start_time,
            end_time,
            exam_types!inner( id, name, duration_minutes ),
            subjects!inner( id, name, icon )
          ''')
          .eq('subject_id', subjectId)
          .eq('class_id', classId)
          .order('start_time', ascending: false);

      debugPrint('✅ [COURSES] Found ${examsData.length} exams for subject');

      final examsWithResults = <Map<String, dynamic>>[];
      for (var exam in examsData) {
        final studentResult = await _supabase
            .from('student_results')
            .select()
            .eq('exam_id', exam['id'])
            .eq('student_id', user.id)
            .maybeSingle();

        examsWithResults.add({
          ...exam,
          'student_results': studentResult != null ? [studentResult] : [],
        });

        debugPrint('🔍 [COURSES] Exam: ${exam['title']}, Has result: ${studentResult != null}');
      }

      return examsWithResults;
    } catch (e) {
      debugPrint('❌ [COURSES] Error loading exams by subject: $e');
      return [];
    }
  }

  // Get student progress from student_progress view
  static Future<Map<String, dynamic>?> getStudentProgress() async {
    try {
      final userId = AuthService.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      debugPrint('📊 [PROGRESS] Loading student progress for user: $userId');

      final response = await _supabase
          .from('student_progress')
          .select()
          .eq('student_id', userId)
          .maybeSingle();

      if (response != null) {
        debugPrint('✅ [PROGRESS] Progress loaded: ${response['average_score']}%');
      } else {
        debugPrint('⚠️ [PROGRESS] No progress data found');
      }

      return response;
    } catch (e) {
      debugPrint('❌ [PROGRESS] Error getting student progress: $e');
      return null;
    }
  }

  // Get subject progress summary for student
  static Future<List<Map<String, dynamic>>> getSubjectProgressSummary() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

      final response = await _supabase.rpc('get_subject_progress_summary',
          params: {'p_student_id': user.id});

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('❌ Error getting subject progress: $e');
      return [];
    }
  }
}
