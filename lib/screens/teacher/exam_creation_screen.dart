// ══════════════════════════════════════════════════════════════
// FILE   : exam_creation_screen.dart (DEPRECATED)
// Status : Digantikan oleh lib/screens/teacher/exam_creation/
// Alasan : File ini terlalu besar (2473 baris) dan telah dipecah
//          menjadi 11 file terstruktur. Lihat commit history untuk
//          detail perubahan. File ini hanya disimpan untuk referensi
//          historis sebelum dihapus.
// ══════════════════════════════════════════════════════════════

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:file_picker/file_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:archive/archive.dart';
import '../../services/exam_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/responsive_layout_wrapper.dart';
import '../../providers/notification_provider.dart';

class ExamCreationScreen extends ConsumerStatefulWidget {
  const ExamCreationScreen({super.key});

  @override
  ConsumerState<ExamCreationScreen> createState() => _ExamCreationScreenState();
}

// ========= SECTION: State Variables =========
// Fungsi : Semua state lokal screen sebelum refactoring
// Dipindahkan ke: exam_creation_notifier.dart → ExamCreationState
// =============================================
class _ExamCreationScreenState extends ConsumerState<ExamCreationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _durationController = TextEditingController(text: '60');
  static final SupabaseClient _supabase = Supabase.instance.client;

  String? _selectedSubjectId;
  String? _selectedClassId;
  String? _selectedExamTypeId;
  String _selectedStatus = 'Draft';  // Default to Draft
  String _examType = 'multiple_choice';  // 'multiple_choice', 'essay', 'campuran'
  DateTime? _startTime;
  DateTime? _endTime;
  bool _isLoading = false;
  bool _randomizeQuestions = false;
  bool _showResultsImmediately = true;
  int _mcWeight = 50;  // Default 50%, essay will be 100 - mcWeight

  List<Map<String, dynamic>> _subjects = [];
  List<Map<String, dynamic>> _classes = [];
  List<Map<String, dynamic>> _examTypes = [];
  List<Map<String, dynamic>> _mcQuestions = [];
  List<Map<String, dynamic>> _essayQuestions = [];
  
  // File upload state - support both mobile (File) and web (bytes)
  File? _questionsFile;
  File? _answersFile;
  Uint8List? _questionsBytes;
  Uint8List? _answersBytes;
  String? _questionsFileName;
  String? _answersFileName;
  
  // Parsed questions from file
  List<Map<String, dynamic>> _parsedMcQuestions = [];
  List<Map<String, dynamic>> _parsedEssayQuestions = [];
  Map<int, String> _mcAnswers = {};
  Map<int, String> _essayAnswers = {};
  bool _isParsing = false;
  String? _errorMessage;

  // Helper getter untuk backward compatibility
  List<Map<String, dynamic>> get _questions {
    if (_examType == 'essay') {
      return _essayQuestions;
    } else if (_examType == 'campuran') {
      return [..._mcQuestions, ..._essayQuestions];
    }
    return _mcQuestions;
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
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              icon,
              style: const TextStyle(fontSize: 20),
            ),
            const SizedBox(width: AppTheme.spacingSm),
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: isSelected 
                  ? Theme.of(context).colorScheme.onPrimary
                  : Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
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

  // Dialog untuk input bobot
  void _showWeightInputDialog() {
    final controller = TextEditingController(text: _mcWeight.toString());
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Set Bobot PG'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Bobot PG (%)',
            suffixText: '%',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              final value = int.tryParse(controller.text);
              if (value != null && value >= 0 && value <= 100) {
                setState(() {
                  _mcWeight = value;
                });
              }
              Navigator.pop(context);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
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
                  color: Theme.of(context).colorScheme.surfaceContainer,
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
                  color: Theme.of(context).colorScheme.surfaceContainer,
                  child: ListTile(
                    title: Text('Soal ${index + 1}'),
                    subtitle: Text(question['question_text'], maxLines: 2, overflow: TextOverflow.ellipsis),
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

  // Handler methods untuk MC questions
  void _addMCQuestion() { _addQuestion(); }
  void _editMCQuestion(int index) {
    showDialog(
      context: context,
      builder: (context) => _buildEditQuestionDialog(index),
    );
  }
  void _deleteMCQuestion(int index) { setState(() { _mcQuestions.removeAt(index); }); }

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
  void _deleteEssayQuestion(int index) { setState(() { _essayQuestions.removeAt(index); }); }

  // ========= SECTION: initState / loadInitialData =========
  // Fungsi : Memuat subjects, classes, examTypes dari Supabase
  //          dan menginisialisasi waktu default (+1 jam & +2 jam dari sekarang)
  // Dipindahkan ke: exam_creation_notifier.dart → loadInitialData()
  // =========================================================
  @override
  void initState() {
    super.initState();
    _loadInitialData();
    _setDefaultTimes();
  }

  Future<void> _loadInitialData() async {
    try {
      // Load subjects, classes, and exam types
      final subjects = await _supabase
          .from('subjects')
          .select('id, name')
          .order('name');

      final classes = await _supabase
          .from('classes')
          .select('id, name, grade_level')
          .order('grade_level, name');

      final examTypes = await _supabase
          .from('exam_types')
          .select('id, name, duration_minutes')
          .order('name');

      setState(() {
        _subjects = List<Map<String, dynamic>>.from(subjects);
        _classes = List<Map<String, dynamic>>.from(classes);
        _examTypes = List<Map<String, dynamic>>.from(examTypes);
      });

      // Set default selections if available
      if (_examTypes.isNotEmpty) {
        _selectedExamTypeId = _examTypes.first['id'];
        _durationController.text = _examTypes.first['duration_minutes']
            .toString();
      }

      if (_subjects.isNotEmpty) {
        _selectedSubjectId = _subjects.first['id'];
        // Initialize with empty questions - user can add manually or import
        setState(() {
          _mcQuestions = [];
          _essayQuestions = [];
        });
      }

      if (_classes.isNotEmpty) {
        _selectedClassId = _classes.first['id'];
      }
    } catch (e) {
      ref.read(notificationProvider.notifier).showError('Gagal memuat data: ${e.toString()}');
    }
  }

  void _setDefaultTimes() {
    final nowUtc = DateTime.now().toUtc();
    setState(() {
      _startTime = nowUtc.add(const Duration(hours: 1));
      _endTime = nowUtc.add(const Duration(hours: 2));
    });
  }

  Future<void> _loadQuestions(String subjectId) async {
    try {
      // Clear questions when subject changes - user can add manually or import
      setState(() {
        _mcQuestions = [];
        _essayQuestions = [];
      });
    } catch (e) {
      ref.read(notificationProvider.notifier).showError('Gagal memuat soal: ${e.toString()}');
    }
  }

  // ========= METHOD: _createExam =========
  // Fungsi : Validasi bisnis + auto-kalkulasi mc_weight + kirim ke ExamService
  //          + simpan soal via _saveQuestions
  // Dipindahkan ke: exam_creation_notifier.dart → createExam()
  // =======================================
  Future<void> _createExam() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Validasi berdasarkan jenis ujian
    if (_examType == 'multiple_choice' && _mcQuestions.isEmpty) {
      ref.read(notificationProvider.notifier).showError('Harus ada minimal 1 soal Pilihan Ganda');
      return;
    } else if (_examType == 'essay' && _essayQuestions.isEmpty) {
      ref.read(notificationProvider.notifier).showError('Harus ada minimal 1 soal Essay');
      return;
    } else if (_examType == 'campuran' && _mcQuestions.isEmpty && _essayQuestions.isEmpty) {
      ref.read(notificationProvider.notifier).showError('Harus ada minimal 1 soal');
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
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
        'max_attempts': 1,
        // Auto-calculate mc_weight based on question types
        'mc_weight': _mcQuestions.isNotEmpty && _essayQuestions.isEmpty
            ? 100  // Only MC -> 100%
            : _mcQuestions.isEmpty && _essayQuestions.isNotEmpty
                ? 0   // Only Essay -> 0%
                : _mcQuestions.isEmpty && _essayQuestions.isEmpty
                    ? 50  // No questions -> default 50%
                    : _mcWeight,  // Both have questions -> use user input
      };

      final createdExam = await ExamService.createExam(examData);

      // Save questions for the exam
      await _saveQuestions(createdExam['id']);

      if (mounted) {
        ref.read(notificationProvider.notifier).showSuccess('Ujian berhasil dibuat!');
        // Navigate to exam list or exam details
        context.go('/teacher/dashboard');
      }
    } catch (e) {
      ref.read(notificationProvider.notifier).showError('Gagal membuat ujian: ${e.toString()}');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _addQuestion() {
    showDialog(context: context, builder: (context) => _buildQuestionDialog());
  }

  // ========= METHOD: _buildQuestionDialog / _buildEditQuestionDialog =========
  // Fungsi : Dialog tambah dan edit soal pilihan ganda (4 opsi A-D)
  // Dipindahkan ke: sections/questions/mc_question_dialog.dart
  // ==========================================================================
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
                  'options': List.generate(
                    4,
                    (index) => {
                      'option_text': optionControllers[index].text.trim(),
                      'is_correct': index == correctOption,
                    },
                  ),
                };

                this.setState(() {
                  if (_examType == 'multiple_choice') {
                    _mcQuestions.add(newQuestion);
                  } else if (_examType == 'essay') {
                    _essayQuestions.add(newQuestion);
                  } else if (_examType == 'campuran') {
                    _mcQuestions.add(newQuestion);
                  }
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

  // ========= METHOD: _buildEssayQuestionDialog / _buildEditEssayQuestionDialog ===
  // Fungsi : Dialog tambah dan edit soal essay dengan kata kunci dan poin
  // Dipindahkan ke: sections/questions/essay_question_dialog.dart
  // ================================================================================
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
                    'is_correct': true, // All keywords are correct answers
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
    
    // DEBUG: Log what's actually in the question
    debugPrint('=== DEBUG: Edit Essay Dialog ===');
    debugPrint('Question index: $index');
    debugPrint('question keys: ${question.keys.toList()}');
    debugPrint('question["keywords"]: ${question['keywords']}');
    debugPrint('question["keywords"] type: ${question['keywords']?.runtimeType}');
    debugPrint('question["options"]: ${question['options']}');
    debugPrint('question["question_text"]: ${question['question_text']}');
    debugPrint('=================================');
    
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

  void _editQuestion(int index) {
    showDialog(
      context: context,
      builder: (context) => _buildEditQuestionDialog(index),
    );
  }

  Widget _buildEditQuestionDialog(int index) {
    final question = _mcQuestions[index];
    final questionController = TextEditingController(text: question['question_text']);

    // Get existing options
    final options = question['options'] as List;
    final optionControllers = [
      TextEditingController(text: options[0]['option_text']),
      TextEditingController(text: options[1]['option_text']),
      TextEditingController(text: options[2]['option_text']),
      TextEditingController(text: options[3]['option_text']),
    ];

    // Find which option is correct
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
                              labelText:
                                  'Opsi ${String.fromCharCode(65 + index)}',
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
                  'question_text': questionController.text.trim(),
                  'question_type': 'MultipleChoice',
                  'points': 1,
                  'options': List.generate(
                    4,
                    (index) => {
                      'option_text': optionControllers[index].text.trim(),
                      'is_correct': index == correctOption,
                    },
                  ),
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

  @override
  Widget build(BuildContext context) {
    // Responsive design: Detect small screens
    final Size screenSize = MediaQuery.of(context).size;
    final bool isSmallScreen = screenSize.width < 400;

    final layout = PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          _handleBackAction(context);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Buat Ujian Baru'),
          leading: MediaQuery.of(context).size.width < 768
              ? IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => _handleBackAction(context),
                )
              : null,
          actions: [
            if (!_isLoading)
              TextButton(
                onPressed: () => _handleBackAction(context),
                child: const Text('Batal'),
              ),
            IconButton(
              onPressed: _createExam,
              icon: _isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check),
              tooltip: 'Buat Ujian',
            ),
          ],
        ),
        body: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: EdgeInsets.all(isSmallScreen ? 16.0 : AppTheme.spacingLg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Basic Information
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

                // Exam Configuration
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
                          width: 200, // Fixed width yang aman untuk 360px screen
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
                        if (value != null) {
                          _loadQuestions(value);
                        }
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
                          width: 200, // Fixed width yang aman untuk 360px screen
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
                          width: 200, // Fixed width yang aman untuk 360px screen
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
                          final selectedType = _examTypes.firstWhere(
                            (t) => t['id'] == value,
                          );
                          _durationController.text =
                              selectedType['duration_minutes'].toString();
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
                          width: 200, // Fixed width yang aman untuk 360px screen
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
                          width: 200, // Fixed width yang aman untuk 360px screen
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
                          width: 200, // Fixed width yang aman untuk 360px screen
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
                          width: 200, // Fixed width yang aman untuk 360px screen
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

                // Schedule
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

                // Settings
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
                    subtitle: const Text(
                      'Siswa bisa melihat hasil setelah selesai',
                    ),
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

                // Upload File Section
                _buildSection('Upload File', [
                  // Questions File
                  _buildFileUploadCard(
                    title: 'File Soares (Questions)',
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
                  const SizedBox(height: 16),
                  // Download template button
                  OutlinedButton.icon(
                    onPressed: _showTemplateDialog,
                    icon: const Icon(Icons.download),
                    label: const Text('Download Template'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 48),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Upload/Parse button
                  FilledButton.icon(
                    onPressed: _isParsing ? null : _parseFiles,
                    icon: _isParsing 
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.upload),
                    label: Text(_isParsing ? 'Memproses...' : 'Upload & Preview'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(double.infinity, 48),
                    ),
                  ),
                  // Error message
                  if (_errorMessage != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _errorMessage!,
                      style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 12),
                    ),
                  ],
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
        ),
      ),
    );

  return ResponsiveLayoutWrapper(
    mobileChild: layout,
    webChild: layout,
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

  // ============ FILE UPLOAD METHODS ============
  
  // Pick questions file
  Future<void> _pickQuestionsFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['txt', 'docx'],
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
        allowedExtensions: ['txt', 'docx'],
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
      }
    } catch (e) {
      debugPrint('Error picking answers file: $e');
      ref.read(notificationProvider.notifier).showError('Gagal memilih file kunci jawaban');
    }
  }

  // Widget: File upload card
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

  // ========= SECTION: Build - Upload File =========
  // Fungsi : Upload file soal & kunci jawaban (.txt/.docx), parsing, preview
  // Dipindahkan ke: sections/file_upload_section.dart
  // ================================================
  // Show template dialog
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
                _showTemplateContent('questions');
              },
            ),
            ListTile(
              leading: const Icon(Icons.key),
              title: const Text('answers.txt'),
              subtitle: const Text('File kunci jawaban'),
              trailing: const Icon(Icons.download),
              onTap: () {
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

  // Show template content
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

  // ============ FILE PARSING METHODS ============

  // Parse both questions and answers files
  Future<void> _parseFiles() async {
    if ((_questionsFile == null && _questionsBytes == null) || 
        (_answersFile == null && _answersBytes == null)) {
      ref.read(notificationProvider.notifier).showError('Pilih file soal dan kunci jawaban terlebih dahulu');
      return;
    }
    
    setState(() {
      _isParsing = true;
      _errorMessage = null;
    });
    
    try {
      // Read files - handle both web (bytes) and mobile (file)
      // Detect file extension to use appropriate parser
      String questionsContent;
      String answersContent;
      
      // Get file extensions
      final questionsExt = _questionsFileName?.split('.').last.toLowerCase() ?? '';
      final answersExt = _answersFileName?.split('.').last.toLowerCase() ?? '';
      
      // Validate file extensions
      if (questionsExt != 'txt' && questionsExt != 'docx') {
        ref.read(notificationProvider.notifier).showError('Ekstensi file soal tidak didukung. Gunakan .txt atau .docx');
        setState(() => _isParsing = false);
        return;
      }
      if (answersExt != 'txt' && answersExt != 'docx') {
        ref.read(notificationProvider.notifier).showError('Ekstensi file kunci jawaban tidak didukung. Gunakan .txt atau .docx');
        setState(() => _isParsing = false);
        return;
      }
      
      // Parse questions file
      if (questionsExt == 'docx') {
        // Parse DOCX file
        if (_questionsBytes != null) {
          questionsContent = _parseDocxToText(_questionsBytes!);
        } else {
          final bytes = await _questionsFile!.readAsBytes();
          questionsContent = _parseDocxToText(bytes);
        }
      } else {
        // Parse TXT file (plain text)
        if (_questionsBytes != null) {
          questionsContent = String.fromCharCodes(_questionsBytes!);
        } else {
          questionsContent = await _questionsFile!.readAsString();
        }
      }
      
      // Parse answers file
      if (answersExt == 'docx') {
        // Parse DOCX file
        if (_answersBytes != null) {
          answersContent = _parseDocxToText(_answersBytes!);
        } else {
          final bytes = await _answersFile!.readAsBytes();
          answersContent = _parseDocxToText(bytes);
        }
      } else {
        // Parse TXT file (plain text)
        if (_answersBytes != null) {
          answersContent = String.fromCharCodes(_answersBytes!);
        } else {
          answersContent = await _answersFile!.readAsString();
        }
      }
      
      // Parse questions
      final parsedQuestions = _parseQuestions(questionsContent);
      
      // Parse answers
      final parsedAnswers = _parseAnswers(answersContent);
      
      // Add answers to questions and add to main lists
      final mcQuestionsWithAnswers = <Map<String, dynamic>>[];
      final mcAnswersMap = parsedAnswers['mc'] ?? {};
      
      for (var q in (parsedQuestions['mc'] ?? [])) {
        // Convert options from List<String> to List<Map> format
        final optionsList = q['options'] as List<String>? ?? [];
        final correctAnswerLetter = mcAnswersMap[q['question_number']] ?? '';
        
        final formattedOptions = <Map<String, dynamic>>[];
        for (int i = 0; i < optionsList.length; i++) {
          final optionLetter = String.fromCharCode(97 + i); // a, b, c, d
          formattedOptions.add({
            'option_text': optionsList[i],
            'is_correct': optionLetter == correctAnswerLetter.toLowerCase(),
          });
        }
        
        q['options'] = formattedOptions;
        mcQuestionsWithAnswers.add(q);
      }
      
      final essayQuestionsWithAnswers = <Map<String, dynamic>>[];
      final essayAnswersMap = parsedAnswers['essay'] ?? {};
      
      for (var q in (parsedQuestions['essay'] ?? [])) {
        final qNum = q['question_number'] as int;
        final answer = essayAnswersMap[qNum] ?? '';
        
        // DEBUG: Log parsing details
        debugPrint('=== DEBUG: Essay Import Parsing ===');
        debugPrint('qNum: $qNum');
        debugPrint('answer: "$answer"');
        debugPrint('essayAnswersMap keys: ${essayAnswersMap.keys.toList()}');
        debugPrint('essayAnswersMap[$qNum]: "${essayAnswersMap[qNum]}"');
        debugPrint('===================================');
        
        // Store keywords as List<dynamic> for edit dialog compatibility
        q['keywords'] = answer.split(',').map((e) => e.trim()).toList().cast<dynamic>();
        essayQuestionsWithAnswers.add(q);
      }
      
      setState(() {
        // Add parsed questions to main lists
        _mcQuestions.addAll(mcQuestionsWithAnswers);
        _essayQuestions.addAll(essayQuestionsWithAnswers);
        // Also store in parsed lists for reference
        _parsedMcQuestions = mcQuestionsWithAnswers;
        _parsedEssayQuestions = essayQuestionsWithAnswers;
        _mcAnswers = Map<int, String>.from(parsedAnswers['mc'] ?? {});
        _essayAnswers = Map<int, String>.from(parsedAnswers['essay'] ?? {});
        _isParsing = false;
      });
      
      debugPrint('Parsed ${_parsedMcQuestions.length} MC questions and ${_parsedEssayQuestions.length} Essay questions');
      
      ref.read(notificationProvider.notifier).showSuccess('Berhasil memproses ${_parsedMcQuestions.length + _parsedEssayQuestions.length} soal');
      
    } catch (e) {
      setState(() {
        _errorMessage = 'Error parsing files: $e';
        _isParsing = false;
      });
      debugPrint('Error parsing files: $e');
      ref.read(notificationProvider.notifier).showError('Gagal memproses file: $e');
    }
  }

  // Parse questions content
  Map<String, List<Map<String, dynamic>>> _parseQuestions(String content) {
    final result = <String, List<Map<String, dynamic>>>{
      'mc': [],
      'essay': [],
    };
    
    try {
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
          if (currentSection == 'mc' && currentQuestion != null && currentOptions.isNotEmpty) {
            currentQuestion['options'] = currentOptions;
            result['mc']!.add(currentQuestion);
            currentQuestion = null;
            currentOptions = [];
          }
          currentSection = 'mc';
          continue;
        } else if (line.toUpperCase().contains('---ESSAY---')) {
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
        
        if (line.isEmpty) continue;
        
        if (currentSection == 'mc') {
          final questionMatch = RegExp(r'^(\d+)[\.\)]\s*(.+)').firstMatch(line);
          if (questionMatch != null) {
            if (currentQuestion != null && currentOptions.isNotEmpty) {
              currentQuestion['options'] = currentOptions;
              result['mc']!.add(currentQuestion);
            }
            
            currentQuestionNum = int.parse(questionMatch.group(1)!);
            currentQuestion = {
              'question_number': currentQuestionNum,
              'question_type': 'MultipleChoice',
              'question_text': questionMatch.group(2)!.trim(),
              'points': 1,
            };
            currentOptions = [];
          }
          else if (currentQuestion != null) {
            final optionMatch = RegExp(r'^([a-dA-D])[\.\)]\s*(.+)').firstMatch(line);
            if (optionMatch != null) {
              currentOptions.add(optionMatch.group(2)!.trim());
            }
          }
        }
        else if (currentSection == 'essay') {
          final questionMatch = RegExp(r'^(\d+)[\.\)]\s*(.+)').firstMatch(line);
          if (questionMatch != null) {
            if (currentQuestion != null) {
              result['essay']!.add(currentQuestion);
            }
            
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
        
        if (line.toUpperCase().contains('---MULTIPLE CHOICE---') || 
            line.toUpperCase().contains('---MC---')) {
          currentSection = 'mc';
          continue;
        } else if (line.toUpperCase().contains('---ESSAY---')) {
          currentSection = 'essay';
          continue;
        }
        
        if (line.isEmpty) continue;
        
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

  // Parse DOCX file to text
  String _parseDocxToText(Uint8List bytes) {
    try {
      final archive = ZipDecoder().decodeBytes(bytes);
      
      // Find word/document.xml in the archive
      final documentFile = archive.findFile('word/document.xml');
      if (documentFile == null) {
        throw Exception('Invalid DOCX file: word/document.xml not found');
      }
      
      final documentXml = String.fromCharCodes(documentFile.content);
      return _extractTextFromDocxXml(documentXml);
    } catch (e) {
      debugPrint('Error parsing DOCX: $e');
      rethrow;
    }
  }

  // Extract text from DOCX XML content
  String _extractTextFromDocxXml(String xmlContent) {
    final StringBuffer textBuffer = StringBuffer();
    
    // Parse paragraphs (<w:p>)
    final paragraphRegex = RegExp(r'<w:p[^>]*>(.*?)</w:p>', dotAll: true);
    final paragraphs = paragraphRegex.allMatches(xmlContent);
    
    for (var paraMatch in paragraphs) {
      final paraContent = paraMatch.group(1) ?? '';
      
      // Extract text runs (<w:t>)
      final textRegex = RegExp(r'<w:t[^>]*>(.*?)</w:t>');
      final textMatches = textRegex.allMatches(paraContent);
      
      for (var textMatch in textMatches) {
        textBuffer.write(textMatch.group(1) ?? '');
      }
      
      // Add newline after each paragraph
      textBuffer.writeln();
    }
    
    return textBuffer.toString();
  }

  // Widget: Preview section for imported questions
  Widget _buildImportPreviewSection(
    String title,
    List<Map<String, dynamic>> questions,
    Map<int, String> answers,
    IconData icon,
  ) {
    final isMc = icon == Icons.radio_button_checked;
    
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(
          color: Theme.of(context).colorScheme.primary,
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 8),
              Text(
                title,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const Divider(height: 16),
          ...questions.take(5).map((q) {
            final qNum = q['question_number'] as int;
            final qText = q['question_text'] as String;
            final answer = answers[qNum] ?? '?';
            
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$qNum. $qText',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 4),
                  if (isMc) ...[
                    Text(
                      'Jawaban: ${answer.toUpperCase()}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    // Show options
                    if (q['options'] != null) ...[
                      const SizedBox(height: 4),
                      ...List.generate((q['options'] as List).length, (i) {
                        final opt = (q['options'] as List)[i] as String;
                        final optLetter = String.fromCharCode(97 + i); // a, b, c, d
                        return Text(
                          '  $optLetter. $opt',
                          style: Theme.of(context).textTheme.bodySmall,
                        );
                      }),
                    ],
                  ] else ...[
                    Text(
                      'Keyword: $answer',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ],
              ),
            );
          }),
          if (questions.length > 5)
            Text(
              '...dan ${questions.length - 5} soal lainnya',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontStyle: FontStyle.italic,
              ),
            ),
        ],
      ),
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

    if (time == null) return;

    // Create WIB DateTime from user selection
    final selectedWibDateTime = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );

    // Convert WIB selection to UTC for storage
    final selectedUtcDateTime = _convertWibToUtc(selectedWibDateTime);

    setState(() {
      if (isStartTime) {
        _startTime = selectedUtcDateTime;
        // Ensure end time is after start time
        if (_endTime == null || _endTime!.isBefore(selectedUtcDateTime)) {
          _endTime = selectedUtcDateTime.add(const Duration(minutes: 60));
        }
      } else {
        _endTime = selectedUtcDateTime;
        // Ensure start time is before end time
        if (_startTime == null || _startTime!.isAfter(selectedUtcDateTime)) {
          _startTime = selectedUtcDateTime.subtract(const Duration(minutes: 60));
        }
      }
    });
  }

  String _formatDateTime(DateTime? dateTime) {
    if (dateTime == null) return 'Pilih waktu';

    // Responsive format: Check screen size
    final Size screenSize = MediaQuery.of(context).size;
    final bool isSmallScreen = screenSize.width < 400;

    // Convert UTC to WIB for display
    DateTime wibTime = _convertUtcToWib(dateTime);

    if (isSmallScreen) {
      // Compact format: "06/01 14:30" (9 chars)
      return '${wibTime.day.toString().padLeft(2, '0')}/${wibTime.month.toString().padLeft(2, '0')} ${wibTime.hour.toString().padLeft(2, '0')}:${wibTime.minute.toString().padLeft(2, '0')}';
    } else {
      // Full format: "06/01/2026 14:30 WIB" (20 chars)
      return '${wibTime.day.toString().padLeft(2, '0')}/${wibTime.month.toString().padLeft(2, '0')}/${wibTime.year} ${wibTime.hour.toString().padLeft(2, '0')}:${wibTime.minute.toString().padLeft(2, '0')} WIB';
    }
  }

  // Convert UTC DateTime to WIB DateTime for display
  DateTime _convertUtcToWib(DateTime utcDateTime) {
    // WIB is UTC+7
    return utcDateTime.add(const Duration(hours: 7));
  }

  // Convert WIB DateTime to UTC DateTime for storage
  DateTime _convertWibToUtc(DateTime wibDateTime) {
    // WIB is UTC+7, so subtract 7 hours to get UTC
    return wibDateTime.subtract(const Duration(hours: 7));
  }

  // ========= METHOD: _saveQuestions =========
  // Fungsi : Simpan semua soal MC dan Essay ke Supabase
  // Dipindahkan ke: exam_creation_notifier.dart → _saveQuestions()
  // ==========================================
  Future<void> _saveQuestions(String examId) async {
    try {
      // Save Multiple Choice questions
      for (int i = 0; i < _mcQuestions.length; i++) {
        final question = _mcQuestions[i];

        // Insert question
        final questionData = {
          'exam_id': examId,
          'question_text': question['question_text'],
          'question_type': question['question_type'],
          'points': question['points'],
          'question_number': i + 1,
        };

        final createdQuestion = await _supabase
            .from('questions')
            .insert(questionData)
            .select()
            .single();

        // Insert options for this question
        final options = question['options'] as List;
        for (int j = 0; j < options.length; j++) {
          final option = options[j];
          final optionData = {
            'question_id': createdQuestion['id'],
            'option_text': option['option_text'],
            'is_correct': option['is_correct'],
          };

          await _supabase.from('options').insert(optionData);
        }
      }

      // Save Essay questions
      final mcCount = _mcQuestions.length;
      for (int i = 0; i < _essayQuestions.length; i++) {
        final question = _essayQuestions[i];

        // Insert question
        final questionData = {
          'exam_id': examId,
          'question_text': question['question_text'],
          'question_type': question['question_type'],
          'points': question['points'],
          'question_number': mcCount + i + 1,
        };

        final createdQuestion = await _supabase
            .from('questions')
            .insert(questionData)
            .select()
            .single();

        // Insert keywords as a SINGLE option row with JSON array for this question (for grading)
        final keywords = question['keywords'] as List<dynamic>;
        // Store all keywords as JSON array in a single option row
        final optionData = {
          'question_id': createdQuestion['id'],
          'option_text': jsonEncode(keywords), // Store as JSON array
          'is_correct': true, // All keywords are correct answers
        };

        await _supabase.from('options').insert(optionData);
      }
    } catch (e) {
      debugPrint('Error saving questions: $e');
      throw Exception('Gagal menyimpan soal: ${e.toString()}');
    }
  }

  Future<void> _handleBackAction(BuildContext context) async {
    // Check if there are unsaved changes
    bool hasUnsavedChanges =
        _titleController.text.trim().isNotEmpty ||
        _descriptionController.text.trim().isNotEmpty ||
        _selectedSubjectId != null ||
        _selectedClassId != null ||
        _selectedExamTypeId != null ||
        _mcQuestions.isNotEmpty ||
        _essayQuestions.isNotEmpty;

    if (!hasUnsavedChanges) {
      // No unsaved changes, navigate back immediately
      if (context.mounted) {
        context.go('/teacher/exams');
      }
      return;
    }

    // Show confirmation dialog for unsaved changes
    final shouldLeave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Perubahan Belum Disimpan'),
        content: const Text(
          'Anda memiliki perubahan yang belum disimpan. Apakah Anda yakin ingin kembali tanpa menyimpan?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              'Kembali',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        ],
      ),
    );

    if (shouldLeave == true && context.mounted) {
      context.go('/teacher/exams');
    }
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
