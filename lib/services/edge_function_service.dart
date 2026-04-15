import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

/// Service untuk memanggil Supabase Edge Functions
class EdgeFunctionService {
  static String get _functionUrl =>
      '${dotenv.env['SUPABASE_URL']!}/functions/v1';

  static String _getAuthToken() {
    return Supabase.instance.client.auth.currentSession?.accessToken ?? '';
  }

  /// Panggil Edge Function on-exam-created
  static Future<void> notifyExamCreated(Map<String, dynamic> examData) async {
    try {
      final response = await http.post(
        Uri.parse('$_functionUrl/on-exam-created'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${_getAuthToken()}',
        },
        body: jsonEncode({
          'record': examData,
        }),
      );

      if (response.statusCode == 200) {
        print('📤 Edge Function called successfully');
      } else {
        print('❌ Edge Function error: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error calling Edge Function: $e');
      // Jangan throw error agar exam creation tetap berhasil
      // Notifikasi gagal bukan masalah fatal
    }
  }

  /// Panggil Edge Function check-exam-reminders
  static Future<void> checkExamReminders() async {
    try {
      final response = await http.post(
        Uri.parse('$_functionUrl/check-exam-reminders'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${_getAuthToken()}',
        },
      );

      print('📤 Exam reminders checked: ${response.statusCode}');
    } catch (e) {
      print('❌ Error checking exam reminders: $e');
    }
  }

  /// Panggil Edge Function check-exam-status
  static Future<void> checkExamStatus() async {
    try {
      final response = await http.post(
        Uri.parse('$_functionUrl/check-exam-status'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${_getAuthToken()}',
        },
      );

      print('📤 Exam status checked: ${response.statusCode}');
    } catch (e) {
      print('❌ Error checking exam status: $e');
    }
  }
}
