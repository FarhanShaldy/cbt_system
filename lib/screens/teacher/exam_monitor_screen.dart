import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:async';
import '../../theme/app_theme.dart';
import '../../widgets/responsive_layout_wrapper.dart';
import '../../providers/notification_provider.dart';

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

    // Add listener to rebuild when tab changes
    _tabController.addListener(() {
      if (mounted) {
        setState(() {});
      }
    });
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

      print('🔍 [DEBUG] Loading exam data for examId: ${widget.examId}');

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

      print('📊 [DEBUG] Exam data loaded: ${examResponse['title']}');

      // Load all exam sessions with improved query
      List<Map<String, dynamic>> sessions;

      // Debug current user
      final currentUser = _supabase.auth.currentUser;
      print('🔐 [AUTH DEBUG] Current user: ${currentUser?.id} - ${currentUser?.email}');

      // Always use separate query for user data due to RLS restrictions
      print('🚫 [INFO] Using separate queries due to RLS restrictions on user access');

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
          .eq('exam_id', widget.examId)
          .order('start_time', ascending: false);

      sessions = List<Map<String, dynamic>>.from(sessionsResponse);
      print('✅ [DEBUG] Sessions query successful');

        // Fetch user info for each session using multiple approaches
      for (var session in sessions) {
        final studentId = session['student_id'];
        print('🔍 [USER DEBUG] Fetching user for student_id: $studentId');

        // Try multiple approaches to get user data
        Map<String, dynamic>? userData;

        // Approach 1: Try via students table (might have better RLS for teachers)
        try {
          final studentResponse = await _supabase
              .from('students')
              .select('''
                user_id,
                users(full_name, email)
              ''')
              .eq('user_id', studentId)
              .single();

          userData = studentResponse['users'];
          print('✅ [USER DEBUG] Found user via students table: ${userData?['full_name']}');
        } catch (studentError) {
          print('⚠️ [WARNING] Students table failed: $studentError');

          // Approach 2: Try direct users table (might fail due to RLS)
          try {
            final userResponse = await _supabase
                .from('users')
                .select('full_name, email, role')
                .eq('id', studentId)
                .single();

            userData = userResponse;
            print('✅ [USER DEBUG] Found user via users table: ${userResponse['full_name']}');
          } catch (userError) {
            print('❌ [ERROR] Both approaches failed for $studentId');
            print('❌ [ERROR] Users table error: $userError');

            // Fallback: Use truncated ID as display name
            final shortId = studentId.substring(0, 8);
            userData = {
              'full_name': 'Siswa $shortId...',
              'email': 'N/A'
            };
            print('🔄 [FALLBACK] Using truncated ID: $shortId');
          }
        }

        session['users'] = userData;
      }

      print('👥 [DEBUG] Total sessions found: ${sessions.length}');

      // Debug each session - FIXED VERSION
      for (var i = 0; i < sessions.length; i++) {
        var session = sessions[i];
        print('📋 [SESSION DEBUG] Session $i structure: ${session.keys.toList()}');
        print('🆔 [SESSION DEBUG] Session $i student_id: ${session['student_id']}');
        print('👤 [SESSION DEBUG] Session $i users data: ${session['users']}');
        print('⏱️ [TIME DEBUG] Session $i remaining_time: ${session['remaining_time']}');
        print('⏱️ [TIME DEBUG] Session $i remaining_time type: ${session['remaining_time'].runtimeType}');
        print('📊 [RESULTS DEBUG] Session $i student_results: ${session['student_results']}');

        final studentName = session['users']?['full_name'] ?? 'Unknown';
        final status = session['status'] ?? 'No Status';
        print('📝 [DEBUG] Session $i: status="$status", student=$studentName');
      }

      setState(() {
        _exam = examResponse;
        _allSessions = sessions;
        // Fix case sensitivity issue - database uses 'In Progress' and 'Completed'
        _activeSessions = sessions.where((s) => s['status'] == 'In Progress').toList();
        _completedSessions = sessions.where((s) => s['status'] == 'Completed').toList();

        print('✅ [DEBUG] Active sessions: ${_activeSessions.length}');
        print('✅ [DEBUG] Completed sessions: ${_completedSessions.length}');
        print('✅ [DEBUG] Total participants: ${_allSessions.length}');

        _isLoading = false;
      });
    } catch (e) {
      print('❌ [ERROR] Failed to load exam data: $e');
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  String _formatDateTime(String? dateTimeStr) {
    if (dateTimeStr == null) return 'N/A';

    // Debug: Log timezone information
    print('⏰ [TIME DEBUG] Original: $dateTimeStr');

    // The database stores WIB time with UTC timezone indicator
    // We need to parse it as local time to avoid auto-conversion
    final dateTime = DateTime.parse(dateTimeStr);
    print('⏰ [TIME DEBUG] Parsed DateTime: $dateTime (isUtc: ${dateTime.isUtc})');

    // Since the data is actually WIB time stored with UTC timezone,
    // we should use the parsed time directly without conversion
    final displayTime = dateTime.isUtc ? DateTime(
      dateTime.year,
      dateTime.month,
      dateTime.day,
      dateTime.hour,
      dateTime.minute,
      dateTime.second,
      dateTime.millisecond,
    ) : dateTime;

    print('⏰ [TIME DEBUG] Display time: $displayTime (isUtc: ${displayTime.isUtc})');

    final formattedTime = '${displayTime.day.toString().padLeft(2, '0')}/${displayTime.month.toString().padLeft(2, '0')}/${displayTime.year} ${displayTime.hour.toString().padLeft(2, '0')}:${displayTime.minute.toString().padLeft(2, '0')} WIB';
    print('⏰ [TIME DEBUG] Formatted: $formattedTime');

    return formattedTime;
  }

  String _formatDuration(dynamic seconds) {
    print('⏱️ [FORMAT DEBUG] Input: $seconds (${seconds.runtimeType})');

    if (seconds == null) {
      print('⏱️ [FORMAT DEBUG] Null value, returning 0d');
      return '0d';
    }

    // Convert to int if it's a double or string
    int intSeconds;
    if (seconds is int) {
      intSeconds = seconds;
    } else if (seconds is double) {
      intSeconds = seconds.toInt();
      print('⏱️ [FORMAT DEBUG] Converted double $seconds to int $intSeconds');
    } else if (seconds is String) {
      intSeconds = int.tryParse(seconds) ?? 0;
      print('⏱️ [FORMAT DEBUG] Converted string "$seconds" to int $intSeconds');
    } else {
      intSeconds = 0;
      print('⏱️ [FORMAT DEBUG] Unknown type ${seconds.runtimeType}, defaulting to 0');
    }

    if (intSeconds <= 0) {
      return '0d';
    }

    final hours = intSeconds ~/ 3600;
    final minutes = (intSeconds % 3600) ~/ 60;
    final secs = intSeconds % 60;

    String formatted;
    if (hours > 0) {
      formatted = '${hours}j ${minutes}m ${secs}d';
    } else if (minutes > 0) {
      formatted = '${minutes}m ${secs}d';
    } else {
      formatted = '${secs}d';
    }

    print('⏱️ [FORMAT DEBUG] Formatted: $formatted');
    return formatted;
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
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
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
          ref.read(notificationProvider.notifier).showSuccess('Sesi berhasil diakhiri');
        }
      } catch (e) {
        if (mounted) {
          ref.read(notificationProvider.notifier).showError('Gagal mengakhiri sesi: ${e.toString()}');
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Layout is same for mobile and web (no bottom navigation)
    final layout = Scaffold(
      appBar: AppBar(
        title: const Text('Monitoring Ujian'),
        leading: MediaQuery.of(context).size.width < 768
            ? IconButton(
                onPressed: () => context.go('/teacher/exams'),
                icon: const Icon(Icons.arrow_back),
                tooltip: 'Kembali',
              )
            : null,
        actions: [
          IconButton(
            onPressed: () => context.go('/teacher/exams/${widget.examId}'),
            icon: const Icon(Icons.info_outline),
            tooltip: 'Lihat Detail',
          ),
          if (MediaQuery.of(context).size.width < 768)
            IconButton(
              onPressed: _loadExamData,
              icon: const Icon(Icons.refresh),
              tooltip: 'Refresh',
            ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppTheme.pureWhite,
          unselectedLabelColor: AppTheme.navyDarkGray.withValues(alpha: 0.6),
          tabs: [
            Tab(
              icon: Icon(
                Icons.live_help,
                size: 20,
                color: _tabController.index == 0 ? AppTheme.pureWhite : AppTheme.navyDarkGray.withValues(alpha: 0.6),
              ),
              text: 'Aktif',
            ),
            Tab(
              icon: Icon(
                Icons.check_circle,
                size: 20,
                color: _tabController.index == 1 ? AppTheme.pureWhite : AppTheme.navyDarkGray.withValues(alpha: 0.6),
              ),
              text: 'Selesai',
            ),
            Tab(
              icon: Icon(
                Icons.list,
                size: 20,
                color: _tabController.index == 2 ? AppTheme.pureWhite : AppTheme.navyDarkGray.withValues(alpha: 0.6),
              ),
              text: 'Semua',
            ),
          ],
        ),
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
      color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.05),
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
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: isActive ? AppTheme.materialGreen : AppTheme.grey500,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  isActive ? 'Aktif' : 'Tidak Aktif',
                  style: const TextStyle(
                    color: AppTheme.pureWhite,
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
              _buildStatCard('Sedang Mengerjakan', '$activeCount', Icons.live_help, AppTheme.materialOrange),
              const SizedBox(width: AppTheme.spacingMd),
              _buildStatCard('Selesai', '$completedCount', Icons.check_circle, AppTheme.materialGreen),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, [Color? color]) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(AppTheme.spacingMd),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(color: (color ?? Theme.of(context).colorScheme.primary).withValues(alpha: 0.2)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color ?? Theme.of(context).colorScheme.primary, size: 24),
            const SizedBox(height: 4),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: color ?? Theme.of(context).colorScheme.primary,
              ),
            ),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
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
        if (session['status'] == 'In Progress') {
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
            color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 16),
          Text(
            message,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildActiveSessionCard(Map<String, dynamic> session) {
    final studentName = session['users']?['full_name'] ?? 'Siswa Tidak Diketahui';

    // Debug: Parse start_time correctly
    print('⏰ [START TIME DEBUG] Raw start_time: ${session['start_time']}');

    DateTime startTime;
    if (session['start_time'] != null) {
      final parsedTime = DateTime.parse(session['start_time']);
      // If parsed as UTC, convert to local time since the data is actually WIB
      startTime = parsedTime.isUtc ? parsedTime.toLocal() : parsedTime;
      print('⏰ [START TIME DEBUG] Parsed as UTC: ${parsedTime.isUtc}, converted to local: $startTime');
    } else {
      startTime = DateTime.now();
    }
    print('⏰ [START TIME DEBUG] Final startTime: $startTime (isUtc: ${startTime.isUtc})');

    final currentTime = DateTime.now();
    print('⏰ [CURRENT TIME DEBUG] currentTime: $currentTime (isUtc: ${currentTime.isUtc})');

    // Calculate duration in local timezone
    final duration = currentTime.difference(startTime).inSeconds;
    print('⏰ [DURATION DEBUG] Calculated duration: $duration seconds');

    // Alternative duration calculation using raw string parsing if needed
    int alternativeDuration = 0;
    if (session['start_time'] != null) {
      try {
        final startStr = session['start_time'].toString();
        // Remove timezone info and parse as local time
        final localStartTime = DateTime.parse(startStr.split('.')[0]);
        alternativeDuration = currentTime.difference(localStartTime).inSeconds;
        print('⏰ [ALT DURATION DEBUG] Alternative duration: $alternativeDuration seconds');
      } catch (e) {
        print('⏰ [ALT DURATION DEBUG] Alternative calculation failed: $e');
      }
    }

    final currentQuestion = session['current_question'] ?? 0;
    final timeRemaining = session['remaining_time'] ?? 0;

    // Debug: Log time remaining values
    print('⏱️ [CARD DEBUG] timeRemaining: $timeRemaining (${timeRemaining.runtimeType})');
    print('⏱️ [CARD DEBUG] Formatted timeRemaining: ${_formatDuration(timeRemaining)}');
    print('⏱️ [CARD DEBUG] Formatted duration: ${_formatDuration(duration)}');

    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppTheme.materialOrange.withValues(alpha: 0.1),
                  child: Icon(
                    Icons.person,
                    color: AppTheme.materialOrange,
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
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.materialOrange.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Aktif',
                    style: TextStyle(
                      color: AppTheme.materialOrange,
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
                  _formatDuration(duration > 0 ? duration : alternativeDuration),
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
                    foregroundColor: AppTheme.materialRed,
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

    // Get data from student_results table - handle both array and single object
    final studentResultsData = session['student_results'];
    Map<String, dynamic>? studentResults;

    // Handle case where student_results is returned as array
    if (studentResultsData is List && studentResultsData.isNotEmpty) {
      try {
        studentResults = studentResultsData.first as Map<String, dynamic>;
      } catch (e) {
        print('📊 [RESULTS DEBUG] Error converting list item to Map: $e');
        studentResults = null;
      }
    } else if (studentResultsData is Map<String, dynamic>) {
      studentResults = studentResultsData;
    } else if (studentResultsData == null) {
      print('📊 [RESULTS DEBUG] Student results data is null');
      studentResults = null;
    } else {
      print('📊 [RESULTS DEBUG] Unexpected student results type: ${studentResultsData.runtimeType}');
      studentResults = null;
    }

    final percentage = studentResults?['percentage'] as double?;
    final score = studentResults?['score'] as int?;
    final grade = studentResults?['grade'] as String?;
    final passed = studentResults?['passed'] as bool?;

    final startTime = session['start_time'];
    final endTime = session['end_time'];

    // Debug: Log student results data
    print('📊 [RESULTS DEBUG] Student results data type: ${studentResultsData.runtimeType}');
    print('📊 [RESULTS DEBUG] Student results: $studentResults');
    print('📊 [RESULTS DEBUG] Percentage: $percentage%, Score: $score, Grade: $grade, Passed: $passed');

    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppTheme.materialGreen.withValues(alpha: 0.1),
          child: Icon(
            Icons.check_circle,
            color: AppTheme.materialGreen,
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
        trailing: Container(
          width: 60, // Smaller width for just percentage
          alignment: Alignment.centerRight,
          child: percentage != null
              ? Text(
                  '${percentage?.toStringAsFixed(0)}%',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: (passed == true || (percentage != null && percentage! >= 70))
                        ? AppTheme.materialGreen : AppTheme.materialOrange,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                )
              : Text(
                  'Belum',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
        ),
      ),
    );
  }

  Widget _buildSessionInfo(IconData icon, String label, String value) {
    return Column(
      children: [
        Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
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
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}