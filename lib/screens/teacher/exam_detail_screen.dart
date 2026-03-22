// Teacher exam detail screen
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../theme/app_theme.dart';
import '../../widgets/responsive_layout_wrapper.dart';
import '../../providers/notification_provider.dart';

class TeacherExamDetailScreen extends ConsumerStatefulWidget {
  final String examId;

  const TeacherExamDetailScreen({super.key, required this.examId});

  @override
  ConsumerState<TeacherExamDetailScreen> createState() => _TeacherExamDetailScreenState();
}

class _TeacherExamDetailScreenState extends ConsumerState<TeacherExamDetailScreen> {
  static final SupabaseClient _supabase = Supabase.instance.client;
  Map<String, dynamic>? _exam;
  List<Map<String, dynamic>> _questions = [];
  List<Map<String, dynamic>> _mcQuestions = [];
  List<Map<String, dynamic>> _essayQuestions = [];
  List<Map<String, dynamic>> _examSessions = [];
  
  // Expand/collapse state for question sections
  bool _mcSectionExpanded = true;
  bool _essaySectionExpanded = true;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadExamDetails();
  }

  Future<void> _loadExamDetails() async {
    try {
      debugPrint('👨‍🏫 [EXAM_DETAIL] Loading exam details for examId: ${widget.examId}');

      setState(() {
        _isLoading = true;
        _error = null;
      });

      // Load exam details
      debugPrint('👨‍🏫 [EXAM_DETAIL] Loading exam data...');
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
            subjects(name),
            classes(name, grade_level),
            exam_types(name, duration_minutes)
          ''')
          .eq('id', widget.examId)
          .single();
      debugPrint('✅ [EXAM_DETAIL] Exam loaded: ${examResponse['title']}');

      // Load questions for this exam
      debugPrint('👨‍🏫 [EXAM_DETAIL] Loading questions...');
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
      debugPrint('✅ [EXAM_DETAIL] Questions loaded: ${questionsResponse.length} questions');

      // Load exam sessions
      debugPrint('👨‍🏫 [EXAM_DETAIL] Loading exam sessions...');
      final sessionsResponse = await _supabase
          .from('student_exam_sessions')
          .select('''
            id,
            student_id,
            start_time,
            end_time,
            status,
            remaining_time,
            users!inner(full_name)
          ''')
          .eq('exam_id', widget.examId)
          .order('start_time', ascending: false);
      debugPrint('✅ [EXAM_DETAIL] Sessions loaded: ${sessionsResponse.length} sessions');

      // Separate questions by type
      final mcQuestions = <Map<String, dynamic>>[];
      final essayQuestions = <Map<String, dynamic>>[];
      for (final q in questionsResponse) {
        if (q['question_type'] == 'Essay') {
          essayQuestions.add(q);
        } else {
          mcQuestions.add(q);
        }
      }

      setState(() {
        _exam = examResponse;
        _questions = List<Map<String, dynamic>>.from(questionsResponse);
        _mcQuestions = List<Map<String, dynamic>>.from(mcQuestions);
        _essayQuestions = List<Map<String, dynamic>>.from(essayQuestions);
        _examSessions = List<Map<String, dynamic>>.from(sessionsResponse);
        _isLoading = false;
      });
      debugPrint('✅ [EXAM_DETAIL] All data loaded and UI updated successfully');
    } catch (e) {
      debugPrint('❌ [EXAM_DETAIL] Error loading exam details: $e');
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
      default:
        return AppTheme.grey500;
    }
  }

  String _getSessionStatus(String status) {
    switch (status) {
      case 'in_progress':
        return 'Sedang Berlangsung';
      case 'completed':
        return 'Selesai';
      case 'not_started':
        return 'Belum Dimulai';
      case 'expired':
        return 'Kadaluarsa';
      default:
        return status;
    }
  }

  Color _getSessionStatusColor(String status) {
    switch (status) {
      case 'in_progress':
        return AppTheme.materialOrange;
      case 'completed':
        return AppTheme.materialGreen;
      case 'not_started':
        return AppTheme.materialBlue;
      case 'expired':
        return AppTheme.materialRed;
      default:
        return AppTheme.grey500;
    }
  }

  Future<void> _deleteExam() async {
    debugPrint('👨‍🏫 [EXAM_DETAIL] Delete exam requested for: ${widget.examId}');

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Ujian'),
        content: const Text('Apakah Anda yakin ingin menghapus ujian ini? Tindakan ini tidak dapat dibatalkan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.materialRed,
              foregroundColor: AppTheme.pureWhite,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        debugPrint('🗑️ [EXAM_DETAIL] Deleting exam from database...');
        await _supabase.from('exams').delete().eq('id', widget.examId);
        debugPrint('✅ [EXAM_DETAIL] Exam deleted successfully');

        if (mounted) {
          ref.read(notificationProvider.notifier).showSuccess('Ujian berhasil dihapus');
          context.go('/teacher/exams');
        }
      } catch (e) {
        debugPrint('❌ [EXAM_DETAIL] Error deleting exam: $e');
        if (mounted) {
          ref.read(notificationProvider.notifier).showError('Gagal menghapus ujian: ${e.toString()}');
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    debugPrint('👨‍🏫 [EXAM_DETAIL] Building UI for exam: ${widget.examId}');

    // Layout is same for mobile and web (no bottom navigation)
    final layout = Scaffold(
      appBar: AppBar(
        title: const Text('Detail Ujian'),
        leading: MediaQuery.of(context).size.width < 768
            ? IconButton(
                onPressed: () => context.go('/teacher/exams'),
                icon: const Icon(Icons.arrow_back),
                tooltip: 'Kembali',
              )
            : null,
        actions: [
          IconButton(
            onPressed: () => context.push('/teacher/exams/${widget.examId}/edit'),
            icon: const Icon(Icons.edit),
            tooltip: 'Edit Ujian',
          ),
          IconButton(
            onPressed: () => context.go('/teacher/exams/${widget.examId}/monitor'),
            icon: const Icon(Icons.visibility),
            tooltip: 'Monitor Ujian',
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'delete') {
                _deleteExam();
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete, color: AppTheme.materialRed),
                    SizedBox(width: 8),
                    Text('Hapus Ujian'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: _buildBody(),
    );

    return ResponsiveLayoutWrapper(
      mobileChild: layout,
      webChild: layout,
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
            Icon(Icons.error_outline, size: 64, color: Theme.of(context).colorScheme.error),
            const SizedBox(height: 16),
            Text('Terjadi Kesalahan', style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: Theme.of(context).colorScheme.error,
            )),
            const SizedBox(height: 8),
            Text(_error!, textAlign: TextAlign.center),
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
      return const Center(child: Text('Data ujian tidak ditemukan'));
    }

    return RefreshIndicator(
      onRefresh: _loadExamDetails,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTheme.spacingMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildExamInfo(),
            const SizedBox(height: AppTheme.spacingLg),
            _buildQuestionsSection(),
            const SizedBox(height: AppTheme.spacingLg),
            _buildSessionsSection(),
          ],
        ),
      ),
    );
  }

  Widget _buildExamInfo() {
    return Card(
      elevation: AppTheme.elevationSm,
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
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: _getStatusColor(_exam!['status'] ?? 'Draft').withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: _getStatusColor(_exam!['status'] ?? 'Draft').withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    _getExamStatus(_exam!['status'] ?? 'Draft'),
                    style: TextStyle(
                      color: _getStatusColor(_exam!['status'] ?? 'Draft'),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spacingMd),
            if (_exam!['description'] != null && _exam!['description'].toString().isNotEmpty)
              Text(
                _exam!['description'],
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            const SizedBox(height: AppTheme.spacingMd),
            _buildInfoGrid(),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoGrid() {
    return Column(
      children: [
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
          'Tipe Ujian',
          _exam!['exam_types']?['name'] ?? 'N/A',
        ),
        _buildInfoRow(
          Icons.timer_outlined,
          'Durasi',
          '${_exam!['exam_types']['duration_minutes'] ?? 60} menit',
        ),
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
          Icons.help_outline,
          'Jumlah Soal',
          '${_questions.length} soal',
        ),
        _buildInfoRow(
          Icons.person_outline,
          'Peserta',
          '${_examSessions.length} siswa',
        ),
        _buildInfoRow(
          Icons.shuffle,
          'Acak Soal',
          _exam!['randomize_questions'] == true ? 'Ya' : 'Tidak',
        ),
        _buildInfoRow(
          Icons.visibility_outlined,
          'Tampilkan Hasil',
          _exam!['show_results_immediately'] == true ? 'Langsung' : 'Setelah Selesai',
        ),
      ],
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 12),
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionsSection() {
    return Card(
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Section: Multiple Choice Questions
            if (_mcQuestions.isNotEmpty) ...[
              Row(
                children: [
                  // MC Section Header - Clickable
                  InkWell(
                    onTap: () {
                      setState(() {
                        _mcSectionExpanded = !_mcSectionExpanded;
                      });
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                      child: Row(
                        children: [
                          Icon(
                            _mcSectionExpanded ? Icons.expand_less : Icons.expand_more,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Icon(Icons.radio_button_checked, color: Theme.of(context).colorScheme.primary),
                          const SizedBox(width: 8),
                          Text(
                            'Soal Pilihan Ganda (${_mcQuestions.length})',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              AnimatedCrossFade(
                firstChild: const SizedBox.shrink(),
                secondChild: Column(
                  children: [
                    const SizedBox(height: AppTheme.spacingSm),
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _mcQuestions.length,
                      itemBuilder: (context, index) {
                        final question = _mcQuestions[index];
                        return _buildQuestionItem(question, index + 1);
                      },
                    ),
                  ],
                ),
                crossFadeState: _mcSectionExpanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
                duration: const Duration(milliseconds: 200),
              ),
              const SizedBox(height: AppTheme.spacingLg),
            ],

            // Section: Essay Questions
            if (_essayQuestions.isNotEmpty) ...[
              Row(
                children: [
                  // Essay Section Header - Clickable
                  InkWell(
                    onTap: () {
                      setState(() {
                        _essaySectionExpanded = !_essaySectionExpanded;
                      });
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                      child: Row(
                        children: [
                          Icon(
                            _essaySectionExpanded ? Icons.expand_less : Icons.expand_more,
                            color: Theme.of(context).colorScheme.secondary,
                          ),
                          const SizedBox(width: 8),
                          Icon(Icons.edit_note, color: Theme.of(context).colorScheme.secondary),
                          const SizedBox(width: 8),
                          Text(
                            'Soal Essay (${_essayQuestions.length})',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              AnimatedCrossFade(
                firstChild: const SizedBox.shrink(),
                secondChild: Column(
                  children: [
                    const SizedBox(height: AppTheme.spacingSm),
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _essayQuestions.length,
                      itemBuilder: (context, index) {
                        final question = _essayQuestions[index];
                        return _buildQuestionItem(question, index + 1);
                      },
                    ),
                  ],
                ),
                crossFadeState: _essaySectionExpanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
                duration: const Duration(milliseconds: 200),
              ),
            ],

            // Empty state
            if (_questions.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Text('Belum ada soal'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuestionItem(Map<String, dynamic> question, int questionNumber) {
    final options = question['options'] as List? ?? [];
    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingSm),
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryBlue,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Center(
                    child: Text(
                      '$questionNumber',
                      style: const TextStyle(
                        color: AppTheme.pureWhite,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    question['question_text'] ?? 'Tanpa pertanyaan',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                Text(
                  '${question['points'] ?? 1} poin',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spacingSm),
            ...options.map<Widget>((option) {
              final isCorrect = option['is_correct'] == true;
              return Padding(
                padding: const EdgeInsets.only(left: 40, top: 4),
                child: Row(
                  children: [
                    Icon(
                      isCorrect ? Icons.check_circle : Icons.radio_button_unchecked,
                      size: 16,
                      color: isCorrect ? AppTheme.materialGreen : AppTheme.grey500,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        option['option_text'] ?? 'Tanpa opsi',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: isCorrect ? AppTheme.materialGreen : null,
                          fontWeight: isCorrect ? FontWeight.w500 : null,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildSessionsSection() {
    return Card(
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.people_outline, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  'Sesi Ujian (${_examSessions.length})',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spacingMd),
            if (_examSessions.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Text('Belum ada siswa yang mengerjakan ujian ini'),
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _examSessions.length,
                itemBuilder: (context, index) {
                  final session = _examSessions[index];
                  return _buildSessionItem(session);
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSessionItem(Map<String, dynamic> session) {
    final studentName = session['users']?['full_name'] ?? 'Siswa Tidak Diketahui';
    final status = _getSessionStatus(session['status'] ?? 'not_started');
    final statusColor = _getSessionStatusColor(session['status'] ?? 'not_started');
    final score = session['score']; // Will be null until exam is completed and results are calculated

    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingSm),
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
          child: Text(
            studentName.isNotEmpty ? studentName[0].toUpperCase() : 'S',
            style: TextStyle(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        title: Text(studentName),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Mulai: ${_formatDateTime(session['start_time'], convertToWib: false)}'),
            if (session['end_time'] != null)
              Text('Selesai: ${_formatDateTime(session['end_time'], convertToWib: false)}'),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                status,
                style: TextStyle(
                  color: statusColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (score != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Skor: $score',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: score >= 70 ? AppTheme.materialGreen : AppTheme.materialOrange,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}