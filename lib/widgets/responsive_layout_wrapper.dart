import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cbt_system/providers/auth_provider.dart';
import 'app_sidebar.dart';

/// Responsive layout wrapper that switches between mobile and web layouts
/// based on screen width breakpoint (768px).
///
/// Mobile (< 768px): Shows bottom navigation
/// Web (≥ 768px): Shows sidebar navigation
class ResponsiveLayoutWrapper extends ConsumerWidget {
  final Widget mobileChild;
  final Widget webChild;

  const ResponsiveLayoutWrapper({
    super.key,
    required this.mobileChild,
    required this.webChild,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProviderProvider);
    final role = auth.role;

    return LayoutBuilder(
      builder: (context, constraints) {
        // Mobile: Use original screen with bottom navigation
        if (constraints.maxWidth < 768) {
          return mobileChild;
        }
        // Web: Use sidebar layout
        else {
          return Scaffold(
            body: Row(
              children: [
                // Sidebar (240px fixed width)
                AppSidebar(role: role),
                // Main content area
                Expanded(
                  child: webChild,
                ),
              ],
            ),
          );
        }
      },
    );
  }
}
