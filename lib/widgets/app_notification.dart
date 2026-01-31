import 'package:flutter/material.dart';
import '../providers/notification_provider.dart';
import '../theme/app_theme.dart';

/// Custom notification widget with responsive design
class AppNotification extends StatelessWidget {
  final String message;
  final NotificationType type;
  final VoidCallback onDismiss;

  const AppNotification({
    super.key,
    required this.message,
    required this.type,
    required this.onDismiss,
  });

  /// Get icon based on notification type
  IconData _getIcon() {
    switch (type) {
      case NotificationType.error:
        return Icons.error_outline;
      case NotificationType.warning:
        return Icons.warning_amber_outlined;
      case NotificationType.success:
        return Icons.check_circle_outline;
      case NotificationType.info:
        return Icons.info_outline;
    }
  }

  /// Get color based on notification type
  Color _getColor() {
    switch (type) {
      case NotificationType.error:
        return AppTheme.materialRed;
      case NotificationType.warning:
        return AppTheme.accentYellowOrange;
      case NotificationType.success:
        return AppTheme.materialGreen;
      case NotificationType.info:
        return AppTheme.primaryBlue;
    }
  }

  /// Check if current layout is mobile
  bool _isMobile(BuildContext context) {
    return MediaQuery.of(context).size.width < 768;
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = _isMobile(context);
    final color = _getColor();
    final icon = _getIcon();

    return Container(
      width: isMobile ? null : 500,
      margin: EdgeInsets.symmetric(horizontal: isMobile ? 16 : 24),
      padding: EdgeInsets.symmetric(
        vertical: isMobile ? 12 : 16,
        horizontal: isMobile ? 16 : 20,
      ),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(isMobile ? 12 : 8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Icon
          Icon(
            icon,
            color: AppTheme.pureWhite,
            size: isMobile ? 20 : 24,
          ),
          const SizedBox(width: 12),

          // Message text
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: AppTheme.pureWhite,
                fontSize: isMobile ? 14 : 16,
                fontWeight: FontWeight.w500,
              ),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ),

          // Dismiss button
          IconButton(
            icon: const Icon(Icons.close, color: AppTheme.pureWhite),
            onPressed: onDismiss,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            iconSize: isMobile ? 18 : 20,
          ),
        ],
      ),
    );
  }
}
