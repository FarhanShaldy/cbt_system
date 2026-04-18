import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:cbt_system/providers/auth_provider.dart';
import 'package:cbt_system/theme/app_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Sidebar navigation widget for web/desktop layout
/// Displays role-based menu items with active highlighting
class AppSidebar extends ConsumerWidget {
  final UserRole role;

  const AppSidebar({
    super.key,
    required this.role,
  });

  // Get current route path for active menu highlighting
  String _getCurrentRoute(BuildContext context) {
    final GoRouterState state = GoRouterState.of(context);
    return state.uri.path;
  }

  // Build menu items based on user role
  List<_SidebarMenuItem> _buildMenuItems() {
    switch (role) {
      case UserRole.student:
        return [
          _SidebarMenuItem(
            icon: Icons.dashboard,
            label: 'Dashboard',
            route: '/student/dashboard',
          ),
          _SidebarMenuItem(
            icon: Icons.quiz,
            label: 'Ujian',
            route: '/student/exams',
          ),
          _SidebarMenuItem(
            icon: Icons.menu_book,
            label: 'Mata Pelajaran',
            route: '/student/courses',
          ),
        ];

      case UserRole.teacher:
        return [
          _SidebarMenuItem(
            icon: Icons.dashboard,
            label: 'Dashboard',
            route: '/teacher/dashboard',
          ),
          _SidebarMenuItem(
            icon: Icons.quiz,
            label: 'Ujian',
            route: '/teacher/exams',
          ),
          _SidebarMenuItem(
            icon: Icons.menu_book,
            label: 'Mata Pelajaran',
            route: '/teacher/subjects',
          ),
          _SidebarMenuItem(
            icon: Icons.supervisor_account,
            label: 'Pengawas',
            route: '/teacher/supervision',
          ),
          _SidebarMenuItem(
            icon: Icons.edit_note,
            label: 'Bank Soal',
            route: '/teacher/question-bank',
          ),
          _SidebarMenuItem(
            icon: Icons.assessment,
            label: 'Hasil',
            route: '/teacher/results',
          ),
        ];

      case UserRole.admin:
        return [
          _SidebarMenuItem(
            icon: Icons.dashboard,
            label: 'Dashboard',
            route: '/admin/dashboard',
          ),
          _SidebarMenuItem(
            icon: Icons.people,
            label: 'Pengguna',
            route: '/admin/users',
          ),
          _SidebarMenuItem(
            icon: Icons.school,
            label: 'Kelas',
            route: '/admin/classes',
          ),
          _SidebarMenuItem(
            icon: Icons.category_outlined,
            label: 'Jurusan',
            route: '/admin/jurusan',
          ),
          _SidebarMenuItem(
            icon: Icons.assignment_ind,
            label: 'Penugasan Guru',
            route: '/admin/teacher-assignment',
          ),
          _SidebarMenuItem(
            icon: Icons.quiz,
            label: 'Ujian',
            route: '/admin/exams',
          ),
          _SidebarMenuItem(
            icon: Icons.help_outline,
            label: 'Bank Soal',
            route: '/admin/question-bank',
          ),
          _SidebarMenuItem(
            icon: Icons.settings,
            label: 'Pengaturan',
            route: '/admin/settings',
          ),
        ];

      default:
        return [];
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final menuItems = _buildMenuItems();
    final currentRoute = _getCurrentRoute(context);
    final auth = ref.watch(authProviderProvider);
    final user = auth.user;

    return Container(
      width: 240,
      decoration: BoxDecoration(
        color: AppTheme.navyDarkGray,
        border: Border(
          right: BorderSide(
            color: AppTheme.navyDarkGray.withValues(alpha: 0.1),
            width: 1,
          ),
        ),
      ),
      child: Column(
        children: [
          // Logo / Brand at top
          Container(
            height: 80,
            padding: const EdgeInsets.symmetric(horizontal: AppTheme.spacingLg, vertical: AppTheme.spacingMd),
            alignment: Alignment.centerLeft,
            child: const Text(
              'CBT System',
              style: TextStyle(
                color: AppTheme.pureWhite,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          const Divider(
            color: AppTheme.pureWhite,
            height: 1,
            thickness: 0.1,
          ),

          // Menu items
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: AppTheme.spacingMd),
              itemCount: menuItems.length,
              itemBuilder: (context, index) {
                final item = menuItems[index];
                final isActive = currentRoute.startsWith(item.route);

                return _SidebarMenuItemWidget(
                  item: item,
                  isActive: isActive,
                );
              },
            ),
          ),

          const Divider(
            color: AppTheme.pureWhite,
            height: 1,
            thickness: 0.1,
          ),

          // User info and logout at bottom
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.spacingMd,
              vertical: AppTheme.spacingXs,
            ),
            child: Material(
              color: currentRoute.endsWith('/profile')
                  ? AppTheme.primaryBlue.withValues(alpha: 0.2)
                  : AppTheme.transparent,
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.spacingMd,
                  vertical: AppTheme.spacingSm,
                ),
                child: Row(
                  children: [
                    // User info (clickable for profile)
                    Expanded(
                      child: InkWell(
                        onTap: () {
                          // Navigate to profile based on role
                          String profileRoute;
                          switch (role) {
                            case UserRole.student:
                              profileRoute = '/student/profile';
                              break;
                            case UserRole.teacher:
                              profileRoute = '/teacher/profile';
                              break;
                            case UserRole.admin:
                              profileRoute = '/admin/profile';
                              break;
                            default:
                              profileRoute = '/student/profile';
                          }
                          context.go(profileRoute);
                        },
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 16,
                              backgroundColor: AppTheme.primaryBlue,
                              child: Text(
                                auth.displayName.isNotEmpty ? auth.displayName[0].toUpperCase() : 'U',
                                style: const TextStyle(
                                  color: AppTheme.pureWhite,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppTheme.spacingMd),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Tooltip(
                                    message: auth.displayName,
                                    child: Text(
                                      auth.displayName,
                                      style: TextStyle(
                                        color: currentRoute.endsWith('/profile')
                                            ? AppTheme.pureWhite
                                            : AppTheme.pureWhite,
                                        fontSize: 14,
                                        fontWeight: currentRoute.endsWith('/profile')
                                            ? FontWeight.w600
                                            : FontWeight.w500,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Text(
                                    role.toString().split('.').last.toUpperCase(),
                                    style: TextStyle(
                                      color: currentRoute.endsWith('/profile')
                                          ? AppTheme.pureWhite
                                          : AppTheme.pureWhite.withValues(alpha: 0.7),
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Separator
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: AppTheme.spacingSm),
                      child: Text(
                        '|',
                        style: TextStyle(
                          color: currentRoute.endsWith('/profile')
                              ? AppTheme.pureWhite.withValues(alpha: 0.5)
                              : AppTheme.pureWhite.withValues(alpha: 0.3),
                          fontSize: 18,
                          fontWeight: FontWeight.w300,
                        ),
                      ),
                    ),

                    // Logout button
                    InkWell(
                      onTap: () async {
                        // Show logout confirmation
                        final confirmed = await showDialog<bool>(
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

                        if (confirmed == true && context.mounted) {
                          // Sign out
                          final authProvider = ref.read(authProviderProvider);
                          await authProvider.signOut();
                        }
                      },
                      child: Tooltip(
                        message: 'Keluar',
                        child: Container(
                          padding: const EdgeInsets.all(AppTheme.spacingSm),
                          child: Icon(
                            Icons.power_settings_new,
                            color: AppTheme.materialRed,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SidebarMenuItem {
  final IconData icon;
  final String label;
  final String route;

  _SidebarMenuItem({
    required this.icon,
    required this.label,
    required this.route,
  });
}

class _SidebarMenuItemWidget extends StatelessWidget {
  final _SidebarMenuItem item;
  final bool isActive;

  const _SidebarMenuItemWidget({
    required this.item,
    required this.isActive,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spacingMd,
        vertical: AppTheme.spacingXs,
      ),
      child: Material(
        color: isActive
            ? AppTheme.primaryBlue.withValues(alpha: 0.2)
            : AppTheme.transparent,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        child: InkWell(
          onTap: () => context.go(item.route),
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.spacingMd,
              vertical: AppTheme.spacingMd,
            ),
            child: Row(
              children: [
                Icon(
                  item.icon,
                  color: isActive
                      ? AppTheme.pureWhite
                      : AppTheme.pureWhite.withValues(alpha: 0.7),
                  size: 20,
                ),
                const SizedBox(width: AppTheme.spacingMd),
                Expanded(
                  child: Text(
                    item.label,
                    style: TextStyle(
                      color: isActive
                          ? AppTheme.pureWhite
                          : AppTheme.pureWhite.withValues(alpha: 0.7),
                      fontSize: 14,
                      fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
