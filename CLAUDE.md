# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This is a Computer-Based Test (CBT) system built with Flutter and Supabase. The system is designed as a minimalist blue-themed application supporting multiple user roles (students, teachers, and administrators) for exam creation, administration, and taking.

## Development Commands

### Flutter Commands
- `flutter run` - Run the app in debug mode
- `flutter run -d chrome` - Run the web version
- `flutter run -d windows` - Run the Windows desktop version
- `flutter build apk` - Build Android APK
- `flutter build ios` - Build iOS app
- `flutter build web` - Build web version
- `flutter test` - Run all tests
- `flutter analyze` - Run static analysis
- `flutter doctor` - Check Flutter environment setup

### Development Workflow
- Use `flutter pub get` after modifying pubspec.yaml
- Use `flutter clean` if encountering build issues
- Use `hot reload` during development for faster iteration

## Architecture and Project Structure

### Technology Stack
- **Frontend**: Flutter (Dart) - Cross-platform mobile and web
- **Backend**: Supabase - PostgreSQL database, authentication, realtime, and API
- **State Management**: Riverpod for reactive state management
- **Navigation**: Go Router for declarative routing
- **Design**: Minimalist blue theme with clean aesthetics
- **Target Platforms**: Mobile (students) and Web (teachers/admins)

### Key Dependencies
- `supabase_flutter: ^2.3.4` - Backend integration
- `flutter_riverpod: ^2.4.9` - State management
- `go_router: ^12.1.3` - Navigation
- `flutter_secure_storage: ^9.0.0` - Secure data storage
- `table_calendar: ^3.0.9` - Calendar components
- `data_table_2: ^2.5.8` - Enhanced data tables

### Current Project State
- **Complete Authentication System**: Supabase Auth integration with role-based access
- **Navigation System**: Go Router with role-based route protection
- **UI Screens**: All major screens implemented for Student, Teacher, and Admin roles
- **Theme System**: Minimalist blue theme with light/dark mode support
- **Security Features**: App lifecycle monitoring for CBT security
- **Database Ready**: Complete Supabase schema with RLS policies

### Application Structure
The application supports three main user roles with dedicated interfaces:

#### **Students (Mobile-focused)**
- Exam list and availability
- Exam taking interface with timer
- Question navigation and answer submission
- Results viewing and performance analytics
- Profile management

#### **Teachers (Web-focused)**
- Dashboard with exam statistics
- Exam creation and management
- Real-time exam monitoring
- Question bank management
- Student results and analytics

#### **Administrators (Web-focused)**
- User management and role assignment
- Class and subject management
- System-wide statistics and reports
- Settings configuration
- Audit log monitoring

### Key Directories
```
lib/
├── app_router.dart           # Navigation configuration with role-based routing
├── main.dart                 # App entry point with Riverpod setup
├── providers/                # State management providers
│   └── auth_provider.dart
├── services/                 # Business logic and API calls
│   ├── auth_service.dart    # Supabase authentication and user management
│   └── exam_service.dart    # Exam-related operations
├── screens/                  # UI screens organized by role
│   ├── auth/                # Login and registration screens
│   ├── student/             # Student-specific screens
│   ├── teacher/             # Teacher-specific screens
│   ├── admin/               # Admin-specific screens
│   └── profile/             # Shared profile screens
├── theme/                    # App theming and design system
│   └── app_theme.dart       # Minimalist blue theme configuration
└── widgets/                  # Reusable UI components
```

### Key Design Principles
- **Minimalist Design**: Clean lines, ample whitespace, high legibility
- **Blue Theme**: Primary blue (#0077B6) with accent yellow/orange (#FFB703) for CTAs
- **Security Focus**: CBT security features including app lifecycle monitoring
- **Real-time Updates**: Using Supabase Realtime for live exam monitoring
- **Role-based Access**: Different interfaces and permissions per user role

### Database Architecture (Supabase)
Complete database schema with Row Level Security (RLS):
- `users` - User authentication and role management
- `subjects`, `classes`, `exam_types` - System configuration tables
- `exams` - Exam scheduling and configuration
- `questions`, `options` - Question and answer management
- `student_exam_sessions` - Exam session tracking
- `student_answers` - Student answer tracking
- `student_results` - Computed exam results
- `teacher_courses` - Teacher-class assignments
- `students` - Student-class enrollments
- `settings` - Application configuration
- `audit_log` - Action tracking for security

### Security Architecture
- **Row Level Security (RLS)**: Database-level access control based on user roles
- **CBT Security**: App lifecycle monitoring detects backgrounding/minimization
- **Role-based Permissions**: Different access levels for Students, Teachers, Admins
- **Audit Logging**: Tracks all important actions for security review
- **Real-time Monitoring**: Teachers can monitor active exam sessions

### Supabase Configuration
The project uses a pre-configured Supabase instance. Update credentials in `lib/services/auth_service.dart`:
```dart
await Supabase.initialize(
  url: 'YOUR_SUPABASE_URL',
  anonKey: 'YOUR_SUPABASE_ANON_KEY',
);
```

## Important Notes
- This is a production-ready Flutter application with complete authentication and navigation
- The app is designed for educational institutions with strict role-based access control
- Security features are critical for the CBT (Computer-Based Test) functionality
- The minimalist blue theme should be maintained throughout development
- All major screens and functionality are implemented and ready for testing
- Database setup is automated via the provided `supabase_setup.sql` script