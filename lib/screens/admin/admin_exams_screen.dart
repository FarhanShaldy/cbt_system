import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../theme/app_theme.dart';
import '../../services/admin_service.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/admin_bottom_navigation.dart';
import '../../widgets/responsive_layout_wrapper.dart';
import '../../providers/notification_provider.dart';
import 'exam_detail_screen.dart';

class AdminExamsScreen extends ConsumerStatefulWidget {
  const AdminExamsScreen({super.key});

  @override
  ConsumerState<AdminExamsScreen> createState() => _AdminExamsScreenState();
}

class _AdminExamsScreenState extends ConsumerState<AdminExamsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedSubject = 'Semua';
  String _selectedClass = 'Semua';
  String _selectedStatus = 'Semua';
  bool _isLoading = false;

  List<Map<String, dynamic>> _allExams = [];
  List<Map<String, dynamic>> _filteredExams = [];
  List<Map<String, dynamic>> _subjects = [];
  List<Map<String, dynamic>> _classes = [];

  @override
  void initState() {
    super.initState();
    _loadData();
    _searchController.addListener(_filterExams);
  }

  @override
  void dispose() {
    _searchController.removeListener(_filterExams);
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Load exams
      final exams = await AdminService.getAllExams();

      // Load subjects
      final subjects = await AdminService.getAllSubjects();

      // Load classes
      final classes = await AdminService.getAllClasses();

      setState(() {
        _allExams = exams;
        _filteredExams = exams;
        _subjects = subjects;
        _classes = classes;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
      if (mounted) {
        ref.read(notificationProvider.notifier).showError('Error loading data: $e');
      }
    }
  }

  void _filterExams() {
    String query = _searchController.text.toLowerCase();

    if (mounted) {
        setState(() {
          _filteredExams = _allExams.where((exam) {
        // Search filter
        bool matchesSearch = query.isEmpty ||
            exam['title'].toString().toLowerCase().contains(query) ||
            exam['subject_name']?.toString().toLowerCase().contains(query) == true ||
            exam['class_name']?.toString().toLowerCase().contains(query) == true;

        // Subject filter
        bool matchesSubject = _selectedSubject == 'Semua' ||
            exam['subject_name'] == _selectedSubject;

        // Class filter
        bool matchesClass = _selectedClass == 'Semua' ||
            exam['class_name'] == _selectedClass;

        // Status filter
        bool matchesStatus = _selectedStatus == 'Semua' ||
            exam['status'] == _selectedStatus;

        return matchesSearch && matchesSubject && matchesClass && matchesStatus;
      }).toList();
    });
      }
  }

  Future<void> _refreshData() async {
    await _loadData();
  }

  @override
  Widget build(BuildContext context) {
    // Mobile layout with bottom navigation
    final mobileLayout = Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: const Text(
          'Manajemen Ujian',
          style: TextStyle(
            color: AppTheme.pureWhite,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: AppTheme.primaryBlue,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppTheme.pureWhite),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppTheme.pureWhite),
            onPressed: _refreshData,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: Column(
        children: [
          _buildSearchAndFilterSection(),
          Expanded(
            child: _isLoading
                ? const LoadingWidget()
                : _filteredExams.isEmpty
                    ? _buildEmptyState()
                    : _buildExamsList(),
          ),
        ],
      ),
      bottomNavigationBar: AdminBottomNavigation(currentIndex: 3),
    );

    // Web layout without bottom navigation (sidebar handles navigation)
    final webLayout = Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: const Text(
          'Manajemen Ujian',
          style: TextStyle(
            color: AppTheme.pureWhite,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: AppTheme.primaryBlue,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppTheme.pureWhite),
      ),
      body: Column(
        children: [
          _buildSearchAndFilterSection(),
          Expanded(
            child: _isLoading
                ? const LoadingWidget()
                : _filteredExams.isEmpty
                    ? _buildEmptyState()
                    : _buildExamsList(),
          ),
        ],
      ),
    );

    return ResponsiveLayoutWrapper(
      mobileChild: mobileLayout,
      webChild: webLayout,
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
              hintText: 'Cari ujian berdasarkan nama, mata pelajaran, atau kelas...',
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

                // Class filter
                Container(
                  padding: const EdgeInsets.only(right: 12),
                  child: FilterChip(
                    label: Text('Kelas: $_selectedClass'),
                    selected: true,
                    onSelected: (_) => _showClassFilterDialog(),
                    backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                    selectedColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.2),
                    checkmarkColor: Theme.of(context).colorScheme.primary,
                  ),
                ),

                // Status filter
                FilterChip(
                  label: Text('Status: $_selectedStatus'),
                  selected: true,
                  onSelected: (_) => _showStatusFilterDialog(),
                  backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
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

  Widget _buildExamsList() {
    return RefreshIndicator(
      onRefresh: _refreshData,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _filteredExams.length,
        itemBuilder: (context, index) {
          final exam = _filteredExams[index];
          return _buildExamCard(exam);
        },
      ),
    );
  }

  Widget _buildExamCard(Map<String, dynamic> exam) {
    final DateTime startTime = DateTime.parse(exam['start_time']);
    final DateTime endTime = DateTime.parse(exam['end_time']);
    Color statusColor;
    String statusText;

    switch (exam['status']) {
      case 'Active':
        statusColor = AppTheme.materialGreen;
        statusText = 'Aktif';
        break;
      case 'Inactive':
        statusColor = AppTheme.materialRed;
        statusText = 'Tidak Aktif';
        break;
      case 'Draft':
        statusColor = AppTheme.materialOrange;
        statusText = 'Draft';
        break;
      default:
        statusColor = AppTheme.grey500;
        statusText = exam['status'] ?? 'Unknown';
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      color: Theme.of(context).colorScheme.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          context.go('/admin/exams/${exam['id']}');
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with title and status
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      exam['title'] ?? 'No Title',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      statusText,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              // Subject and Class
              Row(
                children: [
                  Icon(Icons.book, size: 16, color: Theme.of(context).colorScheme.onSurfaceVariant),
                  const SizedBox(width: 4),
                  Text(
                    exam['subject_name'] ?? 'No Subject',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Icon(Icons.class_, size: 16, color: Theme.of(context).colorScheme.onSurfaceVariant),
                  const SizedBox(width: 4),
                  Text(
                    exam['class_name'] ?? 'No Class',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              // Time and duration
              Row(
                children: [
                  Icon(Icons.schedule, size: 16, color: Theme.of(context).colorScheme.onSurfaceVariant),
                  const SizedBox(width: 4),
                  Text(
                    '${_formatDateTime(startTime)} - ${_formatTime(endTime)} WIB',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              // Questions count and type
              Row(
                children: [
                  Icon(Icons.help_outline, size: 16, color: Theme.of(context).colorScheme.onSurfaceVariant),
                  const SizedBox(width: 4),
                  Text(
                    '${exam['total_questions'] ?? 0} Soal',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Icon(Icons.category, size: 16, color: Theme.of(context).colorScheme.onSurfaceVariant),
                  const SizedBox(width: 4),
                  Text(
                    exam['exam_type_name'] ?? 'No Type',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Action buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    onPressed: () {
                      // Navigate to admin exam edit screen
                      context.go('/admin/exams/${exam['id']}/edit');
                    },
                    icon: const Icon(Icons.edit, size: 16),
                    label: const Text('Edit'),
                    style: TextButton.styleFrom(
                      foregroundColor: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton.icon(
                    onPressed: () {
                      // TODO: View exam details
                      ref.read(notificationProvider.notifier).showInfo('View ${exam['title']}');
                    },
                    icon: const Icon(Icons.visibility, size: 16),
                    label: const Text('Detail'),
                    style: TextButton.styleFrom(
                      foregroundColor: Theme.of(context).colorScheme.primary,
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

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.quiz_outlined,
            size: 64,
            color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 16),
          Text(
            'Tidak ada ujian ditemukan',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Coba ubah filter atau kata kunci pencarian',
            style: TextStyle(
              fontSize: 14,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () {
              if (mounted) {
                setState(() {
                  _selectedSubject = 'Semua';
                  _selectedClass = 'Semua';
                  _selectedStatus = 'Semua';
                  _searchController.clear();
                });
              }
              _filterExams();
            },
            icon: const Icon(Icons.refresh),
            label: const Text('Reset Filter'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Theme.of(context).colorScheme.onPrimary,
            ),
          ),
        ],
      ),
    );
  }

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
                  _filterExams();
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
                  _filterExams();
                },
              )),
            ],
          ),
        ),
      ),
    );
  }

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
              ListTile(
                title: const Text('Semua'),
                trailing: _selectedClass == 'Semua'
                    ? Icon(Icons.check, color: Theme.of(context).colorScheme.primary)
                    : null,
                onTap: () {
                  if (mounted) {
                    setState(() {
                      _selectedClass = 'Semua';
                    });
                  }
                  Navigator.pop(context);
                  _filterExams();
                },
              ),
              ..._classes.map((cls) => ListTile(
                title: Text(cls['name'] ?? 'No Name'),
                trailing: _selectedClass == cls['name']
                    ? Icon(Icons.check, color: Theme.of(context).colorScheme.primary)
                    : null,
                onTap: () {
                  if (mounted) {
                    setState(() {
                      _selectedClass = cls['name'] ?? 'Semua';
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

  void _showStatusFilterDialog() {
    final statuses = ['Semua', 'Active', 'Inactive', 'Draft'];

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Pilih Status'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView(
            shrinkWrap: true,
            children: statuses.map((status) => ListTile(
              title: Text(status),
              trailing: _selectedStatus == status
                  ? const Icon(Icons.check, color: AppTheme.primaryBlue)
                  : null,
              onTap: () {
                if (mounted) {
                  setState(() {
                    _selectedStatus = status;
                  });
                }
                Navigator.pop(context);
                _filterExams();
              },
            )).toList(),
          ),
        ),
      ),
    );
  }

  // Format DateTime to WIB for display
  String _formatDateTime(DateTime dateTime) {
    // Convert UTC to WIB for display
    DateTime wibTime = _convertUtcToWib(dateTime);
    return '${wibTime.day.toString().padLeft(2, '0')}/${wibTime.month.toString().padLeft(2, '0')}/${wibTime.year} ${wibTime.hour.toString().padLeft(2, '0')}:${wibTime.minute.toString().padLeft(2, '0')}';
  }

  // Format time only to WIB for display
  String _formatTime(DateTime dateTime) {
    // Convert UTC to WIB for display
    DateTime wibTime = _convertUtcToWib(dateTime);
    return '${wibTime.hour.toString().padLeft(2, '0')}:${wibTime.minute.toString().padLeft(2, '0')}';
  }

  // Convert UTC DateTime to WIB DateTime for display
  DateTime _convertUtcToWib(DateTime utcDateTime) {
    // WIB is UTC+7
    return utcDateTime.add(const Duration(hours: 7));
  }
}