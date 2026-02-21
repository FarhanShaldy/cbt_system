import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/notification_provider.dart';
import '../../services/exam_service.dart';
import '../../theme/app_theme.dart';

class ExamResultScreen extends ConsumerStatefulWidget {
  final String examId;

  const ExamResultScreen({
    super.key,
    required this.examId,
  });

  @override
  ConsumerState<ExamResultScreen> createState() => _ExamResultScreenState();
}

class _ExamResultScreenState extends ConsumerState<ExamResultScreen> {
  Map<String, dynamic>? _examResult;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadExamResult();
  }

  Future<void> _loadExamResult() async {
    try {
      final result = await ExamService.getExamResult(widget.examId);

      setState(() {
        _examResult = result;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      ref.read(notificationProvider.notifier).showError('Gagal memuat hasil: ${e.toString()}');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Hasil Ujian'),
        actions: [
          IconButton(
            icon: const Icon(Icons.home_outlined),
            onPressed: () => context.go('/student/exams'),
            tooltip: 'Beranda',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryBlue),
              ),
            )
          : _examResult == null
              ? _buildNoResultState()
              : _buildResultContent(),
    );
  }

  Widget _buildNoResultState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.quiz_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
            ),
            const SizedBox(height: AppTheme.spacingMd),
            Text(
              'Hasil Tidak Tersedia',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppTheme.spacingSm),
            Text(
              'Hasil ujian belum tersedia. Silakan periksa kembali nanti.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTheme.spacingLg),
            ElevatedButton.icon(
              onPressed: () => context.go('/student/exams'),
              icon: const Icon(Icons.home),
              label: const Text('Kembali ke Beranda'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultContent() {
    final score = _examResult!['percentage'] ?? 0;
    final totalQuestions = _examResult!['total_questions'] ?? 0;
    final correctAnswers = _examResult!['correct_answers'] ?? 0;
    //final percentage = totalQuestions > 0 ? (score / 100) * 100 : 0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppTheme.spacingLg),
      child: Column(
        children: [
          // Score card
          Card(
            elevation: AppTheme.elevationMd,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusLg),
            ),
            color: Theme.of(context).colorScheme.surfaceContainer,
            child: Padding(
              padding: const EdgeInsets.all(AppTheme.spacingXl),
              child: Column(
                children: [
                  Text(
                    'Nilai Anda',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppTheme.spacingLg),
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      color: _getScoreColor(score),
                      borderRadius: BorderRadius.circular(60),
                      boxShadow: [
                        BoxShadow(
                          color: _getScoreColor(score).withValues(alpha: 0.3),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '$score',
                          style: const TextStyle(
                            fontSize: 36,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.pureWhite,
                          ),
                        ),
                          // const Text(
                          //   'dari 100',
                          //   style: TextStyle(
                          //     fontSize: 14,
                          //     color: AppTheme.pureWhite,
                          //   ),
                          // ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppTheme.spacingLg),
                  Text(
                    _getScoreMessage(score),
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.w500,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: AppTheme.spacingLg),

          // Statistics cards
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  'Jawaban Benar',
                  '$correctAnswers',
                  Icons.check_circle,
                  AppTheme.materialGreen,
                ),
              ),
              const SizedBox(width: AppTheme.spacingMd),
              Expanded(
                child: _buildStatCard(
                  'Jawaban Salah',
                  '${totalQuestions - correctAnswers}',
                  Icons.cancel,
                  AppTheme.materialRed,
                ),
              ),
            ],
          ),

          const SizedBox(height: AppTheme.spacingMd),

          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  'Total Soal',
                  '$totalQuestions',
                  Icons.quiz,
                  AppTheme.primaryBlue,
                ),
              ),
              const SizedBox(width: AppTheme.spacingMd),
              Expanded(
                child: _buildStatCard(
                  'Persentase',
                  '${score.toStringAsFixed(1)}%',
                  Icons.percent,
                  AppTheme.accentYellowOrange,
                ),
              ),
            ],
          ),

          const SizedBox(height: AppTheme.spacingXl),

          // Action buttons
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => context.go('/student/exams'),
              icon: const Icon(Icons.home),
              label: const Text('Kembali ke Daftar Ujian'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryBlue,
                foregroundColor: AppTheme.pureWhite,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          children: [
            Icon(
              icon,
              size: 32,
              color: color,
            ),
            const SizedBox(height: AppTheme.spacingSm),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: AppTheme.spacingXs),
            Text(
              title,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.8),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Color _getScoreColor(double percentage) {
    if (percentage >= 81) return AppTheme.materialGreen;
    if (percentage >= 75) return AppTheme.primaryBlue;
    if (percentage >= 50) return AppTheme.materialRed;
    return AppTheme.materialRed;
  }

  String _getScoreMessage(double percentage) {
    if (percentage >= 81) return 'Sangat Baik! Pertahankan prestasi Anda!';
    if (percentage >= 75) return 'Baik! Terus tingkatkan belajar Anda!';
    if (percentage >= 50) return 'Perlu perbaikan. Jangan menyerah dan terus semangat belajar!';
    return 'Perlu perbaikan. Jangan menyerah dan terus semangat belajar!';
  }
}