import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:file_picker/file_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../services/teacher/teacher_exam_service.dart';
import '../../services/exam_lookup_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/responsive_layout_wrapper.dart';
import '../../providers/notification_provider.dart';

class ExamImportScreen extends ConsumerStatefulWidget {
  const ExamImportScreen({super.key});

  @override
  ConsumerState<ExamImportScreen> createState() => _ExamImportScreenState();
}

class _ExamImportScreenState extends ConsumerState<ExamImportScreen> {
  static final SupabaseClient _supabase = Supabase.instance.client;
  // Exam basic info
  String _examType = 'campuran'; // 'multiple_choice', 'essay', 'campuran'
  
  // File state - support both mobile (File) and web (bytes)
  File? _questionsFile;
  File? _answersFile;
  Uint8List? _questionsBytes;
  Uint8List? _answersBytes;
  String? _questionsFileName;
  String? _answersFileName;
  
  // Parsed data
  List<Map<String, dynamic>> _parsedMcQuestions = [];
  List<Map<String, dynamic>> _parsedEssayQuestions = [];
  Map<int, String> _mcAnswers = {};
  Map<int, String> _essayAnswers = {};
  
  bool _isParsing = false;
  bool _isSaving = false;
  String? _errorMessage;
  
  // Basic exam info
  final _titleController = TextEditingController();
  final _durationController = TextEditingController(text: '60');
  String? _selectedSubjectId;
  String? _selectedClassId;
  String? _selectedExamTypeId;
  DateTime? _startTime;
  DateTime? _endTime;
  
  List<Map<String, dynamic>> _subjects = [];
  List<Map<String, dynamic>> _classes = [];
  List<Map<String, dynamic>> _examTypes = [];
  
  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _durationController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    try {
      // Load subjects
      final subjects = await ExamLookupService.getSubjects();
      
      // Load classes directly from Supabase
      final classes = await _supabase
          .from('classes')
          .select('id, name, grade_level')
          .order('grade_level, name');
      
      // Load exam types
      final examTypes = await ExamLookupService.getExamTypes();
      
      setState(() {
        _subjects = subjects;
        _classes = List<Map<String, dynamic>>.from(classes);
        _examTypes = examTypes;
      });
    } catch (e) {
      debugPrint('Error loading initial data: $e');
    }
  }

  // Widget: Tombol pemilihan jenis soal
  Widget _buildExamTypeButton(String type, String icon, String label) {
    final isSelected = _examType == type;
    
    return InkWell(
      onTap: () {
        setState(() {
          _examType = type;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(
          vertical: AppTheme.spacingMd,
          horizontal: AppTheme.spacingMd,
        ),
        decoration: BoxDecoration(
          color: isSelected 
            ? Theme.of(context).colorScheme.primary
            : Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(
            color: isSelected 
              ? Theme.of(context).colorScheme.primary
              : Theme.of(context).colorScheme.outline,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon == 'radio' ? Icons.radio_button_checked :
              icon == 'edit' ? Icons.edit_note :
              Icons.merge_type,
              color: isSelected 
                ? Theme.of(context).colorScheme.onPrimary
                : Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: isSelected 
                  ? Theme.of(context).colorScheme.onPrimary
                  : Theme.of(context).colorScheme.onSurfaceVariant,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Pick questions file
  Future<void> _pickQuestionsFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['txt', 'docx', 'pdf'],
        allowMultiple: false,
      );
      
      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;
        
        setState(() {
          _questionsFileName = file.name;
          // Handle both web (bytes) and mobile (path)
          if (file.bytes != null) {
            _questionsBytes = file.bytes;
            _questionsFile = null;
          } else if (file.path != null) {
            _questionsFile = File(file.path!);
            _questionsBytes = null;
          }
        });
        
        // Auto-parse after picking
        await _parseFiles();
      }
    } catch (e) {
      debugPrint('Error picking questions file: $e');
      ref.read(notificationProvider.notifier).showError('Gagal memilih file soal');
    }
  }

  // Pick answers file
  Future<void> _pickAnswersFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['txt', 'docx', 'pdf'],
        allowMultiple: false,
      );
      
      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;
        
        setState(() {
          _answersFileName = file.name;
          // Handle both web (bytes) and mobile (path)
          if (file.bytes != null) {
            _answersBytes = file.bytes;
            _answersFile = null;
          } else if (file.path != null) {
            _answersFile = File(file.path!);
            _answersBytes = null;
          }
        });
        
        // Auto-parse after picking
        await _parseFiles();
      }
    } catch (e) {
      debugPrint('Error picking answers file: $e');
      ref.read(notificationProvider.notifier).showError('Gagal memilih file jawaban');
    }
  }

  // Parse files
  Future<void> _parseFiles() async {
    if ((_questionsFile == null && _questionsBytes == null) || 
        (_answersFile == null && _answersBytes == null)) {
      return;
    }
    
    setState(() {
      _isParsing = true;
      _errorMessage = null;
    });
    
    try {
      // Read files - handle both web (bytes) and mobile (file)
      String questionsContent;
      String answersContent;
      
      if (_questionsBytes != null) {
        questionsContent = String.fromCharCodes(_questionsBytes!);
      } else {
        questionsContent = await _questionsFile!.readAsString();
      }
      
      if (_answersBytes != null) {
        answersContent = String.fromCharCodes(_answersBytes!);
      } else {
        answersContent = await _answersFile!.readAsString();
      }
      
      // Parse questions
      final parsedQuestions = _parseQuestions(questionsContent);
      
      // Parse answers
      final parsedAnswers = _parseAnswers(answersContent);
      
      setState(() {
        _parsedMcQuestions = parsedQuestions['mc'] ?? [];
        _parsedEssayQuestions = parsedQuestions['essay'] ?? [];
        _mcAnswers = parsedAnswers['mc'] ?? {};
        _essayAnswers = parsedAnswers['essay'] ?? {};
        _isParsing = false;
      });
      
      debugPrint('Parsed ${_parsedMcQuestions.length} MC questions and ${_parsedEssayQuestions.length} Essay questions');
      
    } catch (e) {
      setState(() {
        _errorMessage = 'Error parsing files: $e';
        _isParsing = false;
      });
      debugPrint('Error parsing files: $e');
    }
  }

  // Parse questions content
  Map<String, List<Map<String, dynamic>>> _parseQuestions(String content) {
    final result = <String, List<Map<String, dynamic>>>{
      'mc': [],
      'essay': [],
    };
    
    try {
      // Split by sections
      final lines = content.split('\n');
      String currentSection = '';
      int currentQuestionNum = 0;
      Map<String, dynamic>? currentQuestion;
      List<String> currentOptions = [];
      
      for (var line in lines) {
        line = line.trim();
        
        // Detect section
        if (line.toUpperCase().contains('---MULTIPLE CHOICE---') || 
            line.toUpperCase().contains('---MC---')) {
          // Save last MC question before switching section
          if (currentSection == 'mc' && currentQuestion != null && currentOptions.isNotEmpty) {
            currentQuestion['options'] = currentOptions;
            result['mc']!.add(currentQuestion);
            currentQuestion = null;
            currentOptions = [];
          }
          currentSection = 'mc';
          continue;
        } else if (line.toUpperCase().contains('---ESSAY---')) {
          // Save last MC question before switching to Essay section
          if (currentSection == 'mc' && currentQuestion != null && currentOptions.isNotEmpty) {
            currentQuestion['options'] = currentOptions;
            result['mc']!.add(currentQuestion);
            currentQuestion = null;
            currentOptions = [];
          }
          currentSection = 'essay';
          currentQuestion = null;
          continue;
        }
        
        // Skip empty lines
        if (line.isEmpty) continue;
        
        // Parse MC question
        if (currentSection == 'mc') {
          // Check if this is a question (starts with number)
          final questionMatch = RegExp(r'^(\d+)[\.\)]\s*(.+)').firstMatch(line);
          if (questionMatch != null) {
            // Save previous question if exists
            if (currentQuestion != null && currentOptions.isNotEmpty) {
              currentQuestion['options'] = currentOptions;
              result['mc']!.add(currentQuestion);
            }
            
            // Start new question
            currentQuestionNum = int.parse(questionMatch.group(1)!);
            currentQuestion = {
              'question_number': currentQuestionNum,
              'question_type': 'MultipleChoice',
              'question_text': questionMatch.group(2)!.trim(),
              'points': 1,
            };
            currentOptions = [];
          }
          // Check if this is an option (starts with a., a), etc.)
          else if (currentQuestion != null) {
            final optionMatch = RegExp(r'^([a-dA-D])[\.\)]\s*(.+)').firstMatch(line);
            if (optionMatch != null) {
              currentOptions.add(optionMatch.group(2)!.trim());
            }
          }
        }
        
        // Parse Essay question
        else if (currentSection == 'essay') {
          // Check if this is a question (starts with number)
          final questionMatch = RegExp(r'^(\d+)[\.\)]\s*(.+)').firstMatch(line);
          if (questionMatch != null) {
            // Save previous question if exists
            if (currentQuestion != null) {
              result['essay']!.add(currentQuestion);
            }
            
            // Start new question
            currentQuestionNum = int.parse(questionMatch.group(1)!);
            currentQuestion = {
              'question_number': currentQuestionNum,
              'question_type': 'Essay',
              'question_text': questionMatch.group(2)!.trim(),
              'points': 1,
            };
          }
        }
      }
      
      // Save last question
      if (currentQuestion != null) {
        if (currentSection == 'mc' && currentOptions.isNotEmpty) {
          currentQuestion['options'] = currentOptions;
          result['mc']!.add(currentQuestion);
        } else if (currentSection == 'essay') {
          result['essay']!.add(currentQuestion);
        }
      }
      
    } catch (e) {
      debugPrint('Error in _parseQuestions: $e');
    }
    
    return result;
  }

  // Parse answers content
  Map<String, Map<int, String>> _parseAnswers(String content) {
    final result = <String, Map<int, String>>{
      'mc': {},
      'essay': {},
    };
    
    try {
      final lines = content.split('\n');
      String currentSection = '';
      
      for (var line in lines) {
        line = line.trim();
        
        // Detect section
        if (line.toUpperCase().contains('---MULTIPLE CHOICE---') || 
            line.toUpperCase().contains('---MC---')) {
          currentSection = 'mc';
          continue;
        } else if (line.toUpperCase().contains('---ESSAY---')) {
          currentSection = 'essay';
          continue;
        }
        
        // Skip empty lines
        if (line.isEmpty) continue;
        
        // Parse answer
        final answerMatch = RegExp(r'^(\d+)[\.\)]\s*(.+)').firstMatch(line);
        if (answerMatch != null) {
          final questionNum = int.parse(answerMatch.group(1)!);
          final answer = answerMatch.group(2)!.trim();
          
          if (currentSection == 'mc') {
            result['mc']![questionNum] = answer.toLowerCase();
          } else if (currentSection == 'essay') {
            result['essay']![questionNum] = answer;
          }
        }
      }
      
    } catch (e) {
      debugPrint('Error in _parseAnswers: $e');
    }
    
    return result;
  }

  // Match questions with answers
  List<Map<String, dynamic>> _getAllQuestionsWithAnswers() {
    final allQuestions = <Map<String, dynamic>>[];
    
    // Add MC questions with answers
    for (var q in _parsedMcQuestions) {
      final qNum = q['question_number'] as int;
      final answer = _mcAnswers[qNum];
      
      // Determine correct option index
      int correctIndex = -1;
      if (answer != null && answer.isNotEmpty) {
        final answerLetter = answer.toLowerCase().codeUnitAt(0) - 97; // 'a' = 0
        correctIndex = answerLetter;
      }
      
      final options = <Map<String, dynamic>>[];
      final optionTexts = q['options'] as List<String>? ?? [];
      for (int i = 0; i < optionTexts.length; i++) {
        options.add({
          'option_text': optionTexts[i],
          'is_correct': i == correctIndex,
        });
      }
      
      allQuestions.add({
        ...q,
        'options': options,
      });
    }
    
    // Add Essay questions with keywords
    for (var q in _parsedEssayQuestions) {
      final qNum = q['question_number'] as int;
      final answer = _essayAnswers[qNum];
      
      allQuestions.add({
        ...q,
        // Parse plain text comma-separated and convert to list
        // Will be converted to JSON array when saving to DB
        'keywords': answer?.split(',').map((e) => e.trim()).toList() ?? [],
      });
    }
    
    return allQuestions;
  }

  // Save exam
  Future<void> _saveExam() async {
    if (!_titleController.text.trim().isNotEmpty) {
      ref.read(notificationProvider.notifier).showError('Judul ujian tidak boleh kosong');
      return;
    }
    
    if (_startTime == null || _endTime == null) {
      ref.read(notificationProvider.notifier).showError('Waktu ujian harus diisi');
      return;
    }
    
    if (_selectedSubjectId == null || _selectedClassId == null || _selectedExamTypeId == null) {
      ref.read(notificationProvider.notifier).showError('Mata pelajaran, kelas, dan tipe ujian harus dipilih');
      return;
    }
    
    if (_parsedMcQuestions.isEmpty && _parsedEssayQuestions.isEmpty) {
      ref.read(notificationProvider.notifier).showError('Belum ada soal yang diimport');
      return;
    }
    
    setState(() {
      _isSaving = true;
    });
    
    try {
      // Determine exam type based on questions
      String examType = 'multiple_choice';
      if (_parsedMcQuestions.isNotEmpty && _parsedEssayQuestions.isNotEmpty) {
        examType = 'campuran';
      } else if (_parsedEssayQuestions.isNotEmpty) {
        examType = 'essay';
      }
      
      // Calculate mc_weight
      int mcWeight = 100;
      if (examType == 'campuran') {
        // Default 50-50 for campuran
        mcWeight = 50;
      } else if (examType == 'essay') {
        mcWeight = 0;
      }
      
      // Create exam
      final examData = {
        'title': _titleController.text.trim(),
        'description': 'Diimport dari file',
        'subject_id': _selectedSubjectId,
        'class_id': _selectedClassId,
        'exam_type_id': _selectedExamTypeId,
        'start_time': _startTime!.toIso8601String(),
        'end_time': _endTime!.toIso8601String(),
        'status': 'Draft',
        'randomize_questions': false,
        'show_results_immediately': true,
        'mc_weight': mcWeight,
        'created_at': DateTime.now().toIso8601String(),
      };
      
      final examResult = await TeacherExamService.createExam(examData);
      final examId = examResult['id'];
      
      // Insert questions
      final allQuestions = _getAllQuestionsWithAnswers();
      for (int i = 0; i < allQuestions.length; i++) {
        final q = allQuestions[i];
        
        // Insert question
        final questionResult = await _supabase.from('questions').insert({
          'exam_id': examId,
          'question_number': i + 1,
          'question_text': q['question_text'],
          'question_type': q['question_type'],
          'points': q['points'] ?? 1,
        }).select().single();
        
        final questionId = questionResult['id'];
        
        // Insert options for MC questions
        if (q['question_type'] == 'MultipleChoice') {
          final options = q['options'] as List<Map<String, dynamic>>? ?? [];
          for (final option in options) {
            await _supabase.from('options').insert({
              'question_id': questionId,
              'option_text': option['option_text'],
              'is_correct': option['is_correct'] ?? false,
            });
          }
        }
        
        // Insert keywords for Essay questions (as JSON array like exam_creation_screen)
        if (q['question_type'] == 'Essay') {
          final keywords = q['keywords'] as List<String>? ?? [];
          // Store all keywords as JSON array in a single option row (like manual creation)
          await _supabase.from('options').insert({
            'question_id': questionId,
            'option_text': jsonEncode(keywords), // Store as JSON array
            'is_correct': true, // All keywords are correct answers
          });
        }
      }
      
      if (mounted) {
        ref.read(notificationProvider.notifier).showSuccess('Ujian berhasil dibuat dengan ${allQuestions.length} soal!');
        context.go('/teacher/exams/$examId');
      }
      
    } catch (e) {
      debugPrint('Error saving exam: $e');
      ref.read(notificationProvider.notifier).showError('Gagal membuat ujian: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final body = Form(
      key: GlobalKey(),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Text(
              'Import Questions from File',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Upload file soal dan kunci jawaban untuk import otomatis',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppTheme.spacingLg),
            
            // Download template buttons
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: () {
                    // Show template download dialog
                    _showTemplateDialog();
                  },
                  icon: const Icon(Icons.download),
                  label: const Text('Download Template'),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spacingLg),
            
            // Basic Info Section
            _buildSection('Informasi Ujian', [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Judul Ujian',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _selectedSubjectId,
                      decoration: const InputDecoration(
                        labelText: 'Mata Pelajaran',
                        border: OutlineInputBorder(),
                      ),
                      items: _subjects.map((s) => DropdownMenuItem<String>(
                        value: s['id'] as String?,
                        child: Text(s['name'] ?? ''),
                      )).toList(),
                      onChanged: (value) => setState(() => _selectedSubjectId = value),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _selectedClassId,
                      decoration: const InputDecoration(
                        labelText: 'Kelas',
                        border: OutlineInputBorder(),
                      ),
                      items: _classes.map((c) => DropdownMenuItem<String>(
                        value: c['id'] as String?,
                        child: Text(c['name'] ?? ''),
                      )).toList(),
                      onChanged: (value) => setState(() => _selectedClassId = value),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _selectedExamTypeId,
                      decoration: const InputDecoration(
                        labelText: 'Tipe Ujian',
                        border: OutlineInputBorder(),
                      ),
                      items: _examTypes.map((e) => DropdownMenuItem<String>(
                        value: e['id'] as String?,
                        child: Text(e['name'] ?? ''),
                      )).toList(),
                      onChanged: (value) => setState(() => _selectedExamTypeId = value),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      controller: _durationController,
                      decoration: const InputDecoration(
                        labelText: 'Durasi (menit)',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ListTile(
                      title: const Text('Waktu Mulai'),
                      subtitle: Text(_startTime != null 
                        ? '${_startTime!.day}/${_startTime!.month}/${_startTime!.year} ${_startTime!.hour}:${_startTime!.minute}'
                        : 'Belum dipilih'),
                      trailing: TextButton(
                        onPressed: () => _selectDateTime(true),
                        child: const Text('Pilih'),
                      ),
                    ),
                  ),
                  Expanded(
                    child: ListTile(
                      title: const Text('Waktu Selesai'),
                      subtitle: Text(_endTime != null 
                        ? '${_endTime!.day}/${_endTime!.month}/${_endTime!.year} ${_endTime!.hour}:${_endTime!.minute}'
                        : 'Belum dipilih'),
                      trailing: TextButton(
                        onPressed: () => _selectDateTime(false),
                        child: const Text('Pilih'),
                      ),
                    ),
                  ),
                ],
              ),
            ]),
            const SizedBox(height: AppTheme.spacingLg),
            
            // File Upload Section
            _buildSection('Upload File', [
              // Questions File
              _buildFileUploadCard(
                title: 'File Soal (Questions)',
                icon: Icons.description,
                fileName: _questionsFileName,
                onPick: _pickQuestionsFile,
              ),
              const SizedBox(height: 16),
              // Answers File
              _buildFileUploadCard(
                title: 'File Kunci Jawaban (Answers)',
                icon: Icons.key,
                fileName: _answersFileName,
                onPick: _pickAnswersFile,
              ),
            ]),
            const SizedBox(height: AppTheme.spacingLg),
            
            // Preview Section
            if (_parsedMcQuestions.isNotEmpty || _parsedEssayQuestions.isNotEmpty)
              _buildSection('Preview (${_parsedMcQuestions.length + _parsedEssayQuestions.length} Soal)', [
                // MC Questions Preview
                if (_parsedMcQuestions.isNotEmpty) ...[
                  Text(
                    'Soal Pilihan Ganda (${_parsedMcQuestions.length})',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...List.generate(_parsedMcQuestions.length.clamp(0, 3), (index) {
                    final q = _parsedMcQuestions[index];
                    final answer = _mcAnswers[q['question_number']] ?? '?';
                    return Card(
                      child: ListTile(
                        title: Text('${index + 1}. ${q['question_text']}'),
                        subtitle: Text('Jawaban: $answer'),
                      ),
                    );
                  }),
                  if (_parsedMcQuestions.length > 3)
                    Text('...dan ${_parsedMcQuestions.length - 3} soal lainnya'),
                  const SizedBox(height: 16),
                ],
                
                // Essay Questions Preview
                if (_parsedEssayQuestions.isNotEmpty) ...[
                  Text(
                    'Soal Essay (${_parsedEssayQuestions.length})',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...List.generate(_parsedEssayQuestions.length.clamp(0, 3), (index) {
                    final q = _parsedEssayQuestions[index];
                    final answer = _essayAnswers[q['question_number']] ?? '';
                    return Card(
                      child: ListTile(
                        title: Text('${index + 1}. ${q['question_text']}'),
                        subtitle: Text('Keywords: $answer'),
                      ),
                    );
                  }),
                  if (_parsedEssayQuestions.length > 3)
                    Text('...dan ${_parsedEssayQuestions.length - 3} soal lainnya'),
                ],
              ]),
            
            // Error message
            if (_errorMessage != null)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  _errorMessage!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            
            const SizedBox(height: AppTheme.spacingLg),
            
            // Action Buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton(
                  onPressed: () => context.pop(),
                  child: const Text('Batal'),
                ),
                const SizedBox(width: 16),
                FilledButton.icon(
                  onPressed: (_parsedMcQuestions.isNotEmpty || _parsedEssayQuestions.isNotEmpty) && !_isSaving
                    ? _saveExam
                    : null,
                  icon: _isSaving 
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save),
                  label: Text(_isSaving ? 'Menyimpan...' : 'Simpan Ujian'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    
    return ResponsiveLayoutWrapper(
      mobileChild: Scaffold(
        appBar: AppBar(title: const Text('Import Questions')),
        body: body,
      ),
      webChild: Scaffold(
        body: body,
      ),
    );
  }

  Widget _buildSection(String title, List<Widget> children) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildFileUploadCard({
    required String title,
    required IconData icon,
    required String? fileName,
    required VoidCallback onPick,
  }) {
    return InkWell(
      onTap: onPick,
      child: Container(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        decoration: BoxDecoration(
          border: Border.all(
            color: fileName != null 
              ? Theme.of(context).colorScheme.primary
              : Theme.of(context).colorScheme.outline,
            width: fileName != null ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          color: fileName != null 
            ? Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.3)
            : null,
        ),
        child: Row(
          children: [
            Icon(
              fileName != null ? Icons.check_circle : icon,
              size: 40,
              color: fileName != null 
                ? Theme.of(context).colorScheme.primary
                : Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  Text(
                    fileName ?? 'Klik untuk memilih file',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.upload_file),
          ],
        ),
      ),
    );
  }

  void _showTemplateDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Download Template'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Gunakan template berikut untuk membuat soal:'),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.description),
              title: const Text('questions.txt'),
              subtitle: const Text('File soal'),
              trailing: const Icon(Icons.download),
              onTap: () {
                // Show questions template
                _showTemplateContent('questions');
              },
            ),
            ListTile(
              leading: const Icon(Icons.key),
              title: const Text('answers.txt'),
              subtitle: const Text('File kunci jawaban'),
              trailing: const Icon(Icons.download),
              onTap: () {
                // Show answers template
                _showTemplateContent('answers');
              },
            ),
          ],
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

  void _showTemplateContent(String type) {
    Navigator.pop(context); // Close dialog first
    
    String content = '';
    if (type == 'questions') {
      content = '''---MULTIPLE CHOICE---
1. Pertanyaan pertama?
a. Opsi A
b. Opsi B
c. Opsi C
d. Opsi D

---ESSAY---
2. Pertanyaan essay?
''';
    } else {
      content = '''---MULTIPLE CHOICE---
1. a

---ESSAY---
2. keyword1, keyword2, keyword3
''';
    }
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Template $type'),
        content: SingleChildScrollView(
          child: SelectableText(
            content,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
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

  Future<void> _selectDateTime(bool isStart) async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    
    if (date == null) return;
    
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    
    if (time == null) return;
    
    final dateTime = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    
    setState(() {
      if (isStart) {
        _startTime = dateTime;
      } else {
        _endTime = dateTime;
      }
    });
  }
}
