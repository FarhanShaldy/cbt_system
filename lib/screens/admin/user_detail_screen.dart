import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:math';
import '../../theme/app_theme.dart';
import '../../widgets/admin_bottom_navigation.dart';

class UserDetailScreen extends ConsumerStatefulWidget {
  final String userId;

  const UserDetailScreen({
    super.key,
    required this.userId,
  });

  @override
  ConsumerState<UserDetailScreen> createState() => _UserDetailScreenState();
}

class _UserDetailScreenState extends ConsumerState<UserDetailScreen> {
  Map<String, dynamic>? _userData;
  Map<String, dynamic>? _studentData;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUserDetails();
  }

  Future<void> _loadUserDetails() async {
    try {
      // Load user data from users table
      final users = await Supabase.instance.client
          .from('users')
          .select('*')
          .eq('id', widget.userId)
          .single();

      // Load student data if exists
      final students = await Supabase.instance.client
          .from('students')
          .select('''
            *,
            classes!inner(name, description, grade_level)
          ''')
          .eq('user_id', widget.userId)
          .maybeSingle();

      setState(() {
        _userData = users;
        _studentData = students;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showErrorSnackBar('Gagal memuat detail user: $e');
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

  Color _getRoleColor(String? role) {
    switch (role) {
      case 'Admin':
        return AppTheme.accentYellowOrange;
      case 'Teacher':
        return AppTheme.materialGreen;
      case 'Student':
        return AppTheme.primaryBlue;
      default:
        return AppTheme.navyDarkGray;
    }
  }

  IconData _getRoleIcon(String? role) {
    switch (role) {
      case 'Admin':
        return Icons.admin_panel_settings;
      case 'Teacher':
        return Icons.school;
      case 'Student':
        return Icons.person;
      default:
        return Icons.person_outline;
    }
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

  Widget _buildUserSection() {
    if (_userData == null) {
      return _buildInfoCard(
        'Informasi User',
        [const Text('Data user tidak ditemukan')],
      );
    }

    return _buildInfoCard(
      'Informasi User',
      [
        Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: _getRoleColor(_userData!['role']),
                  radius: 30,
                  child: Icon(
                    _getRoleIcon(_userData!['role']),
                    color: Colors.white,
                    size: 30,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _userData!['full_name'] ?? 'NULL',
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        _userData!['email'] ?? 'NULL',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppTheme.navyDarkGray.withValues(alpha: 0.7),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: _getRoleColor(_userData!['role']).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          _userData!['role'] ?? 'NULL',
                          style: TextStyle(
                            color: _getRoleColor(_userData!['role']),
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildInfoRow('User ID', _userData!['id']?.toString() ?? 'NULL'),
            _buildInfoRow('Email', _userData!['email']?.toString() ?? 'NULL'),
            _buildInfoRow('Nama Lengkap', _userData!['full_name']?.toString() ?? 'NULL'),
            _buildInfoRow('Role', _userData!['role']?.toString() ?? 'NULL'),
            _buildInfoRow('No. Telepon', _userData!['phone']?.toString() ?? 'NULL'),
            _buildInfoRow('Dibuat', _formatDate(_userData!['created_at']?.toString())),
            _buildInfoRow('Diperbarui', _formatDate(_userData!['updated_at']?.toString())),
          ],
        ),
      ],
      action: ElevatedButton.icon(
        onPressed: () {
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Informasi User'),
              content: const Text('Fitur edit user belum diimplementasikan.'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Tutup'),
                ),
              ],
            ),
          );
        },
        icon: const Icon(Icons.info_outline),
        label: const Text('Info User'),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.grey,
          foregroundColor: Colors.white,
        ),
      ),
    );
  }

  Widget _buildStudentSection() {
    if (_studentData == null) {
      if (_userData?['role'] == 'Student') {
        return _buildInfoCard(
          'Informasi Siswa',
          [
            const Text('Data siswa tidak ditemukan'),
          ],
          action: ElevatedButton.icon(
            onPressed: _showCreateStudentProfileDialog,
            icon: const Icon(Icons.add),
            label: const Text('Buat Profil Siswa'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.materialGreen,
              foregroundColor: Colors.white,
            ),
          ),
        );
      }
      return const SizedBox.shrink();
    }

    return _buildInfoCard(
      'Informasi Siswa',
      [
        _buildInfoRow('Student ID', _studentData!['id']?.toString() ?? 'NULL'),
        _buildInfoRow('Nomor Induk', _studentData!['student_number']?.toString() ?? 'NULL'),
        _buildInfoRow('Nama Kelas', _studentData!['classes']?['name']?.toString() ?? 'NULL'),
        _buildInfoRow('Deskripsi Kelas', _studentData!['classes']?['description']?.toString() ?? 'NULL'),
        _buildInfoRow('Tingkat Kelas', _studentData!['classes']?['grade_level']?.toString() ?? 'NULL'),
        _buildInfoRow('Didaftarkan', _formatDate(_studentData!['enrolled_at']?.toString())),
      ],
      action: ElevatedButton.icon(
        onPressed: () {
          // Navigate to edit student profile (if needed)
        },
        icon: const Icon(Icons.school),
        label: const Text('Edit Profil Siswa'),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.materialGreen,
          foregroundColor: Colors.white,
        ),
      ),
    );
  }

  // Function to generate automatic student number
  String _generateStudentNumber() {
    final random = Random();
    final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
    final last4Digits = timestamp.substring(timestamp.length - 4);
    final random3Digits = (random.nextInt(900) + 100).toString(); // 3 digit random antara 100-999
    return 'STD$last4Digits$random3Digits';
  }

  Future<void> _showCreateStudentProfileDialog() async {
    final studentNumberController = TextEditingController(text: _generateStudentNumber());
    String? selectedClassId;

    // Load available classes
    final classes = await Supabase.instance.client
        .from('classes')
        .select('id, name, grade_level')
        .order('grade_level', ascending: true)
        .order('name', ascending: true);

    if (!mounted) return;

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Buat Profil Siswa'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: studentNumberController,
                      readOnly: true,
                      decoration: const InputDecoration(
                        labelText: 'Nomor Induk Siswa',
                        border: OutlineInputBorder(),
                        hintText: 'STD1234567',
                        suffixIcon: Icon(Icons.auto_awesome),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: () {
                      studentNumberController.text = _generateStudentNumber();
                    },
                    icon: const Icon(Icons.refresh),
                    tooltip: 'Generate Ulang',
                    style: IconButton.styleFrom(
                      backgroundColor: AppTheme.primaryBlue,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(
                  labelText: 'Pilih Kelas',
                  border: OutlineInputBorder(),
                ),
                hint: const Text('Pilih kelas'),
                items: classes.map<DropdownMenuItem<String>>((cls) {
                  return DropdownMenuItem<String>(
                    value: cls['id']?.toString(),
                    child: Text(cls['name']?.toString() ?? 'Unknown'),
                  );
                }).toList(),
                onChanged: (value) {
                  selectedClassId = value;
                },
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
              if (studentNumberController.text.trim().isEmpty || selectedClassId == null) {
                _showErrorSnackBar('Nomor induk dan kelas wajib diisi');
                return;
              }

              try {
                await _createStudentProfile(studentNumberController.text.trim(), selectedClassId!);
                if (mounted) {
                  final navigator = Navigator.of(context);
                  navigator.pop();
                  _showSuccessSnackBar('Profil siswa berhasil dibuat');
                  _loadUserDetails(); // Reload data
                }
              } catch (e) {
                if (mounted) {
                  _showErrorSnackBar('Gagal membuat profil siswa: $e');
                }
              }
            },
            child: const Text('Buat'),
          ),
        ],
      ),
    );
  }

  Future<void> _createStudentProfile(String studentNumber, String classId) async {
    try {
      await Supabase.instance.client.from('students').insert({
        'user_id': widget.userId,
        'class_id': classId,
        'student_number': studentNumber,
        'enrolled_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      throw Exception('Gagal membuat profil siswa: $e');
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail User'),
        backgroundColor: AppTheme.primaryBlue,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/admin/users'),
          tooltip: 'Kembali',
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadUserDetails,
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
                  _buildUserSection(),
                  const SizedBox(height: AppTheme.spacingMd),
                  _buildStudentSection(),
                  const SizedBox(height: AppTheme.spacingLg),
                  ElevatedButton.icon(
                    onPressed: () => _showDeleteConfirmationDialog(),
                    icon: const Icon(Icons.delete),
                    label: const Text('Hapus User'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 48), // Full width button
                    ),
                  ),
                ],
              ),
            ),
      bottomNavigationBar: AdminBottomNavigation(currentIndex: 1),
    );
  }

  
  
  Future<void> _showDeleteConfirmationDialog() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus User'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Apakah Anda yakin ingin menghapus user "${_userData?['full_name'] ?? 'NULL'}"?'),
            if (_studentData != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  '⚠️ Peringatan: Profil siswa juga akan dihapus.',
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
      try {
        // Delete user and related data
        await _deleteUser();

        // Check if widget is still mounted before showing snackbar and navigating
        if (mounted) {
          _showSuccessSnackBar('User berhasil dihapus');
          // Small delay to ensure snackbar is shown before navigation
          Future.delayed(const Duration(milliseconds: 500), () {
            if (mounted) {
              context.go('/admin/users');
            }
          });
        }
      } catch (e) {
        if (mounted) {
          _showErrorSnackBar('Gagal menghapus user: $e');
        }
      }
    }
  }

  Future<void> _deleteUser() async {
    try {
      // Delete student profile if exists
      if (_studentData != null) {
        await Supabase.instance.client
            .from('students')
            .delete()
            .eq('user_id', widget.userId);
      }

      // Delete user
      await Supabase.instance.client
          .from('users')
          .delete()
          .eq('id', widget.userId);
    } catch (e) {
      throw Exception('Gagal menghapus user: $e');
    }
  }
}