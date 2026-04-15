import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'services/auth_service.dart';
import 'services/fcm_service.dart';
import 'theme/app_theme.dart';
import 'app_router.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load environment variables FIRST
  await dotenv.load(fileName: '.env');

  // Initialize Indonesian date formatting
  await initializeDateFormatting('id', null);

  // Initialize Supabase FIRST (required by FCMService)
  await AuthService.initialize();

  // Initialize Firebase (Android/iOS only - skip for web)
  if (!kIsWeb) {
    try {
      await Firebase.initializeApp();
      // Initialize FCM Service (requires Supabase to be initialized first)
      await FCMService.initialize();
    } catch (e) {
      debugPrint('❌ Firebase initialization error: $e');
    }
  }

  runApp(
    const ProviderScope(
      child: MainApp(),
    ),
  );
}

class MainApp extends ConsumerWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'CBT System',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system, // ✨ Follow system theme (Light/Dark)
      routerConfig: router,
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(1.0), // Prevent text scaling issues
          ),
          child: child!,
        );
      },
    );
  }
}

// Extension to make GoRouter methods available on BuildContext
extension GoRouterExtension on BuildContext {
  void go(String location) {
    GoRouter.of(this).go(location);
  }

  void push(String location) {
    GoRouter.of(this).push(location);
  }

  void pop() {
    GoRouter.of(this).pop();
  }
}
