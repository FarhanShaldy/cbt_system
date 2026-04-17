// ══════════════════════════════════════════════════════════════
// FILE   : dashboard_notifier.dart
// Fungsi : State management dan business logic untuk StudentDashboard
// Provider: dashboardProvider (autoDispose)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart'; // Color (dipakai di getAverageScoreColor)
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../services/auth_service.dart';
import '../../../services/student/student_exam_service.dart';
import '../../../services/student/student_result_service.dart';
import '../../../services/student/student_progress_service.dart';
import '../../../providers/notification_provider.dart';
import '../../../theme/app_theme.dart';

// ══════════════════════════════════════════════════════════════
// STATE
// ══════════════════════════════════════════════════════════════

class DashboardState {
  final List<Map<String, dynamic>> availableExams;
  final List<Map<String, dynamic>> recentResults;
  final Map<String, dynamic>? studentClass;
  final Map<String, dynamic>? studentProgress;
  final Map<String, String> completedExamResultIds; // examId → resultId
  final bool isLoading;
  final String? errorMessage;

  const DashboardState({
    this.availableExams = const [],
    this.recentResults = const [],
    this.studentClass,
    this.studentProgress,
    this.completedExamResultIds = const {},
    this.isLoading = false,
    this.errorMessage,
  });

  DashboardState copyWith({
    List<Map<String, dynamic>>? availableExams,
    List<Map<String, dynamic>>? recentResults,
    Map<String, dynamic>? studentClass,
    Map<String, dynamic>? studentProgress,
    Map<String, String>? completedExamResultIds,
    bool? isLoading,
    String? errorMessage,
  }) {
    return DashboardState(
      availableExams: availableExams ?? this.availableExams,
      recentResults: recentResults ?? this.recentResults,
      studentClass: studentClass,             // null → reset (intentional)
      studentProgress: studentProgress,       // null → reset (intentional)
      completedExamResultIds: completedExamResultIds ?? this.completedExamResultIds,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,             // null → hapus error (intentional)
    );
  }
}

// ══════════════════════════════════════════════════════════════
// NOTIFIER
// ══════════════════════════════════════════════════════════════

class DashboardNotifier extends StateNotifier<DashboardState> {
  final Ref? _ref;

  DashboardNotifier(Ref ref)
      : _ref = ref,
        super(const DashboardState()) {
    loadDashboardData();
  }

  // Constructor khusus unit test — tidak memanggil loadDashboardData(), tidak butuh Supabase
  DashboardNotifier.forTest()
      : _ref = null,
        super(const DashboardState());

  // ========= GROUP: Inisialisasi =========

  // Memuat semua data dashboard secara paralel, lalu batch-fetch completedExamResultIds
  // Dipanggil otomatis saat notifier dibuat
  Future<void> loadDashboardData() async {
    debugPrint('=== [StudentDashboard] loadDashboardData() ===');
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      // Jalankan 4 requests secara paralel via Future.wait()
      // Jika salah satu gagal, exception langsung diteruskan ke catch block
      final results = await Future.wait([
        StudentExamService.getAvailableExams(),
        StudentResultService.getRecentStudentResults(),
        AuthService.getStudentClass(),
        StudentProgressService.getStudentProgress(),
      ]);
      final allExams = results[0] as List<Map<String, dynamic>>;
      final recentResults = results[1] as List<Map<String, dynamic>>;
      final classInfo = results[2] as Map<String, dynamic>?;
      final progress = results[3] as Map<String, dynamic>?;

      // Filter hanya ujian aktif dan terjadwal
      final filteredExams = allExams.where((exam) {
        final status = exam['status']?.toString().toLowerCase();
        return status == 'scheduled' || status == 'active';
      }).toList();

      debugPrint('[StudentDashboard] Ujian tersedia setelah filter: ${filteredExams.length}');

      // Sequential setelah parallel — batch-fetch completed exams
      // (bergantung pada filteredExams, tidak bisa diparalelkan)
      final examIds = filteredExams.map((e) => e['id'] as String).toList();
      final completedMap = await StudentResultService.getCompletedExamResultIds(examIds);

      debugPrint('[StudentDashboard] Data berhasil dimuat');
      if (mounted) {
        state = state.copyWith(
          availableExams: filteredExams,
          recentResults: recentResults,
          studentClass: classInfo,
          studentProgress: progress,
          completedExamResultIds: completedMap,
          isLoading: false,
        );
      }
      debugPrint('=== [StudentDashboard] loadDashboardData() SELESAI ===');
    } catch (e, stackTrace) {
      debugPrint('[StudentDashboard] ERROR loadDashboardData: $e');
      debugPrint('[StudentDashboard] StackTrace: $stackTrace');
      _ref?.read(notificationProvider.notifier).showError('Gagal memuat data dashboard');
      if (mounted) {
        state = state.copyWith(isLoading: false, errorMessage: e.toString());
      }
    }
  }

  // ========= GROUP: Helper =========

  // Kembalikan Color berdasarkan rata-rata nilai
  // Dipanggil oleh: quick_stats_section.dart
  // Catatan: average_score adalah agregat lintas ujian — tidak ada field `passed` di level ini.
  // Threshold numerik di sini disengaja dan berbeda dari individual exam result (yang pakai ScoreHelper).
  Color getAverageScoreColor() {
    final averageScore = state.studentProgress?['average_score'];
    if (averageScore == null) return AppTheme.materialRed;
    final score = double.tryParse(averageScore.toString()) ?? 0.0;
    if (score >= 80) return AppTheme.materialGreen;
    if (score >= 75) return AppTheme.accentYellowOrange;
    return AppTheme.materialRed;
  }

  // Kembalikan nama kelas siswa
  // Dipanggil oleh: welcome_section.dart
  String getUserClass() {
    return state.studentClass?['name'] ?? 'Loading...';
  }

  // Format tanggal dari UTC string ke tampilan WIB dd/MM/yyyy
  // Dipanggil oleh: recent_results/result_card.dart
  String formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      final wib = date.add(const Duration(hours: 7)); // UTC → WIB
      return '${wib.day.toString().padLeft(2, '0')}/'
          '${wib.month.toString().padLeft(2, '0')}/'
          '${wib.year}';
    } catch (e) {
      return 'Tanggal tidak valid';
    }
  }

  // Kembalikan sapaan berdasarkan jam lokal
  // Menerima local DateTime (bukan UTC) — panggil dengan DateTime.now()
  // Dipanggil oleh: welcome_section.dart
  String getGreeting(DateTime dt) {
    final hour = dt.hour;
    if (hour < 5) return 'Selamat Malam,';  // tengah malam hingga subuh
    if (hour < 12) return 'Selamat Pagi,';
    if (hour < 15) return 'Selamat Siang,';
    if (hour < 18) return 'Selamat Sore,';
    return 'Selamat Malam,';
  }
}

// ══════════════════════════════════════════════════════════════
// PROVIDER
// ══════════════════════════════════════════════════════════════

final dashboardProvider =
    StateNotifierProvider.autoDispose<DashboardNotifier, DashboardState>(
  (ref) => DashboardNotifier(ref),
);
