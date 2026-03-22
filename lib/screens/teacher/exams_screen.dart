// Teacher exams list screen
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../theme/app_theme.dart';
import '../../widgets/responsive_layout_wrapper.dart';

class TeacherExamsScreen extends ConsumerStatefulWidget {
  const TeacherExamsScreen({super.key});

  @override
  ConsumerState<TeacherExamsScreen> createState() => _TeacherExamsScreenState();
}

class _TeacherExamsScreenState extends ConsumerState<TeacherExamsScreen> {
  static final SupabaseClient _supabase = Supabase.instance.client;
  List<Map<String, dynamic>> _exams = [];
  List<Map<String, dynamic>> _filteredExams = [];
  bool _isLoading = true;
  String? _error;

  // Search and filter variables
  final TextEditingController _searchController = TextEditingController();
  String _selectedSubject = 'Semua';
  String _selectedClass = 'Semua';
  String _selectedStatus = 'Semua';
  String _selectedExamType = 'Semua';

  // Filter options
  List<Map<String, dynamic>> _subjects = [];
  List<Map<String, dynamic>> _classes = [];
  List<Map<String, dynamic>> _statuses = [];
  List<Map<String, dynamic>> _examTypes = [];

  @override
  void initState() {
    super.initState();
    _loadExams();
    _loadFilterOptions();
    _searchController.addListener(_applyFilters);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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
        _filteredExams = List<Map<String, dynamic>>.from(response);
        _isLoading = false;

        // Debug print untuk melihat structure exam data dan semua status values
        if (_exams.isNotEmpty) {
          debugPrint('First exam data structure: ${_exams.first}');

          // Print semua status values yang ada
          final allStatuses = _exams.map((exam) => exam['status']?.toString() ?? 'NULL').toSet().toList();
          debugPrint('All status values in database: $allStatuses');
        }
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
          // Also update filtered exams if this exam is in the list
          final filteredIndex = _filteredExams.indexWhere((exam) => exam['id'] == examId);
          if (filteredIndex != -1) {
            _filteredExams[filteredIndex]['question_count'] = response.length;
          }
        });
      }
    } catch (e) {
      // If we can't load question counts, just continue with 0
      debugPrint('Error loading question counts: $e');
    }
  }

  String _formatDateTime(String? dateTimeStr, bool isSmallScreen) {
    if (dateTimeStr == null) return 'N/A';
    final dateTime = DateTime.parse(dateTimeStr);
    // Convert UTC to WIB for display
    DateTime wibTime = _convertUtcToWib(dateTime);

    if (isSmallScreen) {
      // Compact format: "06/01 14:30" (9 characters vs 18+)
      return '${wibTime.day.toString().padLeft(2, '0')}/${wibTime.month.toString().padLeft(2, '0')} ${wibTime.hour.toString().padLeft(2, '0')}:${wibTime.minute.toString().padLeft(2, '0')}';
    } else {
      // Full format: "06/01/2026 14:30 WIB"
      return '${wibTime.day.toString().padLeft(2, '0')}/${wibTime.month.toString().padLeft(2, '0')}/${wibTime.year} ${wibTime.hour.toString().padLeft(2, '0')}:${wibTime.minute.toString().padLeft(2, '0')} WIB';
    }
  }

  // Convert UTC DateTime to WIB DateTime for display
  DateTime _convertUtcToWib(DateTime utcDateTime) {
    // WIB is UTC+7
    return utcDateTime.add(const Duration(hours: 7));
  }

  // Load filter options from database
  Future<void> _loadFilterOptions() async {
    try {
      // Load subjects
      final subjectsResponse = await _supabase
          .from('subjects')
          .select('id, name')
          .order('name');

      // Load classes
      final classesResponse = await _supabase
          .from('classes')
          .select('id, name')
          .order('name');

      // Load exam types
      final examTypesResponse = await _supabase
          .from('exam_types')
          .select('id, name')
          .order('name');

      setState(() {
        // Sort subjects alphabetically by name
        _subjects = List<Map<String, dynamic>>.from(subjectsResponse)
          ..sort((a, b) => (a['name'] as String).compareTo(b['name'] as String));

        // Sort classes alphabetically by name
        _classes = List<Map<String, dynamic>>.from(classesResponse)
          ..sort((a, b) => (a['name'] as String).compareTo(b['name'] as String));

        // Sort exam types alphabetically by name
        _examTypes = List<Map<String, dynamic>>.from(examTypesResponse)
          ..sort((a, b) => (a['name'] as String).compareTo(b['name'] as String));

        // Sort statuses alphabetically by name (keep "Semua" at top)
        _statuses = [
          {'id': 'Semua', 'name': 'Semua'},        // value: 'Semua', display: 'Semua'
          {'id': 'Active', 'name': 'Aktif'},       // value: 'Active', display: 'Aktif'
          {'id': 'Draft', 'name': 'Draft'},        // value: 'Draft', display: 'Draft'
          {'id': 'Scheduled', 'name': 'Terjadwal'}, // value: 'Scheduled', display: 'Terjadwal'
        ];

        // Sort statuses (excluding "Semua") alphabetically by display name
        List<Map<String, dynamic>> sortedStatuses = _statuses.skip(1).toList()
          ..sort((a, b) => (a['name'] as String).compareTo(b['name'] as String));
        _statuses = [_statuses.first] + sortedStatuses;

        // Data successfully loaded and sorted alphabetically
        debugPrint('Filter options loaded and sorted successfully');
      });
    } catch (e) {
      debugPrint('Error loading filter options: $e');
    }
  }

  // Apply search and filters
  void _applyFilters() {
    debugPrint('Applying filters - Subject: $_selectedSubject, Class: $_selectedClass, Status: $_selectedStatus, Exam Type: $_selectedExamType');
    debugPrint('Total exams before filter: ${_exams.length}');

    setState(() {
      _filteredExams = _exams.where((exam) {
        // Debug print untuk setiap exam
        final examTitle = exam['title']?.toString() ?? '';
        final examSubject = exam['subjects']?['name']?.toString() ?? '';
        final examClass = exam['classes']?['name']?.toString() ?? '';
        final examStatus = exam['status']?.toString() ?? '';
        final examType = exam['exam_types']?['name']?.toString() ?? '';

        debugPrint('Checking exam: $examTitle - Subject: $examSubject, Class: $examClass, Status: $examStatus, Exam Type: $examType');

        // Search filter
        final searchTerm = _searchController.text.toLowerCase();
        final titleMatch = examTitle.toLowerCase().contains(searchTerm);
        final subjectMatch = examSubject.toLowerCase().contains(searchTerm);
        final classMatch = examClass.toLowerCase().contains(searchTerm);
        final examTypeMatch = examType.toLowerCase().contains(searchTerm);

        if (!titleMatch && !subjectMatch && !classMatch && !examTypeMatch) {
          debugPrint('Failed search filter');
          return false;
        }

        // Subject filter - filter by name, not ID
        if (_selectedSubject != 'Semua') {
          if (examSubject != _selectedSubject) {
            debugPrint('Failed subject filter - Expected: $_selectedSubject, Got: $examSubject');
            return false;
          }
        }

        // Class filter - filter by name, not ID
        if (_selectedClass != 'Semua') {
          if (examClass != _selectedClass) {
            debugPrint('Failed class filter - Expected: $_selectedClass, Got: $examClass');
            return false;
          }
        }

        // Status filter - use database value for comparison
        if (_selectedStatus != 'Semua') {
          // Find the database value (id) that matches the selected display name
          final selectedStatusMap = _statuses.firstWhere(
            (status) => status['name'] == _selectedStatus,
            orElse: () => {'id': _selectedStatus},
          );
          final dbStatusValue = selectedStatusMap['id']?.toString() ?? _selectedStatus;

          if (examStatus != dbStatusValue) {
            debugPrint('Failed status filter - Expected DB value: $dbStatusValue, Got: $examStatus');
            return false;
          }
        }

        // Exam type filter
        if (_selectedExamType != 'Semua') {
          if (examType != _selectedExamType) {
            debugPrint('Failed exam type filter - Expected: $_selectedExamType, Got: $examType');
            return false;
          }
        }

        debugPrint('Exam passed all filters: $examTitle');
        return true;
      }).toList();
    });

    debugPrint('Total exams after filter: ${_filteredExams.length}');
  }

  // Show subject filter dialog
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
              // "Semua" option
              RadioListTile<String>(
                title: const Text('Semua'),
                value: 'Semua',
                groupValue: _selectedSubject,
                onChanged: (value) {
                  setState(() {
                    _selectedSubject = value!;
                  });
                  Navigator.pop(context);
                  _applyFilters();
                },
              ),
              // Subject options (already sorted alphabetically)
              ..._subjects.map((subject) => RadioListTile<String>(
                title: Text(subject['name'] ?? ''),
                value: subject['name']?.toString() ?? '',
                groupValue: _selectedSubject,
                onChanged: (value) {
                  setState(() {
                    _selectedSubject = value!;
                  });
                  Navigator.pop(context);
                  _applyFilters();
                },
              )),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
        ],
      ),
    );
  }

  // Show class filter dialog
  void _showClassFilterDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Pilih Kelas'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView(
            shrinkWrap: true,
            children: [
              // "Semua" option
              RadioListTile<String>(
                title: const Text('Semua'),
                value: 'Semua',
                groupValue: _selectedClass,
                onChanged: (value) {
                  setState(() {
                    _selectedClass = value!;
                  });
                  Navigator.pop(context);
                  _applyFilters();
                },
              ),
              // Class options (already sorted alphabetically)
              ..._classes.map((classItem) => RadioListTile<String>(
                title: Text('${classItem['name']}'),
                value: classItem['name']?.toString() ?? '',
                groupValue: _selectedClass,
                onChanged: (value) {
                  setState(() {
                    _selectedClass = value!;
                  });
                  Navigator.pop(context);
                  _applyFilters();
                },
              )),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
        ],
      ),
    );
  }

  // Show status filter dialog
  void _showStatusFilterDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Pilih Status'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView(
            shrinkWrap: true,
            children: _statuses.map((status) => RadioListTile<String>(
              title: Text(status['name'] ?? ''),
              value: status['name']?.toString() ?? '', // Use display name for value
              groupValue: _selectedStatus,
              onChanged: (value) {
                setState(() {
                  _selectedStatus = value!;
                });
                Navigator.pop(context);
                _applyFilters();
              },
            )).toList(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
        ],
      ),
    );
  }

  // Show exam type filter dialog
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
              // "Semua" option
              RadioListTile<String>(
                title: const Text('Semua'),
                value: 'Semua',
                groupValue: _selectedExamType,
                onChanged: (value) {
                  setState(() {
                    _selectedExamType = value!;
                  });
                  Navigator.pop(context);
                  _applyFilters();
                },
              ),
              // Exam type options (already sorted alphabetically)
              ..._examTypes.map((examType) => RadioListTile<String>(
                title: Text(examType['name'] ?? ''),
                value: examType['name']?.toString() ?? '',
                groupValue: _selectedExamType,
                onChanged: (value) {
                  setState(() {
                    _selectedExamType = value!;
                  });
                  Navigator.pop(context);
                  _applyFilters();
                },
              )),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
        ],
      ),
    );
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
        return AppTheme.materialGreen;
      case 'Draft':
        return AppTheme.grey500;
      case 'Completed':
        return AppTheme.materialBlue;
      case 'Scheduled':
        return AppTheme.materialOrange;
      default:
        return AppTheme.grey500;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Mobile layout with bottom navigation
    final mobileLayout = Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Ujian'),
      ),
      body: _buildBody(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/teacher/exams/create'),
        icon: const Icon(Icons.add),
        label: const Text('Buat Ujian'),
        backgroundColor: AppTheme.primaryBlue,
        foregroundColor: AppTheme.pureWhite,
      ),
      bottomNavigationBar: _buildBottomNavigationBar(context),
    );

    // Web layout without bottom navigation (sidebar handles navigation)
    final webLayout = Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Ujian'),
      ),
      body: _buildBody(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/teacher/exams/create'),
        icon: const Icon(Icons.add),
        label: const Text('Buat Ujian'),
        backgroundColor: AppTheme.primaryBlue,
        foregroundColor: AppTheme.pureWhite,
      ),
    );

    return ResponsiveLayoutWrapper(
      mobileChild: mobileLayout,
      webChild: webLayout,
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
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              'Terjadi Kesalahan',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: Theme.of(context).colorScheme.error,
              ),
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

    if (_filteredExams.isEmpty) {
      return Column(
        children: [
          // Search and filter section
          _buildSearchAndFilterSection(),
          const SizedBox(height: 16),
          // Empty state
          Expanded(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    _exams.isEmpty ? Icons.quiz_outlined : Icons.search_off,
                    size: 64,
                    color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _exams.isEmpty ? 'Belum Ada Ujian' : 'Tidak Ada Ujian Ditemukan',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _exams.isEmpty
                        ? 'Buat ujian pertama Anda untuk memulai'
                        : 'Coba ubah filter atau kata kunci pencarian',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (_exams.isEmpty) ...[
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: () => context.push('/teacher/exams/create'),
                      icon: const Icon(Icons.add),
                      label: const Text('Buat Ujian Baru'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryBlue,
                        foregroundColor: AppTheme.pureWhite,
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      );
    }

    return Column(
      children: [
        // Search and filter section
        _buildSearchAndFilterSection(),
        const SizedBox(height: 16),
        // Exams list
        Expanded(
          child: RefreshIndicator(
            onRefresh: _loadExams,
            child: ListView.builder(
              padding: const EdgeInsets.all(AppTheme.spacingMd),
              itemCount: _filteredExams.length,
              itemBuilder: (context, index) {
                final exam = _filteredExams[index];

                // Responsive design: Detect small screens
                final Size screenSize = MediaQuery.of(context).size;
                final bool isSmallScreen = screenSize.width < 400;

                return _buildExamCard(exam, index, isSmallScreen);
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildExamCard(Map<String, dynamic> exam, int index, bool isSmallScreen) {
    final subject = exam['subjects']?['name'] ?? 'N/A';
    final className = exam['classes']?['name'] ?? 'N/A';
    final gradeLevel = exam['classes']?['grade_level'] ?? '';
    final examType = exam['exam_types']?['name'] ?? 'N/A';
    final questionCount = exam['question_count'] ?? 0;
    final status = _getExamStatus(exam['status'] ?? 'Draft');
    final statusColor = _getStatusColor(exam['status'] ?? 'Draft');

    return Card(
      margin: EdgeInsets.only(bottom: isSmallScreen ? 8.0 : AppTheme.spacingMd),
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: InkWell(
        onTap: () {
          _navigateToDetails(exam);
        },
        child: Padding(
          padding: EdgeInsets.all(isSmallScreen ? 10.0 : AppTheme.spacingMd),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Row 1: Title + Status Badge
              Row(
                children: [
                  Expanded(
                    child: Text(
                      exam['title'] ?? 'Tanpa Judul',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        fontSize: isSmallScreen ? 14 : 16,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  SizedBox(width: isSmallScreen ? 6 : 8),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: isSmallScreen ? 6 : 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: statusColor.withValues(alpha: 0.3)),
                    ),
                    child: Text(
                      status,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: isSmallScreen ? 10 : 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: isSmallScreen ? 6 : AppTheme.spacingSm),

              // Description (if exists)
              if (exam['description'] != null && exam['description'].toString().isNotEmpty)
                Padding(
                  padding: EdgeInsets.only(bottom: isSmallScreen ? 6 : AppTheme.spacingSm),
                  child: Text(
                    exam['description'],
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: isSmallScreen ? 12 : 14,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),

              // Row 2: Subject + Class
              Row(
                children: [
                  Icon(
                    Icons.book_outlined,
                    size: isSmallScreen ? 14 : 16,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  SizedBox(width: isSmallScreen ? 3 : 4),
                  Flexible(
                    child: Text(
                      subject,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontSize: isSmallScreen ? 10 : 12,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  SizedBox(width: isSmallScreen ? 8 : AppTheme.spacingMd),
                  Icon(
                    Icons.people_outline,
                    size: isSmallScreen ? 14 : 16,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  SizedBox(width: isSmallScreen ? 3 : 4),
                  Flexible(
                    child: Text(
                      '$className (Kelas $gradeLevel)',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontSize: isSmallScreen ? 10 : 12,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              SizedBox(height: isSmallScreen ? 6 : AppTheme.spacingSm),

              // Row 3: Exam Type + Question Count + Schedule (CRITICAL FIX)
              isSmallScreen
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // First row: Exam type + Question count
                        Row(
                          children: [
                            Icon(
                              Icons.category_outlined,
                              size: 14,
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                examType,
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                                  fontSize: 10,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Icon(
                              Icons.help_outline,
                              size: 14,
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '$questionCount soal',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        // Second row: Schedule only
                        Row(
                          children: [
                            Icon(
                              Icons.schedule_outlined,
                              size: 14,
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                _formatDateTime(exam['start_time'], isSmallScreen),
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                                  fontSize: 10,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        Icon(
                          Icons.category_outlined,
                          size: 16,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            examType,
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                              fontSize: 12,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: AppTheme.spacingMd),
                        Icon(
                          Icons.help_outline,
                          size: 16,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '$questionCount soal',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                            fontSize: 12,
                          ),
                        ),
                        const Spacer(),
                        Icon(
                          Icons.schedule_outlined,
                          size: 16,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            _formatDateTime(exam['start_time'], isSmallScreen),
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                              fontSize: 12,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
              SizedBox(height: isSmallScreen ? 6 : AppTheme.spacingSm),

              // Row 4: Action Buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        _navigateToMonitor(exam);
                      },
                      icon: Icon(Icons.visibility, size: isSmallScreen ? 14 : 16),
                      label: Text('Monitor', style: TextStyle(fontSize: isSmallScreen ? 11 : 14)),
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.symmetric(vertical: isSmallScreen ? 6 : 8),
                      ),
                    ),
                  ),
                  SizedBox(width: isSmallScreen ? 6 : AppTheme.spacingSm),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        _navigateToEdit(exam);
                      },
                      icon: Icon(Icons.edit, size: isSmallScreen ? 14 : 16),
                      label: Text('Edit', style: TextStyle(fontSize: isSmallScreen ? 11 : 14)),
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.symmetric(vertical: isSmallScreen ? 6 : 8),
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
    context.push('/teacher/exams/$examId/edit');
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
        // BottomNavigationBarItem(
        //   icon: Icon(Icons.assessment_outlined),
        //   label: 'Hasil',
        // ),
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
      case 2: // Profile (teacher hanya punya 3 tabs: 0,1,2)
        context.go('/teacher/profile');
        break;
    }
  }

  Widget _buildSearchAndFilterSection() {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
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
              hintText: 'Cari ujian berdasarkan nama, mata pelajaran, kelas, atau jenis ujian...',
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
                borderSide: BorderSide(color: AppTheme.grey300),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppTheme.primaryBlue),
              ),
              filled: true,
              fillColor: Theme.of(context).colorScheme.surfaceContainer,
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
                    backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
                    selectedColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.2),
                    checkmarkColor: Theme.of(context).colorScheme.primary,
                  ),
                ),

                // Class filter
                Container(
                  padding: const EdgeInsets.only(right: 12),
                  child: FilterChip(
                    label: Text('Kelas: $_selectedClass'),
                    selected: true,
                    onSelected: (_) => _showClassFilterDialog(),
                    backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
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
                    backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
                    selectedColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.2),
                    checkmarkColor: Theme.of(context).colorScheme.primary,
                  ),
                ),

                // Status filter
                FilterChip(
                  label: Text('Status: $_selectedStatus'),
                  selected: true,
                  onSelected: (_) => _showStatusFilterDialog(),
                  backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
                  selectedColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.2),
                  checkmarkColor: Theme.of(context).colorScheme.primary,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}