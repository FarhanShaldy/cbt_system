import 'package:flutter/material.dart';
import '../providers/notification_provider.dart';
import 'app_notification.dart';

/// Overlay container for notification with entrance/exit animations
class AppNotificationOverlay extends StatefulWidget {
  final String message;
  final NotificationType type;
  final VoidCallback onDismiss;

  const AppNotificationOverlay({
    super.key,
    required this.message,
    required this.type,
    required this.onDismiss,
  });

  @override
  State<AppNotificationOverlay> createState() =>
      _AppNotificationOverlayState();
}

class _AppNotificationOverlayState extends State<AppNotificationOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();

    // Setup animation controller
    _controller = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    // Slide animation: from top (-1.0) to normal position (0.0)
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -1.0), // Start from above the screen
      end: Offset.zero, // Normal position
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    ));

    // Fade animation for smooth appearance
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    ));

    // Trigger entrance animation
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: _getTopOffset(context),
      left: 0,
      right: 0,
      child: SlideTransition(
        position: _slideAnimation,
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: AppNotification(
            message: widget.message,
            type: widget.type,
            onDismiss: widget.onDismiss,
          ),
        ),
      ),
    );
  }

  /// Get top offset based on screen size
  /// Positions notification below AppBar (AppBar height = 56.0)
  double _getTopOffset(BuildContext context) {
    const double appBarHeight = 56.0; // kToolbarHeight default
    final isMobile = MediaQuery.of(context).size.width < 768;
    final margin = isMobile ? 16.0 : 24.0;
    return appBarHeight + margin;
  }
}
