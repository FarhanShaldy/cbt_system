import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../services/exam_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/responsive_layout_wrapper.dart';

class StudentResultsScreen extends ConsumerStatefulWidget {
  const StudentResultsScreen({super.key});

  @override
  ConsumerState<StudentResultsScreen> createState() => _StudentResultsScreenState();
}

class _StudentResultsScreenState extends ConsumerState<StudentResultsScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _results = [];
  List<Map<String, dynamic>> _allResults = []; // Store all results
  List<Map<String, dynamic>> _examTypes = [];
  List<Map<String, dynamic>> _subjects = [];
  String? _selectedExamTypeId; // Current filter
  String _selectedSubject = 'Semua'; // Subject filter
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadResults();
    _searchController.addListener(_filterResults);
  }

  @override
  void dispose() {
    _searchController.removeListener(_filterResults);
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadResults() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      debugPrint('📊 [RESULTS] Loading student results, exam types and subjects...');

      // Load results
      final results = await ExamService.getStudentResults();
      debugPrint('✅ [RESULTS] Loaded ${results.length} results');

      // Load exam types
      final examTypes = await ExamService.getExamTypes();
      debugPrint('✅ [RESULTS] Loaded ${examTypes.length} exam types');

      // Load subjects
      final subjects = await ExamService.getSubjects();
      debugPrint('✅ [RESULTS] Loaded ${subjects.length} subjects');

      setState(() {
        _allResults = results;
        _results = results; // Initially show all results
        _examTypes = examTypes;
        _subjects = subjects;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('❌ [RESULTS] Error loading results: $e');
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  // Combined filter function for search and filters
  void _filterResults() {
    String query = _searchController.text.toLowerCase();

    debugPrint('🔍 [SEARCH] Filtering with query: "$query"');
    debugPrint('🔍 [SEARCH] Subject filter: "$_selectedSubject"');
    debugPrint('🔍 [SEARCH] Exam type filter: "$_selectedExamTypeId"');
    debugPrint('🔍 [SEARCH] Total results before filter: ${_allResults.length}');

    if (mounted) {
      setState(() {
        _results = _allResults.where((result) {
          // Use flattened data structure for easier access
          final examTitle = result['exam_title']?.toString().toLowerCase() ?? '';
          final subjectName = result['subject_name']?.toString().toLowerCase() ?? '';
          final examTypeName = result['exam_type_name']?.toString().toLowerCase() ?? '';

          // Search filter
          bool matchesSearch = query.isEmpty ||
              examTitle.contains(query) ||
              subjectName.contains(query) ||
              examTypeName.contains(query);

          // Subject filter
          bool matchesSubject = _selectedSubject == 'Semua' ||
              result['subject_name'] == _selectedSubject;

          // Exam type filter
          bool matchesExamType = _selectedExamTypeId == null ||
              result['exam_type_id'] == _selectedExamTypeId;

          final matches = matchesSearch && matchesSubject && matchesExamType;

          if (!matches && query.isNotEmpty) {
            debugPrint('❌ [SEARCH] Filtered out: ${result['exam_title']} (search: $matchesSearch, subject: $matchesSubject, type: $matchesExamType)');
            debugPrint('   - Title: "$examTitle"');
            debugPrint('   - Subject: "$subjectName"');
            debugPrint('   - Type: "$examTypeName"');
          }

          return matches;
        }).toList();
      });
      debugPrint('📊 [RESULTS] Filtered results: ${_results.length} items');
    }
  }

  // Reset all filters
  void _resetFilters() {
    if (mounted) {
      setState(() {
        _searchController.clear();
        _selectedSubject = 'Semua';
        _selectedExamTypeId = null;
        _results = _allResults;
      });
    }
  }

  // Getter for selected exam type name
  String get _selectedExamTypeName {
    if (_selectedExamTypeId == null) {
      return 'Semua';
    }
    final selectedType = _examTypes.firstWhere(
      (type) => type['id'] == _selectedExamTypeId,
      orElse: () => {'name': 'Tidak Diketahui'},
    );
    return selectedType['name'] ?? 'Tidak Diketahui';
  }

  @override
  Widget build(BuildContext context) {
    // Mobile layout with bottom navigation
    final mobileLayout = Scaffold(
      appBar: AppBar(
        title: const Text('Hasil Ujian'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outline),
            onPressed: () => context.go('/student/profile'),
            tooltip: 'Profile',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadResults,
        child: _buildBody(),
      ),
      bottomNavigationBar: _buildBottomNavigationBar(),
    );

    // Web layout without bottom navigation (sidebar handles navigation)
    final webLayout = Scaffold(
      appBar: AppBar(
        title: const Text('Hasil Ujian'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outline),
            onPressed: () => context.go('/student/profile'),
            tooltip: 'Profile',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadResults,
        child: _buildBody(),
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
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryBlue),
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
        // Results List
        Expanded(
          child: _results.isEmpty
              ? _buildEmptyState()
              : ListView.builder(
                  padding: const EdgeInsets.all(AppTheme.spacingMd),
                  itemCount: _results.length,
                  itemBuilder: (context, index) {
                    final result = _results[index];
                    return _buildResultCard(result);
                  },
                ),
        ),
      ],
    );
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
              hintText: 'Cari ujian berdasarkan nama, mata pelajaran, atau jenis ujian...',
              hintStyle: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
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
                    backgroundColor: AppTheme.grey100,
                    selectedColor: AppTheme.primaryBlue.withValues(alpha: 0.2),
                    checkmarkColor: AppTheme.primaryBlue,
                  ),
                ),

                // Exam type filter
                Container(
                  padding: const EdgeInsets.only(right: 12),
                  child: FilterChip(
                    label: Text('Jenis Ujian: ${_selectedExamTypeName}'),
                    selected: true,
                    onSelected: (_) => _showExamTypeFilterDialog(),
                    backgroundColor: AppTheme.grey100,
                    selectedColor: AppTheme.primaryBlue.withValues(alpha: 0.2),
                    checkmarkColor: AppTheme.primaryBlue,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Subject filter dialog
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
                    ? const Icon(Icons.check, color: AppTheme.primaryBlue)
                    : null,
                onTap: () {
                  if (mounted) {
                    setState(() {
                      _selectedSubject = 'Semua';
                    });
                  }
                  Navigator.pop(context);
                  _filterResults();
                },
              ),
              ..._subjects.map((subject) => ListTile(
                title: Text(subject['name'] ?? 'No Name'),
                trailing: _selectedSubject == subject['name']
                    ? const Icon(Icons.check, color: AppTheme.primaryBlue)
                    : null,
                onTap: () {
                  if (mounted) {
                    setState(() {
                      _selectedSubject = subject['name'] ?? 'Semua';
                    });
                  }
                  Navigator.pop(context);
                  _filterResults();
                },
              )),
            ],
          ),
        ),
      ),
    );
  }

  // Exam type filter dialog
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
                trailing: _selectedExamTypeId == null
                    ? const Icon(Icons.check, color: AppTheme.primaryBlue)
                    : null,
                onTap: () {
                  if (mounted) {
                    setState(() {
                      _selectedExamTypeId = null;
                    });
                  }
                  Navigator.pop(context);
                  _filterResults();
                },
              ),
              ..._examTypes.map((examType) => ListTile(
                title: Text(examType['name'] ?? 'Unknown'),
                trailing: _selectedExamTypeId == examType['id']
                    ? const Icon(Icons.check, color: AppTheme.primaryBlue)
                    : null,
                onTap: () {
                  if (mounted) {
                    setState(() {
                      _selectedExamTypeId = examType['id'];
                    });
                  }
                  Navigator.pop(context);
                  _filterResults();
                },
              )),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResultCard(Map<String, dynamic> result) {
    final score = (result['percentage'] ?? 0).toDouble();
    final maxScore = 100.0;
    final percentage = (score / maxScore) * 100;

    Color scoreColor;
    if (percentage >= 80) {
      scoreColor = AppTheme.materialGreen;
    } else if (percentage >= 60) {
      scoreColor = AppTheme.accentYellowOrange;
    } else {
      scoreColor = AppTheme.materialRed;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: InkWell(
        onTap: () => context.go('/student/result/${result['id']}'),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacingLg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      result['exam_title'] ?? 'Ujian Tanpa Judul',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.spacingMd,
                      vertical: AppTheme.spacingSm,
                    ),
                    decoration: BoxDecoration(
                      color: scoreColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    ),
                    child: Text(
                      '${percentage.toStringAsFixed(1)}%',
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: scoreColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.spacingMd),
              Row(
                children: [
                  Icon(
                    Icons.menu_book,
                    size: 16,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    result['subject_name'] ?? 'Tidak Ada Mata Pelajaran',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.spacingSm),
              Row(
                children: [
                  Icon(
                    Icons.calendar_today,
                    size: 16,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Dikerjakan: ${_formatDate(result['completion_time'])}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.spacingMd),
              Container(
                width: double.infinity,
                height: 6,
                decoration: BoxDecoration(
                  color: scoreColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(3),
                ),
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: percentage / 100,
                  child: Container(
                    decoration: BoxDecoration(
                      color: scoreColor,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    // Check if this is filtered empty state
    final isFiltered = _searchController.text.isNotEmpty ||
        _selectedSubject != 'Semua' ||
        _selectedExamTypeId != null;

    String emptyMessage = 'Tidak Ada Hasil';
    String subMessage = 'Kerjakan ujian untuk melihat hasil di sini';

    if (isFiltered) {
      if (_searchController.text.isNotEmpty) {
        emptyMessage = 'Tidak Ada Hasil Untuk "${_searchController.text}"';
        subMessage = 'Coba ubah kata kunci pencarian atau reset filter';
      } else if (_selectedSubject != 'Semua') {
        emptyMessage = 'Tidak Ada Hasil Mata Pelajaran: $_selectedSubject';
        subMessage = 'Anda belum mengerjakan ujian mata pelajaran ini';
      } else if (_selectedExamTypeId != null) {
        final selectedExamType = _examTypes.firstWhere(
          (type) => type['id'] == _selectedExamTypeId,
          orElse: () => {'name': 'Unknown'},
        );
        emptyMessage = 'Tidak Ada Hasil ${selectedExamType['name']}';
        subMessage = 'Anda belum mengerjakan ujian jenis ini';
      }
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isFiltered ? Icons.search_off : Icons.assessment_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
            ),
            const SizedBox(height: AppTheme.spacingMd),
            Text(
              emptyMessage,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: AppTheme.spacingSm),
            Text(
              subMessage,
              style: TextStyle(
                fontSize: 14,
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTheme.spacingLg),
            ElevatedButton.icon(
              onPressed: () => context.go('/student/exams'),
              icon: const Icon(Icons.quiz_outlined),
              label: const Text('Lihat Ujian'),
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
              onPressed: _loadResults,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNavigationBar() {
    return BottomNavigationBar(
      currentIndex: 3, // Results tab (Dashboard=0, Ujian=1, Mata Pelajaran=2, Hasil=3, Profile=4)
      onTap: (index) {
        switch (index) {
          case 0: // Dashboard
            context.go('/student/dashboard');
            break;
          case 1: // Exams
            context.go('/student/exams');
            break;
          case 2: // Courses
            context.go('/student/courses');
            break;
          case 3: // Results
            // Already on this page
            break;
          case 4: // Profile
            context.go('/student/profile');
            break;
        }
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
        BottomNavigationBarItem(
          icon: Icon(Icons.menu_book),
          label: 'Mata Pelajaran',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.assessment_outlined),
          label: 'Hasil',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.person_outline),
          label: 'Profile',
        ),
      ],
    );
  }

  String _formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      // Convert UTC to WIB for display
      DateTime wibTime = _convertUtcToWib(date);
      return '${wibTime.day.toString().padLeft(2, '0')}/${wibTime.month.toString().padLeft(2, '0')}/${wibTime.year} ${wibTime.hour.toString().padLeft(2, '0')}:${wibTime.minute.toString().padLeft(2, '0')} WIB';
    } catch (e) {
      return 'Tanggal tidak valid';
    }
  }

  // Convert UTC DateTime to WIB DateTime for display
  DateTime _convertUtcToWib(DateTime utcDateTime) {
    // WIB is UTC+7
    return utcDateTime.add(const Duration(hours: 7));
  }
}