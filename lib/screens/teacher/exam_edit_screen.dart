import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:async';
import '../../theme/app_theme.dart';
import '../../widgets/responsive_layout_wrapper.dart';
import '../../providers/notification_provider.dart';

class TeacherExamEditScreen extends ConsumerStatefulWidget {
  final String examId;

  const TeacherExamEditScreen({super.key, required this.examId});

  @override
  ConsumerState<TeacherExamEditScreen> createState() => _TeacherExamEditScreenState();
}

class _TeacherExamEditScreenState extends ConsumerState<TeacherExamEditScreen> {
  static final SupabaseClient _supabase = Supabase.instance.client;
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _durationController = TextEditingController();

  Map<String, dynamic>? _exam;
  List<Map<String, dynamic>> _subjects = [];
  List<Map<String, dynamic>> _classes = [];
  List<Map<String, dynamic>> _examTypes = [];
  
  // Separate question lists for MC and Essay
  List<Map<String, dynamic>> _mcQuestions = [];
  List<Map<String, dynamic>> _essayQuestions = [];
  
  // Exam type: 'multiple_choice', 'essay', 'campuran'
  String _examType = 'multiple_choice';

  // Helper getter for backward compatibility
  List<Map<String, dynamic>> get _questions {
    if (_examType == 'essay') {
      return _essayQuestions;
    } else if (_examType == 'campuran') {
      return [..._mcQuestions, ..._essayQuestions];
    }
    return _mcQuestions;
  }

  String? _selectedSubjectId;
  String? _selectedClassId;
  String? _selectedExamTypeId;
  String _selectedStatus = 'Draft';
  DateTime? _startTime;
  DateTime? _endTime;
  bool _randomizeQuestions = false;
  bool _showResultsImmediately = true;
  int _mcWeight = 50;  // Default 50%, essay will be 100 - mcWeight

  bool _isLoading = true;
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    debugPrint('✏️ [EXAM_EDIT] Initializing edit screen for examId: ${widget.examId}');
    super.initState();
    _loadInitialData();
  }

  @override
  void dispose() {
    debugPrint('✏️ [EXAM_EDIT] Disposing controllers');
    _titleController.dispose();
    _descriptionController.dispose();
    _durationController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    try {
      debugPrint('✏️ [EXAM_EDIT] Loading initial data...');

      setState(() {
        _isLoading = true;
        _error = null;
      });

      // Load exam data
      debugPrint('✏️ [EXAM_EDIT] Loading exam data...');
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
            subject_id,
            class_id,
            exam_type_id,
            created_at,
            mc_weight,
            subjects(name),
            classes(name, grade_level),
            exam_types(name, duration_minutes)
          ''')
          .eq('id', widget.examId)
          .single();
      debugPrint('✅ [EXAM_EDIT] Exam loaded: ${examResponse['title']}');

      // Load dropdown data
      debugPrint('✏️ [EXAM_EDIT] Loading dropdown data...');
      final subjectsResponse = await _supabase
          .from('subjects')
          .select('id, name')
          .order('name');
      debugPrint('✅ [EXAM_EDIT] Subjects loaded: ${subjectsResponse.length}');

      final classesResponse = await _supabase
          .from('classes')
          .select('id, name, grade_level')
          .order('grade_level, name');
      debugPrint('✅ [EXAM_EDIT] Classes loaded: ${classesResponse.length}');

      final examTypesResponse = await _supabase
          .from('exam_types')
          .select('id, name, duration_minutes')
          .order('name');
      debugPrint('✅ [EXAM_EDIT] Exam types loaded: ${examTypesResponse.length}');

      // Load questions for this exam
      debugPrint('✏️ [EXAM_EDIT] Loading questions...');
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
      debugPrint('✅ [EXAM_EDIT] Questions loaded: ${questionsResponse.length}');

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

      // Determine exam type based on questions
      String examType = 'multiple_choice';
      if (mcQuestions.isNotEmpty && essayQuestions.isNotEmpty) {
        examType = 'campuran';
      } else if (essayQuestions.isNotEmpty) {
        examType = 'essay';
      }

      setState(() {
        _exam = examResponse;
        _subjects = List<Map<String, dynamic>>.from(subjectsResponse);
        _classes = List<Map<String, dynamic>>.from(classesResponse);
        _examTypes = List<Map<String, dynamic>>.from(examTypesResponse);
        _mcQuestions = List<Map<String, dynamic>>.from(mcQuestions);
        _essayQuestions = List<Map<String, dynamic>>.from(essayQuestions);
        _examType = examType;

        // Set form values
        debugPrint('✏️ [EXAM_EDIT] Setting form values...');
        _titleController.text = examResponse['title'] ?? '';
        _descriptionController.text = examResponse['description'] ?? '';
        _durationController.text = examResponse['exam_types']['duration_minutes']?.toString() ?? '60';
        _selectedSubjectId = examResponse['subject_id'];
        _selectedClassId = examResponse['class_id'];
        _selectedExamTypeId = examResponse['exam_type_id'];
        _selectedStatus = examResponse['status'] ?? 'Draft';
        _startTime = DateTime.parse(examResponse['start_time']);
        _endTime = DateTime.parse(examResponse['end_time']);
        _randomizeQuestions = examResponse['randomize_questions'] ?? false;
        _showResultsImmediately = examResponse['show_results_immediately'] ?? true;
        _mcWeight = examResponse['mc_weight'] ?? 50;
        debugPrint('✅ [EXAM_EDIT] Form values set successfully');

        _isLoading = false;
      });
      debugPrint('✅ [EXAM_EDIT] All data loaded and UI updated');
    } catch (e) {
      debugPrint('❌ [EXAM_EDIT] Error loading initial data: $e');
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _saveExam() async {
    debugPrint('💾 [EXAM_EDIT] Save exam triggered');

    if (!_formKey.currentState!.validate()) {
      debugPrint('❌ [EXAM_EDIT] Form validation failed');
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      debugPrint('💾 [EXAM_EDIT] Preparing exam data...');
      final examData = {
        'title': _titleController.text.trim(),
        'description': _descriptionController.text.trim(),
        'subject_id': _selectedSubjectId,
        'class_id': _selectedClassId,
        'exam_type_id': _selectedExamTypeId,
        'start_time': _startTime!.toIso8601String(),
        'end_time': _endTime!.toIso8601String(),
        'status': _selectedStatus,
        'randomize_questions': _randomizeQuestions,
        'show_results_immediately': _showResultsImmediately,
        // Auto-calculate mc_weight based on question types
        'mc_weight': _mcQuestions.isNotEmpty && _essayQuestions.isEmpty
            ? 100  // Only MC -> 100%
            : _mcQuestions.isEmpty && _essayQuestions.isNotEmpty
                ? 0   // Only Essay -> 0%
                : _mcQuestions.isEmpty && _essayQuestions.isEmpty
                    ? 50  // No questions -> default 50%
                    : _mcWeight,  // Both have questions -> use user input
        'updated_at': DateTime.now().toIso8601String(),
      };

      debugPrint('💾 [EXAM_EDIT] Updating exam in database...');
      await _supabase
          .from('exams')
          .update(examData)
          .eq('id', widget.examId);
      debugPrint('✅ [EXAM_EDIT] Exam updated successfully');

      // Update questions
      debugPrint('💾 [EXAM_EDIT] Updating questions...');
      await _updateQuestions();
      debugPrint('✅ [EXAM_EDIT] Questions updated successfully');

      if (mounted) {
        debugPrint('✅ [EXAM_EDIT] Showing success message...');
        ref.read(notificationProvider.notifier).showSuccess('Ujian berhasil diperbarui!');
        debugPrint('✅ [EXAM_EDIT] Navigating to exam detail...');
        context.go('/teacher/exams/${widget.examId}');
      }
    } catch (e) {
      debugPrint('❌ [EXAM_EDIT] Error saving exam: $e');
      if (mounted) {
        ref.read(notificationProvider.notifier).showError('Gagal memperbarui ujian: ${e.toString()}');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
        debugPrint('✅ [EXAM_EDIT] Save process completed');
      }
    }
  }

  Future<void> _updateQuestions() async {
    debugPrint('🔄 [EXAM_EDIT] Updating questions...');

    // Get existing questions from DB to compare
    final existingQuestions = await _supabase
        .from('questions')
        .select('id, question_number, question_type')
        .eq('exam_id', widget.examId);
    
    // Get current question IDs from both lists
    final currentMcIds = _mcQuestions.where((q) => q['id'] != null).map((q) => q['id'] as String).toSet();
    final currentEssayIds = _essayQuestions.where((q) => q['id'] != null).map((q) => q['id'] as String).toSet();
    final currentQuestionIds = {...currentMcIds, ...currentEssayIds};
    
    // Find questions to delete (exist in DB but not in current list)
    final existingQuestionIds = existingQuestions.map((q) => q['id'] as String).toSet();
    final questionsToDelete = existingQuestionIds.difference(currentQuestionIds);
    
    debugPrint('🗑️ [EXAM_EDIT] Questions to delete: ${questionsToDelete.length}');
    for (final questionId in questionsToDelete) {
      // Delete options only - keep student_answers!
      await _supabase.from('options').delete().eq('question_id', questionId);
      // Don't delete questions that have student answers!
      // Instead, just set exam_id to null
      await _supabase.from('questions').update({'exam_id': null}).eq('id', questionId);
    }
    
    debugPrint('✅ [EXAM_EDIT] Processed deleted questions');

    // Get the max question_number from existing questions in database
    // This ensures new questions get unique numbers even if essay questions exist
    final existingMaxNumber = existingQuestions.isEmpty 
        ? 0 
        : existingQuestions
            .map((q) => q['question_number'] as int? ?? 0)
            .reduce((a, b) => a > b ? a : b);
    debugPrint('📊 [EXAM_EDIT] Max question_number in DB: $existingMaxNumber');
    
    // Process MC Questions (start after existing questions)
    await _processQuestionList(_mcQuestions, 'MultipleChoice', startNumber: existingMaxNumber + 1);
    
    // Process Essay Questions (start after MC questions)
    final startNumber = existingMaxNumber + 1 + _mcQuestions.length;
    await _processQuestionList(_essayQuestions, 'Essay', startNumber: startNumber);
    
  }

  Future<void> _processQuestionList(List<Map<String, dynamic>> questions, String questionType, {int startNumber = 1}) async {
    if (questions.isEmpty) return;
    
    debugPrint('➕ [EXAM_EDIT] Processing ${questions.length} $questionType questions...');
    for (int i = 0; i < questions.length; i++) {
      final question = questions[i];

      if (question['id'] != null) {
        // UPDATE existing question - but NOT exam_id and question_number to avoid duplicate key error
        // Update the content fields
        await _supabase.from('questions').update({
          'question_text': question['question_text'],
          'question_type': question['question_type'],
          'points': question['points'],
        }).eq('id', question['id']);
        
        // Also update options if they exist in the question data
        final options = question['options'] as List?;
        if (options != null && options.isNotEmpty) {
          // Delete old options and re-insert updated ones
          await _supabase.from('options').delete().eq('question_id', question['id']);
          for (final option in options) {
            await _supabase.from('options').insert({
              'question_id': question['id'],
              'option_text': option['option_text'],
              'is_correct': option['is_correct'],
            });
          }
          debugPrint('  ✏️ Updated $questionType question ${i + 1} (ID: ${question['id']}) - options updated');
        } else {
          debugPrint('  ✏️ Updated $questionType question ${i + 1} (ID: ${question['id']}) - no options to update');
        }
      } else {
        // INSERT new question with options
        final questionData = {
          'exam_id': widget.examId,
          'question_text': question['question_text'],
          'question_type': question['question_type'],
          'points': question['points'],
          'question_number': startNumber + i,
        };
        final createdQuestion = await _supabase
            .from('questions')
            .insert(questionData)
            .select()
            .single();
        
        // Insert options for new question
        final options = question['options'] as List? ?? [];
        debugPrint('  ➕ Created new $questionType question ${i + 1} with ${options.length} options');
        for (final option in options) {
          final optionData = {
            'question_id': createdQuestion['id'],
            'option_text': option['option_text'],
            'is_correct': option['is_correct'],
          };
          await _supabase.from('options').insert(optionData);
        }
      }
    }
  }

  // Handler methods untuk MC questions
  void _addMCQuestion() {
    showDialog(
      context: context,
      builder: (context) => _buildQuestionDialog(),
    );
  }
  void _editMCQuestion(int index) {
    showDialog(
      context: context,
      builder: (context) => _buildEditQuestionDialog(index),
    );
  }
  void _deleteMCQuestion(int index) { 
    setState(() { 
      _mcQuestions.removeAt(index); 
    }); 
  }

  // Handler methods untuk Essay questions
  void _addEssayQuestion() {
    showDialog(
      context: context,
      builder: (context) => _buildEssayQuestionDialog(),
    );
  }
  void _editEssayQuestion(int index) {
    showDialog(
      context: context,
      builder: (context) => _buildEditEssayQuestionDialog(index),
    );
  }
  void _deleteEssayQuestion(int index) { 
    setState(() { 
      _essayQuestions.removeAt(index); 
    }); 
  }

  // Widget: Section untuk Pilihan Ganda
  Widget _buildMCSection() {
    return _buildQuestionListSection(
      'Soal Pilihan Ganda',
      _mcQuestions,
      Icons.radio_button_checked,
      _addMCQuestion,
      _editMCQuestion,
      _deleteMCQuestion,
    );
  }

  // Widget: Section untuk Essay
  Widget _buildEssaySection() {
    return _buildQuestionListSection(
      'Soal Essay',
      _essayQuestions,
      Icons.edit_note,
      _addEssayQuestion,
      _editEssayQuestion,
      _deleteEssayQuestion,
    );
  }

  // Widget: Section untuk Campuran
  Widget _buildCampuranSection() {
    // Calculate if weight input should be shown (only when both have questions)
    final bool showWeightInput = _mcQuestions.isNotEmpty && _essayQuestions.isNotEmpty;
    
    return Column(
      children: [
        // MC Section with weight
        _buildQuestionListSection(
          'Soal Pilihan Ganda',
          _mcQuestions,
          Icons.radio_button_checked,
          _addMCQuestion,
          _editMCQuestion,
          _deleteMCQuestion,
          showWeight: true,
          weightValue: _mcWeight,
          onWeightChanged: (value) {
            setState(() {
              _mcWeight = value;
            });
          },
        ),
        const SizedBox(height: AppTheme.spacingLg),
        // Essay Section with weight (auto-calculated) - uses key to force rebuild
        _buildQuestionListSection(
          'Soal Essay',
          _essayQuestions,
          Icons.edit_note,
          _addEssayQuestion,
          _editEssayQuestion,
          _deleteEssayQuestion,
          showWeight: true,
          weightValue: 100 - _mcWeight,
          isReadOnly: true,
          sectionKey: ValueKey('essay_weight_$_mcWeight'),
        ),
      ],
    );
  }

  // Widget: Generic question list section
  Widget _buildQuestionListSection(
    String title,
    List<Map<String, dynamic>> questions,
    IconData icon,
    VoidCallback onAdd,
    Function(int) onEdit,
    Function(int) onDelete, {
    bool showWeight = false,
    int weightValue = 0,
    Function(int)? onWeightChanged,
    bool isReadOnly = false,
    Key? sectionKey,
  }) {
    // Build custom section with weight input
    final Size screenSize = MediaQuery.of(context).size;
    final bool isSmallScreen = screenSize.width < 400;
    
    return Card(
      key: sectionKey,
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: EdgeInsets.all(isSmallScreen ? 12.0 : AppTheme.spacingLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title row with weight
            Row(
              children: [
                Expanded(
                  child: Text(
                    '$title (${questions.length})',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.w600,
                      fontSize: isSmallScreen ? 16 : 18,
                    ),
                  ),
                ),
                if (showWeight) ...[
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 85,
                    child: TextFormField(
                      initialValue: weightValue.toString(),
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      readOnly: isReadOnly,
                      enabled: !isReadOnly,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: isReadOnly
                            ? Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6)
                            : Theme.of(context).colorScheme.onSecondaryContainer,
                      ),
                      decoration: InputDecoration(
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: Theme.of(context).colorScheme.outline),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: Theme.of(context).colorScheme.primary, width: 2),
                        ),
                        filled: true,
                        fillColor: isReadOnly
                            ? Theme.of(context).colorScheme.surfaceContainerHighest
                            : Theme.of(context).colorScheme.secondaryContainer,
                        suffixText: '%',
                        suffixStyle: TextStyle(
                          color: isReadOnly
                              ? Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6)
                              : Theme.of(context).colorScheme.onSecondaryContainer,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      onChanged: (value) {
                        final intValue = int.tryParse(value);
                        if (intValue != null && intValue >= 0 && intValue <= 100) {
                          onWeightChanged?.call(intValue);
                        }
                      },
                    ),
                  ),
                ],
              ],
            ),
            SizedBox(height: isSmallScreen ? 8.0 : AppTheme.spacingMd),
            if (questions.isEmpty)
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
                    Icon(icon, size: 48, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5)),
                    const SizedBox(height: AppTheme.spacingMd),
                    Text('Belum Ada $title', style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                    const SizedBox(height: AppTheme.spacingSm),
                    Text('Tambahkan soal untuk ujian ini', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                    const SizedBox(height: AppTheme.spacingLg),
                    ElevatedButton.icon(onPressed: onAdd, icon: const Icon(Icons.add), label: const Text('Tambah')),
                  ],
                ),
              )
            else
              Column(children: questions.asMap().entries.map((entry) {
                final index = entry.key;
                final question = entry.value;
                return Card(
                  margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  child: ListTile(
                    title: Text('Soal ${index + 1}'),
                    subtitle: Text(question['question_text'] ?? '', maxLines: 2, overflow: TextOverflow.ellipsis),
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      IconButton(icon: const Icon(Icons.edit), onPressed: () => onEdit(index)),
                      IconButton(icon: const Icon(Icons.delete), onPressed: () => onDelete(index)),
                    ]),
                  ),
                );
              }).toList()),
            const SizedBox(height: AppTheme.spacingMd),
            ElevatedButton.icon(onPressed: onAdd, icon: const Icon(Icons.add), label: Text('Tambah $title')),
          ],
        ),
      ),
    );
  }

  Widget _buildQuestionDialog() {
    final questionController = TextEditingController();
    final optionControllers = [
      TextEditingController(),
      TextEditingController(),
      TextEditingController(),
      TextEditingController(),
    ];
    int correctOption = 0;

    return StatefulBuilder(
      builder: (context, setState) {
        return AlertDialog(
          title: const Text('Tambah Soal'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: questionController,
                  decoration: const InputDecoration(
                    labelText: 'Pertanyaan',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                ),
                const SizedBox(height: 16),
                const Text('Opsi Jawaban:'),
                ...List.generate(4, (index) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: optionControllers[index],
                            decoration: InputDecoration(
                              labelText: 'Opsi ${String.fromCharCode(65 + index)}',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        IconButton(
                          icon: Icon(
                            correctOption == index
                                ? Icons.radio_button_checked
                                : Icons.radio_button_unchecked,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          onPressed: () {
                            setState(() {
                              correctOption = index;
                            });
                          },
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                if (questionController.text.trim().isEmpty) {
                  ref.read(notificationProvider.notifier).showError('Pertanyaan tidak boleh kosong');
                  return;
                }

                bool hasValidOption = false;
                for (final controller in optionControllers) {
                  if (controller.text.trim().isNotEmpty) {
                    hasValidOption = true;
                    break;
                  }
                }

                if (!hasValidOption) {
                  ref.read(notificationProvider.notifier).showError('Setidaknya ada opsi yang valid');
                  return;
                }

                final newQuestion = {
                  'question_text': questionController.text.trim(),
                  'question_type': 'MultipleChoice',
                  'points': 1,
                  'options': List.generate(4, (index) => {
                    'option_text': optionControllers[index].text.trim(),
                    'is_correct': index == correctOption,
                  }),
                };

                this.setState(() {
                  _mcQuestions.add(newQuestion);
                });

                Navigator.pop(context);
              },
              child: const Text('Tambah'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildEditQuestionDialog(int index) {
    final question = _mcQuestions[index];
    final questionController = TextEditingController(text: question['question_text']);

    final options = question['options'] as List? ?? [];
    final optionControllers = [
      TextEditingController(text: options.isNotEmpty ? options[0]['option_text'] : ''),
      TextEditingController(text: options.length > 1 ? options[1]['option_text'] : ''),
      TextEditingController(text: options.length > 2 ? options[2]['option_text'] : ''),
      TextEditingController(text: options.length > 3 ? options[3]['option_text'] : ''),
    ];

    int correctOption = 0;
    for (int i = 0; i < options.length; i++) {
      if (options[i]['is_correct'] == true) {
        correctOption = i;
        break;
      }
    }

    return StatefulBuilder(
      builder: (context, setState) {
        return AlertDialog(
          title: const Text('Edit Soal'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: questionController,
                  decoration: const InputDecoration(
                    labelText: 'Pertanyaan',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                ),
                const SizedBox(height: 16),
                const Text('Opsi Jawaban:'),
                ...List.generate(4, (index) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: optionControllers[index],
                            decoration: InputDecoration(
                              labelText: 'Opsi ${String.fromCharCode(65 + index)}',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        IconButton(
                          icon: Icon(
                            correctOption == index
                                ? Icons.radio_button_checked
                                : Icons.radio_button_unchecked,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          onPressed: () {
                            setState(() {
                              correctOption = index;
                            });
                          },
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                if (questionController.text.trim().isEmpty) {
                  ref.read(notificationProvider.notifier).showError('Pertanyaan tidak boleh kosong');
                  return;
                }

                bool hasValidOption = false;
                for (final controller in optionControllers) {
                  if (controller.text.trim().isNotEmpty) {
                    hasValidOption = true;
                    break;
                  }
                }

                if (!hasValidOption) {
                  ref.read(notificationProvider.notifier).showError('Setidaknya ada opsi yang valid');
                  return;
                }

                final updatedQuestion = {
                  'id': question['id'], // Preserve original ID!
                  'question_text': questionController.text.trim(),
                  'question_type': 'MultipleChoice',
                  'points': question['points'] ?? 1,
                  'options': List.generate(4, (idx) => {
                    'option_text': optionControllers[idx].text.trim(),
                    'is_correct': idx == correctOption,
                  }),
                };

                this.setState(() {
                  _mcQuestions[index] = updatedQuestion;
                });

                Navigator.pop(context);
              },
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );
  }

  // Dialog untuk menambah soal Essay
  Widget _buildEssayQuestionDialog() {
    final questionController = TextEditingController();
    final keywordController = TextEditingController();
    int points = 1;

    return StatefulBuilder(
      builder: (context, setState) {
        return AlertDialog(
          title: const Text('Tambah Soal Essay'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: questionController,
                  decoration: const InputDecoration(
                    labelText: 'Pertanyaan Essay',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 4,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: keywordController,
                  decoration: const InputDecoration(
                    labelText: 'Kata Kunci Jawaban (pisahkan dengan koma)',
                    border: OutlineInputBorder(),
                    hintText: 'contoh: photosynthesis, sunlight, chlorophyll',
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Text('Poin: '),
                    IconButton(
                      icon: const Icon(Icons.remove),
                      onPressed: points > 1
                          ? () => setState(() => points--)
                          : null,
                    ),
                    Text('$points'),
                    IconButton(
                      icon: const Icon(Icons.add),
                      onPressed: () => setState(() => points++),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                if (questionController.text.trim().isEmpty) {
                  ref.read(notificationProvider.notifier).showError('Pertanyaan tidak boleh kosong');
                  return;
                }
                if (keywordController.text.trim().isEmpty) {
                  ref.read(notificationProvider.notifier).showError('Kata kunci tidak boleh kosong');
                  return;
                }

                // Parse keywords into list
                final keywords = keywordController.text
                    .split(',')
                    .map((k) => k.trim())
                    .where((k) => k.isNotEmpty)
                    .toList();

                final newQuestion = {
                  'question_text': questionController.text.trim(),
                  'question_type': 'Essay',
                  'points': points,
                  'keywords': keywords,
                  'options': keywords.map((k) => {
                    'option_text': k,
                    'is_correct': true,
                  }).toList(),
                };

                this.setState(() {
                  _essayQuestions.add(newQuestion);
                });

                Navigator.pop(context);
              },
              child: const Text('Tambah'),
            ),
          ],
        );
      },
    );
  }

  // Dialog untuk mengedit soal Essay
  Widget _buildEditEssayQuestionDialog(int index) {
    final question = _essayQuestions[index];
    final questionController = TextEditingController(text: question['question_text']);
    
    // Helper to parse JSON array option_text to list of keywords
    List<String> parseKeywordsFromOptions(dynamic optionText) {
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
      
      // If not JSON, return as single item
      return [text];
    }
    
    // Load keywords from options (stored in database) or from keywords field
    List<String> keywordsList = [];
    if (question['keywords'] != null) {
      // From local state (newly added)
      keywordsList = (question['keywords'] as List<dynamic>).map((e) => e.toString()).toList();
    } else if (question['options'] != null) {
      // From database - extract option_text from options
      final options = question['options'] as List<dynamic>;
      for (final o in options) {
        if (o['is_correct'] == true && o['option_text'] != null) {
          // Parse JSON array or plain text
          keywordsList.addAll(parseKeywordsFromOptions(o['option_text']));
        }
      }
    }
    
    final keywordController = TextEditingController(text: keywordsList.join(', '));
    int points = (question['points'] as int?) ?? 1;

    return StatefulBuilder(
      builder: (context, setState) {
        return AlertDialog(
          title: const Text('Edit Soal Essay'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: questionController,
                  decoration: const InputDecoration(
                    labelText: 'Pertanyaan Essay',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 4,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: keywordController,
                  decoration: const InputDecoration(
                    labelText: 'Kata Kunci Jawaban (pisahkan dengan koma)',
                    border: OutlineInputBorder(),
                    hintText: 'contoh: photosynthesis, sunlight, chlorophyll',
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Text('Poin: '),
                    IconButton(
                      icon: const Icon(Icons.remove),
                      onPressed: points > 1
                          ? () => setState(() => points--)
                          : null,
                    ),
                    Text('$points'),
                    IconButton(
                      icon: const Icon(Icons.add),
                      onPressed: () => setState(() => points++),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                if (questionController.text.trim().isEmpty) {
                  ref.read(notificationProvider.notifier).showError('Pertanyaan tidak boleh kosong');
                  return;
                }
                if (keywordController.text.trim().isEmpty) {
                  ref.read(notificationProvider.notifier).showError('Kata kunci tidak boleh kosong');
                  return;
                }

                // Parse keywords into list
                final keywordList = keywordController.text
                    .split(',')
                    .map((k) => k.trim())
                    .where((k) => k.isNotEmpty)
                    .toList();

                final updatedQuestion = {
                  'id': question['id'], // Preserve original ID!
                  'question_text': questionController.text.trim(),
                  'question_type': 'Essay',
                  'points': points,
                  'keywords': keywordList,
                  'options': keywordList.map((k) => {
                    'option_text': k,
                    'is_correct': true,
                  }).toList(),
                };

                this.setState(() {
                  _essayQuestions[index] = updatedQuestion;
                });

                Navigator.pop(context);
              },
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _selectDateTime(bool isStartTime) async {
    // Convert existing UTC time to WIB for display
    DateTime wibTime = _convertUtcToWib(isStartTime
        ? _startTime ?? DateTime.now().toUtc()
        : _endTime ?? DateTime.now().toUtc());

    final date = await showDatePicker(
      context: context,
      initialDate: wibTime,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (date == null) return;

    if (!mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(wibTime),
    );

    if (time == null || !mounted) return;

    // Create WIB DateTime from user selection (using UTC constructor then treat as WIB)
    final selectedWibDateTime = DateTime.utc(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );

    // Convert WIB selection to UTC for storage
    debugPrint('🕐 [EXAM_EDIT] User selected ${isStartTime ? 'start' : 'end'} time: ${selectedWibDateTime.toIso8601String()} WIB');
    final selectedUtcDateTime = _convertWibToUtc(selectedWibDateTime);

    setState(() {
      if (isStartTime) {
        debugPrint('🕐 [EXAM_EDIT] Setting start time to: ${selectedUtcDateTime.toIso8601String()} UTC');
        _startTime = selectedUtcDateTime;
        if (_endTime == null || _endTime!.isBefore(selectedUtcDateTime)) {
          _endTime = selectedUtcDateTime.add(const Duration(minutes: 60));
        }
      } else {
        _endTime = selectedUtcDateTime;
        if (_startTime == null || _startTime!.isAfter(selectedUtcDateTime)) {
          _startTime = selectedUtcDateTime.subtract(const Duration(minutes: 60));
        }
      }
    });
  }

  String _formatDateTime(DateTime? dateTime) {
    if (dateTime == null) return 'Pilih waktu';
    // Convert UTC to WIB for display
    DateTime wibTime = _convertUtcToWib(dateTime);
    return '${wibTime.day.toString().padLeft(2, '0')}/${wibTime.month.toString().padLeft(2, '0')}/${wibTime.year} ${wibTime.hour.toString().padLeft(2, '0')}:${wibTime.minute.toString().padLeft(2, '0')} WIB';
  }

  // Convert UTC DateTime to WIB DateTime for display
  DateTime _convertUtcToWib(DateTime utcDateTime) {
    // WIB is UTC+7
    final wibDateTime = utcDateTime.add(const Duration(hours: 7));
    debugPrint('🕐 [EXAM_EDIT] UTC→WIB: ${utcDateTime.toIso8601String()} → ${wibDateTime.toIso8601String()}');
    return wibDateTime;
  }

  // Convert WIB DateTime to UTC DateTime for storage
  DateTime _convertWibToUtc(DateTime wibDateTime) {
    // WIB is UTC+7, so subtract 7 hours to get UTC
    final utcDateTime = wibDateTime.subtract(const Duration(hours: 7));
    debugPrint('🕐 [EXAM_EDIT] WIB→UTC: ${wibDateTime.toIso8601String()} → ${utcDateTime.toIso8601String()}');
    return utcDateTime;
  }

  @override
  Widget build(BuildContext context) {
    debugPrint('✏️ [EXAM_EDIT] Building UI for exam: ${widget.examId}');

    // Layout is same for mobile and web (no bottom navigation)
    final layout = Scaffold(
      appBar: AppBar(
        title: const Text('Edit Ujian'),
        leading: MediaQuery.of(context).size.width < 768
            ? IconButton(
                onPressed: () => context.go('/teacher/exams'),
                icon: const Icon(Icons.arrow_back),
                tooltip: 'Kembali',
              )
            : null,
        actions: [
          IconButton(
              onPressed: _isSaving ? null : _saveExam,
              icon: _isSaving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                  : const Icon(Icons.check),
              tooltip: 'Simpan',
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
    // Responsive design: Detect small screens
    final Size screenSize = MediaQuery.of(context).size;
    final bool isSmallScreen = screenSize.width < 400;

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
              onPressed: _loadInitialData,
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      );
    }

    if (_exam == null) {
      return const Center(child: Text('Data ujian tidak ditemukan'));
    }

    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        padding: EdgeInsets.all(isSmallScreen ? 16.0 : AppTheme.spacingLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSection('Informasi Dasar', [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Judul Ujian',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Judul ujian harus diisi';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppTheme.spacingMd),
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi (Opsional)',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
            ]),
            const SizedBox(height: AppTheme.spacingLg),
            _buildSection('Konfigurasi Ujian', [
              DropdownButtonFormField<String>(
                initialValue: _selectedSubjectId,
                decoration: const InputDecoration(
                  labelText: 'Mata Pelajaran',
                  border: OutlineInputBorder(),
                ),
                items: _subjects.map((subject) {
                  return DropdownMenuItem<String>(
                    value: subject['id'] as String,
                    child: SizedBox(
                      width: 200,
                      child: Text(
                        subject['name'],
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedSubjectId = value;
                  });
                },
                validator: (value) {
                  if (value == null) {
                    return 'Pilih mata pelajaran';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppTheme.spacingMd),
              DropdownButtonFormField<String>(
                initialValue: _selectedClassId,
                decoration: const InputDecoration(
                  labelText: 'Kelas',
                  border: OutlineInputBorder(),
                ),
                items: _classes.map((cls) {
                  return DropdownMenuItem<String>(
                    value: cls['id'] as String,
                    child: SizedBox(
                      width: 200,
                      child: Text(
                        '${cls['name']} (Kelas ${cls['grade_level']})',
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedClassId = value;
                  });
                },
                validator: (value) {
                  if (value == null) {
                    return 'Pilih kelas';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppTheme.spacingMd),
              
              // Jenis Ujian (MC / Essay / Campuran)
              DropdownButtonFormField<String>(
                initialValue: _examType,
                decoration: const InputDecoration(
                  labelText: 'Jenis Ujian',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'multiple_choice',
                    child: Text('Pilihan Ganda'),
                  ),
                  DropdownMenuItem(
                    value: 'essay',
                    child: Text('Essay'),
                  ),
                  DropdownMenuItem(
                    value: 'campuran',
                    child: Text('Campuran (MC + Essay)'),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _examType = value;
                    });
                  }
                },
              ),
              const SizedBox(height: AppTheme.spacingMd),
              DropdownButtonFormField<String>(
                initialValue: _selectedExamTypeId,
                decoration: const InputDecoration(
                  labelText: 'Tipe Ujian',
                  border: OutlineInputBorder(),
                ),
                items: _examTypes.map((type) {
                  return DropdownMenuItem<String>(
                    value: type['id'] as String,
                    child: SizedBox(
                      width: 200,
                      child: Text(
                        '${type['name']} (${type['duration_minutes']} menit)',
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedExamTypeId = value;
                    if (value != null) {
                      final selectedType = _examTypes.firstWhere((t) => t['id'] == value);
                      _durationController.text = selectedType['duration_minutes'].toString();
                    }
                  });
                },
                validator: (value) {
                  if (value == null) {
                    return 'Pilih tipe ujian';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppTheme.spacingMd),
              TextFormField(
                controller: _durationController,
                decoration: const InputDecoration(
                  labelText: 'Durasi (menit)',
                  border: OutlineInputBorder(),
                  suffixIcon: Icon(Icons.timer),
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Durasi harus diisi';
                  }
                  final duration = int.tryParse(value);
                  if (duration == null || duration <= 0) {
                    return 'Durasi harus lebih dari 0';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppTheme.spacingMd),
              DropdownButtonFormField<String>(
                initialValue: _selectedStatus,
                decoration: const InputDecoration(
                  labelText: 'Status Ujian',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem<String>(
                    value: 'Draft',
                    child: SizedBox(
                      width: 200,
                      child: Text(
                        'Draft',
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ),
                  ),
                  DropdownMenuItem<String>(
                    value: 'Scheduled',
                    child: SizedBox(
                      width: 200,
                      child: Text(
                        'Terjadwal',
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ),
                  ),
                  DropdownMenuItem<String>(
                    value: 'Active',
                    child: SizedBox(
                      width: 200,
                      child: Text(
                        'Aktif',
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ),
                  ),
                  DropdownMenuItem<String>(
                    value: 'Inactive',
                    child: SizedBox(
                      width: 200,
                      child: Text(
                        'Tidak Aktif',
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ),
                  ),
                ],
                onChanged: (value) {
                  setState(() {
                    _selectedStatus = value!;
                  });
                },
              ),
            ]),
            const SizedBox(height: AppTheme.spacingLg),
            _buildSection('Jadwal Ujian', [
              ListTile(
                title: const Text('Waktu Mulai'),
                subtitle: Text(_formatDateTime(_startTime)),
                trailing: TextButton(
                  onPressed: () => _selectDateTime(true),
                  child: const Text('Pilih'),
                ),
              ),
              ListTile(
                title: const Text('Waktu Selesai'),
                subtitle: Text(_formatDateTime(_endTime)),
                trailing: TextButton(
                  onPressed: () => _selectDateTime(false),
                  child: const Text('Pilih'),
                ),
              ),
            ]),
            const SizedBox(height: AppTheme.spacingLg),
            _buildSection('Pengaturan', [
              SwitchListTile(
                title: const Text('Acak Soal'),
                subtitle: const Text('Mengacak urutan soal secara acak'),
                value: _randomizeQuestions,
                onChanged: (value) {
                  setState(() {
                    _randomizeQuestions = value;
                  });
                },
              ),
              SwitchListTile(
                title: const Text('Tampilkan Hasil Langsung'),
                subtitle: const Text('Siswa bisa melihat hasil setelah selesai'),
                value: _showResultsImmediately,
                onChanged: (value) {
                  setState(() {
                    _showResultsImmediately = value;
                  });
                },
              ),
            ]),
            const SizedBox(height: AppTheme.spacingLg),

            // ====== SOAL SECTION (BERDASARKAN JENIS UJIAN) ======
            Column(children: [
              if (_examType == 'multiple_choice')
                _buildMCSection()
              else if (_examType == 'essay')
                _buildEssaySection()
              else
                _buildCampuranSection()
            ]),

            const SizedBox(height: AppTheme.spacingLg),

            // Status Information
            _buildSection('Status Ujian', [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppTheme.spacingMd),
                decoration: BoxDecoration(
                  color: _getStatusBackgroundColor(),
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  border: Border.all(color: _getStatusBorderColor()),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          _getStatusIcon(),
                          color: _getStatusColor(),
                          size: 24,
                        ),
                        const SizedBox(width: AppTheme.spacingSm),
                        Text(
                          'Status Saat Ini: ${_getStatusLabel()}',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: _getStatusColor(),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppTheme.spacingSm),
                    Text(
                      _getStatusDescription(),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String title, List<Widget> children) {
    // Responsive padding untuk section card
    final Size screenSize = MediaQuery.of(context).size;
    final bool isSmallScreen = screenSize.width < 400;

    return Card(
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: EdgeInsets.all(isSmallScreen ? 12.0 : AppTheme.spacingLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.w600,
                fontSize: isSmallScreen ? 16 : 18,
              ),
            ),
            SizedBox(height: isSmallScreen ? 8.0 : AppTheme.spacingMd),
            ...children,
          ],
        ),
      ),
    );
  }

  // Status helper methods
  String _getStatusLabel() {
    switch (_selectedStatus) {
      case 'Draft':
        return 'Draft';
      case 'Scheduled':
        return 'Terjadwal';
      case 'Active':
        return 'Aktif';
      case 'Inactive':
        return 'Tidak Aktif';
      default:
        return _selectedStatus;
    }
  }

  String _getStatusDescription() {
    switch (_selectedStatus) {
      case 'Draft':
        return 'Ujian dalam status draft dan hanya dapat dilihat oleh guru dan admin. Siswa tidak dapat melihat ujian ini.';
      case 'Scheduled':
        return 'Ujian dijadwalkan dan akan tersedia untuk siswa sesuai dengan waktu mulai yang ditentukan.';
      case 'Active':
        return 'Ujian sedang berlangsung dan dapat diakses oleh siswa dalam jadwal yang telah ditentukan.';
      case 'Inactive':
        return 'Ujian tidak aktif dan tidak dapat diakses oleh siapa pun.';
      default:
        return 'Status ujian tidak diketahui.';
    }
  }

  Color _getStatusColor() {
    switch (_selectedStatus) {
      case 'Draft':
        return AppTheme.grey500;
      case 'Scheduled':
        return AppTheme.accentYellowOrange;
      case 'Active':
        return AppTheme.materialGreen;
      case 'Inactive':
        return AppTheme.materialRed;
      default:
        return AppTheme.grey500;
    }
  }

  Color _getStatusBackgroundColor() {
    switch (_selectedStatus) {
      case 'Draft':
        return AppTheme.grey500.withValues(alpha: 0.1);
      case 'Scheduled':
        return AppTheme.accentYellowOrange.withValues(alpha: 0.1);
      case 'Active':
        return AppTheme.materialGreen.withValues(alpha: 0.1);
      case 'Inactive':
        return AppTheme.materialRed.withValues(alpha: 0.1);
      default:
        return AppTheme.grey500.withValues(alpha: 0.1);
    }
  }

  Color _getStatusBorderColor() {
    switch (_selectedStatus) {
      case 'Draft':
        return AppTheme.grey500.withValues(alpha: 0.3);
      case 'Scheduled':
        return AppTheme.accentYellowOrange.withValues(alpha: 0.3);
      case 'Active':
        return AppTheme.materialGreen.withValues(alpha: 0.3);
      case 'Inactive':
        return AppTheme.materialRed.withValues(alpha: 0.3);
      default:
        return AppTheme.grey500.withValues(alpha: 0.3);
    }
  }

  IconData _getStatusIcon() {
    switch (_selectedStatus) {
      case 'Draft':
        return Icons.drafts;
      case 'Scheduled':
        return Icons.schedule;
      case 'Active':
        return Icons.play_circle;
      case 'Inactive':
        return Icons.pause_circle;
      default:
        return Icons.help_outline;
    }
  }
}