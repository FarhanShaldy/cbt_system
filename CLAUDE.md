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
- `flutter build windows` - Build Windows desktop version
- `flutter test` - Run all tests
- `flutter analyze` - Run static analysis
- `flutter doctor` - Check Flutter environment setup

### Testing Commands
- `flutter test` - Run all unit and widget tests
- `flutter test test_name.dart` - Run a specific test file
- `flutter test --coverage` - Run tests with coverage report
- `flutter test -j 1` - Run tests with single thread (useful for debugging)

### Development Workflow
- Use `flutter pub get` after modifying pubspec.yaml
- Use `flutter clean` if encountering build issues
- Use `hot reload` during development for faster iteration (press 'r' in terminal)
- Use `hot restart` for state changes (press 'R' in terminal)
- Use `flutter debug` for debugging with breakpoints
- Use `flutter logs` to view device logs during development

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
- Dashboard with quick stats and available exams
- Course/subject grid view with exam listings per subject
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

### Security Implementation Details

#### CBT Security Features
- **App Lifecycle Monitoring**: Implemented in exam screens to detect when app is minimized/backgrounded
- **Suspicious Activity Detection**: Logs when students navigate away from exam interface
- **Time Enforcement**: Strict timer controls with automatic submission on expiry
- **Session Isolation**: Each exam session is tracked independently with start/end times

#### Authentication Security
- **Real-time Auth State**: Uses Supabase auth state streaming for immediate session updates
- **Secure Token Storage**: Implements `flutter_secure_storage` for persistent auth tokens
- **Role-based Route Protection**: GoRouter redirect logic prevents unauthorized access
- **Profile Synchronization**: Database triggers ensure user profiles are created automatically

#### Navigation Security
- **GoRouter Extensions**: Custom extension methods in `main.dart` provide secure navigation
- **Route Guards**: All routes are protected based on user authentication and role
- **Session Validation**: Auth provider validates sessions on app initialization
- **Text Scaling Prevention**: `MediaQuery` text scaler locked to 1.0 to maintain UI consistency

#### Data Security
- **Input Validation**: All forms include validation and sanitization
- **Error Boundaries**: Comprehensive error handling with user-friendly messages
- **Secure API Calls**: All Supabase operations include proper error handling
- **Local Storage Security**: Sensitive data stored using secure storage mechanisms

## Error Handling and Localization

### Error Handling Patterns
The application follows consistent error handling patterns throughout:

#### UI Error Display
- **Snackbars**: Primary method for displaying error messages to users
- **Form Validation**: Real-time validation with inline error messages
- **Loading States**: Proper loading indicators during async operations
- **Empty States**: User-friendly messages when no data is available

#### Service Layer Error Handling
- **Try-Catch Blocks**: All async operations wrapped in proper error handling
- **Null Safety**: Comprehensive null checking throughout the codebase
- **Fallback Values**: Default values for failed operations where appropriate
- **Error Logging**: Console logging for debugging during development

#### Authentication Error Handling
- **Supabase Error Codes**: Proper handling of specific Supabase error conditions
- **Network Errors**: Graceful handling of connectivity issues
- **Session Expiry**: Automatic redirect to login when session expires
- **Role Validation**: Validation of user roles before granting access

### Localization (Indonesian)
The application includes Indonesian language support for error messages:

#### Common Error Messages
- Login/register validation messages
- Network connectivity errors
- Form validation feedback
- Authentication status messages

#### Implementation
- Error messages are centralized in the auth service
- Consistent Indonesian terminology throughout the application
- Fallback to English for non-localized messages

### Code Quality Standards
- **Flutter Lints**: Uses `flutter_lints: ^5.0.0` for code quality enforcement
- **Analysis Options**: Strict analysis rules configured in `analysis_options.yaml`
- **Clean Architecture**: Separation of concerns with clear layer boundaries
- **Type Safety**: Full null safety implementation throughout

## Testing

### Test Structure (To Be Implemented)
The project is set up for testing but currently lacks formal test files. Create a `test/` directory with the following structure:

```
test/
├── unit/                   # Unit tests for business logic
│   ├── services/
│   │   ├── auth_service_test.dart
│   │   └── exam_service_test.dart
│   └── providers/
│       └── auth_provider_test.dart
├── widget/                 # Widget tests for UI components
│   ├── auth/
│   ├── student/
│   ├── teacher/
│   └── admin/
└── integration/            # Integration tests for complete flows
    ├── auth_flow_test.dart
    └── exam_flow_test.dart
```

### Testing Guidelines
- Use `flutter_test` for unit and widget tests
- Mock Supabase services for unit testing using `mockito` or similar
- Test authentication state changes and role-based routing
- Test CBT security features like app lifecycle monitoring
- Include integration tests for critical exam flows

### Supabase Configuration
The project uses a pre-configured Supabase instance. Update credentials in `lib/services/auth_service.dart`:
```dart
await Supabase.initialize(
  url: 'YOUR_SUPABASE_URL',
  anonKey: 'YOUR_SUPABASE_ANON_KEY',
);
```

### Database Setup Scripts
The following SQL scripts are available for complete database setup:

1. **`supabase_setup.sql`** - Main database schema with all tables, RLS policies, and relationships
2. **`create_demo_accounts_simple.sql`** - Creates demo student, teacher, and admin accounts for testing
3. **`fix_user_profile_trigger.sql`** - Fixes user profile creation trigger issues
4. **`sync_existing_users.sql`** - Syncs existing auth users with the users table
5. **`fix_rls_recursion.sql`** - Fixes Row Level Security recursion issues
6. **`assign_student_to_class.sql`** - Assigns students to classes for testing

Execute these scripts in your Supabase SQL Editor in the order listed above.

## Important Notes
- This is a production-ready Flutter application with complete authentication and navigation
- The app is designed for educational institutions with strict role-based access control
- Security features are critical for the CBT (Computer-Based Test) functionality
- The minimalist blue theme should be maintained throughout development
- All major screens and functionality are implemented and ready for testing
- Database setup is automated via the provided `supabase_setup.sql` script