import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../theme/app_theme.dart';
import 'package:postgrest/postgrest.dart';

class AdminQuestionBankScreen extends ConsumerStatefulWidget {
  const AdminQuestionBankScreen({super.key});

  @override
  ConsumerState<AdminQuestionBankScreen> createState() => _AdminQuestionBankScreenState();
}

class _AdminQuestionBankScreenState extends ConsumerState<AdminQuestionBankScreen> {
  final TextEditingController _searchController = TextEditingController();

  // Data holders
  List<Map<String, dynamic>> _questions = [];
  List<Map<String, dynamic>> _subjects = [];
  List<Map<String, dynamic>> _examTypes = [];

  // Filter state
  String _selectedSubject = 'Semua';
  String _selectedExamType = 'Semua';

  // UI state
  bool _isLoading = true;
  String? _errorMessage;

  // Track expanded exam cards for curtain effect
  Set<String> _expandedExams = {};

  @override
  void initState() {
    super.initState();
    _loadInitialData();
    _searchController.addListener(_filterQuestions);
  }

  @override
  void dispose() {
    _searchController.removeListener(_filterQuestions);
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      debugPrint('📚 [ADMIN_QUESTION_BANK] Loading initial data...');

      // Load subjects
      final subjectsResponse = await Supabase.instance.client
          .from('subjects')
          .select('id, name')
          .order('name');

      // Load exam types
      final examTypesResponse = await Supabase.instance.client
          .from('exam_types')
          .select('id, name')
          .order('name');

      // Load questions
      await _loadQuestions();

      setState(() {
        _subjects = List<Map<String, dynamic>>.from(subjectsResponse);
        _examTypes = List<Map<String, dynamic>>.from(examTypesResponse);
        _isLoading = false;
      });

      debugPrint('✅ [ADMIN_QUESTION_BANK] Data loaded successfully');
      debugPrint('   Subjects: ${_subjects.length}');
      debugPrint('   Exam Types: ${_examTypes.length}');
      debugPrint('   Questions: ${_questions.length}');
    } catch (e) {
      debugPrint('❌ [ADMIN_QUESTION_BANK] Error loading data: $e');
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _loadQuestions() async {
    try {
      debugPrint('🔍 [ADMIN_QUESTION_BANK] Loading questions with filters...');
      debugPrint('   Subject: $_selectedSubject');
      debugPrint('   Exam Type: $_selectedExamType');

      // Start with base query through exams table to get subjects and exam_types
      var queryBuilder = Supabase.instance.client
          .from('exams')
          .select('''
            id,
            title,
            subjects!inner(name),
            exam_types!inner(name)
          ''');

      // Apply subject filter
      if (_selectedSubject != 'Semua') {
        final selectedSubject = _subjects.firstWhere(
          (subject) => subject['name'] == _selectedSubject,
          orElse: () => {'id': null},
        );
        if (selectedSubject['id'] != null) {
          queryBuilder = queryBuilder.eq('subjects.id', selectedSubject['id']);
        }
      }

      // Apply exam type filter
      if (_selectedExamType != 'Semua') {
        final selectedExamType = _examTypes.firstWhere(
          (type) => type['name'] == _selectedExamType,
          orElse: () => {'id': null},
        );
        if (selectedExamType['id'] != null) {
          queryBuilder = queryBuilder.eq('exam_types.id', selectedExamType['id']);
        }
      }

      // Get filtered exams first
      final examsResponse = await queryBuilder;
      debugPrint('Found ${examsResponse.length} matching exams');

      // Now get questions for these exams with proper UUID handling
      if (examsResponse.isNotEmpty) {
        // Build OR conditions for each exam UUID
        List<String> orConditions = [];
        for (var exam in examsResponse) {
          orConditions.add('exam_id.eq.${exam['id']}');
        }

        final questionsResponse = await Supabase.instance.client
            .from('questions')
            .select('''
              *,
              options(id, option_text, is_correct, option_letter),
              exams!inner(title, subjects!inner(name), exam_types!inner(name))
            ''')
            .or(orConditions.join(','))
            .order('created_at', ascending: false);

        setState(() {
          _questions = List<Map<String, dynamic>>.from(questionsResponse);
        });

        debugPrint('✅ [ADMIN_QUESTION_BANK] Questions loaded: ${_questions.length}');
      } else {
        setState(() {
          _questions = [];
        });
      }
    } catch (e) {
      debugPrint('❌ [ADMIN_QUESTION_BANK] Error loading questions: $e');
      if (mounted) {
        setState(() {
          _errorMessage = 'Gagal memuat soal: ${e.toString()}';
        });
      }
    }
  }

  // Group questions by exam
  Map<String, List<Map<String, dynamic>>> _groupQuestionsByExam() {
    Map<String, List<Map<String, dynamic>>> grouped = {};

    for (var question in _questions) {
      final examData = question['exams'];
      if (examData != null) {
        final examTitle = examData['title'] ?? 'Unknown Exam';
        final examKey = '${examData['id']}_$examTitle';

        if (!grouped.containsKey(examKey)) {
          grouped[examKey] = [];
        }
        grouped[examKey]!.add(question);
      }
    }

    return grouped;
  }

  // Toggle exam expansion
  void _toggleExamExpansion(String examKey) {
    setState(() {
      if (_expandedExams.contains(examKey)) {
        _expandedExams.remove(examKey);
      } else {
        _expandedExams.add(examKey);
      }
    });
  }

  void _filterQuestions() {
    String query = _searchController.text.toLowerCase();

    if (mounted) {
      setState(() {
        if (query.isEmpty) {
          _loadQuestions(); // Reload with current filters
        } else {
          // Apply search filter to loaded questions
          _questions = _questions.where((question) {
            final questionText = question['question_text']?.toString().toLowerCase() ?? '';
            return questionText.contains(query);
          }).toList();
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bank Soal Admin'),
        leading: MediaQuery.of(context).size.width < 768
            ? IconButton(
                onPressed: () => context.go('/admin/dashboard'),
                icon: const Icon(Icons.arrow_back),
                tooltip: 'Kembali',
              )
            : null,
        actions: [
          IconButton(
            onPressed: () {
              // TODO: Add question
              _showAddQuestionDialog();
            },
            icon: const Icon(Icons.add),
            tooltip: 'Tambah Soal',
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(Colors.blue),
        ),
      );
    }

    if (_errorMessage != null) {
      return _buildErrorState();
    }

    return Column(
      children: [
        // Search and Filter Section
        _buildSearchAndFilterSection(),
        // Questions List
        Expanded(
          child: _questions.isEmpty
              ? _buildEmptyState()
              : _buildQuestionsList(),
        ),
      ],
    );
  }

  Widget _buildSearchAndFilterSection() {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      decoration: BoxDecoration(
        color: AppTheme.pureWhite,
        boxShadow: [
          BoxShadow(
            color: AppTheme.grey500.withValues(alpha: 0.1),
            spreadRadius: 1,
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Search box
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Cari soal berdasarkan konten...',
              hintStyle: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
              prefixIcon: Icon(Icons.search, color: Theme.of(context).colorScheme.primary),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                      },
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Theme.of(context).colorScheme.outline),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Theme.of(context).colorScheme.primary),
              ),
              filled: true,
              fillColor: Theme.of(context).colorScheme.surface,
            ),
          ),
          const SizedBox(height: 16),

          // Filter chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                // Subject filter
                Container(
                  padding: const EdgeInsets.only(right: 12),
                  child: FilterChip(
                    label: Text('Mata Pelajaran: $_selectedSubject'),
                    selected: true,
                    onSelected: (_) => _showSubjectFilterDialog(),
                    backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                    selectedColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.2),
                    checkmarkColor: Theme.of(context).colorScheme.primary,
                  ),
                ),

                // Exam type filter
                Container(
                  padding: const EdgeInsets.only(right: 12),
                  child: FilterChip(
                    label: Text('Jenis Ujian: $_selectedExamType'),
                    selected: true,
                    onSelected: (_) => _showExamTypeFilterDialog(),
                    backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                    selectedColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.2),
                    checkmarkColor: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionsList() {
    final groupedQuestions = _groupQuestionsByExam();

    if (groupedQuestions.isEmpty) {
      return _buildEmptyState();
    }

    return ListView.builder(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      itemCount: groupedQuestions.length,
      itemBuilder: (context, index) {
        final examKey = groupedQuestions.keys.elementAt(index);
        final questions = groupedQuestions[examKey]!;
        final examData = questions.first['exams'];
        final examTitle = examData?['title'] ?? 'Unknown Exam';
        final isExpanded = _expandedExams.contains(examKey);

        return _buildExamCard(examKey, examTitle, questions, isExpanded, examData);
      },
    );
  }

  Widget _buildExamCard(String examKey, String examTitle, List<Map<String, dynamic>> questions, bool isExpanded, Map<String, dynamic>? examData) {
    final subjectName = examData?['subjects']?['name'] ?? 'Unknown Subject';
    final examTypeName = examData?['exam_types']?['name'] ?? 'Unknown Type';

    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Column(
        children: [
          // Exam Header Card (Always Visible)
          InkWell(
            onTap: () => _toggleExamExpansion(examKey),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            child: Container(
              padding: const EdgeInsets.all(AppTheme.spacingLg),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
              ),
              child: Row(
                children: [
                  // Icon
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.quiz,
                      color: Theme.of(context).colorScheme.primary,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 16),

                  // Exam Info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          examTitle,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                subjectName,
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: Theme.of(context).colorScheme.primary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                examTypeName,
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${questions.length} soal',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Expand/Collapse Icon
                  AnimatedRotation(
                    turns: isExpanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      Icons.expand_more,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      size: 24,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Questions Section
          if (isExpanded)
            Container(
              padding: const EdgeInsets.all(AppTheme.spacingLg),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                border: Border(
                  top: BorderSide(color: Theme.of(context).colorScheme.outline, width: 1),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Divider
                  Container(
                    height: 1,
                    color: Theme.of(context).colorScheme.outline,
                    margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
                  ),

                  // Questions List
                  ...questions.asMap().entries.map((entry) {
                    final questionIndex = entry.key;
                    final question = entry.value;
                    return _buildQuestionInCard(question, questionIndex + 1);
                  }).toList(),
                ],
              ),
            ),
        ],
      ),
    );
  }

  
  Widget _buildQuestionInCard(Map<String, dynamic> question, int questionNumber) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Theme.of(context).colorScheme.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Question Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '$questionNumber',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Soal $questionNumber',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ),
              // Action buttons
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit, size: 18),
                    onPressed: () {
                      // TODO: Edit question
                    },
                    tooltip: 'Edit Soal',
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete, size: 18),
                    color: Theme.of(context).colorScheme.error,
                    onPressed: () {
                      // TODO: Delete question
                    },
                    tooltip: 'Hapus Soal',
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Question Text
          Text(
            question['question_text'] ?? 'No question text',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
              height: 1.5,
            ),
          ),

          // Options preview
          if (question['options'] != null)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 12),
                ...question['options'].map<Widget>((option) {
                  return Padding(
                    padding: const EdgeInsets.only(left: 8, bottom: 6),
                    child: Row(
                      children: [
                        Icon(
                          option['is_correct'] == true
                              ? Icons.check_circle
                              : Icons.radio_button_unchecked,
                          size: 16,
                          color: option['is_correct'] == true
                              ? AppTheme.materialGreen
                              : Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${option['option_letter']}. ${option['option_text'] ?? ''}',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildQuestionCard(Map<String, dynamic> question, int index) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Question header
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Soal ${index + 1}',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                // Action buttons
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit, size: 18),
                      onPressed: () {
                        // TODO: Edit question
                      },
                      tooltip: 'Edit Soal',
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, size: 18),
                      color: Theme.of(context).colorScheme.error,
                      onPressed: () {
                        // TODO: Delete question
                      },
                      tooltip: 'Hapus Soal',
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spacingSm),

            // Question text
            Text(
              question['question_text'] ?? 'No question text',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: AppTheme.spacingMd),

            // Options preview
            if (question['options'] != null)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pilihan Jawaban:',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...(question['options'] as List).map((option) {
                    return Padding(
                      padding: const EdgeInsets.only(left: 8, bottom: 4),
                      child: Row(
                        children: [
                          Icon(
                            option['is_correct'] == true
                                ? Icons.check_circle
                                : Icons.radio_button_unchecked,
                            size: 16,
                            color: option['is_correct'] == true
                                ? AppTheme.materialGreen
                                : AppTheme.grey500,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${option['option_letter'] ?? ''}. ${option['option_text'] ?? ''}',
                              style: const TextStyle(fontSize: 14),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    bool isFiltered = _selectedSubject != 'Semua' ||
                       _selectedExamType != 'Semua' ||
                       _searchController.text.isNotEmpty;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isFiltered ? Icons.search_off : Icons.quiz_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
            ),
            const SizedBox(height: AppTheme.spacingMd),
            Text(
              isFiltered ? 'Tidak Ada Soal yang Cocok' : 'Belum Ada Soal',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: AppTheme.spacingSm),
            Text(
              isFiltered
                  ? 'Coba ubah filter atau kata kunci pencarian'
                  : 'Tambahkan soal untuk mata pelajaran dan jenis ujian',
              style: TextStyle(
                fontSize: 14,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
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
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: AppTheme.spacingMd),
            Text(
              'Terjadi Kesalahan',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: AppTheme.spacingSm),
            Text(
              _errorMessage!,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTheme.spacingLg),
            ElevatedButton.icon(
              onPressed: _loadInitialData,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  // Filter dialogs
  void _showSubjectFilterDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Pilih Mata Pelajaran'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView(
            shrinkWrap: true,
            children: [
              ListTile(
                title: const Text('Semua'),
                trailing: _selectedSubject == 'Semua'
                    ? Icon(Icons.check, color: Theme.of(context).colorScheme.primary)
                    : null,
                onTap: () {
                  if (mounted) {
                    setState(() {
                      _selectedSubject = 'Semua';
                    });
                  }
                  Navigator.pop(context);
                  _loadQuestions();
                },
              ),
              ..._subjects.map((subject) => ListTile(
                title: Text(subject['name'] ?? 'No Name'),
                trailing: _selectedSubject == subject['name']
                    ? Icon(Icons.check, color: Theme.of(context).colorScheme.primary)
                    : null,
                onTap: () {
                  if (mounted) {
                    setState(() {
                      _selectedSubject = subject['name'] ?? 'Semua';
                    });
                  }
                  Navigator.pop(context);
                  _loadQuestions();
                },
              )),
            ],
          ),
        ),
      ),
    );
  }

  void _showExamTypeFilterDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Pilih Jenis Ujian'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView(
            shrinkWrap: true,
            children: [
              ListTile(
                title: const Text('Semua'),
                trailing: _selectedExamType == 'Semua'
                    ? Icon(Icons.check, color: Theme.of(context).colorScheme.primary)
                    : null,
                onTap: () {
                  if (mounted) {
                    setState(() {
                      _selectedExamType = 'Semua';
                    });
                  }
                  Navigator.pop(context);
                  _loadQuestions();
                },
              ),
              ..._examTypes.map((examType) => ListTile(
                title: Text(examType['name'] ?? 'Unknown'),
                trailing: _selectedExamType == examType['name']
                    ? Icon(Icons.check, color: Theme.of(context).colorScheme.primary)
                    : null,
                onTap: () {
                  if (mounted) {
                    setState(() {
                      _selectedExamType = examType['name'] ?? 'Semua';
                    });
                  }
                  Navigator.pop(context);
                  _loadQuestions();
                },
              )),
            ],
          ),
        ),
      ),
    );
  }

  
  void _showAddQuestionDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Fitur Akan Segera Hadir'),
        content: const Text('Fitur tambah soal akan segera tersedia'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}