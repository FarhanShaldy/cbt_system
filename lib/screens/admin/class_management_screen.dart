import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../theme/app_theme.dart';
import '../../widgets/admin_bottom_navigation.dart';
import '../../widgets/responsive_layout_wrapper.dart';
import '../../providers/notification_provider.dart';

class ClassManagementScreen extends ConsumerStatefulWidget {
  const ClassManagementScreen({super.key});

  @override
  ConsumerState<ClassManagementScreen> createState() => _ClassManagementScreenState();
}

class _ClassManagementScreenState extends ConsumerState<ClassManagementScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _allClasses = [];
  List<Map<String, dynamic>> _filteredClasses = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadClasses();
    _searchController.addListener(_filterClasses);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadClasses() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final classes = await _getAllClasses();
      setState(() {
        _allClasses = classes;
        _filteredClasses = classes;
        _isLoading = false;
      });
    } catch (e) {
      _showError('Gagal memuat data kelas: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<List<Map<String, dynamic>>> _getAllClasses() async {
    try {
      // Use RPC function to get all classes with student count
      final result = await Supabase.instance.client.rpc('get_all_classes_for_admin');
      return List<Map<String, dynamic>>.from(result);
    } catch (e) {
      // Fallback to direct query if RPC fails
      try {
        final result = await Supabase.instance.client
            .from('classes')
            .select('id, name, description, grade_level, created_at, updated_at')
            .order('grade_level', ascending: true)
            .order('name', ascending: true);

        // Add student count for each class
        final classesWithCount = <Map<String, dynamic>>[];
        for (var cls in result) {
          final studentCount = await Supabase.instance.client
              .from('students')
              .select('id')
              .eq('class_id', cls['id'])
              .count();

          cls['student_count'] = studentCount.count;
          classesWithCount.add(cls);
        }

        return classesWithCount;
      } catch (fallbackError) {
        throw Exception('Tidak dapat mengakses data kelas. Periksa RLS policies.');
      }
    }
  }

  void _filterClasses() {
    final searchQuery = _searchController.text.toLowerCase();

    setState(() {
      _filteredClasses = _allClasses.where((cls) {
        final matchesSearch =
            cls['name']?.toString().toLowerCase().contains(searchQuery) == true ||
            cls['description']?.toString().toLowerCase().contains(searchQuery) == true ||
            cls['grade_level']?.toString().contains(searchQuery) == true;

        return matchesSearch;
      }).toList();
    });
  }

  void _showError(String message) {
    ref.read(notificationProvider.notifier).showError(message);
  }

  void _showSuccess(String message) {
    ref.read(notificationProvider.notifier).showSuccess(message);
  }

  Future<void> _showAddClassDialog() async {
    final nameController = TextEditingController();
    final descriptionController = TextEditingController();
    final gradeLevelController = TextEditingController();

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tambah Kelas Baru'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Nama Kelas *',
                  border: OutlineInputBorder(),
                  hintText: 'Contoh: 10A, 11B, 12C',
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi',
                  border: OutlineInputBorder(),
                  hintText: 'Deskripsi kelas (opsional)',
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: gradeLevelController,
                decoration: const InputDecoration(
                  labelText: 'Tingkat Kelas *',
                  border: OutlineInputBorder(),
                  hintText: 'Contoh: 10, 11, 12',
                ),
                keyboardType: TextInputType.number,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (nameController.text.trim().isEmpty ||
                  gradeLevelController.text.trim().isEmpty) {
                _showError('Nama kelas dan tingkat kelas wajib diisi');
                return;
              }

              final gradeLevel = int.tryParse(gradeLevelController.text.trim());
              if (gradeLevel == null || gradeLevel < 1 || gradeLevel > 13) {
                _showError('Tingkat kelas harus angka antara 1-13');
                return;
              }

              try {
                await _createClass(
                  nameController.text.trim(),
                  descriptionController.text.trim(),
                  gradeLevel,
                );
                if (context.mounted) {
                  Navigator.of(context).pop();
                  _showSuccess('Kelas berhasil ditambahkan');
                }
                _loadClasses();
              } catch (e) {
                if (context.mounted) {
                  _showError('Gagal menambahkan kelas: $e');
                }
              }
            },
            child: const Text('Tambah'),
          ),
        ],
      ),
    );
  }

  Future<void> _createClass(String name, String description, int gradeLevel) async {
    try {
      await Supabase.instance.client.rpc('create_class_for_admin', params: {
        'p_name': name,
        'p_grade_level': gradeLevel,
        'p_description': description.isEmpty ? null : description,
      });
    } catch (e) {
      throw Exception('Gagal membuat kelas: $e');
    }
  }

  Future<void> _showEditClassDialog(Map<String, dynamic> cls) async {
    final nameController = TextEditingController(text: cls['name']?.toString() ?? '');
    final descriptionController = TextEditingController(text: cls['description']?.toString() ?? '');
    final gradeLevelController = TextEditingController(text: cls['grade_level']?.toString() ?? '');

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Edit Kelas: ${cls['name']}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Nama Kelas *',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: gradeLevelController,
                decoration: const InputDecoration(
                  labelText: 'Tingkat Kelas *',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (nameController.text.trim().isEmpty ||
                  gradeLevelController.text.trim().isEmpty) {
                _showError('Nama kelas dan tingkat kelas wajib diisi');
                return;
              }

              final gradeLevel = int.tryParse(gradeLevelController.text.trim());
              if (gradeLevel == null || gradeLevel < 1 || gradeLevel > 13) {
                _showError('Tingkat kelas harus angka antara 1-13');
                return;
              }

              try {
                await _updateClass(
                  cls['id'],
                  nameController.text.trim(),
                  descriptionController.text.trim(),
                  gradeLevel,
                );
                if (context.mounted) {
                  Navigator.of(context).pop();
                  _showSuccess('Kelas berhasil diperbarui');
                }
                _loadClasses();
              } catch (e) {
                if (context.mounted) {
                  _showError('Gagal memperbarui kelas: $e');
                }
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  Future<void> _updateClass(String classId, String name, String description, int gradeLevel) async {
    try {
      final success = await Supabase.instance.client.rpc('update_class_for_admin', params: {
        'p_class_id': classId,
        'p_name': name,
        'p_grade_level': gradeLevel,
        'p_description': description.isEmpty ? null : description,
      });

      if (success != true) {
        throw Exception('Update kelas gagal');
      }
    } catch (e) {
      throw Exception('Gagal mengupdate kelas: $e');
    }
  }

  Future<void> _deleteClass(Map<String, dynamic> cls) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Kelas'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Apakah Anda yakin ingin menghapus kelas "${cls['name']}"?'),
            if (cls['student_count'] > 0)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  '⚠️ Peringatan: ${cls['student_count']} siswa terdaftar di kelas ini.',
                  style: TextStyle(color: Theme.of(context).colorScheme.error, fontWeight: FontWeight.bold),
                ),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _performDeleteClass(cls['id']);
        _showSuccess('Kelas berhasil dihapus');
        _loadClasses();
      } catch (e) {
        _showError('Gagal menghapus kelas: $e');
      }
    }
  }

  Future<void> _performDeleteClass(String classId) async {
    try {
      final success = await Supabase.instance.client.rpc('delete_class_for_admin', params: {
        'p_class_id': classId,
      });

      if (success != true) {
        throw Exception('Delete kelas gagal');
      }
    } catch (e) {
      throw Exception('Gagal menghapus kelas: $e');
    }
  }

  
  Widget _buildClassCard(Map<String, dynamic> cls) {
    final studentCount = cls['student_count'] ?? 0;
    final gradeLevel = cls['grade_level']?.toString() ?? '0';

    return InkWell(
      onTap: () {
        context.go('/admin/class-detail/${cls['id']}');
      },
      borderRadius: BorderRadius.circular(12),
      child: Card(
        elevation: AppTheme.elevationSm,
        color: Theme.of(context).colorScheme.surfaceContainer,
        child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppTheme.materialGreen,
                  child: Text(
                    gradeLevel,
                    style: const TextStyle(
                      color: AppTheme.pureWhite,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        cls['name']?.toString() ?? 'Unknown',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (cls['description']?.toString().isNotEmpty == true)
                        Text(
                          cls['description'].toString(),
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.materialGreen.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '$studentCount siswa',
                    style: TextStyle(
                      color: AppTheme.materialGreen,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  Icons.grade,
                  size: 16,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
                Text(
                  'Kelas $gradeLevel',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(width: 16),
                Icon(
                  Icons.calendar_today,
                  size: 16,
                  color: AppTheme.navyDarkGray,
                ),
                const SizedBox(width: 4),
                Text(
                  'Dibuat: ${_formatDate(cls['created_at'])}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: () => _showEditClassDialog(cls),
                  icon: const Icon(Icons.edit, size: 16),
                  label: const Text('Edit'),
                  style: TextButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: () => _deleteClass(cls),
                  icon: const Icon(Icons.delete, size: 16),
                  label: const Text('Hapus'),
                  style: TextButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.error,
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

  String _formatDate(String? dateString) {
    if (dateString == null) return 'Unknown';
    try {
      final date = DateTime.parse(dateString);
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return 'Invalid date';
    }
  }

  @override
  Widget build(BuildContext context) {
    // Mobile layout with bottom navigation
    final mobileLayout = Scaffold(
      appBar: AppBar(
        title: const Text('Manajemen Kelas'),
        backgroundColor: AppTheme.primaryBlue,
        foregroundColor: AppTheme.pureWhite,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadClasses,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Section
          Container(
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
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Cari kelas berdasarkan nama, deskripsi, atau tingkat...',
                hintStyle: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
                prefixIcon: Icon(Icons.search, color: Theme.of(context).colorScheme.primary),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  borderSide: BorderSide(color: Theme.of(context).colorScheme.outline),
                ),
                filled: true,
                fillColor: Theme.of(context).colorScheme.surface,
              ),
            ),
          ),
          // Classes List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredClasses.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.class_outlined,
                              size: 64,
                              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _allClasses.isEmpty
                                  ? 'Tidak ada data kelas'
                                  : 'Tidak ada kelas yang cocok dengan pencarian',
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                              ),
                            ),
                            if (_allClasses.isEmpty)
                              TextButton(
                                onPressed: _loadClasses,
                                child: const Text('Refresh Data'),
                              ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(AppTheme.spacingMd),
                        itemCount: _filteredClasses.length,
                        itemBuilder: (context, index) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: AppTheme.spacingMd),
                            child: _buildClassCard(_filteredClasses[index]),
                          );
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddClassDialog,
        backgroundColor: AppTheme.materialGreen,
        child: const Icon(Icons.add, color: AppTheme.pureWhite),
      ),
      bottomNavigationBar: AdminBottomNavigation(currentIndex: 2),
    );

    // Web layout without bottom navigation (sidebar handles navigation)
    final webLayout = Scaffold(
      appBar: AppBar(
        title: const Text('Manajemen Kelas'),
        backgroundColor: AppTheme.primaryBlue,
        foregroundColor: AppTheme.pureWhite,
      ),
      body: Column(
        children: [
          // Search Section
          Container(
            padding: const EdgeInsets.all(AppTheme.spacingMd),
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Cari kelas berdasarkan nama, deskripsi, atau tingkat...',
                hintStyle: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
                prefixIcon: Icon(Icons.search, color: Theme.of(context).colorScheme.primary),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  borderSide: BorderSide(color: Theme.of(context).colorScheme.outline),
                ),
                filled: true,
                fillColor: Theme.of(context).colorScheme.surface,
              ),
            ),
          ),
          // Classes List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredClasses.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.class_outlined,
                              size: 64,
                              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _allClasses.isEmpty
                                  ? 'Tidak ada data kelas'
                                  : 'Tidak ada kelas yang cocok dengan pencarian',
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                              ),
                            ),
                            if (_allClasses.isEmpty)
                              TextButton(
                                onPressed: _loadClasses,
                                child: const Text('Refresh Data'),
                              ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(AppTheme.spacingMd),
                        itemCount: _filteredClasses.length,
                        itemBuilder: (context, index) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: AppTheme.spacingMd),
                            child: _buildClassCard(_filteredClasses[index]),
                          );
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddClassDialog,
        backgroundColor: AppTheme.materialGreen,
        child: const Icon(Icons.add, color: AppTheme.pureWhite),
      ),
    );

    return ResponsiveLayoutWrapper(
      mobileChild: mobileLayout,
      webChild: webLayout,
    );
  }
}