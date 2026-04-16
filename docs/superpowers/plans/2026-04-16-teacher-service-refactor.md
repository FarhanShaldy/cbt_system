# Teacher Service Refactor Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Split `lib/services/teacher_exam_service.dart` menjadi 4 domain services di `lib/services/teacher/`, lalu hapus semua raw SQL dari 5 teacher notifier.

**Architecture:** Ikuti pola `lib/services/admin/` dan `lib/services/student/`. Setiap service punya 1 tanggung jawab. Notifier tidak import `supabase_flutter` langsung — hanya boleh call service.

**Tech Stack:** Flutter, Dart, Supabase, Riverpod (StateNotifier)

---

## File Map

**Buat baru:**
- `lib/services/teacher/teacher_dashboard_service.dart`
- `lib/services/teacher/teacher_session_service.dart`
- `lib/services/teacher/teacher_question_service.dart`
- `lib/services/teacher/teacher_exam_service.dart`

**Dimodifikasi:**
- `lib/screens/teacher/dashboard/dashboard_notifier.dart`
- `lib/screens/teacher/exams/exams_notifier.dart`
- `lib/screens/teacher/exam_creation/exam_creation_notifier.dart`
- `lib/screens/teacher/exam_edit/exam_edit_notifier.dart`
- `lib/screens/teacher/exam_detail/exam_detail_notifier.dart`
- `lib/screens/teacher/exam_monitor/exam_monitor_notifier.dart`

**Dihapus:**
- `lib/services/teacher_exam_service.dart`

---

## Task 1: Buat `teacher_dashboard_service.dart`

**Files:**
- Create: `lib/services/teacher/teacher_dashboard_service.dart`

- [ ] **Step 1: Buat file service**

```dart
// lib/services/teacher/teacher_dashboard_service.dart
// ══════════════════════════════════════════════════════════════
// FILE   : teacher_dashboard_service.dart
// DOMAIN : Teacher — dashboard stats & activities
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../auth_service.dart';
import '../../theme/app_theme.dart';
import 'teacher_session_service.dart';

class TeacherDashboardService {
  static final SupabaseClient _supabase = Supabase.instance.client;

  // Statistik lengkap untuk dashboard teacher
  static Future<Map<String, dynamic>> getDashboardStats() async {
    try {
      final teacherId = AuthService.currentUser?.id;
      if (teacherId == null) throw Exception('User not authenticated');

      final now = DateTime.now().toIso8601String();

      final totalExams = await _supabase
          .from('exams')
          .select('id, start_time, end_time')
          .eq('created_by', teacherId);

      final activeExams = await _supabase
          .from('exams')
          .select('id, title, start_time, end_time')
          .eq('created_by', teacherId)
          .lte('start_time', now)
          .gte('end_time', now);

      final upcomingExams = await _supabase
          .from('exams')
          .select('id, title, start_time')
          .eq('created_by', teacherId)
          .gt('start_time', now)
          .order('start_time', ascending: true)
          .limit(5);

      final recentCompletedExams = await _supabase
          .from('exams')
          .select('id, title, end_time')
          .eq('created_by', teacherId)
          .lt('end_time', now)
          .order('end_time', ascending: false)
          .limit(5);

      final activeSessions = await _supabase
          .from('student_exam_sessions')
          .select('exam_id, student_id, start_time')
          .eq('status', 'In Progress');

      final teacherClasses = await _supabase
          .from('teacher_courses')
          .select('class_id')
          .eq('teacher_id', teacherId);

      final classIds =
          teacherClasses.map((c) => c['class_id'] as String).toList();

      int totalStudents = 0;
      if (classIds.isNotEmpty) {
        final allStudents =
            await _supabase.from('students').select('id, class_id');
        totalStudents = allStudents
            .where((s) => classIds.contains(s['class_id']))
            .length;
      }

      int totalParticipants = 0;
      int totalCompleted = 0;
      double overallAverage = 0.0;
      List<Map<String, dynamic>> examStatsList = [];

      for (final exam in totalExams) {
        final stats = await TeacherSessionService.getExamStatistics(exam['id']);
        totalParticipants += stats['total_participants'] as int;
        totalCompleted += stats['completed_participants'] as int;
        overallAverage +=
            double.tryParse(stats['average_score'].toString()) ?? 0.0;

        examStatsList.add({
          'exam_id': exam['id'],
          'total_participants': stats['total_participants'],
          'completed_participants': stats['completed_participants'],
          'average_score': stats['average_score'],
        });
      }

      overallAverage =
          totalExams.isNotEmpty ? overallAverage / totalExams.length : 0.0;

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

  // Aktivitas sistem terbaru (sessions + results) untuk dashboard
  static Future<List<Map<String, dynamic>>> getSystemActivities(
      {int limit = 10}) async {
    try {
      List<Map<String, dynamic>> allActivities = [];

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
            'subtitle':
                '${session['users']['full_name']} memulai ${session['exams']['title']}',
            'user': session['users']['full_name'],
            'icon': 'play_circle',
            'color': 'blue',
            'created_at': session['created_at'],
          });
        }
      } catch (e) {
        debugPrint('Error fetching sessions: $e');
      }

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
            'subtitle':
                '${result['users']['full_name']} menyelesaikan ${result['exams']['title']} (Score: ${result['percentage']})',
            'user': result['users']['full_name'],
            'icon': 'check_circle',
            'color': 'green',
            'created_at': result['created_at'],
          });
        }
      } catch (e) {
        debugPrint('Error fetching results: $e');
      }

      allActivities.sort((a, b) {
        final dateA = DateTime.parse(a['created_at']);
        final dateB = DateTime.parse(b['created_at']);
        return dateB.compareTo(dateA);
      });

      allActivities = allActivities.take(limit).toList();

      return allActivities.map((activity) {
        return {
          ...activity,
          'timeAgo': _formatTimeAgo(activity['created_at']),
        };
      }).toList();
    } catch (e) {
      debugPrint('Error in getSystemActivities: $e');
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

  // Aktivitas dengan warna untuk recent activities section
  static Future<List<Map<String, dynamic>>> getRecentActivities() async {
    try {
      final teacherId = AuthService.currentUser?.id;
      if (teacherId == null) return [];

      final teacherExams = await _supabase
          .from('exams')
          .select('id')
          .eq('created_by', teacherId);

      final teacherExamIds = teacherExams.map((e) => e['id']).toList();

      final recentSessions = await _supabase
          .from('student_exam_sessions')
          .select('''
            *,
            exams(title, subjects(name)),
            users(full_name)
          ''')
          .order('start_time', ascending: false)
          .limit(10);

      final filteredSessions = recentSessions
          .where((session) => teacherExamIds.contains(session['exam_id']))
          .toList();

      List<Map<String, dynamic>> activities = [];

      for (final session in filteredSessions) {
        String activityType;
        String description;
        String iconName;
        Color color;

        if (session['status'] == 'In Progress') {
          activityType = 'exam_in_progress';
          description =
              '${session['users']['full_name']} sedang mengerjakan ${session['exams']['title']}';
          iconName = 'play_circle';
          color = AppTheme.materialGreen;
        } else if (session['status'] == 'Completed') {
          activityType = 'exam_completed';
          description =
              '${session['users']['full_name']} menyelesaikan ${session['exams']['title']}';
          iconName = 'check_circle';
          color = AppTheme.primaryBlue;
        } else {
          activityType = 'exam_started';
          description =
              '${session['users']['full_name']} memulai ${session['exams']['title']}';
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
      debugPrint('Error getting recent activities: $e');
      return [];
    }
  }

  static String _formatTimeAgo(String dateTimeString) {
    try {
      if (dateTimeString.isEmpty ||
          dateTimeString.toLowerCase() == 'null') {
        return 'Waktu tidak tersedia';
      }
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
}
```

- [ ] **Step 2: Verify dengan flutter analyze**

```bash
cd E:\Kuliah\Repo\cbt_system && flutter analyze lib/services/teacher/teacher_dashboard_service.dart
```

Expected: no errors (file belum diimport siapapun, tapi tidak boleh ada syntax error)

- [ ] **Step 3: Commit**

```bash
git add lib/services/teacher/teacher_dashboard_service.dart
git commit -m "feat: add teacher_dashboard_service"
```

---

## Task 2: Buat `teacher_session_service.dart`

**Files:**
- Create: `lib/services/teacher/teacher_session_service.dart`

- [ ] **Step 1: Buat file service**

```dart
// lib/services/teacher/teacher_session_service.dart
// ══════════════════════════════════════════════════════════════
// FILE   : teacher_session_service.dart
// DOMAIN : Teacher — session monitoring & statistics
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class TeacherSessionService {
  static final SupabaseClient _supabase = Supabase.instance.client;

  // Fetch semua sesi ujian + enrich user data
  // Dipakai oleh: exam_monitor_notifier, exam_detail_notifier
  static Future<List<Map<String, dynamic>>> getExamSessions(
      String examId) async {
    try {
      final sessionsResponse = await _supabase
          .from('student_exam_sessions')
          .select('''
            id,
            student_id,
            start_time,
            end_time,
            status,
            remaining_time,
            student_results(
              percentage,
              score,
              grade,
              passed
            )
          ''')
          .eq('exam_id', examId)
          .order('start_time', ascending: false);

      final sessions = List<Map<String, dynamic>>.from(sessionsResponse);

      // Enrich tiap sesi: user data + normalisasi student_results
      for (var session in sessions) {
        final studentId = session['student_id'];

        // Fetch user data — students table dulu, fallback users table, lalu truncated ID
        Map<String, dynamic>? userData;
        try {
          final studentResponse = await _supabase
              .from('students')
              .select('user_id, users(full_name, email)')
              .eq('user_id', studentId)
              .single();
          userData = studentResponse['users'];
        } catch (_) {
          try {
            userData = await _supabase
                .from('users')
                .select('full_name, email, role')
                .eq('id', studentId)
                .single();
          } catch (_) {
            final shortId = studentId.toString().substring(0, 8);
            userData = {'full_name': 'Siswa $shortId...', 'email': 'N/A'};
          }
        }
        session['users'] = userData;

        // Normalisasi student_results: list → Map? (Rule 2)
        final rawResults = session['student_results'];
        if (rawResults is List && rawResults.isNotEmpty) {
          session['student_results'] = rawResults.first as Map<String, dynamic>;
        } else if (rawResults is! Map<String, dynamic>?) {
          session['student_results'] = null;
        }
      }

      return sessions;
    } catch (e) {
      debugPrint('Error getting exam sessions: $e');
      throw Exception('Gagal memuat sesi ujian');
    }
  }

  // Mengakhiri sesi ujian siswa
  // Dipakai oleh: exam_monitor_notifier
  static Future<void> endStudentSession(String sessionId) async {
    try {
      await _supabase
          .from('student_exam_sessions')
          .update({
            'status': 'Completed',
            'end_time': DateTime.now().toIso8601String(),
          })
          .eq('id', sessionId);
    } catch (e) {
      debugPrint('Error ending student session: $e');
      throw Exception('Gagal mengakhiri sesi');
    }
  }

  // Statistik ujian: total/completed participants + avg score
  // Return fallback (tidak throw) — dipanggil dalam loop getDashboardStats
  static Future<Map<String, dynamic>> getExamStatistics(String examId) async {
    try {
      final totalParticipants = await _supabase
          .from('student_exam_sessions')
          .select()
          .eq('exam_id', examId);

      final completedParticipants = await _supabase
          .from('student_exam_sessions')
          .select()
          .eq('exam_id', examId)
          .not('end_time', 'is', null);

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

  // Stream realtime sesi aktif (untuk monitoring langsung)
  static Stream<List<Map<String, dynamic>>> monitorActiveExam(String examId) {
    return Supabase.instance.client
        .from('student_exam_sessions')
        .stream(primaryKey: ['id'])
        .eq('exam_id', examId)
        .order('start_time', ascending: false);
  }
}
```

- [ ] **Step 2: Verify**

```bash
flutter analyze lib/services/teacher/teacher_session_service.dart
```

Expected: no errors

- [ ] **Step 3: Commit**

```bash
git add lib/services/teacher/teacher_session_service.dart
git commit -m "feat: add teacher_session_service"
```

---

## Task 3: Buat `teacher_question_service.dart`

**Files:**
- Create: `lib/services/teacher/teacher_question_service.dart`

- [ ] **Step 1: Buat file service**

```dart
// lib/services/teacher/teacher_question_service.dart
// ══════════════════════════════════════════════════════════════
// FILE   : teacher_question_service.dart
// DOMAIN : Teacher — question & options CRUD
// ══════════════════════════════════════════════════════════════

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class TeacherQuestionService {
  static final SupabaseClient _supabase = Supabase.instance.client;

  // Fetch semua soal + options untuk 1 ujian
  // Dipakai oleh: exam_detail_notifier, exam_edit_notifier
  static Future<List<Map<String, dynamic>>> getQuestionsForExam(
      String examId) async {
    try {
      final response = await _supabase
          .from('questions')
          .select('''
            id,
            question_text,
            question_type,
            points,
            question_number,
            options(id, option_text, is_correct)
          ''')
          .eq('exam_id', examId)
          .order('question_number');

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error getting questions for exam: $e');
      throw Exception('Gagal memuat soal ujian');
    }
  }

  // Batch count soal per exam
  // Return Map<examId, count>
  // Dipakai oleh: exams_notifier
  static Future<Map<String, int>> getQuestionCounts(
      List<String> examIds) async {
    final counts = <String, int>{};
    try {
      for (final examId in examIds) {
        final response = await _supabase
            .from('questions')
            .select('id')
            .eq('exam_id', examId);
        counts[examId] = response.length;
      }
    } catch (e) {
      debugPrint('Error getting question counts: $e');
      // Non-fatal: kembalikan counts yang sudah terkumpul
    }
    return counts;
  }

  // Insert soal + options baru (untuk exam creation)
  // Dipakai oleh: exam_creation_notifier
  static Future<void> saveQuestions(
    String examId,
    List<Map<String, dynamic>> mcQuestions,
    List<Map<String, dynamic>> essayQuestions,
  ) async {
    try {
      // Save Multiple Choice questions
      for (int i = 0; i < mcQuestions.length; i++) {
        final question = mcQuestions[i];

        final createdQuestion = await _supabase
            .from('questions')
            .insert({
              'exam_id': examId,
              'question_text': question['question_text'],
              'question_type': question['question_type'],
              'points': question['points'],
              'question_number': i + 1,
            })
            .select()
            .single();

        final options = question['options'] as List;
        for (final option in options) {
          await _supabase.from('options').insert({
            'question_id': createdQuestion['id'],
            'option_text': option['option_text'],
            'is_correct': option['is_correct'],
          });
        }
      }

      // Save Essay questions
      final mcCount = mcQuestions.length;
      for (int i = 0; i < essayQuestions.length; i++) {
        final question = essayQuestions[i];

        final createdQuestion = await _supabase
            .from('questions')
            .insert({
              'exam_id': examId,
              'question_text': question['question_text'],
              'question_type': question['question_type'],
              'points': question['points'],
              'question_number': mcCount + i + 1,
            })
            .select()
            .single();

        final keywords = question['keywords'] as List<dynamic>;
        await _supabase.from('options').insert({
          'question_id': createdQuestion['id'],
          'option_text': jsonEncode(keywords),
          'is_correct': true,
        });
      }
    } catch (e) {
      debugPrint('Error saving questions: $e');
      rethrow;
    }
  }

  // Complex CRUD soal untuk exam edit:
  // - Hapus soal yang dihapus user
  // - Update soal yang sudah ada
  // - Insert soal baru
  // Dipakai oleh: exam_edit_notifier
  static Future<void> updateQuestions(
    String examId,
    List<Map<String, dynamic>> mcQuestions,
    List<Map<String, dynamic>> essayQuestions,
  ) async {
    debugPrint('[TeacherQuestionService] updateQuestions() mulai');

    // Step 1: Fetch id + question_number dari DB
    final existingQuestions = await _supabase
        .from('questions')
        .select('id, question_number')
        .eq('exam_id', examId);

    // Step 2: currentIds = semua id dari state (yang punya id)
    final currentIds = {
      ...mcQuestions
          .where((q) => q['id'] != null)
          .map((q) => q['id'] as String),
      ...essayQuestions
          .where((q) => q['id'] != null)
          .map((q) => q['id'] as String),
    };

    // Step 3: toDelete = DB ids yang tidak ada di currentIds
    final toDelete = existingQuestions
        .map((q) => q['id'] as String)
        .where((id) => !currentIds.contains(id))
        .toList();

    // Step 4: Soft-remove (hapus options, set exam_id = null)
    for (final id in toDelete) {
      await _supabase.from('options').delete().eq('question_id', id);
      await _supabase.from('questions').update({'exam_id': null}).eq('id', id);
    }

    // Step 5: existingMaxNumber — exclude toDelete
    final surviving = existingQuestions
        .where((q) => !toDelete.contains(q['id'] as String))
        .toList();
    final existingMaxNumber = surviving.isEmpty
        ? 0
        : surviving
            .map((q) => q['question_number'] as int? ?? 0)
            .reduce((a, b) => a > b ? a : b);

    // Step 6-9: Process questions — examId diteruskan agar INSERT soal baru bisa set exam_id
    final startNumber = existingMaxNumber + 1;
    await _processQuestionList(mcQuestions, examId, startNumber: startNumber);

    final essayStartNumber = startNumber + mcQuestions.length;
    await _processQuestionList(essayQuestions, examId,
        startNumber: essayStartNumber);

    debugPrint('[TeacherQuestionService] updateQuestions() selesai');
  }

  // examId wajib untuk INSERT soal baru (soal baru tidak punya field exam_id di map-nya)
  static Future<void> _processQuestionList(
    List<Map<String, dynamic>> questions,
    String examId, {
    int startNumber = 1,
  }) async {
    for (int i = 0; i < questions.length; i++) {
      final question = questions[i];

      if (question['id'] != null) {
        // UPDATE existing
        await _supabase.from('questions').update({
          'question_text': question['question_text'],
          'question_type': question['question_type'],
          'points': question['points'],
        }).eq('id', question['id']);

        final options = question['options'] as List?;
        if (options != null && options.isNotEmpty) {
          await _supabase
              .from('options')
              .delete()
              .eq('question_id', question['id']);
          for (final opt in options) {
            await _supabase.from('options').insert({
              'question_id': question['id'],
              'option_text': opt['option_text'],
              'is_correct': opt['is_correct'],
            });
          }
        }
      } else {
        // INSERT new — gunakan examId dari parameter, bukan dari question map
        final created = await _supabase.from('questions').insert({
          'exam_id': examId,
          'question_text': question['question_text'],
          'question_type': question['question_type'],
          'points': question['points'],
          'question_number': startNumber + i,
        }).select().single();

        final options = question['options'] as List? ?? [];
        for (final opt in options) {
          await _supabase.from('options').insert({
            'question_id': created['id'],
            'option_text': opt['option_text'],
            'is_correct': opt['is_correct'],
          });
        }
      }
    }
  }
}
```

- [ ] **Step 2: Verify**

```bash
flutter analyze lib/services/teacher/teacher_question_service.dart
```

Expected: no errors

- [ ] **Step 3: Commit**

```bash
git add lib/services/teacher/teacher_question_service.dart
git commit -m "feat: add teacher_question_service"
```

---

## Task 4: Buat `teacher_exam_service.dart` (baru di subfolder)

**Files:**
- Create: `lib/services/teacher/teacher_exam_service.dart`

- [ ] **Step 1: Buat file service**

```dart
// lib/services/teacher/teacher_exam_service.dart
// ══════════════════════════════════════════════════════════════
// FILE   : teacher_exam_service.dart
// DOMAIN : Teacher — exam metadata CRUD + filter options
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../edge_function_service.dart';

class TeacherExamService {
  static final SupabaseClient _supabase = Supabase.instance.client;

  // Fetch semua ujian milik teacher yang sedang login
  // Dipakai oleh: exams_notifier
  static Future<List<Map<String, dynamic>>> getAllExams() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      final response = await _supabase
          .from('exams')
          .select('''
            id,
            title,
            description,
            start_time,
            end_time,
            status,
            subjects(name),
            classes(name, grade_level),
            exam_types(name),
            created_at
          ''')
          .eq('created_by', userId)
          .order('created_at', ascending: false);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error getting all exams: $e');
      throw Exception('Gagal memuat daftar ujian');
    }
  }

  // Fetch detail 1 ujian (superset fields untuk semua notifier)
  // Dipakai oleh: exam_detail_notifier, exam_edit_notifier, exam_monitor_notifier
  static Future<Map<String, dynamic>> getExamDetails(String examId) async {
    try {
      final response = await _supabase
          .from('exams')
          .select('''
            id,
            title,
            description,
            start_time,
            end_time,
            status,
            randomize_questions,
            show_results_immediately,
            max_attempts,
            mc_weight,
            subject_id,
            class_id,
            exam_type_id,
            created_at,
            subjects(name),
            classes(name, grade_level),
            exam_types(name, duration_minutes)
          ''')
          .eq('id', examId)
          .single();

      return response;
    } catch (e) {
      debugPrint('Error getting exam details: $e');
      throw Exception('Gagal memuat detail ujian');
    }
  }

  // Fetch dropdown options untuk subjects, classes, exam_types
  // Dipakai oleh: exams_notifier, exam_creation_notifier, exam_edit_notifier
  static Future<Map<String, List<Map<String, dynamic>>>> getFilterOptions() async {
    try {
      final results = await Future.wait([
        _supabase.from('subjects').select('id, name').order('name'),
        _supabase
            .from('classes')
            .select('id, name, grade_level')
            .order('grade_level, name'),
        _supabase
            .from('exam_types')
            .select('id, name, duration_minutes')
            .order('name'),
      ]);

      return {
        'subjects': List<Map<String, dynamic>>.from(results[0] as List),
        'classes': List<Map<String, dynamic>>.from(results[1] as List),
        'exam_types': List<Map<String, dynamic>>.from(results[2] as List),
      };
    } catch (e) {
      debugPrint('Error getting filter options: $e');
      throw Exception('Gagal memuat data dropdown');
    }
  }

  // Buat ujian baru + trigger notifikasi ke siswa
  // Dipakai oleh: exam_creation_notifier
  static Future<Map<String, dynamic>> createExam(
      Map<String, dynamic> examData) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      final examWithCreator = {
        ...examData,
        'created_by': userId,
        'created_at': DateTime.now().toIso8601String(),
        'status': 'Active', // preserve behavior original — selalu Active saat create
      };

      final response = await _supabase
          .from('exams')
          .insert(examWithCreator)
          .select()
          .single();

      debugPrint('📤 Exam created successfully, notifying students...');
      EdgeFunctionService.notifyExamCreated(response);

      return response;
    } catch (e) {
      debugPrint('Error creating exam: $e');
      throw Exception('Gagal membuat ujian baru');
    }
  }

  // Update metadata ujian yang sudah ada
  // Dipakai oleh: exam_edit_notifier
  static Future<void> updateExam(
      String examId, Map<String, dynamic> examData) async {
    try {
      await _supabase.from('exams').update(examData).eq('id', examId);
    } catch (e) {
      debugPrint('Error updating exam: $e');
      throw Exception('Gagal memperbarui ujian');
    }
  }

  // Hapus ujian
  // Dipakai oleh: exam_detail_notifier
  static Future<void> deleteExam(String examId) async {
    try {
      await _supabase.from('exams').delete().eq('id', examId);
    } catch (e) {
      debugPrint('Error deleting exam: $e');
      throw Exception('Gagal menghapus ujian');
    }
  }
}
```

- [ ] **Step 2: Verify**

```bash
flutter analyze lib/services/teacher/teacher_exam_service.dart
```

Expected: no errors

- [ ] **Step 3: Commit**

```bash
git add lib/services/teacher/teacher_exam_service.dart
git commit -m "feat: add teacher_exam_service (teacher subfolder)"
```

---

## Task 5: Update `dashboard_notifier`

**Files:**
- Modify: `lib/screens/teacher/dashboard/dashboard_notifier.dart`

- [ ] **Step 1: Ganti import dan call**

Ganti:
```dart
import '../../../services/teacher_exam_service.dart';
```
Dengan:
```dart
import '../../../services/teacher/teacher_dashboard_service.dart';
```

Ganti `loadDashboardData()`:
```dart
Future<void> loadDashboardData() async {
  debugPrint('=== [TeacherDashboard] loadDashboardData() dipanggil ===');
  state = state.copyWith(isLoading: true, errorMessage: null);

  try {
    final stats = await TeacherDashboardService.getDashboardStats();
    final activities = await TeacherDashboardService.getSystemActivities();

    if (mounted) {
      state = state.copyWith(
        dashboardStats: stats,
        recentActivities: activities,
        isLoading: false,
      );
      debugPrint('[TeacherDashboard] Data berhasil dimuat');
    }
  } catch (e, stackTrace) {
    debugPrint('[TeacherDashboard] ERROR loadDashboardData: $e');
    debugPrint('[TeacherDashboard] StackTrace: $stackTrace');
    if (mounted) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
      _ref.read(notificationProvider.notifier).showError('Gagal memuat data dashboard');
    }
  }
  debugPrint('=== [TeacherDashboard] loadDashboardData() SELESAI ===');
}
```

- [ ] **Step 2: Verify**

```bash
flutter analyze lib/screens/teacher/dashboard/dashboard_notifier.dart
```

Expected: no errors

- [ ] **Step 3: Commit**

```bash
git add lib/screens/teacher/dashboard/dashboard_notifier.dart
git commit -m "refactor: dashboard_notifier pakai TeacherDashboardService"
```

---

## Task 6: Update `exams_notifier`

**Files:**
- Modify: `lib/screens/teacher/exams/exams_notifier.dart`

- [ ] **Step 1: Update imports**

Ganti:
```dart
import 'package:supabase_flutter/supabase_flutter.dart';
```
Dengan:
```dart
import '../../../services/teacher/teacher_exam_service.dart';
import '../../../services/teacher/teacher_question_service.dart';
```

Hapus field `static final _supabase = Supabase.instance.client;` dari class.

- [ ] **Step 2: Ganti `loadData()`**

```dart
Future<void> loadData() async {
  debugPrint('=== [ExamsScreen] loadData() dipanggil ===');
  state = state.copyWith(isLoading: true, errorMessage: null);
  try {
    final exams = await TeacherExamService.getAllExams();
    if (!mounted) return;

    final filterOptions = await TeacherExamService.getFilterOptions();
    if (!mounted) return;

    final statuses = <Map<String, dynamic>>[
      {'id': 'Semua', 'name': 'Semua'},
      {'id': 'Active', 'name': 'Aktif'},
      {'id': 'Draft', 'name': 'Draft'},
      {'id': 'Scheduled', 'name': 'Terjadwal'},
    ];

    state = state.copyWith(
      exams: exams,
      filteredExams: exams,
      isLoading: false,
      subjects: filterOptions['subjects']!,
      classes: filterOptions['classes']!,
      statuses: statuses,
      examTypes: filterOptions['exam_types']!,
      errorMessage: null,
    );
    debugPrint('[ExamsScreen] Data berhasil dimuat: ${exams.length} ujian');
    await _loadQuestionCounts();
  } catch (e, stackTrace) {
    debugPrint('[ExamsScreen] ERROR loadData: $e');
    debugPrint('[ExamsScreen] StackTrace: $stackTrace');
    state = state.copyWith(isLoading: false, errorMessage: e.toString());
  }
}
```

- [ ] **Step 3: Ganti `_loadQuestionCounts()`**

```dart
Future<void> _loadQuestionCounts() async {
  debugPrint('[ExamsScreen] _loadQuestionCounts() mulai');
  try {
    final examIds =
        state.exams.map((e) => e['id'] as String).toList();
    final counts =
        await TeacherQuestionService.getQuestionCounts(examIds);
    if (!mounted) return;

    final updatedExams = state.exams
        .map((e) => Map<String, dynamic>.from(e)
          ..['question_count'] = counts[e['id']] ?? 0)
        .toList();

    state = state.copyWith(
        exams: updatedExams, errorMessage: state.errorMessage);
    _applyFilters();
    debugPrint('[ExamsScreen] _loadQuestionCounts() selesai');
  } catch (e, stackTrace) {
    debugPrint('[ExamsScreen] ERROR loadQuestionCounts: $e');
    debugPrint('[ExamsScreen] StackTrace: $stackTrace');
    // Non-fatal: tampilkan 0 soal
  }
}
```

- [ ] **Step 4: Hapus baris `final Ref _ref` yang tidak terpakai** (jika `// TODO: akan dipakai` masih ada, pertahankan komentar tapi biarkan field — field `_ref` mungkin masih diperlukan nanti)

- [ ] **Step 5: Verify**

```bash
flutter analyze lib/screens/teacher/exams/exams_notifier.dart
```

Expected: no errors

- [ ] **Step 6: Commit**

```bash
git add lib/screens/teacher/exams/exams_notifier.dart
git commit -m "refactor: exams_notifier pakai TeacherExamService + TeacherQuestionService"
```

---

## Task 7: Update `exam_creation_notifier`

**Files:**
- Modify: `lib/screens/teacher/exam_creation/exam_creation_notifier.dart`

- [ ] **Step 1: Update imports**

Ganti:
```dart
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../services/teacher_exam_service.dart';
```
Dengan:
```dart
import '../../../services/teacher/teacher_exam_service.dart';
import '../../../services/teacher/teacher_question_service.dart';
```

Hapus field `static final _supabase = Supabase.instance.client;` dari class.

- [ ] **Step 2: Ganti `loadInitialData()`**

```dart
Future<void> loadInitialData() async {
  debugPrint('=== [ExamCreation] loadInitialData() ===');
  try {
    final filterOptions = await TeacherExamService.getFilterOptions();

    if (!mounted) return;

    final subjectList = filterOptions['subjects']!;
    final classList = filterOptions['classes']!;
    final examTypeList = filterOptions['exam_types']!;

    String? defaultExamTypeId;
    int defaultDuration = 60;
    if (examTypeList.isNotEmpty) {
      defaultExamTypeId = examTypeList.first['id'] as String?;
      defaultDuration =
          (examTypeList.first['duration_minutes'] as int?) ?? 60;
    }

    state = state.copyWith(
      subjects: subjectList,
      classes: classList,
      examTypes: examTypeList,
      selectedSubjectId:
          subjectList.isNotEmpty ? subjectList.first['id'] as String? : null,
      selectedClassId:
          classList.isNotEmpty ? classList.first['id'] as String? : null,
      selectedExamTypeId: defaultExamTypeId,
      durationMinutes: defaultDuration,
    );

    debugPrint('[ExamCreation] Data berhasil dimuat');
  } catch (e, stackTrace) {
    if (!mounted) return;
    debugPrint('[ExamCreation] ERROR loadInitialData: $e');
    debugPrint('[ExamCreation] StackTrace: $stackTrace');
    _ref.read(notificationProvider.notifier).showError('Gagal memuat data: $e');
  }
}
```

- [ ] **Step 3: Ganti body `createExam()` — hanya bagian setelah validasi dan setelah `state = state.copyWith(isLoading: true)`**

Ganti blok `try` di dalam `createExam()`:
```dart
try {
  final int mcWeight;
  if (state.mcQuestions.isNotEmpty && state.essayQuestions.isEmpty) {
    mcWeight = 100;
  } else if (state.mcQuestions.isEmpty && state.essayQuestions.isNotEmpty) {
    mcWeight = 0;
  } else if (state.mcQuestions.isEmpty && state.essayQuestions.isEmpty) {
    mcWeight = 50;
  } else {
    mcWeight = state.mcWeight;
  }

  final examData = {
    'title': state.title.trim(),
    'description': state.description.trim(),
    'subject_id': state.selectedSubjectId,
    'class_id': state.selectedClassId,
    'exam_type_id': state.selectedExamTypeId,
    'start_time': state.startTime.toIso8601String(),
    'end_time': state.endTime.toIso8601String(),
    'status': state.selectedStatus,
    'randomize_questions': state.randomizeQuestions,
    'show_results_immediately': state.showResultsImmediately,
    'max_attempts': 1,
    'mc_weight': mcWeight,
  };

  debugPrint('[ExamCreation] Mengirim data ke ExamService...');
  final createdExam = await TeacherExamService.createExam(examData);
  debugPrint('[ExamCreation] Exam berhasil dibuat. id: ${createdExam['id']}');

  await TeacherQuestionService.saveQuestions(
    createdExam['id'] as String,
    state.mcQuestions,
    state.essayQuestions,
  );

  debugPrint('=== [ExamCreation] createExam() SELESAI ===');
  return true;
} catch (e, stackTrace) {
  debugPrint('=== [ExamCreation] ERROR di createExam() ===');
  debugPrint('[ExamCreation] Error: $e');
  debugPrint('[ExamCreation] StackTrace: $stackTrace');
  if (!mounted) return false;
  _ref
      .read(notificationProvider.notifier)
      .showError('Gagal membuat ujian: $e');
  return false;
} finally {
  if (mounted) state = state.copyWith(isLoading: false);
}
```

- [ ] **Step 4: Hapus method `_saveQuestions` seluruhnya** (sudah dipindah ke service)

- [ ] **Step 5: Verify**

```bash
flutter analyze lib/screens/teacher/exam_creation/exam_creation_notifier.dart
```

Expected: no errors

- [ ] **Step 6: Commit**

```bash
git add lib/screens/teacher/exam_creation/exam_creation_notifier.dart
git commit -m "refactor: exam_creation_notifier pakai TeacherExamService + TeacherQuestionService"
```

---

## Task 8: Update `exam_edit_notifier`

**Files:**
- Modify: `lib/screens/teacher/exam_edit/exam_edit_notifier.dart`

- [ ] **Step 1: Update imports**

Ganti:
```dart
import 'package:supabase_flutter/supabase_flutter.dart';
```
Dengan:
```dart
import '../../../services/teacher/teacher_exam_service.dart';
import '../../../services/teacher/teacher_question_service.dart';
```

Hapus field `static final _supabase = Supabase.instance.client;` dari class.

- [ ] **Step 2: Ganti `loadInitialData()`**

```dart
Future<void> loadInitialData() async {
  debugPrint('=== [ExamEdit] loadInitialData() ===');
  state = state.copyWith(isLoading: true, errorMessage: null);

  try {
    final examResponse = await TeacherExamService.getExamDetails(_examId);
    debugPrint('[ExamEdit] Exam loaded: ${examResponse['title']}');

    final filterOptions = await TeacherExamService.getFilterOptions();

    final questions =
        await TeacherQuestionService.getQuestionsForExam(_examId);
    debugPrint('[ExamEdit] Questions loaded: ${questions.length}');

    // Pisahkan soal MC dan Essay
    final mc = <Map<String, dynamic>>[];
    final essay = <Map<String, dynamic>>[];
    for (final q in questions) {
      if (q['question_type'] == 'Essay') {
        essay.add(Map<String, dynamic>.from(q));
      } else {
        mc.add(Map<String, dynamic>.from(q));
      }
    }

    // Re-derive examType dari soal (bukan dari kolom DB)
    final String examType;
    if (mc.isNotEmpty && essay.isNotEmpty) {
      examType = 'campuran';
    } else if (essay.isNotEmpty) {
      examType = 'essay';
    } else {
      examType = 'multiple_choice';
    }

    if (!mounted) return;
    state = state.copyWith(
      title: examResponse['title'] as String? ?? '',
      description: examResponse['description'] as String? ?? '',
      selectedSubjectId: examResponse['subject_id'] as String?,
      selectedClassId: examResponse['class_id'] as String?,
      selectedExamTypeId: examResponse['exam_type_id'] as String?,
      selectedStatus: examResponse['status'] as String? ?? 'Draft',
      duration:
          (examResponse['exam_types']?['duration_minutes'] as int?) ?? 60,
      startTime: examResponse['start_time'] != null
          ? DateTime.parse(examResponse['start_time'] as String)
          : null,
      endTime: examResponse['end_time'] != null
          ? DateTime.parse(examResponse['end_time'] as String)
          : null,
      randomizeQuestions:
          examResponse['randomize_questions'] as bool? ?? false,
      showResultsImmediately:
          examResponse['show_results_immediately'] as bool? ?? true,
      mcWeight: examResponse['mc_weight'] as int? ?? 50,
      mcQuestions: mc,
      essayQuestions: essay,
      examType: examType,
      subjects: filterOptions['subjects']!,
      classes: filterOptions['classes']!,
      examTypes: filterOptions['exam_types']!,
      isLoading: false,
      hasUnsavedData: false,
    );
    debugPrint('[ExamEdit] loadInitialData() selesai');
  } catch (e) {
    debugPrint('[ExamEdit] loadInitialData() error: $e');
    if (!mounted) return;
    state = state.copyWith(
      isLoading: false,
      errorMessage: e.toString(),
    );
  }
}
```

- [ ] **Step 3: Ganti body `submit()` — hanya blok `try` di dalamnya**

```dart
try {
  // Validasi bisnis
  if (state.startTime != null &&
      state.endTime != null &&
      !state.startTime!.isBefore(state.endTime!)) {
    _ref
        .read(notificationProvider.notifier)
        .showError('Waktu mulai harus sebelum waktu selesai');
    return false;
  }

  // Hitung mc_weight final
  final int finalMcWeight;
  if (state.mcQuestions.isNotEmpty && state.essayQuestions.isEmpty) {
    finalMcWeight = 100;
  } else if (state.mcQuestions.isEmpty && state.essayQuestions.isNotEmpty) {
    finalMcWeight = 0;
  } else if (state.mcQuestions.isEmpty && state.essayQuestions.isEmpty) {
    finalMcWeight = 50;
  } else {
    finalMcWeight = state.mcWeight;
  }

  await TeacherExamService.updateExam(_examId, {
    'title': state.title.trim(),
    'description': state.description.trim(),
    'subject_id': state.selectedSubjectId,
    'class_id': state.selectedClassId,
    'exam_type_id': state.selectedExamTypeId,
    'start_time': state.startTime?.toIso8601String(),
    'end_time': state.endTime?.toIso8601String(),
    'status': state.selectedStatus,
    'randomize_questions': state.randomizeQuestions,
    'show_results_immediately': state.showResultsImmediately,
    'mc_weight': finalMcWeight,
    'updated_at': DateTime.now().toIso8601String(),
  });
  debugPrint('[ExamEdit] Exam updated');

  await TeacherQuestionService.updateQuestions(
    _examId,
    state.mcQuestions,
    state.essayQuestions,
  );
  debugPrint('[ExamEdit] Questions updated');

  if (mounted) {
    state = state.copyWith(hasUnsavedData: false);
    _ref
        .read(notificationProvider.notifier)
        .showSuccess('Ujian berhasil diperbarui!');
  }
  return true;
} catch (e) {
  debugPrint('[ExamEdit] submit() error: $e');
  if (mounted) {
    _ref
        .read(notificationProvider.notifier)
        .showError('Gagal memperbarui ujian: ${e.toString()}');
  }
  return false;
} finally {
  if (mounted) {
    state = state.copyWith(isSaving: false);
    debugPrint('[ExamEdit] submit() selesai');
  }
}
```

- [ ] **Step 4: Hapus method `_updateQuestions` dan `_processQuestionList` seluruhnya**

- [ ] **Step 5: Verify**

```bash
flutter analyze lib/screens/teacher/exam_edit/exam_edit_notifier.dart
```

Expected: no errors

- [ ] **Step 6: Commit**

```bash
git add lib/screens/teacher/exam_edit/exam_edit_notifier.dart
git commit -m "refactor: exam_edit_notifier pakai TeacherExamService + TeacherQuestionService"
```

---

## Task 9: Update `exam_detail_notifier`

**Files:**
- Modify: `lib/screens/teacher/exam_detail/exam_detail_notifier.dart`

- [ ] **Step 1: Update imports**

Ganti:
```dart
import 'package:supabase_flutter/supabase_flutter.dart';
```
Dengan:
```dart
import '../../../services/teacher/teacher_exam_service.dart';
import '../../../services/teacher/teacher_question_service.dart';
import '../../../services/teacher/teacher_session_service.dart';
```

Hapus field `static final _supabase = Supabase.instance.client;` dari class.

- [ ] **Step 2: Ganti `loadExamDetails()`**

```dart
Future<void> loadExamDetails() async {
  debugPrint('=== [ExamDetail] loadExamDetails() dipanggil ===');
  state = state.copyWith(isLoading: true, errorMessage: null);

  try {
    debugPrint('[ExamDetail] Fetching exam data...');
    final exam = await TeacherExamService.getExamDetails(_examId);
    debugPrint('[ExamDetail] Exam loaded: ${exam['title']}');

    debugPrint('[ExamDetail] Fetching questions...');
    final questions =
        await TeacherQuestionService.getQuestionsForExam(_examId);
    debugPrint('[ExamDetail] Questions loaded: ${questions.length}');

    debugPrint('[ExamDetail] Fetching sessions...');
    final sessions =
        await TeacherSessionService.getExamSessions(_examId);
    debugPrint('[ExamDetail] Sessions loaded: ${sessions.length}');

    final mcQuestions =
        questions.where((q) => q['question_type'] != 'Essay').toList();
    final essayQuestions =
        questions.where((q) => q['question_type'] == 'Essay').toList();

    if (!mounted) return;
    state = state.copyWith(
      exam: exam,
      questions: List<Map<String, dynamic>>.from(questions),
      mcQuestions: List<Map<String, dynamic>>.from(mcQuestions),
      essayQuestions: List<Map<String, dynamic>>.from(essayQuestions),
      examSessions: List<Map<String, dynamic>>.from(sessions),
      isLoading: false,
    );
    debugPrint('=== [ExamDetail] loadExamDetails() SELESAI ===');
  } catch (e, stackTrace) {
    debugPrint('[ExamDetail] ERROR loadExamDetails: $e');
    debugPrint('[ExamDetail] StackTrace: $stackTrace');
    if (!mounted) return;
    state = state.copyWith(isLoading: false, errorMessage: e.toString());
  }
}
```

- [ ] **Step 3: Ganti `deleteExam()`**

```dart
Future<bool> deleteExam() async {
  debugPrint('=== [ExamDetail] deleteExam() dipanggil ===');
  try {
    await TeacherExamService.deleteExam(_examId);
    debugPrint('=== [ExamDetail] deleteExam() SELESAI ===');
    if (!mounted) return false;
    _ref.read(notificationProvider.notifier).showSuccess('Ujian berhasil dihapus');
    return true;
  } catch (e, stackTrace) {
    debugPrint('[ExamDetail] ERROR deleteExam: $e');
    debugPrint('[ExamDetail] StackTrace: $stackTrace');
    if (!mounted) return false;
    _ref.read(notificationProvider.notifier).showError('Gagal menghapus ujian: $e');
    return false;
  }
}
```

- [ ] **Step 4: Verify**

```bash
flutter analyze lib/screens/teacher/exam_detail/exam_detail_notifier.dart
```

Expected: no errors

- [ ] **Step 5: Commit**

```bash
git add lib/screens/teacher/exam_detail/exam_detail_notifier.dart
git commit -m "refactor: exam_detail_notifier pakai TeacherExamService + TeacherQuestionService + TeacherSessionService"
```

---

## Task 10: Update `exam_monitor_notifier`

**Files:**
- Modify: `lib/screens/teacher/exam_monitor/exam_monitor_notifier.dart`

- [ ] **Step 1: Update imports**

Ganti:
```dart
import 'package:supabase_flutter/supabase_flutter.dart';
```
Dengan:
```dart
import '../../../services/teacher/teacher_exam_service.dart';
import '../../../services/teacher/teacher_session_service.dart';
```

Hapus field `static final _supabase = Supabase.instance.client;` dari class.

- [ ] **Step 2: Ganti `loadExamData()`**

```dart
Future<void> loadExamData() async {
  debugPrint('=== [ExamMonitor] loadExamData() dipanggil ===');
  try {
    state = state.copyWith(isLoading: true, clearError: true);

    final exam = await TeacherExamService.getExamDetails(_examId);
    final sessions = await TeacherSessionService.getExamSessions(_examId);

    if (!mounted) return;
    state = state.copyWith(
      exam: exam,
      allSessions: sessions,
      activeSessions:
          sessions.where((s) => s['status'] == 'In Progress').toList(),
      completedSessions:
          sessions.where((s) => s['status'] == 'Completed').toList(),
      isLoading: false,
    );
    debugPrint('[ExamMonitor] Data berhasil dimuat: ${sessions.length} sesi');
  } catch (e, stackTrace) {
    debugPrint('[ExamMonitor] ERROR loadExamData: $e');
    debugPrint('[ExamMonitor] StackTrace: $stackTrace');
    if (!mounted) return;
    state = state.copyWith(isLoading: false, errorMessage: e.toString());
  }
}
```

- [ ] **Step 3: Ganti `endStudentSession()`**

```dart
Future<void> endStudentSession(String sessionId) async {
  if (_ref == null) {
    debugPrint('[ExamMonitor] endStudentSession() skipped — test mode');
    return;
  }
  debugPrint('=== [ExamMonitor] endStudentSession() dipanggil: $sessionId ===');
  try {
    await TeacherSessionService.endStudentSession(sessionId);
    _ref!.read(notificationProvider.notifier).showSuccess('Sesi berhasil diakhiri');
    await loadExamData();
    debugPrint('=== [ExamMonitor] endStudentSession() SELESAI ===');
  } catch (e, stackTrace) {
    debugPrint('[ExamMonitor] ERROR endStudentSession: $e');
    debugPrint('[ExamMonitor] StackTrace: $stackTrace');
    _ref!.read(notificationProvider.notifier).showError('Gagal mengakhiri sesi: $e');
  }
}
```

- [ ] **Step 4: Verify**

```bash
flutter analyze lib/screens/teacher/exam_monitor/exam_monitor_notifier.dart
```

Expected: no errors

- [ ] **Step 5: Commit**

```bash
git add lib/screens/teacher/exam_monitor/exam_monitor_notifier.dart
git commit -m "refactor: exam_monitor_notifier pakai TeacherExamService + TeacherSessionService"
```

---

## Task 11: Hapus file lama dan final verification

**Files:**
- Delete: `lib/services/teacher_exam_service.dart`

- [ ] **Step 1: Pastikan tidak ada file yang masih import file lama**

```bash
cd E:\Kuliah\Repo\cbt_system && grep -r "teacher_exam_service" lib/ --include="*.dart"
```

Expected: hanya path baru `services/teacher/teacher_exam_service.dart`, tidak ada lagi `services/teacher_exam_service.dart`

- [ ] **Step 2: Hapus file lama**

```bash
rm lib/services/teacher_exam_service.dart
```

- [ ] **Step 3: Full analyze**

```bash
flutter analyze lib/
```

Expected: no errors

- [ ] **Step 4: Commit**

```bash
git add -A
git commit -m "refactor: hapus teacher_exam_service.dart lama — selesai split ke services/teacher/"
```
