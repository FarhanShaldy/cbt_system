import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'auth_service.dart';
import 'edge_function_service.dart';
import '../theme/app_theme.dart';

class ExamService {
  static final SupabaseClient _supabase = Supabase.instance.client;

  // Admin client untuk bypass RLS recursion
  static final SupabaseClient _adminClient = SupabaseClient(
    'https://ajwibhjevezggszfmbyj.supabase.co', // Your Project URL
    'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImFqd2liaGpldmV6Z2dzemZtYnlqIiwicm9sZSI6InNlcnZpY2Vfcm9sZSIsImlhdCI6MTc2MTczODE0MCwiZXhwIjoyMDc3MzE0MTQwfQ.PdLbmuJE0U7mzvn9PXPs4Gk-8WQ_XF5_rY3PLbBVgp0' // Service Role Key
  );

  // Get available exams for student
  static Future<List<Map<String, dynamic>>> getAvailableExams() async {
    try {
      debugPrint('ExamService: Getting available exams...');

      final userRole = await AuthService.getUserRole();
      debugPrint('ExamService: User role = $userRole');

      if (userRole != 'Student') {
        throw Exception('Only students can access exams');
      }

      final studentClass = await AuthService.getStudentClass();
      debugPrint('ExamService: Student class = $studentClass');

      if (studentClass == null) {
        // Return empty list if student is not assigned to any class
        debugPrint('Student not assigned to any class - returning empty exam list');
        return [];
      }

      final classId = studentClass['id'];
      debugPrint('ExamService: Querying exams for class_id = $classId');

      final response = await _supabase
          .from('exams')
          .select('''
            *,
            subjects(name),
            exam_types(name, duration_minutes)
          ''')
          .eq('class_id', classId);

      debugPrint('ExamService: Found ${response.length} exams before sorting');

      // Sort exams with priority: Ongoing (by title) > Completed (by end_time desc) > Upcoming (by start_time)
      List<Map<String, dynamic>> sortedExams = _sortExamsByPriority(response);

      debugPrint('ExamService: Sorted ${sortedExams.length} exams');

      return sortedExams;
    } catch (e) {
      debugPrint('Error getting available exams: $e');
      // Return empty list instead of throwing exception to avoid crashing the UI
      return [];
    }
  }

  // Sort exams with priority: Ongoing > Completed > Upcoming
  static List<Map<String, dynamic>> _sortExamsByPriority(List<dynamic> exams) {
    final now = DateTime.now();

    // Categorize exams
    List<Map<String, dynamic>> ongoingExams = [];
    List<Map<String, dynamic>> completedExams = [];
    List<Map<String, dynamic>> upcomingExams = [];

    for (var exam in exams) {
      final startTime = DateTime.parse(exam['start_time']);
      final endTime = DateTime.parse(exam['end_time']);

      if (now.isAfter(startTime) && now.isBefore(endTime)) {
        // Ongoing exams
        ongoingExams.add(exam as Map<String, dynamic>);
      } else if (now.isAfter(endTime)) {
        // Completed exams
        completedExams.add(exam as Map<String, dynamic>);
      } else {
        // Upcoming exams
        upcomingExams.add(exam as Map<String, dynamic>);
      }
    }

    // Sort ongoing exams by title (A-Z)
    ongoingExams.sort((a, b) =>
        (a['title'] as String).compareTo(b['title'] as String));

    // Sort completed exams by end_time (newest first)
    completedExams.sort((a, b) {
      final aEndTime = DateTime.parse(a['end_time']);
      final bEndTime = DateTime.parse(b['end_time']);
      return bEndTime.compareTo(aEndTime); // Descending
    });

    // Sort upcoming exams by start_time (soonest first)
    upcomingExams.sort((a, b) {
      final aStartTime = DateTime.parse(a['start_time']);
      final bStartTime = DateTime.parse(b['start_time']);
      return aStartTime.compareTo(bStartTime); // Ascending
    });

    // Combine all lists with priority order
    return [...ongoingExams, ...completedExams, ...upcomingExams];
  }

  // Get exam details with questions
  static Future<Map<String, dynamic>> getExamDetails(String examId) async {
    try {
      final examResponse = await _supabase
          .from('exams')
          .select('''
            *,
            subjects(name),
            exam_types(name, duration_minutes)
          ''')
          .eq('id', examId)
          .single();

      // Get questions with options
      final questionsResponse = await _supabase
          .from('questions')
          .select('''
            *,
            options(id, option_text, is_correct)
          ''')
          .eq('exam_id', examId)
          .order('question_number', ascending: true);

      return {
        ...examResponse,
        'questions': questionsResponse,
      };
    } catch (e) {
      debugPrint('Error getting exam details: $e');
      throw Exception('Gagal memuat detail ujian');
    }
  }

  // Start exam - create student exam session
  static Future<Map<String, dynamic>> startExam(String examId) async {
    try {
      final userId = AuthService.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      // Check if exam is already started
      final existingSession = await _supabase
          .from('student_exam_sessions')
          .select()
          .eq('student_id', userId)
          .eq('exam_id', examId)
          .maybeSingle();

      if (existingSession != null) {
        return existingSession;
      }

      // Create new exam session
      final sessionData = {
        'student_id': userId,
        'exam_id': examId,
        'start_time': DateTime.now().toIso8601String(),
        'end_time': null,
        'status': 'In Progress',
        'is_flagged': false,
      };

      final response = await _supabase
          .from('student_exam_sessions')
          .insert(sessionData)
          .select()
          .single();

      return response;
    } catch (e) {
      debugPrint('Error starting exam: $e');
      throw Exception('Gagal memulai ujian');
    }
  }

  // Submit answer
  static Future<void> submitAnswer({
    required String examId,
    required String questionId,
    required String optionId,
  }) async {
    try {
      final userId = AuthService.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      debugPrint('ExamService: Submitting answer - User: $userId, Exam: $examId, Question: $questionId, Option: $optionId');

      // Use upsert with onConflict to handle existing answers
      await _supabase.from('student_answers').upsert({
        'student_id': userId,
        'exam_id': examId,
        'question_id': questionId,
        'selected_option_id': optionId,
        'answer_time': DateTime.now().toIso8601String(),
      }, onConflict: 'student_id,exam_id,question_id');

      debugPrint('ExamService: Answer submitted successfully');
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

      debugPrint('ExamService: Submitting essay answer - User: $userId, Exam: $examId, Question: $questionId, Answer: $answerText');

      // Use upsert with onConflict to handle existing answers
      await _supabase.from('student_answers').upsert({
        'student_id': userId,
        'exam_id': examId,
        'question_id': questionId,
        'answer_text': answerText,
        'answer_time': DateTime.now().toIso8601String(),
      }, onConflict: 'student_id,exam_id,question_id');

      debugPrint('ExamService: Essay answer submitted successfully');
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

      // Update exam session
      await _supabase
          .from('student_exam_sessions')
          .update({
            'end_time': DateTime.now().toIso8601String(),
            'status': 'Completed',
          })
          .eq('student_id', userId)
          .eq('exam_id', examId);

      // Store exam results (including time_taken_minutes) via RPC
      await _supabase.rpc('auto_store_exam_results', params: {
        'p_student_id': userId,
        'p_exam_id': examId,
      });
    } catch (e) {
      debugPrint('Error finishing exam: $e');
      throw Exception('Gagal menyelesaikan ujian');
    }
  }

  // Get exam results for student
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

  // Batch-check exam mana saja yang sudah dikerjakan oleh siswa saat ini
  // Return: Map examId → resultId (student_results.id)
  // Dipanggil oleh: dashboard_notifier.dart → loadDashboardData()
  static Future<Map<String, String>> getCompletedExamResultIds(
      List<String> examIds) async {
    try {
      if (examIds.isEmpty) return {};

      final userId = AuthService.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      debugPrint('ExamService: getCompletedExamResultIds - checking ${examIds.length} exam IDs');

      final response = await _supabase
          .from('student_results')
          .select('id, exam_id')
          .eq('student_id', userId)
          .inFilter('exam_id', examIds);

      final rows = List<Map<String, dynamic>>.from(response as List);
      final resultMap = <String, String>{
        for (final row in rows)
          row['exam_id'] as String: row['id'] as String,
      };

      debugPrint('ExamService: getCompletedExamResultIds - completed: ${resultMap.length}');
      return resultMap;
    } catch (e, stackTrace) {
      debugPrint('ExamService: Error getCompletedExamResultIds: $e');
      debugPrint('ExamService: StackTrace: $stackTrace');
      return {};
    }
  }

  // Get exam result by result ID (from student_results table)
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
          .eq('student_id', userId) // Security: ensure user can only see their own results
          .maybeSingle();

      debugPrint('🔍 [RESULT] Loaded exam result - has end_time: ${response?['exams']?['end_time'] != null}');
      return response;
    } catch (e) {
      debugPrint('Error getting exam result by ID: $e');
      return null;
    }
  }

  // Get all results for current student (no time filter - for results page)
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

      // Flatten the response to include exam_title and subject_name as root-level fields
      List<Map<String, dynamic>> flattenedResults = [];
      for (var result in response) {
        final flattenedResult = Map<String, dynamic>.from(result);

        // Add flat fields for easier access in UI
        if (result['exams'] != null) {
          flattenedResult['exam_title'] = result['exams']['title'];
          flattenedResult['subject_name'] = result['exams']['subjects']['name'];
          flattenedResult['exam_type_name'] = result['exams']['exam_types']['name'];
        }

        flattenedResults.add(flattenedResult);
      }

      debugPrint('Student results: ${flattenedResults.length} total (no filter)');
      return flattenedResults;
    } catch (e) {
      debugPrint('Error getting student results: $e');
      return [];
    }
  }

  // Get recent results for current student (last 3 days - for dashboard)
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

      // Filter out results where exam end_time is more than 3 days ago
      final now = DateTime.now();
      final threeDaysAgo = now.subtract(const Duration(days: 3));

      // Flatten the response to include exam_title and subject_name as root-level fields
      List<Map<String, dynamic>> flattenedResults = [];
      for (var result in response) {
        // Check if exam end_time is within the last 3 days
        try {
          final endTime = DateTime.parse(result['exams']['end_time']);

          // Only include results where exam ended within the last 3 days
          if (endTime.isAfter(threeDaysAgo)) {
            final flattenedResult = Map<String, dynamic>.from(result);

            // Add flat fields for easier access in UI
            if (result['exams'] != null) {
              flattenedResult['exam_title'] = result['exams']['title'];
              flattenedResult['subject_name'] = result['exams']['subjects']['name'];
              flattenedResult['exam_type_name'] = result['exams']['exam_types']['name'];
            }

            flattenedResults.add(flattenedResult);
          } else {
            debugPrint('Filtering out result for exam "${result['exams']['title']}" - ended more than 3 days ago (${endTime.toIso8601String()})');
          }
        } catch (e) {
          debugPrint('Error parsing end_time for result: $e');
          // If we can't parse end_time, include the result anyway (fail-safe)
          final flattenedResult = Map<String, dynamic>.from(result);
          if (result['exams'] != null) {
            flattenedResult['exam_title'] = result['exams']['title'];
            flattenedResult['subject_name'] = result['exams']['subjects']['name'];
            flattenedResult['exam_type_name'] = result['exams']['exam_types']['name'];
          }
          flattenedResults.add(flattenedResult);
        }
      }

      debugPrint('Recent student results: ${response.length} total, ${flattenedResults.length} after 3-day filter');
      return flattenedResults;
    } catch (e) {
      debugPrint('Error getting recent student results: $e');
      return [];
    }
  }

  // Get all exam types
  static Future<List<Map<String, dynamic>>> getExamTypes() async {
    try {
      final response = await _supabase
          .from('exam_types')
          .select('id, name')
          .order('name');

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error getting exam types: $e');
      return [];
    }
  }

  // Get all subjects
  static Future<List<Map<String, dynamic>>> getSubjects() async {
    try {
      final response = await _supabase
          .from('subjects')
          .select('id, name, icon')
          .order('name');

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error getting subjects: $e');
      return [];
    }
  }

  // Get single subject by ID
  static Future<Map<String, dynamic>?> getSubjectById(String subjectId) async {
    try {
      final response = await _supabase
          .from('subjects')
          .select('id, name, icon, description')
          .eq('id', subjectId)
          .maybeSingle();

      return response;
    } catch (e) {
      debugPrint('Error getting subject by ID: $e');
      return null;
    }
  }

  // Get all exams for teacher/admin
  static Future<List<Map<String, dynamic>>> getAllExams() async {
    try {
      final userRole = await AuthService.getUserRole();
      if (userRole == null) throw Exception('User role not determined');

      final response = await _supabase
          .from('exams')
          .select('''
            *,
            subjects(name),
            exam_types(name, duration_minutes),
            classes(name),
            created_by(email)
          ''')
          .order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error getting all exams: $e');
      throw Exception('Gagal memuat daftar ujian');
    }
  }

  // Create new exam
  static Future<Map<String, dynamic>> createExam(Map<String, dynamic> examData) async {
    try {
      final userId = AuthService.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      final examWithCreator = {
        ...examData,
        'created_by': userId,
        'created_at': DateTime.now().toIso8601String(),
        'status': 'Active',
      };

      final response = await _supabase
          .from('exams')
          .insert(examWithCreator)
          .select()
          .single();

      // Kirim notifikasi ke semua siswa setelah exam berhasil dibuat
      debugPrint('📤 Exam created successfully, notifying students...');
      EdgeFunctionService.notifyExamCreated(response);

      return response;
    } catch (e) {
      debugPrint('Error creating exam: $e');
      throw Exception('Gagal membuat ujian baru');
    }
  }

  // Monitor active exam sessions (for teachers/admins)
  static Stream<List<Map<String, dynamic>>> monitorActiveExam(String examId) {
    return _supabase
        .from('student_exam_sessions')
        .stream(primaryKey: ['id'])
        .eq('exam_id', examId)
        .order('start_time', ascending: false);
  }

  // Get exam statistics
  static Future<Map<String, dynamic>> getExamStatistics(String examId) async {
    try {
      // Total participants
      final totalParticipants = await _supabase
          .from('student_exam_sessions')
          .select()
          .eq('exam_id', examId);

      // Completed participants
      final completedParticipants = await _supabase
          .from('student_exam_sessions')
          .select()
          .eq('exam_id', examId)
          .not('end_time', 'is', null);

      // Average score
      final avgScoreResult = await _supabase
          .from('student_results')
          .select('score')
          .eq('exam_id', examId);

      double avgScore = 0;
      if (avgScoreResult.isNotEmpty) {
        final totalScore = avgScoreResult.fold<int>(
            0, (sum, result) => sum + (result['score'] as int));
        avgScore = totalScore / avgScoreResult.length;
      }

      return {
        'total_participants': totalParticipants.length,
        'completed_participants': completedParticipants.length,
        'average_score': avgScore.toStringAsFixed(1),
      };
    } catch (e) {
      debugPrint('Error getting exam statistics: $e');
      return {
        'total_participants': 0,
        'completed_participants': 0,
        'average_score': '0.0',
      };
    }
  }

  // Get comprehensive dashboard statistics for teachers
  static Future<Map<String, dynamic>>   getTeacherDashboardStats() async {
    try {
      // Get teacher's ID
      final teacherId = AuthService.currentUser?.id;
      if (teacherId == null) {
        throw Exception('User not authenticated');
      }

      // Total exams created by this teacher
      final totalExams = await _supabase
          .from('exams')
          .select('id, start_time, end_time')
          .eq('created_by', teacherId);

      // Active exams (currently running)
      final now = DateTime.now().toIso8601String();
      final activeExams = await _supabase
          .from('exams')
          .select('id, title, start_time, end_time')
          .eq('created_by', teacherId)
          .lte('start_time', now)
          .gte('end_time', now);

      // Upcoming exams
      final upcomingExams = await _supabase
          .from('exams')
          .select('id, title, start_time')
          .eq('created_by', teacherId)
          .gt('start_time', now)
          .order('start_time', ascending: true)
          .limit(5);

      // Recent completed exams (last 10)
      final recentCompletedExams = await _supabase
          .from('exams')
          .select('id, title, end_time')
          .eq('created_by', teacherId)
          .lt('end_time', now)
          .order('end_time', ascending: false)
          .limit(5);

      // Students currently taking exams
      final activeExamIds = activeExams.map((e) => e['id']).toList();
      final activeSessions = await _supabase
          .from('student_exam_sessions')
          .select('exam_id, student_id, start_time')
          .eq('status', 'In Progress');

      // Filter by exam IDs manually
      final filteredSessions = activeSessions.where((session) =>
        activeExamIds.contains(session['exam_id'])
      ).toList();

      // Get total students in teacher's classes
      final teacherClasses = await _supabase
          .from('teacher_courses')
          .select('class_id')
          .eq('teacher_id', teacherId);

      List<String> classIds = teacherClasses.map((c) => c['class_id'] as String).toList();

      int totalStudents = 0;
      if (classIds.isNotEmpty) {
        final allStudents = await _supabase
            .from('students')
            .select('id, class_id');

        // Filter students by class IDs manually
        totalStudents = allStudents.where((student) =>
          classIds.contains(student['class_id'])
        ).length;
      }

      // Calculate overall statistics
      int totalParticipants = 0;
      int totalCompleted = 0;
      double overallAverage = 0.0;
      List<Map<String, dynamic>> examStatsList = [];

      for (final exam in totalExams) {
        final stats = await getExamStatistics(exam['id']);
        totalParticipants += stats['total_participants'] as int;
        totalCompleted += stats['completed_participants'] as int;
        if (stats['average_score'] != null) {
          overallAverage += double.tryParse(stats['average_score'].toString()) ?? 0.0;
        }

        examStatsList.add({
          'exam_id': exam['id'],
          'total_participants': stats['total_participants'],
          'completed_participants': stats['completed_participants'],
          'average_score': stats['average_score'],
        });
      }

      overallAverage = totalExams.isNotEmpty ? overallAverage / totalExams.length : 0.0;

      return {
        'total_exams': totalExams.length,
        'active_exams': activeExams.length,
        'upcoming_exams': upcomingExams,
        'recent_completed_exams': recentCompletedExams,
        'total_students': totalStudents,
        'active_sessions': activeSessions.length,
        'total_participants': totalParticipants,
        'total_completed': totalCompleted,
        'overall_average_score': overallAverage.toStringAsFixed(1),
        'completion_rate': totalParticipants > 0
            ? ((totalCompleted / totalParticipants) * 100).toStringAsFixed(1)
            : '0.0',
        'exam_stats_list': examStatsList,
      };
    } catch (e) {
      debugPrint('Error getting teacher dashboard stats: $e');
      return {
        'total_exams': 0,
        'active_exams': 0,
        'upcoming_exams': [],
        'recent_completed_exams': [],
        'total_students': 0,
        'active_sessions': 0,
        'total_participants': 0,
        'total_completed': 0,
        'overall_average_score': '0.0',
        'completion_rate': '0.0',
        'exam_stats_list': [],
      };
    }
  }

  // Get recent activities for teacher dashboard
  static Future<List<Map<String, dynamic>>> getTeacherRecentActivities() async {
    try {
      final teacherId = AuthService.currentUser?.id;
      if (teacherId == null) {
        return [];
      }

      // Get all exams created by this teacher
      final teacherExams = await _supabase
          .from('exams')
          .select('id')
          .eq('created_by', teacherId);

      final teacherExamIds = teacherExams.map((e) => e['id']).toList();

      // Get recent exam sessions for teacher's exams
      final recentSessions = await _supabase
          .from('student_exam_sessions')
          .select('''
            *,
            exams(title, subjects(name)),
            users(full_name)
          ''')
          .order('start_time', ascending: false)
          .limit(10);

      // Filter sessions by teacher's exam IDs manually
      final filteredSessions = recentSessions.where((session) =>
        teacherExamIds.contains(session['exam_id'])
      ).toList();

      List<Map<String, dynamic>> activities = [];

      for (final session in filteredSessions) {
        String activityType;
        String description;
        String iconName;
        Color color;

        if (session['status'] == 'In Progress') {
          activityType = 'exam_in_progress';
          description = '${session['users']['full_name']} sedang mengerjakan ${session['exams']['title']}';
          iconName = 'play_circle';
          color = AppTheme.materialGreen;
        } else if (session['status'] == 'Completed') {
          activityType = 'exam_completed';
          description = '${session['users']['full_name']} menyelesaikan ${session['exams']['title']}';
          iconName = 'check_circle';
          color = AppTheme.primaryBlue;
        } else {
          activityType = 'exam_started';
          description = '${session['users']['full_name']} memulai ${session['exams']['title']}';
          iconName = 'play_arrow';
          color = AppTheme.accentYellowOrange;
        }

        activities.add({
          'type': activityType,
          'description': description,
          'icon_name': iconName,
          'color': color,
          'time_ago': _formatTimeAgo(session['start_time']),
          'exam_title': session['exams']['title'],
          'subject_name': session['exams']['subjects']['name'],
          'student_name': session['users']['full_name'],
        });
      }

      return activities;
    } catch (e) {
      debugPrint('Error getting teacher recent activities: $e');
      return [];
    }
  }

  // Helper function to format time ago (reusable)
  static String _formatTimeAgo(String dateTimeString) {
    try {
      // Handle potential null or empty values
      if (dateTimeString.isEmpty || dateTimeString.toLowerCase() == 'null') {
        return 'Waktu tidak tersedia';
      }

      // Parse datetime - use UTC for consistency
      final dateTime = DateTime.parse(dateTimeString);
      final now = DateTime.now().toUtc();
      final difference = now.difference(dateTime);

      if (difference.inMinutes < 1) {
        return 'Baru saja';
      } else if (difference.inMinutes < 60) {
        return '${difference.inMinutes} menit yang lalu';
      } else if (difference.inHours < 24) {
        return '${difference.inHours} jam yang lalu';
      } else {
        return '${difference.inDays} hari yang lalu';
      }
    } catch (e) {
      return 'Waktu tidak valid';
    }
  }

  // Get teacher-specific activities (only student-related activities)
  static Future<List<Map<String, dynamic>>> getTeacherSystemActivities({int limit = 10}) async {
    try {
      List<Map<String, dynamic>> allActivities = [];

      // 1. Get recent exam sessions (students starting exams) - only for teacher's exams
      try {
        final sessions = await _supabase
            .from('student_exam_sessions')
            .select('''
              id,
              exam_id,
              created_at,
              users!inner(full_name),
              exams!inner(title, created_by)
            ''')
            .order('created_at', ascending: false)
            .limit(limit ~/ 2);

        for (final session in sessions) {
          allActivities.add({
            'id': session['id'],
            'type': 'exam_started',
            'title': 'Ujian Dimulai',
            'subtitle': '${session['users']['full_name']} memulai ${session['exams']['title']}',
            'user': session['users']['full_name'],
            'icon': 'play_circle',
            'color': 'blue',
            'created_at': session['created_at'],
          });
        }
      } catch (e) {
        print('Error fetching sessions: $e');
      }

      // 2. Get recent exam results (students completing exams) - only for teacher's exams
      try {
        final results = await _supabase
            .from('student_results')
            .select('''
              id,
              percentage,
              created_at,
              users!inner(full_name),
              exams!inner(title, created_by)
            ''')
            .order('created_at', ascending: false)
            .limit(limit ~/ 2);

        for (final result in results) {
          allActivities.add({
            'id': result['id'],
            'type': 'exam_completed',
            'title': 'Ujian Selesai',
            'subtitle': '${result['users']['full_name']} menyelesaikan ${result['exams']['title']} (Score: ${result['percentage']})',
            'user': result['users']['full_name'],
            'icon': 'check_circle',
            'color': 'green',
            'created_at': result['created_at'],
          });
        }
      } catch (e) {
        print('Error fetching results: $e');
      }

      // Sort all activities by created_at
      allActivities.sort((a, b) {
        final dateA = DateTime.parse(a['created_at']);
        final dateB = DateTime.parse(b['created_at']);
        return dateB.compareTo(dateA);
      });

      // Limit results
      allActivities = allActivities.take(limit).toList();

      // Format time ago for each activity using helper function
      return allActivities.map((activity) {
        return {
          ...activity,
          'timeAgo': _formatTimeAgo(activity['created_at']),
        };
      }).toList();

    } catch (e) {
      print('Error in getTeacherSystemActivities: $e');
      return [
        {
          'id': 'error',
          'type': 'error',
          'title': 'Tidak dapat memuat aktivitas',
          'subtitle': 'Terjadi kesalahan saat mengambil data',
          'user': 'System',
          'icon': 'error',
          'color': 'red',
          'timeAgo': 'Baru saja',
        }
      ];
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

      // Get student's class_id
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

      // Get exams with subject, exam type, and student results
      debugPrint('🔍 [COURSES] Querying exams...');

      // First get exams without student_results to avoid column conflicts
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

      // Then get student results for each exam separately
      final examsWithResults = <Map<String, dynamic>>[];
      for (var exam in examsData) {
        // Get student's result for this exam if exists
        final studentResult = await _supabase
            .from('student_results')
            .select()
            .eq('exam_id', exam['id'])
            .eq('student_id', user.id)
            .maybeSingle();

        // Add exam to list with or without result
        examsWithResults.add({
          ...exam,
          'student_results': studentResult != null ? [studentResult] : [],
        });

        debugPrint('🔍 [COURSES] Exam: ${exam['title']}, Has result: ${studentResult != null}');
        if (studentResult != null) {
          debugPrint('  → Result ID: ${studentResult['id']}, Percentage: ${studentResult['percentage']}');
        }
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
        params: {'p_student_id': user.id}
      );

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('❌ Error getting subject progress: $e');
      return [];
    }
  }
}