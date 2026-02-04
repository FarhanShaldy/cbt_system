import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/notification_provider.dart';
import '../../services/exam_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/responsive_layout_wrapper.dart';

class StudentResultDetailScreen extends ConsumerStatefulWidget {
  final String resultId;

  const StudentResultDetailScreen({super.key, required this.resultId});

  @override
  ConsumerState<StudentResultDetailScreen> createState() => _StudentResultDetailScreenState();
}

class _StudentResultDetailScreenState extends ConsumerState<StudentResultDetailScreen> {
  Map<String, dynamic>? _result;
  List<Map<String, dynamic>> _answers = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadResultDetails();
  }

  Future<void> _loadResultDetails() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      debugPrint('📊 Loading result details for resultId: ${widget.resultId}');

      // Get result from student_results table using resultId
      final result = await ExamService.getExamResultById(widget.resultId);

      if (result == null) {
        throw Exception('Hasil ujian tidak ditemukan');
      }

      debugPrint('✅ Result loaded: ${result['exams']['title']}');

      // Get student answers for this exam
      final answers = await ExamService.getStudentAnswers(result['exam_id'].toString());
      debugPrint('📝 Loaded ${answers.length} answers');

      setState(() {
        _result = result;
        _answers = answers;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('❌ Error loading result details: $e');
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Mobile layout
    final mobileLayout = Scaffold(
      appBar: AppBar(
        title: const Text('Detail Hasil'),
        leading: IconButton(
          onPressed: () {
            // Navigate back to the subject detail page for this exam
            try {
              if (_result != null &&
                  _result!['exams'] != null &&
                  _result!['exams']['subject_id'] != null) {
                final subjectId = _result!['exams']['subject_id'].toString();
                debugPrint('📚 Navigating back to subject: $subjectId');
                context.go('/student/courses/$subjectId');
                return;
              }
            } catch (e) {
              debugPrint('⚠️ Error getting subject_id: $e');
            }
            // Fallback to results page if result data not available
            debugPrint('⚠️ Result data not available, navigating to results');
            context.go('/student/results');
          },
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Kembali',
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined),
            onPressed: _shareResult,
            tooltip: 'Bagikan',
          ),
        ],
      ),
      body: _buildBody(),
    );

    // Web layout (same as mobile, just wrapped for responsive layout)
    final webLayout = Scaffold(
      appBar: AppBar(
        title: const Text('Detail Hasil'),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined),
            onPressed: _shareResult,
            tooltip: 'Bagikan',
          ),
        ],
      ),
      body: _buildBody(),
    );

    return ResponsiveLayoutWrapper(
      mobileChild: mobileLayout,
      webChild: webLayout,
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryBlue),
        ),
      );
    }

    if (_errorMessage != null) {
      return _buildErrorState();
    }

    if (_result == null) {
      return _buildNotFoundState();
    }

    // Responsive design: Detect small screens
    final Size screenSize = MediaQuery.of(context).size;
    final bool isSmallScreen = screenSize.width < 400;

    return SingleChildScrollView(
      padding: EdgeInsets.all(isSmallScreen ? 12.0 : AppTheme.spacingLg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildScoreOverview(isSmallScreen),
          SizedBox(height: isSmallScreen ? 12.0 : AppTheme.spacingXl),
          _buildExamDetails(isSmallScreen),
          SizedBox(height: isSmallScreen ? 12.0 : AppTheme.spacingXl),
          _buildPerformanceAnalysis(isSmallScreen),
          SizedBox(height: isSmallScreen ? 12.0 : AppTheme.spacingXl),
          _buildAnswerReview(isSmallScreen),
        ],
      ),
    );
  }

  Widget _buildScoreOverview(bool isSmallScreen) {
    final score = (_result!['score'] ?? 0).toDouble();
    final totalQuestions = (_result!['total_questions'] ?? 1).toDouble();
    final percentage = (_result!['percentage'] ?? 0).toDouble();
    final grade = _result!['grade'] ?? 'T';

    Color scoreColor;
    if (percentage >= 80) {
      scoreColor = AppTheme.materialGreen;
    } else if (percentage >= 75 && percentage < 80) {
      scoreColor = AppTheme.accentYellowOrange;
    } else {
      scoreColor = AppTheme.materialRed;
    }

    return Card(
      elevation: AppTheme.elevationMd,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(isSmallScreen ? 16.0 : AppTheme.spacingXl),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          gradient: LinearGradient(
            colors: [
              scoreColor.withValues(alpha: 0.1),
              scoreColor.withValues(alpha: 0.05),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          children: [
            Text(
              'Nilai Anda',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.8),
                fontSize: isSmallScreen ? 16 : 18,
              ),
            ),
            SizedBox(height: isSmallScreen ? 8.0 : AppTheme.spacingMd),
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: isSmallScreen ? 12.0 : AppTheme.spacingLg,
                vertical: isSmallScreen ? 6.0 : AppTheme.spacingSm,
              ),
              decoration: BoxDecoration(
                color: scoreColor,
                borderRadius: BorderRadius.circular(AppTheme.radiusLg),
              ),
              child: Text(
                'Grade $grade (${percentage.toStringAsFixed(1)})',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: AppTheme.pureWhite,
                  fontWeight: FontWeight.bold,
                  fontSize: isSmallScreen ? 14 : 16,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExamDetails(bool isSmallScreen) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Detail Ujian',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.w600,
            fontSize: isSmallScreen ? 16 : 18,
          ),
        ),
        SizedBox(height: isSmallScreen ? 8.0 : AppTheme.spacingMd),
        Card(
          elevation: AppTheme.elevationSm,
          color: Theme.of(context).colorScheme.surfaceContainer,
          child: Padding(
            padding: EdgeInsets.all(isSmallScreen ? 12.0 : AppTheme.spacingLg),
            child: Column(
              children: [
                _buildDetailRow('Judul Ujian', _result!['exams']['title'] ?? 'Tidak Ada Judul', isSmallScreen),
                const Divider(),
                _buildDetailRow('Mata Pelajaran', _result!['exams']['subjects']['name'] ?? 'Tidak Ada Mata Pelajaran', isSmallScreen),
                const Divider(),
                _buildDetailRow('Total Soal', '${_result!['total_questions'] ?? 0} soal', isSmallScreen),
                const Divider(),
                _buildDetailRow('Jawaban Benar', '${_result!['correct_answers'] ?? 0} soal', isSmallScreen),
                const Divider(),
                _buildDetailRow('Jawaban Salah', '${_result!['wrong_answers'] ?? 0} soal', isSmallScreen),
                const Divider(),
                _buildDetailRow('Tidak Dijawab', '${_result!['unanswered_questions'] ?? 0} soal', isSmallScreen),
                const Divider(),
                _buildDetailRow('Waktu Pengerjaan', '${_result!['time_taken_minutes'] ?? 0} menit', isSmallScreen),
                const Divider(),
                _buildDetailRow('Tanggal Selesai', _formatDate(_result!['completion_time'], isSmallScreen), isSmallScreen),
                const Divider(),
                _buildDetailRow('Nilai', '${_result!['percentage']?.toStringAsFixed(1) ?? '0.0'}', isSmallScreen),
                const Divider(),
                _buildDetailRow('Grade', '${_result!['grade'] ?? 'T'}', isSmallScreen),
                const Divider(),
                _buildDetailRow('Status Kelulusan', _result!['passed'] == true ? 'LULUS' : 'TIDAK LULUS', isSmallScreen),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDetailRow(String label, String value, bool isSmallScreen) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: isSmallScreen ? 4.0 : AppTheme.spacingSm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Label - Fixed flex agar tidak terlalu lebar
          Expanded(
            flex: 4, // 40% space untuk label
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: isSmallScreen ? 11 : 14,
              ),
            ),
          ),
          const Spacer(flex: 1), // 10% spacer
          // Value - Lebih besar flex agar dominan di kanan
          Expanded(
            flex: 5, // 50% space untuk value
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.w500,
                fontSize: isSmallScreen ? 11 : 14,
              ),
              textAlign: TextAlign.right,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPerformanceAnalysis(bool isSmallScreen) {
    final correct = _result!['correct_answers'] ?? 0;
    final wrong = _result!['wrong_answers'] ?? 0;
    final unanswered = _result!['unanswered_questions'] ?? 0;
    final total = _result!['total_questions'] ?? 1;
    final percentage = (_result!['percentage'] ?? 0).toDouble();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Analisis Performa',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.w600,
            fontSize: isSmallScreen ? 16 : 18,
          ),
        ),
        SizedBox(height: isSmallScreen ? 8.0 : AppTheme.spacingMd),
        Card(
          elevation: AppTheme.elevationSm,
          color: Theme.of(context).colorScheme.surfaceContainer,
          child: Padding(
            padding: EdgeInsets.all(isSmallScreen ? 12.0 : AppTheme.spacingLg),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _buildPerformanceCard(
                        'Jawaban Benar',
                        correct.toString(),
                        Icons.check_circle,
                        AppTheme.materialGreen,
                        isSmallScreen,
                      ),
                    ),
                    SizedBox(width: isSmallScreen ? 8.0 : AppTheme.spacingMd),
                    Expanded(
                      child: _buildPerformanceCard(
                        'Jawaban Salah',
                        wrong.toString(),
                        Icons.cancel,
                        AppTheme.materialRed,
                        isSmallScreen,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: isSmallScreen ? 8.0 : AppTheme.spacingMd),
                Container(
                  width: double.infinity,
                  height: isSmallScreen ? 6 : 8,
                  decoration: BoxDecoration(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: percentage / 100,
                    child: Container(
                      decoration: BoxDecoration(
                        color: percentage >= 70 ? AppTheme.materialGreen :
                               percentage >= 50 ? AppTheme.accentYellowOrange : AppTheme.materialRed,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ),
                SizedBox(height: isSmallScreen ? 4.0 : AppTheme.spacingSm),
                Text(
                  'Tingkat Keberhasilan: ${percentage.toStringAsFixed(1)}%',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.w500,
                    fontSize: isSmallScreen ? 11 : 14,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPerformanceCard(String title, String value, IconData icon, Color color, bool isSmallScreen) {
    return Card(
      elevation: 0,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: EdgeInsets.all(isSmallScreen ? 8.0 : AppTheme.spacingMd),
        child: Column(
          children: [
            Icon(
              icon,
              size: isSmallScreen ? 24 : 32,
              color: color,
            ),
            SizedBox(height: isSmallScreen ? 4.0 : AppTheme.spacingSm),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: isSmallScreen ? 16 : 18,
              ),
            ),
            SizedBox(height: isSmallScreen ? 2.0 : AppTheme.spacingXs),
            Text(
              title,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: isSmallScreen ? 9 : 12,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnswerReview(bool isSmallScreen) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Review Jawaban',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.w600,
            fontSize: isSmallScreen ? 16 : 18,
          ),
        ),
        SizedBox(height: isSmallScreen ? 8.0 : AppTheme.spacingMd),
        SizedBox(
          width: double.infinity,
          child: Card(
            elevation: AppTheme.elevationSm,
            color: Theme.of(context).colorScheme.surfaceContainer,
            child: Padding(
              padding: EdgeInsets.all(isSmallScreen ? 12.0 : AppTheme.spacingLg),
              child: Column(
                children: [
                  Text(
                    'Review lengkap jawaban akan tersedia setelah periode review ujian berakhir.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: isSmallScreen ? 12 : 14,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: isSmallScreen ? 8.0 : AppTheme.spacingMd),
                  ElevatedButton.icon(
                    onPressed: () {
                      // Check if review is available (after end_time OR exam is Inactive)
                      if (_result != null && _result!['exams'] != null) {
                        try {
                          final endTime = DateTime.parse(_result!['exams']['end_time']);
                          final examStatus = _result!['exams']['status'] ?? 'Active';
                          final now = DateTime.now();

                          // Review available if: now >= end_time OR status is Inactive
                          final isReviewAvailable = now.isAfter(endTime) || examStatus == 'Inactive';

                          if (isReviewAvailable) {
                            // Review available, navigate to review page
                            context.go('/student/review/${widget.resultId}');
                          } else {
                            // Review not available yet, show notification
                            final timeUntilEnd = endTime.difference(now);
                            final daysUntilEnd = timeUntilEnd.inHours ~/ 24;
                            final remainingHours = timeUntilEnd.inHours % 24;

                            String timeMessage;
                            if (daysUntilEnd > 0) {
                              timeMessage = '$daysUntilEnd hari ${remainingHours > 0 ? "dan $remainingHours jam" : ""} lagi';
                            } else if (remainingHours > 0) {
                              timeMessage = '$remainingHours jam lagi';
                            } else {
                              timeMessage = '${timeUntilEnd.inMinutes} menit lagi';
                            }

                            ref.read(notificationProvider.notifier).showWarning(
                              'Review tersedia setelah ujian berakhir: $timeMessage',
                            );
                          }
                        } catch (e) {
                          ref.read(notificationProvider.notifier).showError(
                            'Gagal mengecek ketersediaan review: ${e.toString()}',
                          );
                        }
                      } else {
                        ref.read(notificationProvider.notifier).showError(
                          'Data ujian tidak tersedia',
                        );
                      }
                    },
                    icon: const Icon(Icons.visibility),
                    label: const Text('Lihat Review Lengkap'),
                    style: ElevatedButton.styleFrom(
                      padding: EdgeInsets.symmetric(
                        horizontal: isSmallScreen ? 12 : 16,
                        vertical: isSmallScreen ? 6 : 8,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: AppTheme.materialRed,
            ),
            const SizedBox(height: AppTheme.spacingMd),
            Text(
              'Terjadi Kesalahan',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: AppTheme.materialRed,
              ),
            ),
            const SizedBox(height: AppTheme.spacingSm),
            Text(
              _errorMessage!,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTheme.spacingLg),
            ElevatedButton.icon(
              onPressed: _loadResultDetails,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotFoundState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.find_in_page,
              size: 64,
              color: AppTheme.navyDarkGray.withValues(alpha: 0.5),
            ),
            const SizedBox(height: AppTheme.spacingMd),
            Text(
              'Hasil Tidak Ditemukan',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppTheme.spacingSm),
            Text(
              'Hasil ujian yang Anda cari tidak ditemukan.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTheme.spacingLg),
            ElevatedButton.icon(
              onPressed: () => context.go('/student/results'),
              icon: const Icon(Icons.arrow_back),
              label: const Text('Kembali ke Hasil'),
            ),
          ],
        ),
      ),
    );
  }

  void _shareResult() {
    // TODO: Implement result sharing functionality
    ref.read(notificationProvider.notifier).showInfo('Fitur berbagi akan segera tersedia');
  }

  String _formatDate(String? dateString, bool isSmallScreen) {
    if (dateString == null) return 'Tanggal tidak valid';
    try {
      final date = DateTime.parse(dateString);
      // Convert UTC to WIB for display
      DateTime wibTime = _convertUtcToWib(date);

      if (isSmallScreen) {
        // Compact format dengan tahun 2 digit: "06/01/26 14:30" (12 chars)
        final year2Digits = wibTime.year.toString().substring(2); // Ambil 2 digit terakhir
        return '${wibTime.day.toString().padLeft(2, '0')}/${wibTime.month.toString().padLeft(2, '0')}/$year2Digits ${wibTime.hour.toString().padLeft(2, '0')}:${wibTime.minute.toString().padLeft(2, '0')}';
      } else {
        // Full format: "06/01/2026 14:30 WIB" (20 chars)
        return '${wibTime.day.toString().padLeft(2, '0')}/${wibTime.month.toString().padLeft(2, '0')}/${wibTime.year} ${wibTime.hour.toString().padLeft(2, '0')}:${wibTime.minute.toString().padLeft(2, '0')} WIB';
      }
    } catch (e) {
      return 'Tanggal tidak valid';
    }
  }

  // Convert UTC DateTime to WIB DateTime for display
  DateTime _convertUtcToWib(DateTime utcDateTime) {
    // WIB is UTC+7
    return utcDateTime.add(const Duration(hours: 7));
  }
}