import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/auth_provider.dart';
import '../../services/auth_service.dart';
import '../../services/exam_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/responsive_layout_wrapper.dart';

class ExamListScreen extends ConsumerStatefulWidget {
  const ExamListScreen({super.key});

  @override
  ConsumerState<ExamListScreen> createState() => _ExamListScreenState();
}

class _ExamListScreenState extends ConsumerState<ExamListScreen> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _exams = [];
  List<Map<String, dynamic>> _allExams = []; // Store all exams
  List<Map<String, dynamic>> _subjects = [];
  List<Map<String, dynamic>> _examTypes = [];
  String _selectedSubject = 'Semua'; // Subject filter
  String _selectedExamType = 'Semua'; // Exam type filter
  bool _isLoading = true;
  String? _errorMessage;
  Map<String, dynamic>? _studentClass; // Add class info state

  @override
  void initState() {
    super.initState();
    _loadExams();
    _searchController.addListener(_filterExams);
  }

  @override
  void dispose() {
    _searchController.removeListener(_filterExams);
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadExams() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Load exams
      final exams = await ExamService.getAvailableExams();
      debugPrint('✅ [EXAMS] Loaded ${exams.length} exams');

      // Filter exams based on status and completion
      final now = DateTime.now();
      final filteredExams = <Map<String, dynamic>>[];

      for (var exam in exams) {
        final examId = exam['id'];
        final status = exam['status'];
        final endTime = DateTime.parse(exam['end_time']);
        final hoursSinceEnd = now.difference(endTime).inHours;

        // Check if student has completed this exam
        final hasCompleted = await _hasStudentCompletedExam(examId);

        if (status == 'Inactive') {
          // Show all inactive exams (completed or not) for 24 hours after end_time
          if (hoursSinceEnd <= 24) {
            debugPrint('📚 [EXAMS] Showing inactive exam: ${exam['title']} (${hoursSinceEnd}h since end, completed: $hasCompleted)');
            filteredExams.add(exam);
          } else {
            debugPrint('🚫 [EXAMS] Hiding inactive exam (>24h): ${exam['title']} (completed: $hasCompleted)');
          }
        } else {
          // Show Active and Scheduled exams
          filteredExams.add(exam);
        }
      }

      // Load subjects
      final subjects = await ExamService.getSubjects();
      debugPrint('✅ [EXAMS] Loaded ${subjects.length} subjects');

      // Load exam types
      final examTypes = await ExamService.getExamTypes();
      debugPrint('✅ [EXAMS] Loaded ${examTypes.length} exam types');

      // Load student class info
      final classInfo = await AuthService.getStudentClass();
      debugPrint('✅ [EXAMS] Loaded student class info: $classInfo');

      debugPrint('📊 [EXAMS] Filtered to ${filteredExams.length} visible exams (from ${exams.length} total)');

      setState(() {
        _allExams = filteredExams;
        _exams = filteredExams; // Initially show all filtered exams
        _subjects = subjects;
        _examTypes = examTypes;
        _studentClass = classInfo; // Store class info
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _refreshExams() async {
    await _loadExams();
  }

  // Combined filter function for search and filters
  void _filterExams() {
    String query = _searchController.text.toLowerCase();

    debugPrint('🔍 [EXAM SEARCH] Filtering with query: "$query"');
    debugPrint('🔍 [EXAM SEARCH] Subject filter: "$_selectedSubject"');
    debugPrint('🔍 [EXAM SEARCH] Exam type filter: "$_selectedExamType"');
    debugPrint('🔍 [EXAM SEARCH] Total exams before filter: ${_allExams.length}');

    if (mounted) {
      setState(() {
        _exams = _allExams.where((exam) {
          // Search filter
          bool matchesSearch = query.isEmpty ||
              exam['title']?.toString().toLowerCase().contains(query) == true ||
              exam['subjects']?['name']?.toString().toLowerCase().contains(query) == true ||
              exam['exam_types']?['name']?.toString().toLowerCase().contains(query) == true;

          // Subject filter
          bool matchesSubject = _selectedSubject == 'Semua' ||
              exam['subjects']?['name'] == _selectedSubject;

          // Exam type filter
          bool matchesExamType = _selectedExamType == 'Semua' ||
              exam['exam_types']?['name'] == _selectedExamType;

          final matches = matchesSearch && matchesSubject && matchesExamType;

          if (!matches && query.isNotEmpty) {
            debugPrint('❌ [EXAM SEARCH] Filtered out: ${exam['title']} (search: $matchesSearch, subject: $matchesSubject, type: $matchesExamType)');
          }

          return matches;
        }).toList();
      });
      debugPrint('📊 [EXAM SEARCH] Filtered exams: ${_exams.length} items');
    }
  }

  // Check if student has completed this exam
  Future<bool> _hasStudentCompletedExam(String examId) async {
    try {
      final result = await ExamService.getExamResult(examId);
      return result != null; // If result exists, exam is completed
    } catch (e) {
      debugPrint('Error checking exam completion: $e');
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Mobile layout with bottom navigation
    final mobileLayout = Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Ujian'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshExams,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshExams,
        child: _buildBody(),
      ),
      bottomNavigationBar: _buildBottomNavigationBar(),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.go('/student/results'),
        backgroundColor: AppTheme.primaryBlue,
        foregroundColor: AppTheme.pureWhite,
        tooltip: 'Lihat Hasil',
        child: const Icon(Icons.assessment_outlined),
      ),
    );

    // Web layout without bottom navigation (sidebar handles navigation)
    final webLayout = Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Ujian'),
      ),
      body: RefreshIndicator(
        onRefresh: _refreshExams,
        child: _buildBody(),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.go('/student/results'),
        backgroundColor: AppTheme.primaryBlue,
        foregroundColor: AppTheme.pureWhite,
        tooltip: 'Lihat Hasil',
        child: const Icon(Icons.assessment_outlined),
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
        // Exam List
        Expanded(
          child: _exams.isEmpty
              ? _buildEmptyState()
              : _buildExamList(),
        ),
      ],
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
              onPressed: _refreshExams,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    // Check if this is filtered empty state
    final isFiltered = _searchController.text.isNotEmpty ||
        _selectedSubject != 'Semua' ||
        _selectedExamType != 'Semua';

    final hasClass = _studentClass != null;

    // If no class assignment, show original empty state
    if (!hasClass) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacingLg),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.class_outlined,
                size: 64,
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
              ),
              const SizedBox(height: AppTheme.spacingMd),
              Text(
                'Belum Ada Kelas',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(height: AppTheme.spacingSm),
              Text(
                'Anda belum ditempatkan ke kelas mana pun.\nSilakan hubungi administrator untuk penempatan kelas.',
                style: TextStyle(
                  fontSize: 14,
                  color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    // If filtered empty state
    if (isFiltered) {
      String emptyMessage = 'Tidak Ada Hasil';
      String subMessage = 'Tidak ada ujian yang cocok dengan filter';

      if (_searchController.text.isNotEmpty) {
        emptyMessage = 'Tidak Ada Ujian Untuk "${_searchController.text}"';
        subMessage = 'Coba ubah kata kunci pencarian atau ubah filter';
      } else if (_selectedSubject != 'Semua') {
        emptyMessage = 'Tidak Ada Ujian Mata Pelajaran: $_selectedSubject';
        subMessage = 'Tidak ada ujian yang tersedia untuk mata pelajaran ini';
      } else if (_selectedExamType != 'Semua') {
        emptyMessage = 'Tidak Ada Ujian Jenis: $_selectedExamType';
        subMessage = 'Tidak ada ujian yang tersedia untuk jenis ujian ini';
      }

      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacingLg),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.search_off,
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
                onPressed: () {
                  setState(() {
                    _searchController.clear();
                    _selectedSubject = 'Semua';
                    _selectedExamType = 'Semua';
                    _exams = _allExams;
                  });
                },
                icon: const Icon(Icons.refresh),
                label: const Text('Reset Filter'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.accentYellowOrange,
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Original empty state (no exams available)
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
              'Tidak Ada Ujian',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: AppTheme.spacingSm),
            Text(
              'Belum ada ujian yang tersedia saat ini.\nSilakan periksa kembali nanti.',
              style: TextStyle(
                fontSize: 14,
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
              ),
              textAlign: TextAlign.center,
            ),
            // const SizedBox(height: AppTheme.spacingLg),
            // ElevatedButton.icon(
            //   onPressed: _refreshExams,
            //   icon: const Icon(Icons.refresh),
            //   label: const Text('Refresh'),
            // ),
          ],
        ),
      ),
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
                    label: Text('Jenis Ujian: $_selectedExamType'),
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

  Widget _buildExamList() {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      itemCount: _exams.length,
      itemBuilder: (context, index) {
        final exam = _exams[index];
        return _buildExamCard(exam);
      },
    );
  }

  Widget _buildExamCard(Map<String, dynamic> exam) {
    final startTime = DateTime.parse(exam['start_time']);
    final endTime = DateTime.parse(exam['end_time']);
    final now = DateTime.now();
    final examId = exam['id'];

    // Check if student has completed this exam
    final hasCompletedFuture = _hasStudentCompletedExam(examId);

    return FutureBuilder<bool>(
      future: hasCompletedFuture,
      builder: (context, snapshot) {
        bool hasCompleted = snapshot.data ?? false;

        String status;
        Color statusColor;
        IconData statusIcon;

        // Priority: If exam is completed, show "Selesai"
        if (hasCompleted) {
          status = 'Selesai';
          statusColor = AppTheme.materialGreen;
          statusIcon = Icons.assessment_outlined;
        } else if (now.isBefore(startTime)) {
          status = 'Akan Dimulai';
          statusColor = AppTheme.accentYellowOrange;
          statusIcon = Icons.schedule;
        } else if (now.isAfter(endTime)) {
          status = 'Telah Berakhir';
          statusColor = Theme.of(context).colorScheme.onSurface;
          statusIcon = Icons.check_circle_outline;
        } else {
          status = 'Sedang Berlangsung';
          statusColor = AppTheme.primaryBlue;
          statusIcon = Icons.play_circle_outline;
        }

        final canStart = now.isAfter(startTime) && now.isBefore(endTime) && !hasCompleted;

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
                Expanded(
                  child: Text(
                    exam['title'] ?? 'Ujian Tanpa Judul',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.spacingSm,
                    vertical: AppTheme.spacingXs,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        statusIcon,
                        size: 16,
                        color: statusColor,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        status,
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: AppTheme.spacingMd),

            // Subject and duration
            Row(
              children: [
                Icon(
                  Icons.menu_book,
                  size: 16,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: AppTheme.spacingXs),
                Text(
                  exam['subjects']['name'] ?? 'Tidak Ada Mata Pelajaran',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.8),
                  ),
                ),
                const Spacer(),
                Icon(
                  Icons.timer_outlined,
                  size: 16,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: AppTheme.spacingXs),
                Text(
                  '${exam['exam_types']['duration_minutes'] ?? 0} menit',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),

            const SizedBox(height: AppTheme.spacingMd),

            // Time information
            Container(
              padding: const EdgeInsets.all(AppTheme.spacingMd),
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.play_circle,
                        size: 16,
                        color: AppTheme.primaryBlue,
                      ),
                      const SizedBox(width: AppTheme.spacingXs),
                      Text(
                        'Mulai: ${_formatDateTime(startTime)}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTheme.spacingXs),
                  Row(
                    children: [
                      Icon(
                        Icons.stop_circle,
                        size: 16,
                        color: AppTheme.primaryBlue,
                      ),
                      const SizedBox(width: AppTheme.spacingXs),
                      Text(
                        'Selesai: ${_formatDateTime(endTime)}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppTheme.spacingLg),

            // Action button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  if (hasCompleted) {
                    // Navigate to result detail if exam is completed
                    final result = await ExamService.getExamResult(examId);
                    if (result != null && result['id'] != null) {
                      context.go('/student/result/${result['id']}');
                    }
                  } else if (canStart) {
                    // Start exam if not completed and can start
                    _startExam(examId);
                  }
                  // If cannot start and not completed, do nothing
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: (hasCompleted || canStart)
                      ? (hasCompleted ? AppTheme.materialGreen : AppTheme.primaryBlue)
                      : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.3),
                  foregroundColor: (hasCompleted || canStart) ? AppTheme.pureWhite : Theme.of(context).colorScheme.onSurface,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: Text(
                  hasCompleted
                      ? 'Lihat Hasil'
                      : (canStart ? 'Mulai Ujian' : status),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
        );
      },
    );
  }

  Widget _buildBottomNavigationBar() {
    return BottomNavigationBar(
      currentIndex: 1, // Exams tab (Dashboard=0, Ujian=1, Mata Pelajaran=2, Profile=3)
      onTap: (index) {
        switch (index) {
          case 0: // Dashboard
            context.go('/student/dashboard');
            break;
          case 1: // Exams
            // Already on this page
            break;
          case 2: // Courses
            context.go('/student/courses');
            break;
          case 3: // Profile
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
          icon: Icon(Icons.person_outline),
          label: 'Profile',
        ),
      ],
    );
  }

  String _formatDateTime(DateTime dateTime) {
    // Convert UTC to WIB for display
    DateTime wibTime = _convertUtcToWib(dateTime);
    return '${wibTime.day.toString().padLeft(2, '0')}/${wibTime.month.toString().padLeft(2, '0')}/${wibTime.year} ${wibTime.hour.toString().padLeft(2, '0')}:${wibTime.minute.toString().padLeft(2, '0')} WIB';
  }

  // Convert UTC DateTime to WIB DateTime for display
  DateTime _convertUtcToWib(DateTime utcDateTime) {
    // WIB is UTC+7
    return utcDateTime.add(const Duration(hours: 7));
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
                  _filterExams();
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
                  _filterExams();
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
                trailing: _selectedExamType == 'Semua'
                    ? const Icon(Icons.check, color: AppTheme.primaryBlue)
                    : null,
                onTap: () {
                  if (mounted) {
                    setState(() {
                      _selectedExamType = 'Semua';
                    });
                  }
                  Navigator.pop(context);
                  _filterExams();
                },
              ),
              ..._examTypes.map((examType) => ListTile(
                title: Text(examType['name'] ?? 'Unknown'),
                trailing: _selectedExamType == examType['name']
                    ? const Icon(Icons.check, color: AppTheme.primaryBlue)
                    : null,
                onTap: () {
                  if (mounted) {
                    setState(() {
                      _selectedExamType = examType['name'] ?? 'Semua';
                    });
                  }
                  Navigator.pop(context);
                  _filterExams();
                },
              )),
            ],
          ),
        ),
      ),
    );
  }

  void _startExam(String examId) {
    context.go('/student/exam/$examId');
  }
}