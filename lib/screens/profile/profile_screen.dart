import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../providers/auth_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/responsive_layout_wrapper.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authProvider = ref.watch(authProviderProvider);

    // Mobile layout with bottom navigation
    final mobileLayout = Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: _buildProfileContent(context, authProvider, ref, isMobile: true),
      ),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _getCurrentTabIndex(authProvider.role),
        selectedItemColor: AppTheme.primaryBlue,
        unselectedItemColor: Colors.grey,
        onTap: (index) => _handleBottomNavTap(index, authProvider, context),
        items: _buildBottomNavItems(authProvider.role),
      ),
    );

    // Web layout without bottom navigation (sidebar handles navigation)
    final webLayout = Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: _buildProfileContent(context, authProvider, ref, isMobile: false),
      ),
    );

    return ResponsiveLayoutWrapper(
      mobileChild: mobileLayout,
      webChild: webLayout,
    );
  }

  Widget _buildProfileContent(BuildContext context, authProvider, WidgetRef ref, {required bool isMobile}) {
    return Column(
      children: [
        // Profile header
        Card(
          elevation: AppTheme.elevationSm,
          child: Padding(
            padding: const EdgeInsets.all(AppTheme.spacingXl),
            child: Column(
              children: [
                // Avatar
                CircleAvatar(
                  radius: 60,
                  backgroundColor: AppTheme.primaryBlue,
                  child: Text(
                    authProvider.displayName.isNotEmpty
                        ? authProvider.displayName[0].toUpperCase()
                        : 'U',
                    style: const TextStyle(
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.pureWhite,
                    ),
                  ),
                ),
                const SizedBox(height: AppTheme.spacingLg),
                // Name
                Text(
                  authProvider.displayName,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: AppTheme.navyDarkGray,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppTheme.spacingSm),
                // Email
                Text(
                  authProvider.email,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: AppTheme.navyDarkGray.withValues(alpha: 0.7),
                  ),
                ),
                const SizedBox(height: AppTheme.spacingSm),
                // Role badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.spacingMd,
                    vertical: AppTheme.spacingXs,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryBlue.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                    border: Border.all(
                      color: AppTheme.primaryBlue.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    _getRoleDisplayName(authProvider.role),
                    style: TextStyle(
                      color: AppTheme.primaryBlue,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: AppTheme.spacingLg),

        // Profile information
        Card(
          elevation: AppTheme.elevationSm,
          child: Padding(
            padding: const EdgeInsets.all(AppTheme.spacingLg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Informasi Profil',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: AppTheme.navyDarkGray,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppTheme.spacingLg),
                _buildInfoItem(
                  'Nama Lengkap',
                  authProvider.displayName,
                  Icons.person,
                ),
                const Divider(),
                _buildInfoItem(
                  'Email',
                  authProvider.email,
                  Icons.email,
                ),
                const Divider(),
                _buildInfoItem(
                  'Peran',
                  _getRoleDisplayName(authProvider.role),
                  Icons.school,
                ),
                const Divider(),
                _buildInfoItem(
                  'Status Akun',
                  'Aktif',
                  Icons.verified_user,
                  textColor: AppTheme.materialGreen,
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: AppTheme.spacingLg),

        // Actions
        Card(
          elevation: AppTheme.elevationSm,
          child: Padding(
            padding: const EdgeInsets.all(AppTheme.spacingLg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Aksi',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: AppTheme.navyDarkGray,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppTheme.spacingLg),
                ListTile(
                  leading: const Icon(Icons.edit, color: AppTheme.primaryBlue),
                  title: const Text('Edit Profil'),
                  trailing: const Icon(Icons.arrow_forward_ios),
                  onTap: () => _showEditProfileDialog(context, ref, authProvider),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.lock, color: AppTheme.primaryBlue),
                  title: const Text('Ubah Password'),
                  trailing: const Icon(Icons.arrow_forward_ios),
                  onTap: () {
                    // TODO: Implement change password
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Fitur ubah password akan segera tersedia'),
                      ),
                    );
                  },
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.notifications, color: AppTheme.primaryBlue),
                  title: const Text('Notifikasi'),
                  trailing: const Icon(Icons.arrow_forward_ios),
                  onTap: () {
                    // TODO: Implement notifications
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Fitur notifikasi akan segera tersedia'),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: AppTheme.spacingXl),

        // Logout button (only show in mobile mode)
        if (isMobile)
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () async {
                final confirmed = await _showLogoutConfirmation(context);
                if (confirmed) {
                  await ref.read(authProviderProvider).signOut();
                }
              },
              icon: const Icon(Icons.logout),
              label: const Text('Keluar'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.materialRed,
                foregroundColor: AppTheme.pureWhite,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),
      ],
    );
  }

  void _handleBottomNavTap(int index, authProvider, BuildContext context) {
    switch (index) {
      case 0: // Dashboard for all roles
        if (authProvider.isStudent) {
          context.go('/student/dashboard');
        } else if (authProvider.isTeacher) {
          context.go('/teacher/dashboard');
        } else if (authProvider.isAdmin) {
          context.go('/admin/dashboard');
        }
        break;
      case 1: // Role-specific second tab
        if (authProvider.isStudent) {
          context.go('/student/exams'); // Ujian
        } else if (authProvider.isTeacher) {
          context.go('/teacher/exams'); // Exams for teachers
        } else if (authProvider.isAdmin) {
          context.go('/admin/users'); // Users for admins
        }
        break;
      case 2: // Role-specific third tab
        if (authProvider.isStudent) {
          context.go('/student/courses'); // Mata Pelajaran for students
        } else if (authProvider.isTeacher) {
          // Already on Profile screen - provide feedback
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Anda sudah di halaman Profile'),
              duration: Duration(seconds: 1),
            ),
          );
        } else if (authProvider.isAdmin) {
          context.go('/admin/classes'); // Classes for admins
        }
        break;
      case 3: // Role-specific fourth tab
        if (authProvider.isStudent) {
          context.go('/student/results'); // Hasil for students
        } else if (authProvider.isTeacher) {
          // Not used for teachers (only 3 tabs)
        } else if (authProvider.isAdmin) {
          context.go('/admin/exams'); // Exams for admins
        }
        break;
      case 4: // Fifth tab (Profile for students and admins)
        if (authProvider.isStudent) {
          // Profile tab for students - already on Profile screen
        } else if (authProvider.isAdmin) {
          // Profile tab for admins - already on Profile screen
        }
        break;
    }
  }

  Widget _buildInfoItem(String label, String value, IconData icon, {Color? textColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppTheme.spacingSm),
      child: Row(
        children: [
          Icon(
            icon,
            size: 20,
            color: AppTheme.navyDarkGray.withValues(alpha: 0.7),
          ),
          const SizedBox(width: AppTheme.spacingMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppTheme.navyDarkGray,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    color: textColor ?? AppTheme.navyDarkGray,
                    fontWeight: FontWeight.w500,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _getRoleDisplayName(UserRole role) {
    switch (role) {
      case UserRole.student:
        return 'Siswa';
      case UserRole.teacher:
        return 'Guru';
      case UserRole.admin:
        return 'Administrator';
      default:
        return 'Tidak Diketahui';
    }
  }

  List<BottomNavigationBarItem> _buildBottomNavItems(UserRole role) {
    if (role == UserRole.admin) {
      return const [
        BottomNavigationBarItem(
          icon: Icon(Icons.dashboard_outlined),
          label: 'Dashboard',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.people_outline),
          label: 'User',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.class_outlined),
          label: 'Kelas',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.quiz_outlined),
          label: 'Ujian',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.person_outline),
          label: 'Profile',
        ),
      ];
    } else if (role == UserRole.teacher) {
      return const [
        BottomNavigationBarItem(
          icon: Icon(Icons.dashboard_outlined),
          label: 'Dashboard',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.quiz_outlined),
          label: 'Ujian',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.person_outline),
          label: 'Profile',
        ),
      ];
    } else {
      // Student - 5 tabs: Dashboard, Ujian, Mata Pelajaran, Hasil, Profile
      return const [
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
      ];
    }
  }

  int _getCurrentTabIndex(UserRole role) {
    // Profile is always the last tab
    switch (role) {
      case UserRole.admin:
        return 4; // 5 tabs: 0,1,2,3,4
      case UserRole.teacher:
        return 2; // 3 tabs: 0,1,2 (Dashboard, Ujian, Profile)
      case UserRole.student:
        return 4; // 5 tabs: 0,1,2,3,4 (Dashboard, Ujian, Mata Pelajaran, Hasil, Profile)
      default:
        return 2;
    }
  }

  Future<void> _showEditProfileDialog(BuildContext context, WidgetRef ref, authProvider) async {
    final nameController = TextEditingController(text: authProvider.displayName);
    final formKey = GlobalKey<FormState>();
    bool isSaving = false;

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: const Text('Edit Profil'),
            content: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Nama Lengkap (Editable)
                  TextFormField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Nama Lengkap',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.person),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Nama lengkap tidak boleh kosong';
                      }
                      if (value.trim().length < 3) {
                        return 'Nama lengkap minimal 3 karakter';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppTheme.spacingMd),

                  // Email (Readonly)
                  TextFormField(
                    initialValue: authProvider.email,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.email),
                      filled: true,
                      fillColor: Colors.grey,
                    ),
                    enabled: false,
                  ),
                  const SizedBox(height: AppTheme.spacingMd),

                  // Role (Readonly)
                  TextFormField(
                    initialValue: _getRoleDisplayName(authProvider.role),
                    decoration: const InputDecoration(
                      labelText: 'Role',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.school),
                      filled: true,
                      fillColor: Colors.grey,
                    ),
                    enabled: false,
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: isSaving ? null : () => Navigator.pop(context, false),
                child: const Text('Batal'),
              ),
              ElevatedButton(
                onPressed: isSaving
                    ? null
                    : () async {
                        if (formKey.currentState!.validate()) {
                          setState(() => isSaving = true);

                          try {
                            // Update to Supabase
                            final userId = authProvider.user?.id;
                            if (userId != null) {
                              final newName = nameController.text.trim();

                              // Update in database
                              await Supabase.instance.client
                                  .from('users')
                                  .update({'full_name': newName})
                                  .eq('id', userId)
                                  .select();

                              // Update user metadata in Supabase Auth
                              await Supabase.instance.client.auth.updateUser(
                                UserAttributes(
                                  data: {'full_name': newName},
                                ),
                              );

                              // Sukses - tutup dialog dan beri sinyal success
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Profil berhasil diperbarui'),
                                    backgroundColor: AppTheme.materialGreen,
                                  ),
                                );
                                Navigator.pop(context, true);
                              }
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Gagal memperbarui profil: ${e.toString()}'),
                                  backgroundColor: AppTheme.materialRed,
                                ),
                              );
                              setState(() => isSaving = false);
                            }
                          }
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryBlue,
                  foregroundColor: AppTheme.pureWhite,
                ),
                child: isSaving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppTheme.pureWhite,
                        ),
                      )
                    : const Text('Simpan'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<bool> _showLogoutConfirmation(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keluar'),
        content: const Text('Apakah Anda yakin ingin keluar dari aplikasi?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.materialRed,
              foregroundColor: AppTheme.pureWhite,
            ),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    return result ?? false;
  }
}