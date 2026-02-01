import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../theme/app_theme.dart';
import '../../widgets/admin_bottom_navigation.dart';
import '../../widgets/responsive_layout_wrapper.dart';

class AdminExamDetailScreen extends ConsumerStatefulWidget {
  final String examId;

  const AdminExamDetailScreen({super.key, required this.examId});

  @override
  ConsumerState<AdminExamDetailScreen> createState() => _AdminExamDetailScreenState();
}

class _AdminExamDetailScreenState extends ConsumerState<AdminExamDetailScreen> {
  static final SupabaseClient _supabase = Supabase.instance.client;
  Map<String, dynamic>? _exam;
  List<Map<String, dynamic>> _questions = [];
  List<Map<String, dynamic>> _examSessions = [];
  Map<String, dynamic>? _examStats;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadExamDetails();
  }

  Future<void> _loadExamDetails() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      // Load exam details with related data
      final examResponse = await _supabase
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
            created_at,
            updated_at,
            subjects(name),
            classes(name, grade_level),
            exam_types(name, duration_minutes),
            created_by,
            users!inner(full_name)
          ''')
          .eq('id', widget.examId)
          .single();

      // Load questions for this exam
      final questionsResponse = await _supabase
          .from('questions')
          .select('''
            id,
            question_text,
            question_type,
            points,
            question_number,
            options(id, option_text, is_correct)
          ''')
          .eq('exam_id', widget.examId)
          .order('question_number');

      // Load exam sessions and statistics
      final sessionsResponse = await _supabase
          .from('student_exam_sessions')
          .select('''
            id,
            student_id,
            start_time,
            end_time,
            status,
            updated_at,
            users(full_name)
          ''')
          .eq('exam_id', widget.examId)
          .order('created_at', ascending: false);

      // Calculate exam statistics
      final totalSessions = sessionsResponse.length;
      final completedSessions = sessionsResponse.where((s) => (s['status']?.toString().toLowerCase() ?? '') == 'completed').length;

      debugPrint('📊 [STATS_DEBUG] Total sessions: $totalSessions');
      debugPrint('📊 [STATS_DEBUG] Completed sessions: $completedSessions');

      // Calculate average percentage from student_results table
      List<Map<String, dynamic>> studentResults = [];
      try {
        final studentResultsResponse = await _supabase
            .from('student_results')
            .select('score, percentage')
            .eq('exam_id', widget.examId);

        studentResults = List<Map<String, dynamic>>.from(studentResultsResponse);
        debugPrint('📊 [STATS_DEBUG] Student results found: ${studentResults.length}');

        if (studentResults.isNotEmpty) {
          for (var result in studentResults) {
            debugPrint('📊 [STATS_DEBUG] Student result data: $result');
            debugPrint('📊 [STATS_DEBUG] Student result - Percentage: ${result['percentage']}, Final Score: ${result['final_score']}');
          }
        }
      } catch (e) {
        debugPrint('📊 [STATS_DEBUG] Error fetching student results: $e');
      }

      final averagePercentage = studentResults.isNotEmpty
          ? studentResults
              .map((r) => (r['percentage'] as num?)?.toDouble() ?? 0.0)
              .reduce((a, b) => a + b) / studentResults.length
          : 0.0;

      debugPrint('📊 [STATS_DEBUG] Average percentage: $averagePercentage');

      setState(() {
        _exam = examResponse;
        _questions = List<Map<String, dynamic>>.from(questionsResponse);
        _examSessions = List<Map<String, dynamic>>.from(sessionsResponse);
        _examStats = {
          'totalSessions': totalSessions,
          'completedSessions': completedSessions,
          'averagePercentage': averagePercentage,
          'completionRate': totalSessions > 0 ? (completedSessions / totalSessions * 100) : 0.0,
        };
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  String _formatDateTime(String? dateTimeStr, {bool convertToWib = true}) {
    if (dateTimeStr == null) return 'N/A';
    final dateTime = DateTime.parse(dateTimeStr);

    // Convert UTC to WIB for display only if convertToWib is true
    final displayTime = convertToWib ? _convertUtcToWib(dateTime) : dateTime;

    return '${displayTime.day.toString().padLeft(2, '0')}/${displayTime.month.toString().padLeft(2, '0')}/${displayTime.year} ${displayTime.hour.toString().padLeft(2, '0')}:${displayTime.minute.toString().padLeft(2, '0')} WIB';
  }

  // Convert UTC DateTime to WIB DateTime for display
  DateTime _convertUtcToWib(DateTime utcDateTime) {
    // WIB is UTC+7
    return utcDateTime.add(const Duration(hours: 7));
  }

  String _getExamStatus(String status) {
    switch (status) {
      case 'Active':
        return 'Aktif';
      case 'Draft':
        return 'Draft';
      case 'Completed':
        return 'Selesai';
      case 'Scheduled':
        return 'Terjadwal';
      case 'Inactive':
        return 'Tidak Aktif';
      default:
        return status;
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Active':
        return AppTheme.materialGreen;
      case 'Draft':
        return AppTheme.grey500;
      case 'Completed':
        return AppTheme.materialBlue;
      case 'Scheduled':
        return AppTheme.materialOrange;
      case 'Inactive':
        return AppTheme.materialRed;
      default:
        return AppTheme.grey500;
    }
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Theme.of(context).colorScheme.onSurfaceVariant),
          const SizedBox(width: 12),
          Text(
            '$label: ',
            style: TextStyle(
              fontWeight: FontWeight.w500,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection(String title, List<Widget> children) {
    return Card(
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppTheme.spacingMd),
            ...children,
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Mobile layout with bottom navigation
    final mobileLayout = Scaffold(
      appBar: AppBar(
        title: const Text('Detail Ujian'),
        actions: [
          IconButton(
            onPressed: () {
              // TODO: Implement edit exam
            },
            icon: const Icon(Icons.edit),
            tooltip: 'Edit Ujian',
          ),
          IconButton(
            onPressed: () {
              // TODO: Implement delete exam
            },
            icon: const Icon(Icons.delete),
            tooltip: 'Hapus Ujian',
          ),
        ],
      ),
      body: _buildBody(),
      bottomNavigationBar: AdminBottomNavigation(currentIndex: 3),
    );

    // Web layout without bottom navigation (sidebar handles navigation)
    final webLayout = Scaffold(
      appBar: AppBar(
        title: const Text('Detail Ujian'),
        actions: [
          IconButton(
            onPressed: () {
              // TODO: Implement edit exam
            },
            icon: const Icon(Icons.edit),
            tooltip: 'Edit Ujian',
          ),
          IconButton(
            onPressed: () {
              // TODO: Implement delete exam
            },
            icon: const Icon(Icons.delete),
            tooltip: 'Hapus Ujian',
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
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              'Terjadi Kesalahan',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadExamDetails,
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      );
    }

    if (_exam == null) {
      return const Center(
        child: Text('Data ujian tidak ditemukan'),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header dengan status
          Card(
            elevation: AppTheme.elevationMd,
            color: Theme.of(context).colorScheme.surfaceContainer,
            child: Padding(
              padding: const EdgeInsets.all(AppTheme.spacingLg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _exam!['title'] ?? 'Tanpa Judul',
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: _getStatusColor(_exam!['status'] ?? '').withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: _getStatusColor(_exam!['status'] ?? '').withValues(alpha: 0.3),
                          ),
                        ),
                        child: Text(
                          _getExamStatus(_exam!['status'] ?? ''),
                          style: TextStyle(
                            color: _getStatusColor(_exam!['status'] ?? ''),
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTheme.spacingMd),
                  if (_exam!['description'] != null && _exam!['description'].toString().isNotEmpty)
                    Text(
                      _exam!['description'],
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ),

          const SizedBox(height: AppTheme.spacingLg),

          // Informasi Umum
          _buildSection('Informasi Umum', [
            _buildInfoRow(
              Icons.book_outlined,
              'Mata Pelajaran',
              _exam!['subjects']?['name'] ?? 'N/A',
            ),
            _buildInfoRow(
              Icons.people_outline,
              'Kelas',
              '${_exam!['classes']?['name'] ?? 'N/A'} (Kelas ${_exam!['classes']?['grade_level'] ?? 'N/A'})',
            ),
            _buildInfoRow(
              Icons.category_outlined,
              'Jenis Ujian',
              _exam!['exam_types']?['name'] ?? 'N/A',
            ),
            _buildInfoRow(
              Icons.timer_outlined,
              'Durasi',
              '${_exam!['exam_types']?['duration_minutes'] ?? 'N/A'} menit',
            ),
          ]),

          const SizedBox(height: AppTheme.spacingLg),

          // Jadwal Ujian
          _buildSection('Jadwal Ujian', [
            _buildInfoRow(
              Icons.schedule_outlined,
              'Waktu Mulai',
              _formatDateTime(_exam!['start_time']),
            ),
            _buildInfoRow(
              Icons.event_available_outlined,
              'Waktu Selesai',
              _formatDateTime(_exam!['end_time']),
            ),
            _buildInfoRow(
              Icons.person_outline,
              'Dibuat oleh',
              _exam!['users']?['full_name'] ?? 'N/A',
            ),
            _buildInfoRow(
              Icons.create_outlined,
              'Dibuat pada',
              _formatDateTime(_exam!['created_at']),
            ),
          ]),

          const SizedBox(height: AppTheme.spacingLg),

          // Statistik
          _buildSection('Statistik Ujian', [
            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    'Total Peserta',
                    '${_examStats?['totalSessions'] ?? 0}',
                    Icons.people,
                    AppTheme.primaryBlue,
                  ),
                ),
                const SizedBox(width: AppTheme.spacingMd),
                Expanded(
                  child: _buildStatCard(
                    'Selesai',
                    '${_examStats?['completedSessions'] ?? 0}',
                    Icons.check_circle,
                    AppTheme.materialGreen,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spacingMd),
            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    'Tingkat Penyelesaian',
                    '${(_examStats?['completionRate'] ?? 0).toStringAsFixed(1)}%',
                    Icons.percent,
                    AppTheme.accentYellowOrange,
                  ),
                ),
                const SizedBox(width: AppTheme.spacingMd),
                Expanded(
                  child: _buildStatCard(
                    'Rata-rata Persentase',
                    '${(_examStats?['averagePercentage'] ?? 0).toStringAsFixed(1)}%',
                    Icons.assessment,
                    AppTheme.materialPurple,
                  ),
                ),
              ],
            ),
          ]),

          const SizedBox(height: AppTheme.spacingLg),

          // Soal Ujian
          _buildSection('Soal Ujian (${_questions.length})', [
            ..._questions.asMap().entries.map((entry) {
              final index = entry.key;
              final question = entry.value;
              return Card(
                margin: const EdgeInsets.only(bottom: AppTheme.spacingSm),
                color: Theme.of(context).colorScheme.surfaceContainer,
                child: ExpansionTile(
                  title: Text(
                    'Soal ${index + 1}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    question['question_text'],
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  leading: CircleAvatar(
                    backgroundColor: AppTheme.primaryBlue,
                    child: Text(
                      '${index + 1}',
                      style: const TextStyle(
                        color: AppTheme.pureWhite,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(AppTheme.spacingMd),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            question['question_text'],
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: AppTheme.spacingMd),
                          if (question['options'] != null)
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: (question['options'] as List).map((option) {
                                final isCorrect = option['is_correct'] == true;
                                return Container(
                                  margin: const EdgeInsets.only(bottom: AppTheme.spacingSm),
                                  padding: const EdgeInsets.all(AppTheme.spacingSm),
                                  decoration: BoxDecoration(
                                    color: isCorrect
                                        ? AppTheme.materialGreen.withValues(alpha: 0.1)
                                        : AppTheme.grey500.withValues(alpha: 0.05),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: isCorrect
                                          ? AppTheme.materialGreen.withValues(alpha: 0.3)
                                          : AppTheme.grey500.withValues(alpha: 0.2),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        isCorrect ? Icons.check_circle : Icons.radio_button_unchecked,
                                        color: isCorrect ? AppTheme.materialGreen : AppTheme.grey500,
                                        size: 20,
                                      ),
                                      const SizedBox(width: AppTheme.spacingSm),
                                      Expanded(
                                        child: Text(option['option_text'] ?? ''),
                                      ),
                                      if (isCorrect)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppTheme.materialGreen,
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: const Text(
                                            'Benar',
                                            style: TextStyle(
                                              color: AppTheme.pureWhite,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ]),

          const SizedBox(height: AppTheme.spacingLg),

          // Sesi Ujian
          _buildSection('Sesi Ujian (${_examSessions.length})', [
            if (_examSessions.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppTheme.spacingLg),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  border: Border.all(color: Theme.of(context).colorScheme.outline),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.person_off_outlined,
                      size: 48,
                      color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
                    ),
                    const SizedBox(height: AppTheme.spacingMd),
                    Text(
                      'Belum Ada Sesi Ujian',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingSm),
                    Text(
                      'Siswa belum memulai ujian ini',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              )
            else
              Column(
                children: _examSessions.map((session) {
                  final studentName = session['users']?['full_name'] ?? 'Unknown';
                  final status = session['status'] ?? '';
                  final studentId = session['student_id'] as String?;
                  Color statusColor = status == 'Completed'
                      ? AppTheme.materialGreen
                      : status == 'In Progress'
                          ? AppTheme.accentYellowOrange
                          : AppTheme.grey500;

                  // Debug logging untuk memeriksa data
                  debugPrint('🕒 [DURATION_DEBUG] Session data: ${session.keys.toList()}');
                  debugPrint('🕒 [DURATION_DEBUG] start_time: ${session['start_time']}');
                  debugPrint('🕒 [DURATION_DEBUG] end_time: ${session['end_time']}');
                  debugPrint('🕒 [DURATION_DEBUG] status: ${session['status']}');

                  return FutureBuilder<Map<String, dynamic>>(
                    future: _getStudentResult(studentId),
                    builder: (context, snapshot) {
                      double? percentage = snapshot.data?['percentage'];
                      int? score = snapshot.data?['score'];

                      return Card(
                        margin: const EdgeInsets.only(bottom: AppTheme.spacingSm),
                        color: Theme.of(context).colorScheme.surfaceContainer,
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: statusColor,
                            child: Icon(
                              status == 'Completed' ? Icons.check :
                              status == 'In Progress' ? Icons.play_arrow : Icons.hourglass_empty,
                              color: AppTheme.pureWhite,
                            ),
                          ),
                          title: Text(studentName),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Siswa'),
                              if (session['start_time'] != null)
                                Text(
                                  'Mulai: ${_formatDateTime(session['start_time'].toString(), convertToWib: false)}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                            ],
                          ),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    _getExamStatus(status),
                                    style: TextStyle(
                                      color: statusColor,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                    ),
                                  ),
                                  if (percentage != null && score != null) ...[
                                    const SizedBox(width: 8),
                                    Text(
                                      '(${percentage.toStringAsFixed(0)}%)',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.materialGreen,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              if (session['end_time'] != null) ...[
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.timer_outlined,
                                      size: 16,
                                      color: AppTheme.materialBlue,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      _calculateDuration(session['start_time'], session['end_time']),
                                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                        color: AppTheme.materialBlue,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                          onTap: () {
                            // TODO: Navigate to student session details
                          },
                        ),
                      );
                    },
                  );
                }).toList(),
              ),
          ]),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: color,
            size: 24,
          ),
          const SizedBox(height: AppTheme.spacingSm),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // Method untuk mengambil hasil student berdasarkan student_id dan exam_id
  Future<Map<String, dynamic>> _getStudentResult(String? studentId) async {
    if (studentId == null) return {};

    try {
      final response = await _supabase
          .from('student_results')
          .select('score, percentage')
          .eq('exam_id', widget.examId)
          .eq('student_id', studentId)
          .maybeSingle();

      return response ?? {};
    } catch (e) {
      debugPrint('Error fetching student result: $e');
      return {};
    }
  }

  // Method untuk menghitung durasi pengerjaan
  String _calculateDuration(dynamic startTime, dynamic endTime) {
    if (startTime == null || endTime == null) return 'Waktu tidak tersedia';

    try {
      final start = DateTime.parse(startTime.toString());
      final end = DateTime.parse(endTime.toString());
      final duration = end.difference(start);

      if (duration.inMinutes < 60) {
        return '${duration.inMinutes} menit';
      } else {
        final hours = duration.inHours;
        final minutes = duration.inMinutes % 60;
        return '${hours}j ${minutes}m';
      }
    } catch (e) {
      return 'Format waktu salah';
    }
  }
}