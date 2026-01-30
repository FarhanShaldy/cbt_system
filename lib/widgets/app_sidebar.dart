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
          _SidebarMenuItem(
            icon: Icons.assessment,
            label: 'Hasil',
            route: '/student/results',
          ),
          _SidebarMenuItem(
            icon: Icons.person,
            label: 'Profile',
            route: '/student/profile',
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
            icon: Icons.edit_note,
            label: 'Bank Soal',
            route: '/teacher/question-bank',
          ),
          _SidebarMenuItem(
            icon: Icons.assessment,
            label: 'Hasil',
            route: '/teacher/results',
          ),
          _SidebarMenuItem(
            icon: Icons.person,
            label: 'Profile',
            route: '/teacher/profile',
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
            label: 'Users',
            route: '/admin/users',
          ),
          _SidebarMenuItem(
            icon: Icons.school,
            label: 'Classes',
            route: '/admin/classes',
          ),
          _SidebarMenuItem(
            icon: Icons.quiz,
            label: 'Ujian',
            route: '/admin/exams',
          ),
          _SidebarMenuItem(
            icon: Icons.help_outline,
            label: 'Questions',
            route: '/admin/question-bank',
          ),
          _SidebarMenuItem(
            icon: Icons.settings,
            label: 'Settings',
            route: '/admin/settings',
          ),
          _SidebarMenuItem(
            icon: Icons.person,
            label: 'Profile',
            route: '/admin/profile',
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

          // User info at bottom
          Container(
            padding: const EdgeInsets.all(AppTheme.spacingLg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: AppTheme.primaryBlue,
                      child: Text(
                        user?.email?.substring(0, 1).toUpperCase() ?? 'U',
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
                          Text(
                            user?.email?.split('@')[0] ?? 'User',
                            style: const TextStyle(
                              color: AppTheme.pureWhite,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            role.toString().split('.').last.toUpperCase(),
                            style: TextStyle(
                              color: AppTheme.pureWhite.withValues(alpha: 0.7),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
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
            : Colors.transparent,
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
