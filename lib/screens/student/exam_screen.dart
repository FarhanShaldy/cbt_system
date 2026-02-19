import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../providers/notification_provider.dart';
import '../../services/auth_service.dart';
import '../../services/exam_service.dart';
import '../../theme/app_theme.dart';

class ExamScreen extends ConsumerStatefulWidget {
  final String examId;
  static final SupabaseClient _supabase = Supabase.instance.client;

  const ExamScreen({
    super.key,
    required this.examId,
  });

  @override
  ConsumerState<ExamScreen> createState() => _ExamScreenState();
}

class _ExamScreenState extends ConsumerState<ExamScreen> with WidgetsBindingObserver {
  final PageController _pageController = PageController();
  // Use a map of controllers for Essay questions - one controller per question
  final Map<String, TextEditingController> _essayAnswerControllers = {};
  Map<String, dynamic>? _examDetails;
  List<Map<String, dynamic>> _questions = [];
  List<Map<String, dynamic>> _answers = [];
  Map<String, dynamic>? _examSession;
  int _currentQuestionIndex = 0;
  Timer? _timer;
  Duration _remainingTime = Duration.zero;
  bool _isLoading = true;
  bool _isSubmitting = false;
  bool _examCompleted = false; // Track if exam is completed
  bool _isWarningTime = false;
  bool _showQuestionGrid = false;
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadExam();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pageController.dispose();
    _timer?.cancel();
    _focusNode.dispose();
    
    // Dispose all essay answer controllers
    for (final controller in _essayAnswerControllers.values) {
      controller.dispose();
    }
    _essayAnswerControllers.clear();

    // Save remaining time before dispose
    _saveRemainingTimeToDatabase();

    // Update session saat student keluar halaman
    _updateSessionOnPageExit();

    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);

    // CBT Security: Monitor app lifecycle
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      _handleAppBackgrounded();
    } else if (state == AppLifecycleState.resumed) {
      _handleAppResumed();
    }
  }

  Future<void> _loadExam() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Get exam details
      final examDetails = await ExamService.getExamDetails(widget.examId);

      // Start exam session
      final session = await ExamService.startExam(widget.examId);

      // Get existing answers
      final answers = await ExamService.getStudentAnswers(widget.examId);

      setState(() {
        _examDetails = examDetails;
        _questions = List<Map<String, dynamic>>.from(examDetails['questions']);
        _answers = answers;
        _examSession = session;
        _isLoading = false;
      });

      // Load remaining time from database for persistence
      _loadRemainingTimeFromDatabase();

      // Initialize timer
      _initializeTimer();

      // Update session saat student masuk halaman ujian
      _updateSessionOnPageEnter();

      // Navigate to first unanswered question AFTER widget tree is built
      // This prevents "PageController is not attached to a PageView" error
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _navigateToFirstUnanswered();
        }
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      ref.read(notificationProvider.notifier).showError('Gagal memuat ujian: ${e.toString()}');
    }
  }

  void _initializeTimer() {
    if (_examSession == null) return;

    final durationMinutes = _examDetails!['exam_types']['duration_minutes'];

    // Timer starts from NOW and runs for the specified duration
    _remainingTime = Duration(minutes: durationMinutes);

    if (_remainingTime.inSeconds <= 0) {
      _finishExam();
      return;
    }

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        _remainingTime = _remainingTime - const Duration(seconds: 1);

        // Check for warning time (25% remaining)
        final totalTime = Duration(minutes: durationMinutes);
        _isWarningTime = _remainingTime.inSeconds <= (totalTime.inSeconds * 0.25);

        // Debug log every 10 minutes (600 seconds) + every 30 seconds for last 2 minutes
        bool shouldLogDebug = _remainingTime.inSeconds % 600 == 0 || // Setiap 10 menit
                              (_remainingTime.inSeconds <= 120 && _remainingTime.inSeconds % 30 == 0); // 2 menit terakhir

        if (shouldLogDebug) {
          debugPrint('🕐 [TIMER] Sisa waktu: ${_remainingTime.inMinutes}:${(_remainingTime.inSeconds % 60).toString().padLeft(2, '0')}');
        }

        // Save remaining time to database every 5 seconds
        if (_remainingTime.inSeconds % 5 == 0) {
          //debugPrint('💾 [DATABASE] Menyimpan remaining time: ${_remainingTime.inSeconds} detik');
          _saveRemainingTimeToDatabase();
        }

        if (_remainingTime.inSeconds <= 0) {
          debugPrint('🕐 [TIMER] Waktu habis! Ujian selesai.');
          timer.cancel();
          _finishExam();
        }
      });
    });
  }

  void _navigateToFirstUnanswered() {
    for (int i = 0; i < _questions.length; i++) {
      final questionId = _questions[i]['id'];
      final hasAnswer = _answers.any((answer) => answer['question_id'] == questionId);

      if (!hasAnswer) {
        _currentQuestionIndex = i;
        _pageController.animateToPage(
          i,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
        break;
      }
    }
  }

  void _handleAppBackgrounded() {
    // CBT Security: Flag suspicious activity
    debugPrint('🕐 [PERSISTENCE] App backgrounded - saving remaining time');
    ref.read(notificationProvider.notifier).showWarning('Aplikasi dibuka di luar ujian. Aktivitas dicatat!');

    // Save remaining time when app goes to background
    _saveRemainingTimeToDatabase();
  }

  void _handleAppResumed() {
    debugPrint('🕐 [PERSISTENCE] App resumed - checking database for latest remaining time');
    ref.read(notificationProvider.notifier).showWarning('Aplikasi dilanjutkan. Waktu dihitung ulang dari database.');

    // Load remaining time from database to get the latest state
    _loadRemainingTimeFromDatabase();
  }

  // Update session saat student keluar dari halaman ujian
  Future<void> _updateSessionOnPageExit() async {
    try {
      final userId = AuthService.currentUser?.id;
      if (userId == null || _examSession == null) {
        debugPrint('🕐 [SESSION] Cannot update session: missing user or session data');
        return;
      }

      // Skip update if exam is already completed
      if (_examCompleted) {
        return;
      }

      debugPrint('🕐 [SESSION] Updating session on page exit for student: $userId, exam: ${widget.examId}');

      await ExamScreen._supabase.from('student_exam_sessions').update({
        'status': 'In Progress', // Tetap active
        'updated_at': DateTime.now().toIso8601String(),
        'is_flagged': true,
        'flag_reason': 'Student navigated away from exam page',
        'device_info': 'Flutter Mobile App',
      }).eq('student_id', userId)
       .eq('exam_id', widget.examId);

      debugPrint('🕐 [SESSION] Session updated successfully on page exit');
    } catch (e) {
      debugPrint('🕐 [SESSION] Error updating session on page exit: $e');
    }
  }

  // Update session saat student masuk ke halaman ujian
  Future<void> _updateSessionOnPageEnter() async {
    try {
      final userId = AuthService.currentUser?.id;
      if (userId == null || _examSession == null) {
        debugPrint('🕐 [SESSION] Cannot update session: missing user or session data');
        return;
      }

      debugPrint('🕐 [SESSION] Updating session on page enter for student: $userId, exam: ${widget.examId}');

      await ExamScreen._supabase.from('student_exam_sessions').update({
        'status': 'In Progress',
        'updated_at': DateTime.now().toIso8601String(),
        'is_flagged': false, // Reset flag saat masuk kembali
        'device_info': 'Flutter Mobile App',
      }).eq('student_id', userId)
       .eq('exam_id', widget.examId);

      debugPrint('🕐 [SESSION] Session updated successfully on page enter');
    } catch (e) {
      debugPrint('🕐 [SESSION] Error updating session on page enter: $e');
    }
  }

  void _onPageChanged(int index) {
    setState(() {
      _currentQuestionIndex = index;
    });
  }

  void _selectOption(String optionId, {bool autoAdvance = true}) async {
    final currentQuestion = _questions[_currentQuestionIndex];

    try {
      await ExamService.submitAnswer(
        examId: widget.examId,
        questionId: currentQuestion['id'],
        optionId: optionId,
      );

      // Update local answers
      setState(() {
        _answers.removeWhere((answer) => answer['question_id'] == currentQuestion['id']);
        _answers.add({
          'question_id': currentQuestion['id'],
          'selected_option_id': optionId,
        });
      });

      // Auto-advance to next question after a short delay (if enabled)
      if (autoAdvance && _currentQuestionIndex < _questions.length - 1) {
        Future.delayed(const Duration(milliseconds: 500), () {
          if (_currentQuestionIndex < _questions.length - 1) {
            _pageController.nextPage(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
            );
          }
        });
      }
    } catch (e) {
      ref.read(notificationProvider.notifier).showError('Gagal menyimpan jawaban: ${e.toString()}');
    }
  }

  void _navigateToQuestion(int index) {
    if (index >= 0 && index < _questions.length) {
      _pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _handleKeyPress(KeyEvent event) {
    if (event is KeyDownEvent) {
      final key = event.logicalKey.keyLabel;

      // Number keys 1-9 for quick navigation
      if (key.length == 1 && '123456789'.contains(key)) {
        final questionIndex = int.parse(key) - 1;
        if (questionIndex < _questions.length) {
          _navigateToQuestion(questionIndex);
        }
      }

      // Arrow key navigation
      switch (key) {
        case 'Arrow Left':
          if (_currentQuestionIndex > 0) {
            _navigateToQuestion(_currentQuestionIndex - 1);
          }
          break;
        case 'Arrow Right':
          if (_currentQuestionIndex < _questions.length - 1) {
            _navigateToQuestion(_currentQuestionIndex + 1);
          }
          break;
        case 'Arrow Up':
        case 'Arrow Down':
          // Toggle question grid
          setState(() {
            _showQuestionGrid = !_showQuestionGrid;
          });
          break;
        case 'Enter':
        case ' ':
          // Submit if on last question
          if (_currentQuestionIndex == _questions.length - 1) {
            _showSubmitConfirmation();
          }
          break;
      }
    }
  }

  void _finishExam() async {
    if (_isSubmitting) return;

    setState(() {
      _isSubmitting = true;
      _examCompleted = true; // Mark exam as completed
    });

    try {
      // Save final remaining time before finishing exam
      await _saveRemainingTimeToDatabase();

      // Update session saat ujian selesai (metadata only)
      await _updateSessionOnExamCompleted();

      // Cancel timer
      _timer?.cancel();

      // Finish exam and store results with time_taken_minutes
      await ExamService.finishExam(widget.examId);

      if (mounted) {
        context.go('/student/exam/${widget.examId}/result');
      }
    } catch (e) {
      setState(() {
        _isSubmitting = false;
        _examCompleted = false; // Reset flag on error
      });
      ref.read(notificationProvider.notifier).showError('Gagal menyelesaikan ujian: ${e.toString()}');
    }
  }

  // Update session saat ujian selesai (only update remaining time, status handled by ExamService.finishExam)
  Future<void> _updateSessionOnExamCompleted() async {
    try {
      final userId = AuthService.currentUser?.id;
      if (userId == null || _examSession == null) {
        return;
      }

      // Calculate final remaining time
      final remainingSeconds = _convertTimeToSeconds(
        _remainingTime.inMinutes,
        _remainingTime.inSeconds % 60
      );

      // Only update remaining time and audit fields, status will be set by ExamService.finishExam()
      await ExamScreen._supabase.from('student_exam_sessions').update({
        'updated_at': DateTime.now().toIso8601String(),
        'remaining_time': remainingSeconds,
        'is_flagged': false,
        'device_info': 'Flutter Mobile App',
      }).eq('student_id', userId)
       .eq('exam_id', widget.examId);
    } catch (e) {
      debugPrint('Error updating session on exam completion: $e');
    }
  }

  // Convert MM:SS format to total seconds
  int _convertTimeToSeconds(int minutes, int seconds) {
    return (minutes * 60) + seconds;
  }

  // Save remaining time to database for persistence
  Future<void> _saveRemainingTimeToDatabase() async {
    try {
      final userId = AuthService.currentUser?.id;
      if (userId == null || _examSession == null) {
        debugPrint('🕐 [PERSISTENCE] Cannot save remaining time: missing user or session data');
        return;
      }

      final remainingSeconds = _convertTimeToSeconds(
        _remainingTime.inMinutes,
        _remainingTime.inSeconds % 60
      );

      debugPrint('🕐 [PERSISTENCE] Saving remaining time: $remainingSeconds seconds');

      await ExamScreen._supabase.from('student_exam_sessions').update({
        'remaining_time': remainingSeconds,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('student_id', userId)
       .eq('exam_id', widget.examId);

      debugPrint('🕐 [PERSISTENCE] Remaining time saved successfully');
    } catch (e) {
      debugPrint('🕐 [PERSISTENCE] Error saving remaining time: $e');
    }
  }

  // Load remaining time from database (for persistence)
  Future<void> _loadRemainingTimeFromDatabase() async {
    try {
      final userId = AuthService.currentUser?.id;
      if (userId == null || _examSession == null) {
        debugPrint('🕐 [PERSISTENCE] Cannot load remaining time: missing user or session data');
        return;
      }

      debugPrint('🕐 [PERSISTENCE] Loading remaining time from database...');

      final sessionData = await ExamScreen._supabase
          .from('student_exam_sessions')
          .select('remaining_time')
          .eq('student_id', userId)
          .eq('exam_id', widget.examId)
          .single();

      if (sessionData != null && sessionData['remaining_time'] != null) {
        final remainingSeconds = sessionData['remaining_time'] as int;

        debugPrint('🕐 [PERSISTENCE] Loaded remaining time: $remainingSeconds seconds');
        debugPrint('🕐 [PERSISTENCE] Converting to Duration: ${Duration(seconds: remainingSeconds).inMinutes}:${(Duration(seconds: remainingSeconds).inSeconds % 60).toString().padLeft(2, '0')}');

        setState(() {
          _remainingTime = Duration(seconds: remainingSeconds);
        });
      } else {
        debugPrint('🕐 [PERSISTENCE] No existing remaining time found, using default duration');
      }
    } catch (e) {
      debugPrint('🕐 [PERSISTENCE] Error loading remaining time: $e');
    }
  }

  void _showSubmitConfirmation() {
    final unansweredCount = _getUnansweredCount();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Kumpulkan Ujian'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (unansweredCount > 0) ...[
              Text(
                'Anda memiliki $unansweredCount soal yang belum dijawab.',
                style: const TextStyle(
                  color: AppTheme.materialRed,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              const Text('Apakah Anda yakin ingin mengumpulkan ujian?'),
            ] else ...[
              const Text('Semua soal telah dijawab. Apakah Anda yakin ingin mengumpulkan ujian?'),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _finishExam();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryBlue,
              foregroundColor: AppTheme.pureWhite,
            ),
            child: const Text('Kumpulkan'),
          ),
        ],
      ),
    );
  }

  int _getUnansweredCount() {
    int unanswered = 0;
    for (final question in _questions) {
      final hasAnswer = _answers.any((answer) => answer['question_id'] == question['id']);
      if (!hasAnswer) unanswered++;
    }
    return unanswered;
  }

  int _getAnsweredCount() {
    return _answers.length;
  }

  String _formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);

    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    } else {
      return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: AppTheme.primaryBlue,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(AppTheme.pureWhite),
              ),
              const SizedBox(height: AppTheme.spacingMd),
              const Text(
                'Memuat ujian...',
                style: TextStyle(
                  color: AppTheme.primaryBlue,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_examDetails == null || _questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Ujian'),
        ),
        body: const Center(
          child: Text('Data ujian tidak tersedia'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: KeyboardListener(
        focusNode: _focusNode,
        onKeyEvent: _handleKeyPress,
        child: Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: AppBar(
        backgroundColor: AppTheme.primaryBlue,
        foregroundColor: AppTheme.pureWhite,
        title: Text(
          _examDetails!['title'] ?? 'Ujian',
          style: const TextStyle(fontSize: 18),
        ),
        actions: [
          // Question navigation button
          IconButton(
            icon: const Icon(Icons.grid_view),
            onPressed: _showQuestionNavigator,
            tooltip: 'Navigasi Soal',
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                // Timer
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: _isWarningTime ? AppTheme.accentYellowOrange : AppTheme.pureWhite.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.timer,
                        size: 16,
                        color: _isWarningTime ? AppTheme.navyDarkGray : AppTheme.pureWhite,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _formatDuration(_remainingTime),
                        style: TextStyle(
                          color: _isWarningTime ? AppTheme.navyDarkGray : AppTheme.pureWhite,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),

                const Spacer(),

                // Progress
                Text(
                  'Soal ${_currentQuestionIndex + 1}/${_questions.length}',
                  style: const TextStyle(
                    color: AppTheme.primaryBlue,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          // Progress bar
          LinearProgressIndicator(
            value: (_currentQuestionIndex + 1) / _questions.length,
            backgroundColor: AppTheme.pureWhite.withValues(alpha: 0.3),
            valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.pureWhite),
          ),

          // Question pages
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              onPageChanged: _onPageChanged,
              physics: const NeverScrollableScrollPhysics(), // Prevent swipe navigation
              itemCount: _questions.length,
              itemBuilder: (context, index) {
                final question = _questions[index];
                final selectedOptionId = _answers
                    .where((answer) => answer['question_id'] == question['id'])
                    .map((answer) => answer['selected_option_id'] as String?)
                    .firstOrNull;

                return _buildQuestionCard(question, selectedOptionId);
              },
            ),
          ),

          // Navigation buttons
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              boxShadow: [
                BoxShadow(
                  color: AppTheme.black12,
                  blurRadius: 4,
                  offset: Offset(0, -2),
                ),
              ],
            ),
            child: Row(
              children: [
                // Previous button
                Expanded(
                  child: ElevatedButton(
                    onPressed: _currentQuestionIndex > 0
                        ? () {
                            _pageController.previousPage(
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeInOut,
                            );
                          }
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.navyDarkGray,
                      foregroundColor: AppTheme.pureWhite,
                    ),
                    child: const Text('Sebelumnya'),
                  ),
                ),

                const SizedBox(width: 16),

                // Next/Submit button
                Expanded(
                  child: ElevatedButton(
                    onPressed: _currentQuestionIndex < _questions.length - 1
                        ? () {
                            _pageController.nextPage(
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeInOut,
                            );
                          }
                        : _showSubmitConfirmation,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _currentQuestionIndex < _questions.length - 1
                          ? AppTheme.primaryBlue
                          : AppTheme.materialGreen,
                      foregroundColor: AppTheme.pureWhite,
                    ),
                    child: Text(
                      _currentQuestionIndex < _questions.length - 1 ? 'Selanjutnya' : 'Kumpulkan',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
        ),
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 80),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Question count FAB
            FloatingActionButton.extended(
              heroTag: "question_count",
              onPressed: _showQuestionNavigator,
              backgroundColor: AppTheme.primaryBlue,
              foregroundColor: AppTheme.pureWhite,
              icon: const Icon(Icons.grid_view, size: 20),
              label: Text(
                '${_getAnsweredCount()}/${_questions.length}',
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ],
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  Widget _buildQuestionCard(Map<String, dynamic> question, String? selectedOptionId) {
    final options = List<Map<String, dynamic>>.from(question['options']);
    final questionType = question['question_type'] as String?;

    // Get existing essay answer text
    final selectedText = _answers
        .where((answer) => answer['question_id'] == question['id'])
        .map((answer) => answer['selected_text'] as String?)
        .firstOrNull;

    // Render essay question differently
    if (questionType == 'Essay') {
      return _buildEssayQuestionCard(question, selectedText);
    }

    return _buildMCQuestionCard(question, selectedOptionId);
  }

  // Build Multiple Choice question card
  Widget _buildMCQuestionCard(Map<String, dynamic> question, String? selectedOptionId) {
    final options = List<Map<String, dynamic>>.from(question['options']);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Question header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.materialBlack.withValues(alpha: 0.05),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Soal ${_currentQuestionIndex + 1}',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: AppTheme.primaryBlue,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  question['question_text'] ?? 'Teks soal tidak tersedia',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Options
          ...options.asMap().entries.map((entry) {
            final index = entry.key;
            final option = entry.value;
            final optionId = option['id'] as String;
            final isSelected = selectedOptionId == optionId;

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _buildOptionCard(option, index + 1, isSelected),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildOptionCard(Map<String, dynamic> option, int optionNumber, bool isSelected) {
    return GestureDetector(
      onTap: () => _selectOption(option['id']),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected
            ? Theme.of(context).colorScheme.primary.withOpacity(0.1)
            : Theme.of(context).colorScheme.surfaceContainer,
          border: Border.all(
            color: isSelected
              ? Theme.of(context).colorScheme.primary
              : Theme.of(context).colorScheme.outline.withOpacity(0.3),
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: AppTheme.materialBlack.withValues(alpha: 0.05),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // Option indicator
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: isSelected
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isSelected
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.outline,
                ),
              ),
              child: Center(
                child: Text(
                  String.fromCharCode(65 + optionNumber - 1), // A, B, C, D
                  style: TextStyle(
                    color: isSelected
                      ? Theme.of(context).colorScheme.onPrimary
                      : Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),

            const SizedBox(width: 16),

            // Option text
            Expanded(
              child: Text(
                option['option_text'] ?? 'Opsi tidak tersedia',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: isSelected
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.onSurface,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),

            // Selected indicator
            if (isSelected)
              Icon(
                Icons.check_circle,
                color: Theme.of(context).colorScheme.primary,
                size: 24,
              ),
          ],
        ),
      ),
    );
  }

  // Build Essay question card
  Widget _buildEssayQuestionCard(Map<String, dynamic> question, String? existingAnswer) {
    final questionId = question['id'].toString();
    
    // Get or create controller for this specific question
    if (!_essayAnswerControllers.containsKey(questionId)) {
      _essayAnswerControllers[questionId] = TextEditingController();
    }
    final controller = _essayAnswerControllers[questionId]!;
    
    // Initialize controller with existing answer if available
    if (existingAnswer != null && controller.text.isEmpty) {
      controller.text = existingAnswer;
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Question header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.materialBlack.withValues(alpha: 0.05),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Soal ${_currentQuestionIndex + 1}',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: AppTheme.primaryBlue,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.orange.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'Essay',
                        style: TextStyle(
                          color: Colors.orange[700],
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  question['question_text'] ?? 'Teks soal tidak tersedia',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Poin: ${question['points'] ?? 1}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Essay answer input
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainer,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.3),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Jawaban Essay Anda:',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: controller,
                  decoration: InputDecoration(
                    hintText: 'Tulis jawaban Anda di sini...',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    filled: true,
                    fillColor: Theme.of(context).colorScheme.surface,
                  ),
                  maxLines: 8,
                  onChanged: (value) {
                    // Auto-save essay answer when text changes
                    _saveEssayAnswer(question['id'], value);
                  },
                ),
                const SizedBox(height: 8),
                Text(
                  'Jawaban akan disimpan secara otomatis',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Save essay answer
  Future<void> _saveEssayAnswer(String questionId, String answerText) async {
    if (answerText.trim().isEmpty) return;

    try {
      await ExamService.submitEssayAnswer(
        examId: widget.examId,
        questionId: questionId,
        answerText: answerText.trim(),
      );

      // Update local answers
      setState(() {
        _answers.removeWhere((answer) => answer['question_id'] == questionId);
        _answers.add({
          'question_id': questionId,
          'selected_text': answerText.trim(),
        });
      });
    } catch (e) {
      debugPrint('Error saving essay answer: $e');
    }
  }

  void _showQuestionNavigator() {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        child: Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Navigasi Soal',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: List.generate(_questions.length, (index) {
                  final question = _questions[index];
                  final hasAnswer = _answers.any((answer) => answer['question_id'] == question['id']);
                  final isCurrent = index == _currentQuestionIndex;

                  return InkWell(
                    onTap: () {
                      Navigator.pop(context);
                      _pageController.animateToPage(
                        index,
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                      );
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: isCurrent
                            ? AppTheme.primaryBlue
                            : hasAnswer
                                ? AppTheme.materialGreen
                                : Theme.of(context).scaffoldBackgroundColor,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isCurrent
                              ? AppTheme.primaryBlue
                              : hasAnswer
                                  ? AppTheme.materialGreen
                                  : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Center(
                        child: Text(
                          '${index + 1}',
                          style: TextStyle(
                            color: isCurrent || hasAnswer
                                ? AppTheme.pureWhite
                                : Theme.of(context).colorScheme.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Tutup'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showKeyboardShortcuts() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.keyboard, color: AppTheme.primaryBlue),
            const SizedBox(width: 8),
            const Text('Shortcut Keyboard'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Navigasi:', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            _buildShortcutItem('1-9', 'Pindah ke soal nomor'),
            _buildShortcutItem('← →', 'Soal sebelumnya/selanjutnya'),
            _buildShortcutItem('↑ ↓', 'Buka/tutup grid soal'),
            _buildShortcutItem('Enter/Space', 'Kumpulkan ujian (soal terakhir)'),
            const SizedBox(height: 16),
            const Text('Tips:', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('• Gunakan angka 1-9 untuk navigasi cepat'),
            const Text('• Tombol navigasi disabled saat loading'),
            const Text('• Auto-save setiap jawaban'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );
  }

  Widget _buildShortcutItem(String keys, String description) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.3)),
            ),
            child: Text(
              keys,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            description,
            style: const TextStyle(fontSize: 14),
          ),
        ],
      ),
    );
  }
}