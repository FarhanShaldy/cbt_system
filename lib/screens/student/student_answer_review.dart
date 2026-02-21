import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../services/exam_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/responsive_layout_wrapper.dart';

class StudentAnswerReviewScreen extends ConsumerStatefulWidget {
  final String resultId;

  const StudentAnswerReviewScreen({
    super.key,
    required this.resultId,
  });

  @override
  ConsumerState<StudentAnswerReviewScreen> createState() => _StudentAnswerReviewScreenState();
}

class _StudentAnswerReviewScreenState extends ConsumerState<StudentAnswerReviewScreen> {
  final PageController _pageController = PageController();

  Map<String, dynamic>? _result;
  Map<String, dynamic>? _examDetails;
  List<Map<String, dynamic>> _questions = [];
  List<Map<String, dynamic>> _studentAnswers = [];

  int _currentQuestionIndex = 0;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadReviewData();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _loadReviewData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      debugPrint('📊 Loading review data for resultId: ${widget.resultId}');

      // 1. Get result by ID
      final result = await ExamService.getExamResultById(widget.resultId);

      if (result == null) {
        throw Exception('Hasil ujian tidak ditemukan');
      }

      // 2. Check if review is available (after end_time OR exam is Inactive)
      final endTime = DateTime.parse(result['exams']['end_time']);
      final examStatus = result['exams']['status'] ?? 'Active';
      final now = DateTime.now();

      // Review available if: now >= end_time OR status is Inactive
      final isReviewAvailable = now.isAfter(endTime) || examStatus == 'Inactive';

      if (!isReviewAvailable) {
        throw Exception('Review tersedia setelah ujian berakhir');
      }

      debugPrint('✅ Result loaded: ${result['exams']['title']}');

      // 3. Get exam details with questions and options (includes is_correct)
      final examDetails = await ExamService.getExamDetails(result['exam_id'].toString());

      // 4. Get student answers
      final answers = await ExamService.getStudentAnswers(result['exam_id'].toString());
      debugPrint('📝 Loaded ${answers.length} student answers');

      setState(() {
        _result = result;
        _examDetails = examDetails;
        // Properly convert List<dynamic> to List<Map<String, dynamic>>
        _questions = (examDetails['questions'] as List)
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
        _studentAnswers = answers;
        _isLoading = false;
      });

      // Navigate to first question after widget tree is built
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _questions.isNotEmpty) {
          setState(() {
            _currentQuestionIndex = 0;
          });
        }
      });
    } catch (e) {
      debugPrint('❌ Error loading review data: $e');
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  // Get student's answer for specific question
  Map<String, dynamic>? _getStudentAnswer(String questionId) {
    try {
      return _studentAnswers.firstWhere(
        (answer) => answer['question_id'] == questionId,
      );
    } catch (e) {
      return null; // Question not answered
    }
  }

  // Check if option is correct
  bool _isOptionCorrect(Map<String, dynamic> option) {
    return option['is_correct'] == true;
  }

  // Check if student selected this option
  bool _isStudentSelectedOption(Map<String, dynamic> option, Map<String, dynamic>? studentAnswer) {
    if (studentAnswer == null) return false;
    return studentAnswer['selected_option_id'] == option['id'];
  }

  // Check if student answer is correct
  bool _isStudentAnswerCorrect(Map<String, dynamic>? studentAnswer, Map<String, dynamic> question) {
    if (studentAnswer == null) return false;

    // Handle Multiple Choice
    if (question['question_type'] == 'MultipleChoice') {
      final selectedOptionId = studentAnswer['selected_option_id'];
      final options = question['options'] as List;

      try {
        final selectedOption = options.firstWhere(
          (opt) => opt['id'] == selectedOptionId
        );
        return selectedOption['is_correct'] == true;
      } catch (e) {
        return false;
      }
    }
    
    // Handle Essay - check using keyword matching
    return _isEssayAnswerCorrect(studentAnswer, question);
  }

  // Check if essay answer is correct based on keywords
  bool _isEssayAnswerCorrect(Map<String, dynamic>? studentAnswer, Map<String, dynamic> question) {
    if (studentAnswer == null) return false;
    
    final studentText = (studentAnswer['answer_text'] as String? ?? '').toLowerCase();
    if (studentText.isEmpty) return false;
    
    // Parse keywords from options
    final keywords = <String>[];
    final options = question['options'] as List?;
    if (options != null) {
      for (final o in options) {
        final optionText = o['option_text'];
        if (optionText != null) {
          keywords.addAll(_parseKeywords(optionText));
        }
      }
    }
    
    if (keywords.isEmpty) return false;
    
    // Count matching keywords
    int matchCount = 0;
    for (final keyword in keywords) {
      if (studentText.contains(keyword.toLowerCase())) {
        matchCount++;
      }
    }
    
    // Need at least 50% to be correct
    final threshold = (keywords.length * 0.5).ceil();
    return matchCount >= threshold;
  }

  // Helper: Get indicator background color
  Color? _getIndicatorColor(bool isSelected, bool isCorrect, bool isStudentAnswerCorrect, bool wasAnswered) {
    if (!wasAnswered) return Colors.grey.shade300;

    if (isSelected) {
      return isStudentAnswerCorrect ? AppTheme.materialGreen : AppTheme.materialRed;
    } else if (isCorrect && !isStudentAnswerCorrect) {
      // Correct answer (student got it wrong) - highlight green
      return AppTheme.materialGreen;
    }

    return Colors.grey.shade300;
  }

  // Helper: Get indicator border color
  Color _getIndicatorBorderColor(bool isSelected, bool isCorrect, bool isStudentAnswerCorrect) {
    if (isSelected) {
      return Colors.white;
    } else if (isCorrect && !isStudentAnswerCorrect) {
      return Colors.white;
    }
    return Colors.grey.shade400;
  }

  // Helper: Get indicator text color
  Color _getIndicatorTextColor(bool isSelected, bool isCorrect, bool isStudentAnswerCorrect, bool wasAnswered) {
    if (!wasAnswered) return Colors.grey.shade600;

    if (isSelected) {
      return Colors.white;
    } else if (isCorrect && !isStudentAnswerCorrect) {
      return Colors.white;
    }
    return Colors.grey.shade600;
  }

  void _goToQuestion(int index) {
    if (index >= 0 && index < _questions.length) {
      _pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
      setState(() {
        _currentQuestionIndex = index;
      });
    }
  }

  void _finishReview() {
    // Navigate back to courses
    context.go('/student/courses');
  }

  // Helper function to parse JSON array option_text to list of keywords
  // Handles both JSON array format ["keyword1", "keyword2"] and plain text
  List<String> _parseKeywords(dynamic optionText) {
    if (optionText == null || optionText.toString().isEmpty) {
      return [];
    }
    
    final text = optionText.toString().trim();
    
    // Try to parse as JSON array
    try {
      final decoded = jsonDecode(text);
      if (decoded is List) {
        return decoded.map((e) => e.toString()).toList();
      }
    } catch (e) {
      // Not JSON, treat as single keyword
    }
    
    // If not JSON, return as single item list
    return [text];
  }

  @override
  Widget build(BuildContext context) {
    // Mobile layout
    final mobileLayout = Scaffold(
      appBar: AppBar(
        title: Text(_examDetails?['title'] ?? 'Review Jawaban'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => context.go('/student/courses'),
          tooltip: 'Tutup',
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.grid_view_outlined),
            onPressed: _showQuestionNavigator,
            tooltip: 'Navigasi Soal',
          ),
        ],
      ),
      body: _buildBody(),
    );

    // Web layout
    final webLayout = Scaffold(
      appBar: AppBar(
        title: Text(_examDetails?['title'] ?? 'Review Jawaban'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => context.go('/student/courses'),
          tooltip: 'Tutup',
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.grid_view_outlined),
            onPressed: _showQuestionNavigator,
            tooltip: 'Navigasi Soal',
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

    if (_questions.isEmpty) {
      return _buildEmptyState();
    }

    return Column(
      children: [
        // Progress bar
        _buildProgressBar(),

        // Questions
        Expanded(
          child: PageView.builder(
            controller: _pageController,
            onPageChanged: (index) {
              setState(() {
                _currentQuestionIndex = index;
              });
            },
            itemCount: _questions.length,
            itemBuilder: (context, index) {
              return _buildQuestionCard(_questions[index]);
            },
          ),
        ),

        // Navigation buttons
        _buildNavigationButtons(),
      ],
    );
  }

  Widget _buildProgressBar() {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Soal ${_currentQuestionIndex + 1} dari ${_questions.length}',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                LinearProgressIndicator(
                  value: (_currentQuestionIndex + 1) / _questions.length,
                  backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                  valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryBlue),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionCard(Map<String, dynamic> question) {
    final studentAnswer = _getStudentAnswer(question['id']);
    final questionType = question['question_type'] as String?;

    // Render essay question differently
    if (questionType == 'Essay') {
      return _buildEssayQuestionCard(question, studentAnswer);
    }

    final isAnswerCorrect = _isStudentAnswerCorrect(studentAnswer, question);
    // Properly convert List<dynamic> to List<Map<String, dynamic>>
    final options = (question['options'] as List)
        .map((item) => Map<String, dynamic>.from(item))
        .toList();

    return _buildMCQuestionCard(question, studentAnswer, isAnswerCorrect, options);
  }

  // Build Multiple Choice question card
  Widget _buildMCQuestionCard(Map<String, dynamic> question, Map<String, dynamic>? studentAnswer, bool isAnswerCorrect, List<Map<String, dynamic>> options) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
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
                  'Soal ${question['question_number']}',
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
            final isCorrect = _isOptionCorrect(option);
            final isSelected = _isStudentSelectedOption(option, studentAnswer);

            return _buildOptionCard(
              option: option,
              index: index,
              isSelected: isSelected,
              isCorrect: isCorrect,
              isStudentAnswerCorrect: isAnswerCorrect,
              wasAnswered: studentAnswer != null,
            );
          }).toList(),
        ],
      ),
    );
  }

  // Build Essay question card
  Widget _buildEssayQuestionCard(Map<String, dynamic> question, Map<String, dynamic>? studentAnswer) {
    final studentText = studentAnswer?['answer_text'] as String? ?? '';
    
    // Check if answer is correct
    final isCorrect = _isEssayAnswerCorrect(studentAnswer, question);
    final hasAnswer = studentText.isNotEmpty;
    
    // Parse keywords from options
    final keywords = <String>[];
    final options = question['options'] as List?;
    if (options != null) {
      for (final o in options) {
        final optionText = o['option_text'];
        if (optionText != null) {
          keywords.addAll(_parseKeywords(optionText));
        }
      }
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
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
                      'Soal ${question['question_number']}',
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

          // Student's answer - with green/red border based on correctness
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainer,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: hasAnswer
                    ? (isCorrect ? AppTheme.materialGreen : AppTheme.materialRed)
                    : Colors.grey.withValues(alpha: 0.3),
                width: hasAnswer ? 2 : 1,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Jawaban Siswa:',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        studentText.isNotEmpty ? studentText : 'Tidak dijawab',
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: studentText.isNotEmpty
                              ? Theme.of(context).colorScheme.onSurface
                              : Theme.of(context).colorScheme.onSurfaceVariant,
                          fontStyle: studentText.isNotEmpty ? FontStyle.normal : FontStyle.italic,
                        ),
                      ),
                    ],
                  ),
                ),
                if (hasAnswer)
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Icon(
                      isCorrect ? Icons.check_circle : Icons.cancel,
                      color: isCorrect ? AppTheme.materialGreen : AppTheme.materialRed,
                      size: 28,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Keywords / Expected answer - ONLY show if wrong
          if (!isCorrect && keywords.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.blue.withValues(alpha: 0.2),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Kata Kunci Jawaban (diharapkan):',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: Colors.blue[700],
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: keywords.map((keyword) {
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.blue.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          keyword,
                          style: TextStyle(
                            color: Colors.blue[700],
                            fontSize: 14,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Catatan: Jawaban essay dinilai berdasarkan kecocokan kata kunci (50% threshold).',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildOptionCard({
    required Map<String, dynamic> option,
    required int index,
    required bool isSelected,
    required bool isCorrect,
    required bool isStudentAnswerCorrect,
    required bool wasAnswered,
  }) {
    // Determine card color
    Color? borderColor;
    Color? backgroundColor;
    IconData? trailingIcon;
    Color? iconColor;

    if (!wasAnswered) {
      // Not answered - neutral
      borderColor = Colors.grey.shade300;
      backgroundColor = null;
    } else if (isSelected) {
      if (isStudentAnswerCorrect) {
        // Student answered correctly - GREEN with CHECK
        borderColor = AppTheme.materialGreen;
        backgroundColor = AppTheme.materialGreen.withValues(alpha: 0.1);
        trailingIcon = Icons.check_circle;
        iconColor = AppTheme.materialGreen;
      } else {
        // Student answered WRONG - RED with X icon
        borderColor = AppTheme.materialRed;
        backgroundColor = AppTheme.materialRed.withValues(alpha: 0.1);
        trailingIcon = Icons.cancel;
        iconColor = AppTheme.materialRed;
      }
    } else if (isCorrect && !isStudentAnswerCorrect) {
      // Show CORRECT answer (student got it wrong) - GREEN WITHOUT CHECK
      borderColor = AppTheme.materialGreen;
      backgroundColor = AppTheme.materialGreen.withValues(alpha: 0.15);
      // NO trailingIcon - just green highlight to show correct answer
    }

    return Container(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      decoration: BoxDecoration(
        color: backgroundColor,
        border: Border.all(
          color: borderColor ?? Theme.of(context).colorScheme.outlineVariant,
          width: isSelected ? 2 : 1,
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      ),
      child: Row(
        children: [
          // Option indicator
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _getIndicatorColor(isSelected, isCorrect, isStudentAnswerCorrect, wasAnswered),
              border: Border.all(
                color: _getIndicatorBorderColor(isSelected, isCorrect, isStudentAnswerCorrect),
                width: 2,
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              String.fromCharCode(65 + index), // A, B, C, D...
              style: TextStyle(
                color: _getIndicatorTextColor(isSelected, isCorrect, isStudentAnswerCorrect, wasAnswered),
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(width: AppTheme.spacingMd),

          // Option text
          Expanded(
            child: Text(
              option['option_text'] ?? '',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),

          // Status icon
          if (trailingIcon != null)
            Icon(
              trailingIcon,
              color: iconColor,
              size: 24,
            ),
        ],
      ),
    );
  }

  Widget _buildNavigationButtons() {
    final isLastQuestion = _currentQuestionIndex == _questions.length - 1;

    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          top: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
      ),
      child: SafeArea(
        child: Row(
          children: [
            // Previous button
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _currentQuestionIndex > 0
                    ? () => _goToQuestion(_currentQuestionIndex - 1)
                    : null,
                icon: const Icon(Icons.navigate_before),
                label: const Text('Sebelumnya'),
                style: ElevatedButton.styleFrom(
                  disabledForegroundColor: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.38),
                ),
              ),
            ),
            const SizedBox(width: AppTheme.spacingMd),

            // Next/Finish button
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () {
                  if (isLastQuestion) {
                    _finishReview();
                  } else {
                    _goToQuestion(_currentQuestionIndex + 1);
                  }
                },
                icon: Icon(isLastQuestion ? Icons.check_circle : Icons.navigate_next),
                label: Text(isLastQuestion ? 'Selesai' : 'Selanjutnya'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: isLastQuestion
                      ? AppTheme.materialGreen
                      : AppTheme.primaryBlue,
                  foregroundColor: AppTheme.pureWhite,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showQuestionNavigator() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Navigasi Soal'),
        content: SizedBox(
          width: double.maxFinite,
          child: GridView.builder(
            shrinkWrap: true,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 5,
              childAspectRatio: 1,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
            ),
            itemCount: _questions.length,
            itemBuilder: (context, index) {
              final studentAnswer = _getStudentAnswer(_questions[index]['id']);
              final isCorrect = _isStudentAnswerCorrect(studentAnswer, _questions[index]);
              final wasAnswered = studentAnswer != null;

              Color backgroundColor;
              if (!wasAnswered) {
                backgroundColor = Colors.grey.shade300;
              } else if (isCorrect) {
                backgroundColor = AppTheme.materialGreen;
              } else {
                backgroundColor = AppTheme.materialRed;
              }

              return InkWell(
                onTap: () {
                  Navigator.pop(context);
                  _goToQuestion(index);
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: backgroundColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '${index + 1}',
                    style: TextStyle(
                      color: wasAnswered ? Colors.white : Colors.grey.shade600,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
        ],
      ),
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
              onPressed: () => context.go('/student/courses'),
              icon: const Icon(Icons.home),
              label: const Text('Kembali ke Mata Pelajaran'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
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
              'Tidak Ada Soal',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppTheme.spacingSm),
            Text(
              'Soal ujian tidak tersedia.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
              ),
            ),
            const SizedBox(height: AppTheme.spacingLg),
            ElevatedButton.icon(
              onPressed: () => context.go('/student/courses'),
              icon: const Icon(Icons.home),
              label: const Text('Kembali ke Mata Pelajaran'),
            ),
          ],
        ),
      ),
    );
  }
}
