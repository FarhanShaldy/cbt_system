import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';
import '../theme/app_theme.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _navigateToNextScreen();
  }

  void _initializeAnimations() {
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));

    _scaleAnimation = Tween<double>(
      begin: 0.8,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.elasticOut,
    ));

    _animationController.forward();
  }

  Future<void> _navigateToNextScreen() async {
    // Wait for animation and auth state to settle
    await Future.delayed(const Duration(seconds: 2));

    if (!mounted) return;

    final authStatus = ref.read(authProviderProvider).status;

    if (authStatus == AuthStatus.authenticated) {
      final role = ref.read(authProviderProvider).role;
      _navigateBasedOnRole(role);
    } else if (authStatus == AuthStatus.unauthenticated) {
      GoRouter.of(context).go('/auth/login');
    } else {
      // Still loading, wait a bit more
      await Future.delayed(const Duration(seconds: 1));
      if (mounted) {
        GoRouter.of(context).go('/auth/login');
      }
    }
  }

  void _navigateBasedOnRole(UserRole role) {
    // Navigate to the appropriate screen based on user role
    switch (role) {
      case UserRole.student:
        GoRouter.of(context).go('/student/exams');
        break;
      case UserRole.teacher:
        GoRouter.of(context).go('/teacher/dashboard');
        break;
      case UserRole.admin:
        GoRouter.of(context).go('/admin/dashboard');
        break;
      default:
        GoRouter.of(context).go('/auth/login');
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        child: Center(
          child: AnimatedBuilder(
            animation: _animationController,
            builder: (context, child) {
              return FadeTransition(
                opacity: _fadeAnimation,
                child: ScaleTransition(
                  scale: _scaleAnimation,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Logo or icon
                      Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: theme.colorScheme.primary.withValues(alpha: 0.3),
                              blurRadius: 20,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: Icon(
                          Icons.quiz_outlined,
                          size: 60,
                          color: theme.colorScheme.surface,
                        ),
                      ),

                      const SizedBox(height: AppTheme.spacingXl),

                      // App name
                      Text(
                        'CBT System',
                        style: theme.textTheme.displayMedium?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: AppTheme.spacingSm),

                      // Tagline
                      Text(
                        'Computer-Based Test System',
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: theme.colorScheme.primary.withValues(alpha: 0.9),
                        ),
                      ),

                      const SizedBox(height: AppTheme.spacingXxl * 2),

                      // Loading indicator
                      SizedBox(
                        width: 40,
                        height: 40,
                        child: CircularProgressIndicator(
                          strokeWidth: 3,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            theme.colorScheme.onError,
                          ),
                        ),
                      ),

                      const SizedBox(height: AppTheme.spacingMd),

                      // Loading text
                      Text(
                        'Memuat aplikasi...',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onError.withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}