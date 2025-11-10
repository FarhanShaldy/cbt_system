// Teacher exams list screen
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../theme/app_theme.dart';

class TeacherExamsScreen extends ConsumerStatefulWidget {
  const TeacherExamsScreen({super.key});

  @override
  ConsumerState<TeacherExamsScreen> createState() => _TeacherExamsScreenState();
}

class _TeacherExamsScreenState extends ConsumerState<TeacherExamsScreen> {
  static final SupabaseClient _supabase = Supabase.instance.client;
  List<Map<String, dynamic>> _exams = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadExams();
  }

  Future<void> _loadExams() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      // Load exams created by the current teacher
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

      setState(() {
        _exams = List<Map<String, dynamic>>.from(response);
        _isLoading = false;
      });

      // Load question counts for each exam
      await _loadQuestionCounts();
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _loadQuestionCounts() async {
    try {
      for (int i = 0; i < _exams.length; i++) {
        final examId = _exams[i]['id'];
        final response = await _supabase
            .from('questions')
            .select('id')
            .eq('exam_id', examId);

        setState(() {
          _exams[i]['question_count'] = response.length;
        });
      }
    } catch (e) {
      // If we can't load question counts, just continue with 0
      debugPrint('Error loading question counts: $e');
    }
  }

  String _formatDateTime(String? dateTimeStr) {
    if (dateTimeStr == null) return 'N/A';
    final dateTime = DateTime.parse(dateTimeStr);
    // Convert UTC to WIB for display
    DateTime wibTime = _convertUtcToWib(dateTime);
    return '${wibTime.day.toString().padLeft(2, '0')}/${wibTime.month.toString().padLeft(2, '0')}/${wibTime.year} ${wibTime.hour.toString().padLeft(2, '0')}:${wibTime.minute.toString().padLeft(2, '0')} WIB';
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
        return Colors.green;
      case 'Draft':
        return Colors.grey;
      case 'Completed':
        return Colors.blue;
      case 'Scheduled':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Ujian'),
        actions: [
          IconButton(
            onPressed: () => context.go('/teacher/exams/create'),
            icon: const Icon(Icons.add),
            tooltip: 'Buat Ujian Baru',
          ),
        ],
      ),
      body: _buildBody(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.go('/teacher/exams/create'),
        icon: const Icon(Icons.add),
        label: const Text('Buat Ujian'),
        backgroundColor: AppTheme.primaryBlue,
        foregroundColor: AppTheme.pureWhite,
      ),
      bottomNavigationBar: _buildBottomNavigationBar(context),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Colors.red,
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
              onPressed: _loadExams,
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      );
    }

    if (_exams.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.quiz_outlined,
              size: 64,
              color: AppTheme.navyDarkGray.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            Text(
              'Belum Ada Ujian',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: AppTheme.navyDarkGray,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Buat ujian pertama Anda untuk memulai',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppTheme.navyDarkGray.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => context.go('/teacher/exams/create'),
              icon: const Icon(Icons.add),
              label: const Text('Buat Ujian Baru'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryBlue,
                foregroundColor: AppTheme.pureWhite,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadExams,
      child: ListView.builder(
        padding: const EdgeInsets.all(AppTheme.spacingMd),
        itemCount: _exams.length,
        itemBuilder: (context, index) {
          final exam = _exams[index];
          return _buildExamCard(exam, index);
        },
      ),
    );
  }

  Widget _buildExamCard(Map<String, dynamic> exam, int index) {
    final subject = exam['subjects']?['name'] ?? 'N/A';
    final className = exam['classes']?['name'] ?? 'N/A';
    final gradeLevel = exam['classes']?['grade_level'] ?? '';
    final examType = exam['exam_types']?['name'] ?? 'N/A';
    final questionCount = exam['question_count'] ?? 0;
    final status = _getExamStatus(exam['status'] ?? 'Draft');
    final statusColor = _getStatusColor(exam['status'] ?? 'Draft');

    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
      elevation: AppTheme.elevationSm,
      child: InkWell(
        onTap: () {
          _navigateToDetails(exam);
        },
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacingMd),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      exam['title'] ?? 'Tanpa Judul',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: statusColor.withValues(alpha: 0.3)),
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
                ],
              ),
              const SizedBox(height: AppTheme.spacingSm),
              if (exam['description'] != null && exam['description'].toString().isNotEmpty)
                Text(
                  exam['description'],
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppTheme.navyDarkGray.withValues(alpha: 0.7),
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              const SizedBox(height: AppTheme.spacingSm),
              Row(
                children: [
                  Icon(
                    Icons.book_outlined,
                    size: 16,
                    color: AppTheme.navyDarkGray.withValues(alpha: 0.6),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    subject,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppTheme.navyDarkGray.withValues(alpha: 0.8),
                    ),
                  ),
                  const SizedBox(width: AppTheme.spacingMd),
                  Icon(
                    Icons.people_outline,
                    size: 16,
                    color: AppTheme.navyDarkGray.withValues(alpha: 0.6),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '$className (Kelas $gradeLevel)',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppTheme.navyDarkGray.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.spacingSm),
              Row(
                children: [
                  Icon(
                    Icons.category_outlined,
                    size: 16,
                    color: AppTheme.navyDarkGray.withValues(alpha: 0.6),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    examType,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppTheme.navyDarkGray.withValues(alpha: 0.8),
                    ),
                  ),
                  const SizedBox(width: AppTheme.spacingMd),
                  Icon(
                    Icons.help_outline,
                    size: 16,
                    color: AppTheme.navyDarkGray.withValues(alpha: 0.6),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '$questionCount soal',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppTheme.navyDarkGray.withValues(alpha: 0.8),
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.schedule_outlined,
                    size: 16,
                    color: AppTheme.navyDarkGray.withValues(alpha: 0.6),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _formatDateTime(exam['start_time']),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppTheme.navyDarkGray.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.spacingSm),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        _navigateToMonitor(exam);
                      },
                      icon: const Icon(Icons.visibility, size: 16),
                      label: const Text('Monitor'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppTheme.spacingSm),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        _navigateToEdit(exam);
                      },
                      icon: const Icon(Icons.edit, size: 16),
                      label: const Text('Edit'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _navigateToDetails(Map<String, dynamic> exam) {
    final examId = exam['id'];
    context.go('/teacher/exams/$examId');
  }

  void _navigateToMonitor(Map<String, dynamic> exam) {
    final examId = exam['id'];
    context.go('/teacher/exams/$examId/monitor');
  }

  void _navigateToEdit(Map<String, dynamic> exam) {
    final examId = exam['id'];
    context.go('/teacher/exams/$examId/edit');
  }

  Widget _buildBottomNavigationBar(BuildContext context) {
    return BottomNavigationBar(
      currentIndex: 1, // Exams tab
      onTap: (index) {
        _handleNavigation(index, context);
      },
      items: const [
        BottomNavigationBarItem(
          icon: Icon(Icons.dashboard_outlined),
          label: 'Dashboard',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.quiz_outlined),
          label: 'Ujian',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.assessment_outlined),
          label: 'Hasil',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.person_outline),
          label: 'Profile',
        ),
      ],
    );
  }

  void _handleNavigation(int index, BuildContext context) {
    switch (index) {
      case 0: // Dashboard
        context.go('/teacher/dashboard');
        break;
      case 1: // Exams
        // Already on this page
        break;
      case 2: // Results
        context.go('/teacher/results');
        break;
      case 3: // Profile
        context.go('/teacher/profile');
        break;
    }
  }
}