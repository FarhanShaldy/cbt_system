import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../theme/app_theme.dart';
import '../../widgets/admin_bottom_navigation.dart';
import '../../widgets/responsive_layout_wrapper.dart';

class ClassDetailScreen extends ConsumerStatefulWidget {
  final String classId;

  const ClassDetailScreen({
    super.key,
    required this.classId,
  });

  @override
  ConsumerState<ClassDetailScreen> createState() => _ClassDetailScreenState();
}

class _ClassDetailScreenState extends ConsumerState<ClassDetailScreen> {
  Map<String, dynamic>? _classData;
  List<Map<String, dynamic>> _students = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadClassDetails();
  }

  Future<void> _loadClassDetails() async {
    try {
      // Load class data
      final classData = await Supabase.instance.client
          .from('classes')
          .select('*')
          .eq('id', widget.classId)
          .single();

      // Load students in this class
      final students = await Supabase.instance.client
          .from('students')
          .select('''
            *,
            users!inner(
              id,
              full_name,
              email,
              phone,
              role,
              created_at,
              updated_at
            )
          ''')
          .eq('class_id', widget.classId)
          .order('student_number', ascending: true);

      setState(() {
        _classData = classData;
        _students = students;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showErrorSnackBar('Gagal memuat detail kelas: $e');
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        action: SnackBarAction(
          label: 'Tutup',
          textColor: Colors.white,
          onPressed: () {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
          },
        ),
      ),
    );
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.materialGreen,
      ),
    );
  }

  Widget _buildInfoCard(String title, List<Widget> children, {Widget? action}) {
    return Card(
      elevation: AppTheme.elevationSm,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryBlue,
                  ),
                ),
                if (action != null) action,
              ],
            ),
            const SizedBox(height: AppTheme.spacingMd),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppTheme.navyDarkGray,
              ),
            ),
          ),
          const Text(': '),
          Expanded(
            child: Text(
              value.isEmpty || value.toLowerCase() == 'null' ? 'NULL' : value,
              style: TextStyle(
                color: value.isEmpty || value.toLowerCase() == 'null'
                    ? Colors.grey
                    : Colors.black87,
                fontStyle: value.isEmpty || value.toLowerCase() == 'null'
                    ? FontStyle.italic
                    : FontStyle.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildClassSection() {
    if (_classData == null) {
      return _buildInfoCard(
        'Informasi Kelas',
        [const Text('Data kelas tidak ditemukan')],
      );
    }

    return _buildInfoCard(
      'Informasi Kelas',
      [
        Row(
          children: [
            CircleAvatar(
              backgroundColor: AppTheme.materialGreen,
              radius: 30,
              child: Text(
                _classData!['grade_level']?.toString() ?? '?',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _classData!['name'] ?? 'NULL',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (_classData!['description']?.toString().isNotEmpty == true)
                    Text(
                      _classData!['description'].toString(),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppTheme.navyDarkGray.withValues(alpha: 0.7),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildInfoRow('Class ID', _classData!['id']?.toString() ?? 'NULL'),
        _buildInfoRow('Nama Kelas', _classData!['name']?.toString() ?? 'NULL'),
        _buildInfoRow('Tingkat Kelas', _classData!['grade_level']?.toString() ?? 'NULL'),
        _buildInfoRow('Deskripsi', _classData!['description']?.toString() ?? 'NULL'),
        _buildInfoRow('Jumlah Siswa', _students.length.toString()),
        _buildInfoRow('Dibuat', _formatDate(_classData!['created_at']?.toString())),
        _buildInfoRow('Diperbarui', _formatDate(_classData!['updated_at']?.toString())),
      ],
      action: ElevatedButton.icon(
        onPressed: () {
          _showEditClassDialog();
        },
        icon: const Icon(Icons.edit),
        label: const Text('Edit Kelas'),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.primaryBlue,
          foregroundColor: Colors.white,
        ),
      ),
    );
  }

  Widget _buildStudentsSection() {
    return _buildInfoCard(
      'Daftar Siswa (${_students.length})',
      [
        if (_students.isEmpty)
          const Text('Belum ada siswa di kelas ini.')
        else
          Column(
            children: _students.map((student) {
              return Card(
                elevation: 2,
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: AppTheme.primaryBlue,
                    child: Text(
                      student['student_number']?.toString().substring(0, 2).toUpperCase() ?? 'S',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  title: Text(
                    student['users']?['full_name']?.toString() ?? 'NULL',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('NIS: ${student['student_number']?.toString() ?? 'NULL'}'),
                      Text('Email: ${student['users']?['email']?.toString() ?? 'NULL'}'),
                    ],
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.arrow_forward_ios),
                    onPressed: () {
                      // Navigate to user detail
                      if (student['users']?['id'] != null) {
                        context.go('/admin/user-detail/${student['users']['id']}');
                      }
                    },
                  ),
                ),
              );
            }).toList(),
          ),
      ],
    );
  }

  
  Future<void> _showEditClassDialog() async {
    if (_classData == null) return;

    final nameController = TextEditingController(text: _classData!['name']?.toString() ?? '');
    final descriptionController = TextEditingController(text: _classData!['description']?.toString() ?? '');
    final gradeLevelController = TextEditingController(text: _classData!['grade_level']?.toString() ?? '');

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Kelas'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Nama Kelas',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: gradeLevelController,
                decoration: const InputDecoration(
                  labelText: 'Tingkat Kelas',
                  border: OutlineInputBorder(),
                  hintText: 'Contoh: 10, 11, 12',
                ),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi Kelas',
                  border: OutlineInputBorder(),
                  hintText: 'Deskripsi kelas (opsional)',
                ),
                maxLines: 3,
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
              if (nameController.text.trim().isEmpty || gradeLevelController.text.trim().isEmpty) {
                _showErrorSnackBar('Nama kelas dan tingkat kelas wajib diisi');
                return;
              }

              try {
                await _updateClass(
                  widget.classId,
                  nameController.text.trim(),
                  descriptionController.text.trim(),
                  int.parse(gradeLevelController.text.trim()),
                );
                final navigator = Navigator.of(context);
                if (mounted) {
                  navigator.pop();
                  _showSuccessSnackBar('Kelas berhasil diperbarui');
                  _loadClassDetails(); // Reload data
                }
              } catch (e) {
                if (mounted) {
                  _showErrorSnackBar('Gagal memperbarui kelas: $e');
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
      await Supabase.instance.client.rpc('update_class_for_admin', params: {
        'p_class_id': classId,
        'p_name': name,
        'p_grade_level': gradeLevel,
        'p_description': description.isEmpty ? null : description,
      });
    } catch (e) {
      throw Exception('Gagal memperbarui kelas: $e');
    }
  }

  Future<void> _showDeleteConfirmationDialog() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Kelas'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Apakah Anda yakin ingin menghapus kelas "${_classData?['name'] ?? 'NULL'}"?'),
            if (_students.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  '⚠️ Peringatan: Kelas ini memiliki ${_students.length} siswa. Siswa harus dipindahkan terlebih dahulu.',
                  style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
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
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      if (_students.isNotEmpty) {
        _showErrorSnackBar('Tidak dapat menghapus kelas yang memiliki siswa. Pindahkan siswa terlebih dahulu.');
        return;
      }

      try {
        await _deleteClass();
        _showSuccessSnackBar('Kelas berhasil dihapus');
        if (mounted) {
          context.go('/admin/classes');
        }
      } catch (e) {
        _showErrorSnackBar('Gagal menghapus kelas: $e');
      }
    }
  }

  Future<void> _deleteClass() async {
    try {
      await Supabase.instance.client.rpc('delete_class_for_admin', params: {
        'p_class_id': widget.classId,
      });
    } catch (e) {
      throw Exception('Gagal menghapus kelas: $e');
    }
  }

  String _formatDate(String? dateString) {
    if (dateString == null || dateString.isEmpty || dateString.toLowerCase() == 'null') {
      return 'NULL';
    }
    try {
      final date = DateTime.parse(dateString);
      return '${date.day}/${date.month}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return 'Invalid Date';
    }
  }

  @override
  Widget build(BuildContext context) {
    // Mobile layout with bottom navigation
    final mobileLayout = Scaffold(
      appBar: AppBar(
        title: const Text('Detail Kelas'),
        backgroundColor: AppTheme.primaryBlue,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/admin/classes'),
          tooltip: 'Kembali',
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadClassDetails,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(AppTheme.spacingMd),
              child: Column(
                children: [
                  _buildClassSection(),
                  const SizedBox(height: AppTheme.spacingMd),
                  _buildStudentsSection(),
                  const SizedBox(height: AppTheme.spacingLg),
                  ElevatedButton.icon(
                    onPressed: () => _showDeleteConfirmationDialog(),
                    icon: const Icon(Icons.delete),
                    label: const Text('Hapus Kelas'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 48), // Full width button
                    ),
                  ),
                ],
              ),
            ),
      bottomNavigationBar: AdminBottomNavigation(currentIndex: 2),
    );

    // Web layout without bottom navigation (sidebar handles navigation)
    final webLayout = Scaffold(
      appBar: AppBar(
        title: const Text('Detail Kelas'),
        backgroundColor: AppTheme.primaryBlue,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/admin/classes'),
          tooltip: 'Kembali',
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadClassDetails,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(AppTheme.spacingMd),
              child: Column(
                children: [
                  _buildClassSection(),
                  const SizedBox(height: AppTheme.spacingMd),
                  _buildStudentsSection(),
                  const SizedBox(height: AppTheme.spacingLg),
                  ElevatedButton.icon(
                    onPressed: () => _showDeleteConfirmationDialog(),
                    icon: const Icon(Icons.delete),
                    label: const Text('Hapus Kelas'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 48), // Full width button
                    ),
                  ),
                ],
              ),
            ),
    );

    return ResponsiveLayoutWrapper(
      mobileChild: mobileLayout,
      webChild: webLayout,
    );
  }
}