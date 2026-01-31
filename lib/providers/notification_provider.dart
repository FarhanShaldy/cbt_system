import 'package:flutter/foundation.dart';
import 'package:riverpod/riverpod.dart';

/// Notification type enum for different notification styles
enum NotificationType {
  error,
  warning,
  success,
  info,
}

/// Notification state that holds current notification data
@immutable
class NotificationState {
  final String? message;
  final NotificationType? type;
  final bool isVisible;

  const NotificationState({
    this.message,
    this.type,
    this.isVisible = false,
  });

  /// Create a copy with modified fields
  NotificationState copyWith({
    String? message,
    NotificationType? type,
    bool? isVisible,
  }) {
    return NotificationState(
      message: message ?? this.message,
      type: type ?? this.type,
      isVisible: isVisible ?? this.isVisible,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NotificationState &&
          runtimeType == other.runtimeType &&
          message == other.message &&
          type == other.type &&
          isVisible == other.isVisible;

  @override
  int get hashCode => message.hashCode ^ type.hashCode ^ isVisible.hashCode;
}

/// Notification notifier that manages notification state and auto-dismiss
class NotificationNotifier extends StateNotifier<NotificationState> {
  NotificationNotifier() : super(const NotificationState());

  /// Show error notification
  void showError(String message) {
    _showNotification(message, NotificationType.error);
  }

  /// Show warning notification
  void showWarning(String message) {
    _showNotification(message, NotificationType.warning);
  }

  /// Show success notification
  void showSuccess(String message) {
    _showNotification(message, NotificationType.success);
  }

  /// Show info notification
  void showInfo(String message) {
    _showNotification(message, NotificationType.info);
  }

  /// Internal method to show notification with auto-dismiss
  void _showNotification(String message, NotificationType type) {
    // Validate message is not empty
    if (message.trim().isEmpty) {
      debugPrint('Notification: Empty message provided, skipping');
      return;
    }

    // Update state with new notification
    state = NotificationState(
      message: message,
      type: type,
      isVisible: true,
    );

    // Auto-dismiss after 4 seconds
    Future.delayed(const Duration(seconds: 4), () {
      if (mounted && state.isVisible) {
        dismiss();
      }
    });
  }

  /// Dismiss current notification
  void dismiss() {
    state = const NotificationState(isVisible: false);
  }

  @override
  void dispose() {
    // Clean up any pending timers
    state = const NotificationState(isVisible: false);
    super.dispose();
  }
}

/// Global notification provider
final notificationProvider =
    StateNotifierProvider<NotificationNotifier, NotificationState>((ref) {
  return NotificationNotifier();
});
