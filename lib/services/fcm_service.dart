import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'auth_service.dart';

/// Service untuk mengelola Firebase Cloud Messaging (Android Only - Basic Setup)
class FCMService {
  /// Initialize FCM dan setup listeners
  static Future<void> initialize() async {
    debugPrint('🔔 FCM: Initializing...');

    // Request permission untuk Android (iOS selalu aktif)
    NotificationSettings settings = await FirebaseMessaging.instance.requestPermission();

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      debugPrint('✅ FCM: Permission granted');

      // Get FCM token
      String? token = await FirebaseMessaging.instance.getToken();
      debugPrint('✅ FCM Token: $token');

      // Upload token ke database
      if (token != null) {
        await _uploadTokenToDatabase(token);
      }

      // Setup token refresh listener
      FirebaseMessaging.instance.onTokenRefresh.listen((newToken) {
        debugPrint('✅ FCM: Token refreshed: $newToken');
        _uploadTokenToDatabase(newToken);
      });

      // Setup foreground message handler
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        debugPrint('🔔 FCM: Foreground message received');
        debugPrint('  Title: ${message.notification?.title}');
        debugPrint('  Body: ${message.notification?.body}');
        // TODO: Tampilkan in-app notification menggunakan top bar notification yang sudah ada
      });

      debugPrint('🔔 FCM: Initialization complete');
    } else {
      debugPrint('❌ FCM: Permission denied');
    }
  }

  /// Upload FCM token ke Supabase database
  static Future<void> _uploadTokenToDatabase(String token) async {
    try {
      final currentUser = AuthService.currentUser;

      if (currentUser != null) {
        // Get device info
        final deviceInfo = await _getDeviceInfo();

        // Upsert token ke database
        await Supabase.instance.client
            .from('user_fcm_tokens')
            .upsert({
              'user_id': currentUser.id,
              'fcm_token': token,
              'device_info': deviceInfo,
              'updated_at': DateTime.now().toIso8601String(),
            });

        debugPrint('✅ FCM: Token uploaded to database for user ${currentUser.id}');
      } else {
        debugPrint('⚠️  FCM: No user logged in, token not uploaded');
      }
    } catch (e) {
      debugPrint('❌ FCM: Error uploading token: $e');
    }
  }

  /// Get device information
  static Future<String> _getDeviceInfo() async {
    // TODO: Get actual device info using device_info_plus package
    // Untuk sekarang, return generic string dulu
    return 'Flutter App (Android)';
  }

  /// Get current FCM token
  static Future<String?> getToken() async {
    return await FirebaseMessaging.instance.getToken();
  }
}
