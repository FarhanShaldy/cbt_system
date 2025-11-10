import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../services/exam_service.dart';
import '../../theme/app_theme.dart';

class StudentResultsScreen extends ConsumerStatefulWidget {
  const StudentResultsScreen({super.key});

  @override
  ConsumerState<StudentResultsScreen> createState() => _StudentResultsScreenState();
}

class _StudentResultsScreenState extends ConsumerState<StudentResultsScreen> {
  List<Map<String, dynamic>> _results = [];
  List<Map<String, dynamic>> _allResults = []; // Store all results
  List<Map<String, dynamic>> _examTypes = [];
  String? _selectedExamTypeId; // Current filter
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadResults();
  }

  Future<void> _loadResults() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      debugPrint('📊 [RESULTS] Loading student results and exam types...');

      // Load results
      final results = await ExamService.getStudentResults();
      debugPrint('✅ [RESULTS] Loaded ${results.length} results');

      // Load exam types
      final examTypes = await ExamService.getExamTypes();
      debugPrint('✅ [RESULTS] Loaded ${examTypes.length} exam types');

      setState(() {
        _allResults = results;
        _results = results; // Initially show all results
        _examTypes = examTypes;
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

  // Filter results by exam type
  void _filterResultsByExamType(String? examTypeId) {
    setState(() {
      _selectedExamTypeId = examTypeId;
      if (examTypeId == null) {
        // Show all results
        _results = _allResults;
        debugPrint('📊 [RESULTS] Showing all results');
      } else {
        // Filter by exam type
        _results = _allResults.where((result) {
          return result['exams']['exam_type_id'] == examTypeId;
        }).toList();
        debugPrint('📊 [RESULTS] Filtered by exam type $examTypeId: ${_results.length} results');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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

    if (_results.isEmpty) {
      return _buildEmptyState();
    }

    return Column(
      children: [
        // Filter Section
        _buildFilterSection(),
        // Results List
        Expanded(
          child: ListView.builder(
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

  Widget _buildFilterSection() {
    return Container(
      color: AppTheme.pureWhite,
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Filter Jenis Ujian',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: AppTheme.navyDarkGray,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppTheme.spacingSm),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                // "Semua" button
                _buildFilterButton(
                  label: 'Semua',
                  isSelected: _selectedExamTypeId == null,
                  onTap: () => _filterResultsByExamType(null),
                  count: _allResults.length,
                ),
                const SizedBox(width: AppTheme.spacingSm),
                // Exam type buttons
                ..._examTypes.map((examType) {
                  final count = _allResults.where((result) =>
                    result['exams']['exam_type_id'] == examType['id']
                  ).length;

                  return Padding(
                    padding: const EdgeInsets.only(right: AppTheme.spacingSm),
                    child: _buildFilterButton(
                      label: examType['name'] ?? 'Unknown',
                      isSelected: _selectedExamTypeId == examType['id'],
                      onTap: () => _filterResultsByExamType(examType['id']),
                      count: count,
                    ),
                  );
                }).toList(),
              ],
            ),
          ),
          const Divider(height: 1),
        ],
      ),
    );
  }

  Widget _buildFilterButton({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    required int count,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.spacingMd,
          vertical: AppTheme.spacingSm,
        ),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryBlue : AppTheme.lightGray,
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: isSelected
            ? Border.all(color: AppTheme.primaryBlue, width: 1)
            : Border.all(color: AppTheme.navyDarkGray.withValues(alpha: 0.2), width: 1),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: isSelected ? AppTheme.pureWhite : AppTheme.navyDarkGray,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '($count)',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: isSelected
                  ? AppTheme.pureWhite.withValues(alpha: 0.8)
                  : AppTheme.navyDarkGray.withValues(alpha: 0.6),
              ),
            ),
          ],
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
                      result['exams']['title'] ?? 'Ujian Tanpa Judul',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: AppTheme.navyDarkGray,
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
                    color: AppTheme.navyDarkGray.withValues(alpha: 0.7),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    result['exams']['subjects']['name'] ?? 'Tidak Ada Mata Pelajaran',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppTheme.navyDarkGray.withValues(alpha: 0.8),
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
                    color: AppTheme.navyDarkGray.withValues(alpha: 0.7),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Dikerjakan: ${_formatDate(result['completion_time'])}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppTheme.navyDarkGray.withValues(alpha: 0.7),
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
    final isFiltered = _selectedExamTypeId != null;
    final selectedExamType = _examTypes.firstWhere(
      (type) => type['id'] == _selectedExamTypeId,
      orElse: () => {'name': 'Unknown'},
    );

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isFiltered ? Icons.filter_list_off : Icons.assessment_outlined,
              size: 64,
              color: AppTheme.navyDarkGray.withValues(alpha: 0.5),
            ),
            const SizedBox(height: AppTheme.spacingMd),
            Text(
              isFiltered
                ? 'Tidak Ada Hasil ${selectedExamType['name']}'
                : 'Belum Ada Hasil',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: AppTheme.navyDarkGray.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: AppTheme.spacingSm),
            Text(
              isFiltered
                ? 'Anda belum mengerjakan ujian jenis ${selectedExamType['name']}'
                : 'Kerjakan ujian untuk melihat hasil di sini',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppTheme.navyDarkGray.withValues(alpha: 0.5),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTheme.spacingLg),
            if (isFiltered) ...[
              ElevatedButton.icon(
                onPressed: () => _filterResultsByExamType(null),
                icon: const Icon(Icons.clear_all),
                label: const Text('Tampilkan Semua'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.accentYellowOrange,
                ),
              ),
              const SizedBox(height: AppTheme.spacingSm),
            ],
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
      currentIndex: 2,
      onTap: (index) {
        switch (index) {
          case 0: // Dashboard
            context.go('/student/dashboard');
            break;
          case 1: // Exams
            context.go('/student/exams');
            break;
          case 2: // Results
            // Already on this page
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