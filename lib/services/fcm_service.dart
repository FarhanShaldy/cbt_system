import 'dart:ui';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'auth_service.dart';

/// Background message handler (harus top-level function untuk Firebase)
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('🔔 FCM: Background message received');
  debugPrint('  Title: ${message.notification?.title}');
  debugPrint('  Body: ${message.notification?.body}');
}

/// Service untuk mengelola Firebase Cloud Messaging (Android Only - Basic Setup)
class FCMService {
  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  /// Initialize FCM dan setup listeners
  static Future<void> initialize() async {
    // Skip untuk web platform
    if (kIsWeb) {
      debugPrint('🔔 FCM: Skipped for web platform');
      return;
    }

    debugPrint('🔔 FCM: Initializing...');

    // Initialize local notifications (untuk background/terminated state)
    try {
      await _initializeLocalNotifications();
      debugPrint('✅ FCM: Local notifications initialized');
    } catch (e) {
      debugPrint('⚠️  FCM: Local notifications init error: $e');
      debugPrint('⚠️  FCM: Continuing without local notifications...');
    }

    // Request permission untuk Android (iOS selalu aktif)
    NotificationSettings settings = await FirebaseMessaging.instance.requestPermission();

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      debugPrint('✅ FCM: Permission granted');

      // Get FCM token
      String? token = await FirebaseMessaging.instance.getToken();
      debugPrint('✅ FCM Token: $token');

      // Upload token ke database JIKA user sudah login
      if (token != null) {
        await _uploadTokenToDatabase(token);
      }

      // Setup auth state listener - upload token ketika user login
      Supabase.instance.client.auth.onAuthStateChange.listen((data) {
        final AuthChangeEvent event = data.event;
        if (event == AuthChangeEvent.signedIn) {
          debugPrint('🔐 FCM: User signed in, uploading token...');
          FirebaseMessaging.instance.getToken().then((token) {
            if (token != null) {
              _uploadTokenToDatabase(token);
            }
          });
        }
      });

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
        // Tampilkan local notification di foreground
        _showLocalNotification(message);
      });

      // Setup background message handler (untuk app di background/terminated)
      FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

      // Setup handler ketika app dibuka dari notifikasi
      FirebaseMessaging.instance.getInitialMessage().then((message) {
        if (message != null) {
          debugPrint('🔔 FCM: App opened from terminated state');
          debugPrint('  Title: ${message.notification?.title}');
          // TODO: Navigate ke halaman tertentu berdasarkan data notifikasi
        }
      });

      // Setup handler ketika app dibuka dari background
      FirebaseMessaging.onMessageOpenedApp.listen((message) {
        debugPrint('🔔 FCM: App opened from background');
        debugPrint('  Title: ${message.notification?.title}');
        // TODO: Navigate ke halaman tertentu berdasarkan data notifikasi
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

        // Get full name dari user metadata dan extract first name
        final fullName = currentUser.userMetadata?['full_name']?.toString() ?? '';
        final firstName = _extractFirstName(fullName);

        // Upsert token ke database dengan first_name
        await Supabase.instance.client
            .from('user_fcm_tokens')
            .upsert({
              'user_id': currentUser.id,
              'fcm_token': token,
              'first_name': firstName,
              'device_info': deviceInfo,
              'updated_at': DateTime.now().toIso8601String(),
            }, onConflict: 'fcm_token');

        debugPrint('✅ FCM: Token uploaded to database for user ${currentUser.id}');
        debugPrint('   First name: $firstName');
      } else {
        debugPrint('⚠️  FCM: No user logged in, token not uploaded');
      }
    } catch (e) {
      debugPrint('❌ FCM: Error uploading token: $e');
    }
  }

  /// Initialize local notifications untuk background/terminated state
  static Future<void> _initializeLocalNotifications() async {
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings initializationSettings =
        InitializationSettings(android: initializationSettingsAndroid);

    await _localNotifications.initialize(initializationSettings);
  }

  /// Tampilkan local notification
  static Future<void> _showLocalNotification(RemoteMessage message) async {
    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      'cbt_exam_channel',
      'CBT Exam Notifications',
      channelDescription: 'Notifikasi untuk ujian dan pengingat CBT',
      importance: Importance.max,
      priority: Priority.high,
      showWhen: true,
    );

    const NotificationDetails platformChannelSpecifics =
        NotificationDetails(android: androidPlatformChannelSpecifics);

    await _localNotifications.show(
      message.notification?.hashCode ?? 0,
      message.notification?.title ?? 'CBT System',
      message.notification?.body ?? '',
      platformChannelSpecifics,
      payload: message.data.toString(),
    );
  }

  /// Extract first name dari full name
  /// Split dengan spasi dan ambil kata pertama
  static String _extractFirstName(String fullName) {
    if (fullName.trim().isEmpty) return '';
    return fullName.trim().split(' ').first;
  }

  /// Get device information
  static Future<String> _getDeviceInfo() async {
    // TODO: Get actual device info using device_info_plus package
    // Untuk sekarang, return generic string dulu
    return 'Flutter App (Android)';
  }

  /// Get current FCM token
  static Future<String?> getToken() async {
    if (kIsWeb) {
      debugPrint('🔔 FCM: getToken not supported on web');
      return null;
    }
    return await FirebaseMessaging.instance.getToken();
  }
}
