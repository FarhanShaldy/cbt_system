import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cbt_system/providers/auth_provider.dart';
import 'package:cbt_system/providers/notification_provider.dart';
import 'app_sidebar.dart';
import 'app_notification_overlay.dart';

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
    final notificationState = ref.watch(notificationProvider);

    return LayoutBuilder(
      builder: (context, constraints) {
        // Mobile: Use original screen with bottom navigation
        if (constraints.maxWidth < 768) {
          // Wrap mobile content with Stack for notification overlay
          return Stack(
            children: [
              // Mobile content
              mobileChild,

              // Notification overlay (only if visible)
              if (notificationState.isVisible &&
                  notificationState.message != null &&
                  notificationState.type != null)
                AppNotificationOverlay(
                  message: notificationState.message!,
                  type: notificationState.type!,
                  onDismiss: () {
                    ref.read(notificationProvider.notifier).dismiss();
                  },
                ),
            ],
          );
        }
        // Web: Use sidebar layout
        else {
          return Scaffold(
            body: Row(
              children: [
                // Sidebar (240px fixed width) - not covered by notifications
                AppSidebar(role: role),

                // Main content area with notification overlay
                Expanded(
                  child: Stack(
                    children: [
                      // Web content
                      webChild,

                      // Notification overlay (only if visible)
                      if (notificationState.isVisible &&
                          notificationState.message != null &&
                          notificationState.type != null)
                        AppNotificationOverlay(
                          message: notificationState.message!,
                          type: notificationState.type!,
                          onDismiss: () {
                            ref.read(notificationProvider.notifier).dismiss();
                          },
                        ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }
      },
    );
  }
}
