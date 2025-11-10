import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:async';
import '../../theme/app_theme.dart';

class ExamMonitorScreen extends ConsumerStatefulWidget {
  final String examId;

  const ExamMonitorScreen({super.key, required this.examId});

  @override
  ConsumerState<ExamMonitorScreen> createState() => _ExamMonitorScreenState();
}

class _ExamMonitorScreenState extends ConsumerState<ExamMonitorScreen>
    with SingleTickerProviderStateMixin {
  static final SupabaseClient _supabase = Supabase.instance.client;
  late TabController _tabController;

  Map<String, dynamic>? _exam;
  List<Map<String, dynamic>> _activeSessions = [];
  List<Map<String, dynamic>> _completedSessions = [];
  List<Map<String, dynamic>> _allSessions = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadExamData();

    // Set up real-time updates
    _setupRealtimeSubscription();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _setupRealtimeSubscription() {
    // For now, we'll use polling instead of real-time
    // Real-time subscription can be added later
    Timer.periodic(const Duration(seconds: 5), (timer) {
      if (mounted) {
        _loadExamData();
      }
    });
  }

  Future<void> _loadExamData() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      // Load exam details
      final examResponse = await _supabase
          .from('exams')
          .select('''
            id,
            title,
            status,
            start_time,
            end_time,
            subjects(name),
            classes(name, grade_level)
          ''')
          .eq('id', widget.examId)
          .single();

      // Load all exam sessions
      final sessionsResponse = await _supabase
          .from('student_exam_sessions')
          .select('''
            id,
            student_id,
            start_time,
            end_time,
            status,
            users!inner(full_name)
          ''')
          .eq('exam_id', widget.examId)
          .order('start_time', ascending: false);

      final sessions = List<Map<String, dynamic>>.from(sessionsResponse);

      setState(() {
        _exam = examResponse;
        _allSessions = sessions;
        _activeSessions = sessions.where((s) => s['status'] == 'in_progress').toList();
        _completedSessions = sessions.where((s) => s['status'] == 'completed').toList();
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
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

  String _formatDuration(int seconds) {
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    final secs = seconds % 60;

    if (hours > 0) {
      return '${hours}j ${minutes}m ${secs}d';
    } else if (minutes > 0) {
      return '${minutes}m ${secs}d';
    } else {
      return '${secs}d';
    }
  }

  Future<void> _endStudentSession(String sessionId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Akhiri Sesi'),
        content: const Text('Apakah Anda yakin ingin mengakhiri sesi ujian siswa ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Akhiri'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _supabase
            .from('student_exam_sessions')
            .update({
              'status': 'completed',
              'end_time': DateTime.now().toIso8601String(),
            })
            .eq('id', sessionId);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Sesi berhasil diakhiri')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gagal mengakhiri sesi: ${e.toString()}')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Monitoring Ujian'),
        leading: IconButton(
          onPressed: () => context.go('/teacher/exams'),
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Kembali',
        ),
        actions: [
          IconButton(
            onPressed: () => context.go('/teacher/exams/${widget.examId}'),
            icon: const Icon(Icons.info_outline),
            tooltip: 'Lihat Detail',
          ),
          IconButton(
            onPressed: _loadExamData,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(
              icon: Icon(Icons.live_help, size: 20),
              text: 'Aktif',
            ),
            Tab(
              icon: Icon(Icons.check_circle, size: 20),
              text: 'Selesai',
            ),
            Tab(
              icon: Icon(Icons.list, size: 20),
              text: 'Semua',
            ),
          ],
        ),
      ),
      body: _buildBody(),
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
            const Icon(Icons.error_outline, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Text('Terjadi Kesalahan', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadExamData,
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      );
    }

    if (_exam == null) {
      return const Center(child: Text('Data ujian tidak ditemukan'));
    }

    return Column(
      children: [
        _buildExamHeader(),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildActiveSessionsTab(),
              _buildCompletedSessionsTab(),
              _buildAllSessionsTab(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildExamHeader() {
    final now = DateTime.now();
    final startTime = DateTime.parse(_exam!['start_time']);
    final endTime = DateTime.parse(_exam!['end_time']);
    final isActive = now.isAfter(startTime) && now.isBefore(endTime);
    final totalParticipants = _allSessions.length;
    final activeCount = _activeSessions.length;
    final completedCount = _completedSessions.length;

    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingLg),
      color: AppTheme.primaryBlue.withValues(alpha: 0.05),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _exam!['title'] ?? 'Tanpa Judul',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_exam!['subjects']?['name'] ?? 'N/A'} - ${_exam!['classes']?['name'] ?? 'N/A'}',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppTheme.navyDarkGray.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: isActive ? Colors.green : Colors.grey,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  isActive ? 'Aktif' : 'Tidak Aktif',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spacingMd),
          Row(
            children: [
              _buildStatCard('Total Peserta', '$totalParticipants', Icons.people_outline),
              const SizedBox(width: AppTheme.spacingMd),
              _buildStatCard('Sedang Mengerjakan', '$activeCount', Icons.live_help, Colors.orange),
              const SizedBox(width: AppTheme.spacingMd),
              _buildStatCard('Selesai', '$completedCount', Icons.check_circle, Colors.green),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, [Color color = AppTheme.primaryBlue]) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(AppTheme.spacingMd),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 4),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppTheme.navyDarkGray.withValues(alpha: 0.7),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveSessionsTab() {
    if (_activeSessions.isEmpty) {
      return _buildEmptyState('Tidak ada siswa yang sedang mengerjakan ujian');
    }

    return ListView.builder(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      itemCount: _activeSessions.length,
      itemBuilder: (context, index) {
        final session = _activeSessions[index];
        return _buildActiveSessionCard(session);
      },
    );
  }

  Widget _buildCompletedSessionsTab() {
    if (_completedSessions.isEmpty) {
      return _buildEmptyState('Belum ada siswa yang selesai mengerjakan');
    }

    return ListView.builder(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      itemCount: _completedSessions.length,
      itemBuilder: (context, index) {
        final session = _completedSessions[index];
        return _buildCompletedSessionCard(session);
      },
    );
  }

  Widget _buildAllSessionsTab() {
    if (_allSessions.isEmpty) {
      return _buildEmptyState('Belum ada sesi ujian');
    }

    return ListView.builder(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      itemCount: _allSessions.length,
      itemBuilder: (context, index) {
        final session = _allSessions[index];
        if (session['status'] == 'in_progress') {
          return _buildActiveSessionCard(session);
        } else {
          return _buildCompletedSessionCard(session);
        }
      },
    );
  }

  Widget _buildEmptyState(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.hourglass_empty,
            size: 64,
            color: AppTheme.navyDarkGray.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 16),
          Text(
            message,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: AppTheme.navyDarkGray.withValues(alpha: 0.7),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildActiveSessionCard(Map<String, dynamic> session) {
    final studentName = session['users']?['full_name'] ?? 'Siswa Tidak Diketahui';
    final startTime = session['start_time'] != null
        ? DateTime.parse(session['start_time'])
        : DateTime.now();
    final currentTime = DateTime.now();
    final duration = currentTime.difference(startTime).inSeconds;
    final currentQuestion = session['current_question'] ?? 0;
    final timeRemaining = session['time_remaining'] ?? 0;

    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
      elevation: AppTheme.elevationSm,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: Colors.orange.withValues(alpha: 0.1),
                  child: Icon(
                    Icons.person,
                    color: Colors.orange,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        studentName,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        session['users']?['email'] ?? '',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppTheme.navyDarkGray.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Aktif',
                    style: TextStyle(
                      color: Colors.orange,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spacingMd),
            Row(
              children: [
                _buildSessionInfo(
                  Icons.timer,
                  'Durasi',
                  _formatDuration(duration),
                ),
                const SizedBox(width: AppTheme.spacingLg),
                _buildSessionInfo(
                  Icons.help_outline,
                  'Soal',
                  '$currentQuestion',
                ),
                const SizedBox(width: AppTheme.spacingLg),
                _buildSessionInfo(
                  Icons.hourglass_top,
                  'Sisa Waktu',
                  _formatDuration(timeRemaining),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spacingMd),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: () => _endStudentSession(session['id']),
                  icon: const Icon(Icons.stop, size: 16),
                  label: const Text('Akhiri Sesi'),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.red,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompletedSessionCard(Map<String, dynamic> session) {
    final studentName = session['users']?['full_name'] ?? 'Siswa Tidak Diketahui';
    final score = session['score']; // Will be null until exam is completed and results are calculated
    final startTime = session['start_time'];
    final endTime = session['end_time'];

    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
      elevation: AppTheme.elevationSm,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.green.withValues(alpha: 0.1),
          child: const Icon(
            Icons.check_circle,
            color: Colors.green,
          ),
        ),
        title: Text(studentName),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (startTime != null)
              Text('Mulai: ${_formatDateTime(startTime)}'),
            if (endTime != null)
              Text('Selesai: ${_formatDateTime(endTime)}'),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (score != null) ...[
              Text(
                'Skor: $score',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: score >= 70 ? Colors.green : Colors.orange,
                ),
              ),
              Text(
                score >= 70 ? 'Lulus' : 'Tidak Lulus',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: score >= 70 ? Colors.green : Colors.orange,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ] else
              const Text('Belum Dinilai'),
          ],
        ),
      ),
    );
  }

  Widget _buildSessionInfo(IconData icon, String label, String value) {
    return Column(
      children: [
        Icon(icon, size: 20, color: AppTheme.primaryBlue),
        const SizedBox(height: 4),
        Text(
          value,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: AppTheme.navyDarkGray.withValues(alpha: 0.7),
          ),
        ),
      ],
    );
  }
}