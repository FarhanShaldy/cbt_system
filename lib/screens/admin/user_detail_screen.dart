import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:math';
import '../../theme/app_theme.dart';
import '../../widgets/admin_bottom_navigation.dart';
import '../../widgets/responsive_layout_wrapper.dart';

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
      print('Loading user details for user ID: ${widget.userId}'); // Debug print

      // Load user data using RPC function to bypass RLS
      final result = await Supabase.instance.client.rpc('get_user_detail_for_admin', params: {
        'p_user_id': widget.userId
      });

      print('User data loaded via RPC: $result'); // Debug print

      if (result == null || result.isEmpty) {
        throw Exception('User tidak ditemukan');
      }

      final users = Map<String, dynamic>.from(result[0]);
      print('User role: ${users['role']}'); // Debug print

      Map<String, dynamic>? roleSpecificData;

      // Load role-specific data
      if (users['role'] == 'Student') {
        try {
          final students = await Supabase.instance.client
              .from('students')
              .select('''
                *,
                classes!inner(name, description, grade_level)
              ''')
              .eq('user_id', widget.userId)
              .maybeSingle();
          roleSpecificData = students;
        } catch (studentError) {
          // Student data not found or other error, continue without it
          print('Student data not found: $studentError');
          roleSpecificData = null;
        }
      } else if (users['role'] == 'Teacher') {
        print('Teacher user detected, showing basic info'); // Debug

        // For now, just show basic teacher info without trying to load courses
        // since teacher_courses table is not being used yet
        roleSpecificData = {
          'role': 'Teacher',
          'classes': [],
          'teaching_classes_count': 0,
          'info': 'Data kelas yang diampu belum tersedia'
        };

        print('Teacher role-specific data created: $roleSpecificData'); // Debug
      }

      setState(() {
        _userData = users;
        _studentData = roleSpecificData;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      print('ERROR loading user details: $e'); // Debug print
      print('ERROR type: ${e.runtimeType}');  // Debug print

      // Show detailed error in snackbar
      _showErrorSnackBar('Gagal memuat detail user: ${e.toString()}');
    }
  }

  void _showErrorSnackBar(String message) {
    print('Showing error snack bar: $message'); // Debug print

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('❌ Error', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(message),
            if (_userData != null) ...[
              const SizedBox(height: 4),
              Text('User Role: ${_userData!['role']}', style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic)),
              Text('User ID: ${widget.userId}', style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic)),
            ],
          ],
        ),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 5),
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
        onPressed: () => _showEditUserDialog(),
        icon: const Icon(Icons.edit),
        label: const Text('Edit User'),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.primaryBlue,
          foregroundColor: Colors.white,
        ),
      ),
    );
  }

  Widget _buildRoleSpecificSection() {
    final userRole = _userData?['role']?.toString();

    if (_studentData == null) {
      if (userRole == 'Student') {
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
      } else if (userRole == 'Teacher') {
        return _buildInfoCard(
          'Informasi Guru',
          [
            const Text('Belum ada kelas yang diampu'),
          ],
        );
      }
      return const SizedBox.shrink();
    }

    // Student section
    if (userRole == 'Student') {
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
        action: _studentData != null ? ElevatedButton.icon(
          onPressed: () => _showEditStudentDialog(),
          icon: const Icon(Icons.school),
          label: const Text('Edit Profil Siswa'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.materialGreen,
            foregroundColor: Colors.white,
          ),
        ) : null,
      );
    }

    // Teacher section
    if (userRole == 'Teacher') {
      final classCount = _studentData!['teaching_classes_count'] as int? ?? 0;
      final info = _studentData!['info'] as String?;

      return _buildInfoCard(
        'Informasi Guru',
        [
          _buildInfoRow('Status', 'Guru'),
          _buildInfoRow('Jumlah Kelas Diampu', classCount.toString()),
          if (info != null)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.primaryBlue.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.primaryBlue.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, color: AppTheme.primaryBlue, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      info,
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppTheme.primaryBlue,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          const Text(
            '📚 Fitur penugasan kelas akan tersedia di versi mendatang',
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      );
    }

    return const SizedBox.shrink();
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
    // Mobile layout with bottom navigation
    final mobileLayout = Scaffold(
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
                  _buildRoleSpecificSection(),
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

    // Web layout without bottom navigation (sidebar handles navigation)
    final webLayout = Scaffold(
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
                  _buildRoleSpecificSection(),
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
    );

    return ResponsiveLayoutWrapper(
      mobileChild: mobileLayout,
      webChild: webLayout,
    );
  }

  
Future<void> _showEditUserDialog() async {
    if (_userData == null) return;

    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => _EditUserDialog(userData: _userData!),
    );

    if (result != null && mounted) {
      // Process the update
      try {
        await Supabase.instance.client
            .from('users')
            .update({
              'full_name': result['full_name'],
              'phone': result['phone']?.isEmpty == true ? null : result['phone'],
              'role': result['role'],
              'updated_at': DateTime.now().toIso8601String(),
            })
            .eq('id', widget.userId);

        if (mounted) {
          _showSuccessSnackBar('Data user berhasil diperbarui');
          _loadUserDetails(); // Reload data
        }
      } catch (e) {
        if (mounted) {
          _showErrorSnackBar('Gagal memperbarui data: $e');
        }
      }
    }
  }

  Future<void> _showEditStudentDialog() async {
    if (_studentData == null) return;

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => _EditStudentDialog(studentData: _studentData!),
    );

    if (result != null && mounted) {
      // Process the update
      try {
        // Debug print
        print('Updating student data: $result');

        // Prepare update data
        final updateData = {
          'class_id': result['class_id'],
          'enrolled_at': DateTime.now().toIso8601String(), // Update enrolled_at timestamp
        };

        print('Update data: $updateData');

        final updateResult = await Supabase.instance.client
            .from('students')
            .update(updateData)
            .eq('user_id', widget.userId)
            .select(); // Add select to see what was updated

        print('Update result: $updateResult');

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Data siswa berhasil diperbarui'),
              backgroundColor: AppTheme.materialGreen,
              duration: Duration(seconds: 2),
            ),
          );
          _loadUserDetails(); // Reload data
        }
      } catch (e) {
        print('Error updating student: $e'); // Debug print
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Gagal memperbarui data siswa: ${e.toString()}'),
              backgroundColor: Colors.red,
              duration: Duration(seconds: 3),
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
      }
    }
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
                  '⚠️ Peringatan: ${_userData?['role'] == 'Teacher' ? 'Data kelas yang diampu' : 'Profil siswa'} juga akan dihapus.',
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
      // Delete role-specific data
      if (_userData?['role'] == 'Student' && _studentData != null) {
        await Supabase.instance.client
            .from('students')
            .delete()
            .eq('user_id', widget.userId);
      }
      // For now, skip teacher_courses deletion since table is not being used
      // else if (_userData?['role'] == 'Teacher' && _studentData != null) {
      //   await Supabase.instance.client.rpc('delete_teacher_courses_for_admin', params: {
      //     'p_teacher_id': widget.userId
      //   });
      // }

      // Delete user
      await Supabase.instance.client
          .from('users')
          .delete()
          .eq('id', widget.userId);
    } catch (e) {
      throw Exception('Gagal menghapus user: $e');
    }
  }

  Future<List<Map<String, dynamic>>> _getClasses() async {
    try {
      final classes = await Supabase.instance.client
          .from('classes')
          .select('id, name, grade_level')
          .order('grade_level', ascending: true)
          .order('name', ascending: true);
      return List<Map<String, dynamic>>.from(classes);
    } catch (e) {
      return [];
    }
  }
}

// Separate StatefulWidget for Edit User Dialog to avoid lifecycle issues
class _EditUserDialog extends StatefulWidget {
  final Map<String, dynamic> userData;

  const _EditUserDialog({required this.userData});

  @override
  State<_EditUserDialog> createState() => _EditUserDialogState();
}

class _EditUserDialogState extends State<_EditUserDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final TextEditingController _roleController;
  final List<String> _roles = ['Student', 'Teacher', 'Admin'];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.userData['full_name']?.toString() ?? '');
    _emailController = TextEditingController(text: widget.userData['email']?.toString() ?? '');
    _phoneController = TextEditingController(text: widget.userData['phone']?.toString() ?? '');
    _roleController = TextEditingController(text: widget.userData['role']?.toString() ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _roleController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nama lengkap tidak boleh kosong'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    Navigator.of(context).pop({
      'full_name': _nameController.text.trim(),
      'phone': _phoneController.text.trim(),
      'role': _roleController.text,
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit User'),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Nama Lengkap',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.person),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _emailController,
              decoration: const InputDecoration(
                labelText: 'Email (tidak dapat diubah)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.email),
                helperText: 'Email tidak dapat diubah setelah pendaftaran',
              ),
              keyboardType: TextInputType.emailAddress,
              readOnly: true,
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _phoneController,
              decoration: const InputDecoration(
                labelText: 'No. Telepon',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.phone),
              ),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _roleController.text,
              decoration: const InputDecoration(
                labelText: 'Role',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.admin_panel_settings),
              ),
              items: _roles.map((String role) {
                return DropdownMenuItem<String>(
                  value: role,
                  child: Text(role),
                );
              }).toList(),
              onChanged: (String? newValue) {
                _roleController.text = newValue ?? '';
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primaryBlue,
            foregroundColor: Colors.white,
          ),
          child: _isLoading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Simpan'),
        ),
      ],
    );
  }
}

// Separate StatefulWidget for Edit Student Dialog to avoid lifecycle issues
class _EditStudentDialog extends StatefulWidget {
  final Map<String, dynamic> studentData;

  const _EditStudentDialog({required this.studentData});

  @override
  State<_EditStudentDialog> createState() => _EditStudentDialogState();
}

class _EditStudentDialogState extends State<_EditStudentDialog> {
  late final TextEditingController _studentNumberController;
  String? _selectedClassId;
  List<Map<String, dynamic>> _classes = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _studentNumberController = TextEditingController(
      text: widget.studentData['student_number']?.toString() ?? '',
    );
    _selectedClassId = widget.studentData['class_id']?.toString();
    _loadClasses();
  }

  @override
  void dispose() {
    _studentNumberController.dispose();
    super.dispose();
  }

  Future<void> _loadClasses() async {
    try {
      final classes = await Supabase.instance.client
          .from('classes')
          .select('id, name, grade_level')
          .order('grade_level', ascending: true)
          .order('name', ascending: true);

      print('Loaded classes: $classes'); // Debug

      if (mounted) {
        setState(() {
          _classes = List<Map<String, dynamic>>.from(classes);
        });
      }
    } catch (e) {
      print('Error loading classes: $e'); // Debug
    }
  }

  void _submit() {
    if (_selectedClassId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kelas harus dipilih'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    Navigator.of(context).pop({
      'class_id': _selectedClassId,
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit Profil Siswa'),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _studentNumberController,
              decoration: const InputDecoration(
                labelText: 'Nomor Induk Siswa',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.numbers),
                helperText: 'Nomor induk tidak dapat diubah',
              ),
              keyboardType: TextInputType.number,
              readOnly: true,
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _selectedClassId,
              decoration: const InputDecoration(
                labelText: 'Kelas',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.class_outlined),
              ),
              items: _classes.map((Map<String, dynamic> classData) {
                final className = '${classData['name']}';
                final classId = classData['id'].toString();
                print('Available class: $className (ID: $classId)'); // Debug
                return DropdownMenuItem<String>(
                  value: classId,
                  child: Text(className),
                );
              }).toList(),
              onChanged: (String? newValue) {
                setState(() {
                  _selectedClassId = newValue;
                  print('Selected class ID: $_selectedClassId'); // Debug
                });
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.materialGreen,
            foregroundColor: Colors.white,
          ),
          child: _isLoading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Simpan'),
        ),
      ],
    );
  }
}