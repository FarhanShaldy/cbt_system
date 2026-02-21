import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../services/exam_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/responsive_layout_wrapper.dart';
import '../../providers/notification_provider.dart';

class ExamCreationScreen extends ConsumerStatefulWidget {
  const ExamCreationScreen({super.key});

  @override
  ConsumerState<ExamCreationScreen> createState() => _ExamCreationScreenState();
}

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
          sectionKey: ValueKey('essay_weight_${_mcWeight}'),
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
        // Load sample questions for the default subject
        _loadQuestions(_subjects.first['id']);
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
      // In a real implementation, you would load questions from a question bank
      // For now, we'll create subject-specific sample questions

      // Find the selected subject name for better context
      final selectedSubject = _subjects.firstWhere(
        (subject) => subject['id'] == subjectId,
        orElse: () => {'name': 'Umum'},
      );

      final subjectName = selectedSubject['name'].toString().toLowerCase();

      List<Map<String, dynamic>> sampleQuestions = _getSampleQuestionsForSubject(subjectName);

      setState(() {
        _mcQuestions = sampleQuestions;
      });
    } catch (e) {
      ref.read(notificationProvider.notifier).showError('Gagal memuat soal: ${e.toString()}');
    }
  }

  List<Map<String, dynamic>> _getSampleQuestionsForSubject(String subjectName) {
    switch (subjectName) {
      case 'matematika':
      case 'mathematics':
        return [
          {
            'question_text': 'Jika 2x + 5 = 13, maka nilai x adalah...',
            'question_type': 'MultipleChoice',
            'points': 1,
            'options': [
              {'option_text': '3', 'is_correct': false},
              {'option_text': '4', 'is_correct': true},
              {'option_text': '5', 'is_correct': false},
              {'option_text': '6', 'is_correct': false},
            ],
          },
          {
            'question_text': 'Luas segitiga dengan alas 12 cm dan tinggi 8 cm adalah...',
            'question_type': 'MultipleChoice',
            'points': 1,
            'options': [
              {'option_text': '48 cm²', 'is_correct': true},
              {'option_text': '56 cm²', 'is_correct': false},
              {'option_text': '64 cm²', 'is_correct': false},
              {'option_text': '96 cm²', 'is_correct': false},
            ],
          },
          {
            'question_text': 'Hasil dari √144 adalah...',
            'question_type': 'MultipleChoice',
            'points': 1,
            'options': [
              {'option_text': '11', 'is_correct': false},
              {'option_text': '12', 'is_correct': true},
              {'option_text': '13', 'is_correct': false},
              {'option_text': '14', 'is_correct': false},
            ],
          },
        ];

      case 'bahasa indonesia':
      case 'indonesian':
        return [
          {
            'question_text': 'Kalimat "Anak itu sedang membaca buku di perpustakaan" memiliki struktur...',
            'question_type': 'MultipleChoice',
            'points': 1,
            'options': [
              {'option_text': 'S-P-O-K', 'is_correct': false},
              {'option_text': 'S-P-O', 'is_correct': true},
              {'option_text': 'S-K-O-P', 'is_correct': false},
              {'option_text': 'P-O-S-K', 'is_correct': false},
            ],
          },
          {
            'question_text': 'Kata "berjalan" dalam kalimat "Dia berjalan ke sekolah" termasuk jenis kata...',
            'question_type': 'MultipleChoice',
            'points': 1,
            'options': [
              {'option_text': 'Kata benda', 'is_correct': false},
              {'option_text': 'Kata kerja', 'is_correct': true},
              {'option_text': 'Kata sifat', 'is_correct': false},
              {'option_text': 'Kata keterangan', 'is_correct': false},
            ],
          },
          {
            'question_text': 'Gaya bahasa yang menggunakan perbandingan dengan kata "seperti" atau "laksana" disebut...',
            'question_type': 'MultipleChoice',
            'points': 1,
            'options': [
              {'option_text': 'Personifikasi', 'is_correct': false},
              {'option_text': 'Simile', 'is_correct': true},
              {'option_text': 'Metafora', 'is_correct': false},
              {'option_text': 'Hiperbola', 'is_correct': false},
            ],
          },
        ];

      case 'Biologi':
      case 'Biology':
        return [
          {
            'question_text': 'Proses perubahan wujud dari gas menjadi cair disebut...',
            'question_type': 'MultipleChoice',
            'points': 1,
            'options': [
              {'option_text': 'Membeku', 'is_correct': false},
              {'option_text': 'Menyublim', 'is_correct': false},
              {'option_text': 'Mengembun', 'is_correct': true},
              {'option_text': 'Menguap', 'is_correct': false},
            ],
          },
          {
            'question_text': 'Planet yang dikenal sebagai "Planet Merah" adalah...',
            'question_type': 'MultipleChoice',
            'points': 1,
            'options': [
              {'option_text': 'Venus', 'is_correct': false},
              {'option_text': 'Mars', 'is_correct': true},
              {'option_text': 'Jupiter', 'is_correct': false},
              {'option_text': 'Saturnus', 'is_correct': false},
            ],
          },
          {
            'question_text': 'Bagian tumbuhan yang berfungsi untuk fotosintesis adalah...',
            'question_type': 'MultipleChoice',
            'points': 1,
            'options': [
              {'option_text': 'Akar', 'is_correct': false},
              {'option_text': 'Batang', 'is_correct': false},
              {'option_text': 'Daun', 'is_correct': true},
              {'option_text': 'Bunga', 'is_correct': false},
            ],
          },
        ];

      case 'sejarah':
      case 'history':
        return [
          {
            'question_text': 'Kerajaan Majapahah mencapai puncak kejayaannya pada masa pemerintahan...',
            'question_type': 'MultipleChoice',
            'points': 1,
            'options': [
              {'option_text': 'Raden Wijaya', 'is_correct': false},
              {'option_text': 'Hayam Wuruk', 'is_correct': true},
              {'option_text': 'Gajah Mada', 'is_correct': false},
              {'option_text': 'Tribhuwana Tunggadewi', 'is_correct': false},
            ],
          },
          {
            'question_text': 'Proklamasi Kemerdekaan Indonesia dibacakan pada tanggal...',
            'question_type': 'MultipleChoice',
            'points': 1,
            'options': [
              {'option_text': '15 Agustus 1945', 'is_correct': false},
              {'option_text': '16 Agustus 1945', 'is_correct': false},
              {'option_text': '17 Agustus 1945', 'is_correct': true},
              {'option_text': '18 Agustus 1945', 'is_correct': false},
            ],
          },
          {
            'question_text': 'Tokoh yang dikenal sebagai "Pahlawan Maritim" Indonesia adalah...',
            'question_type': 'MultipleChoice',
            'points': 1,
            'options': [
              {'option_text': 'Sultan Agung', 'is_correct': false},
              {'option_text': 'Raden Wijaya', 'is_correct': false},
              {'option_text': 'Raden Adjeng Kartini', 'is_correct': false},
              {'option_text': 'Admiral Cheng Ho', 'is_correct': false},
            ],
          },
        ];

      case 'bahasa inggris':
      case 'english':
        return [
          {
            'question_text': 'The sentence "She ___ to school every day" should be completed with...',
            'question_type': 'MultipleChoice',
            'points': 1,
            'options': [
              {'option_text': 'go', 'is_correct': true},
              {'option_text': 'goes', 'is_correct': false},
              {'option_text': 'going', 'is_correct': false},
              {'option_text': 'went', 'is_correct': false},
            ],
          },
          {
            'question_text': 'The opposite of "hot" is...',
            'question_type': 'MultipleChoice',
            'points': 1,
            'options': [
              {'option_text': 'warm', 'is_correct': false},
              {'option_text': 'cool', 'is_correct': false},
              {'option_text': 'cold', 'is_correct': true},
              {'option_text': 'boiling', 'is_correct': false},
            ],
          },
          {
            'question_text': 'Which sentence is correct? "I ___ my homework yesterday."',
            'question_type': 'MultipleChoice',
            'points': 1,
            'options': [
              {'option_text': 'do', 'is_correct': false},
              {'option_text': 'did', 'is_correct': true},
              {'option_text': 'does', 'is_correct': false},
              {'option_text': 'doing', 'is_correct': false},
            ],
          },
        ];

      default:
        // General questions for any subject
        return [
          {
            'question_text': 'Apa tujuan utama dari pembelajaran mata pelajaran ini?',
            'question_type': 'MultipleChoice',
            'points': 1,
            'options': [
              {'option_text': 'Meningkatkan pemahaman konsep dasar', 'is_correct': true},
              {'option_text': 'Menghafal semua materi', 'is_correct': false},
              {'option_text': 'Menyelesaikan tugas tepat waktu', 'is_correct': false},
              {'option_text': 'Mendapatkan nilai sempurna', 'is_correct': false},
            ],
          },
          {
            'question_text': 'Manakah yang termasuk keterampilan penting dalam mata pelajaran ini?',
            'question_type': 'MultipleChoice',
            'points': 1,
            'options': [
              {'option_text': 'Analisis dan sintesis', 'is_correct': true},
              {'option_text': 'Menghafal tanpa pemahaman', 'is_correct': false},
              {'option_text': 'Menulis ulang materi', 'is_correct': false},
              {'option_text': 'Membaca cepat saja', 'is_correct': false},
            ],
          },
          {
            'question_text': 'Bagaimana cara terbaik untuk memahami materi pelajaran?',
            'question_type': 'MultipleChoice',
            'points': 1,
            'options': [
              {'option_text': 'Berlatih secara teratur', 'is_correct': true},
              {'option_text': 'Belajar semalam sebelum ujian', 'is_correct': false},
              {'option_text': 'Mencatat semua kata pengajar', 'is_correct': false},
              {'option_text': 'Hanya membaca sekali', 'is_correct': false},
            ],
          },
        ];
    }
  }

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
    final questionController = TextEditingController(text: question['question_text']);
    
    // Load keywords from options (stored in database) or from keywords field
    List<dynamic> keywordsList = [];
    if (question['keywords'] != null) {
      // From local state (newly added)
      keywordsList = question['keywords'] as List<dynamic>;
    } else if (question['options'] != null) {
      // From database - extract option_text from options
      final options = question['options'] as List<dynamic>;
      keywordsList = options
          .where((o) => o['is_correct'] == true)
          .map((o) => o['option_text']?.toString() ?? '')
          .where((k) => k.isNotEmpty)
          .toList();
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
                    value: _examType,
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
                    value: _selectedStatus,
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
