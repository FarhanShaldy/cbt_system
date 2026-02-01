# CBT SYSTEM - AI CONTEXT FILE

## PROJECT OVERVIEW
**Nama Project**: Computer-Based Test (CBT) System
**Teknologi**: Flutter (Dart) + Supabase Backend
**Platform**: Cross-platform (Mobile, Web, Desktop)
**Tema**: Minimalist Blue Theme

## ARCHITECTURE & TECHNOLOGY STACK

### Frontend
- **Framework**: Flutter 3.x dengan Dart
- **State Management**: Riverpod 2.4.9
- **Navigation**: Go Router 12.1.3 dengan role-based routing
- **Security**: flutter_secure_storage 9.0.0
- **Theme**: Custom minimalist blue theme

### Backend
- **Database**: Supabase (PostgreSQL)
- **Authentication**: Supabase Auth dengan role-based access
- **Realtime**: Supabase Realtime untuk live monitoring
- **Storage**: Supabase Storage untuk file management

### Key Dependencies
- `supabase_flutter: ^2.3.4` - Backend integration
- `flutter_riverpod: ^2.4.9` - State management
- `go_router: ^12.1.3` - Navigation
- `table_calendar: ^3.0.9` - Calendar components
- `data_table_2: ^2.5.8` - Enhanced data tables

## USER ROLES & ACCESS

### 1. Students (Mobile-focused)
- Exam list and availability viewing
- Exam taking interface dengan timer
- Question navigation dan answer submission
- Results viewing dan performance analytics
- Profile management

### 2. Teachers (Web-focused)
- Dashboard dengan exam statistics
- Exam creation dan management
- Real-time exam monitoring
- Question bank management
- Student results dan analytics

### 3. Administrators (Web-focused)
- User management dan role assignment
- Class dan subject management
- System-wide statistics dan reports
- Settings configuration
- Audit log monitoring

## SECURITY FEATURES

### CBT Security Implementation
- **App Lifecycle Monitoring**: Deteksi backgrounding/minimization app
- **Suspicious Activity Detection**: Log saat navigasi away dari exam interface
- **Time Enforcement**: Timer control strict dengan auto submission
- **Session Isolation**: Setiap exam session tracked independently

### Authentication Security
- **Real-time Auth State**: Supabase auth state streaming
- **Secure Token Storage**: flutter_secure_storage
- **Role-based Route Protection**: GoRouter redirect logic
- **Profile Synchronization**: Database triggers untuk auto profile creation

## PROJECT STRUCTURE

```
lib/
├── app_router.dart           # Navigation dengan role-based routing
├── main.dart                 # App entry point dengan Riverpod setup
├── providers/                # State management providers
│   └── auth_provider.dart
├── services/                 # Business logic dan API calls
│   ├── auth_service.dart    # Supabase authentication
│   ├── exam_service.dart    # Exam operations & teacher activities
│   └── admin_service.dart   # Admin-specific operations
├── screens/                  # UI screens organized by role
│   ├── auth/                # Login & registration
│   ├── student/             # Student-specific screens
│   ├── teacher/             # Teacher-specific screens
│   ├── admin/               # Admin-specific screens
│   └── profile/             # Shared profile screens
├── theme/                    # App theming
│   └── app_theme.dart       # Minimalist blue theme
└── widgets/                  # Reusable UI components
```

## DATABASE SCHEMA (Supabase)

### Main Tables
- `users` - Authentication dan role management
- `subjects`, `classes`, `exam_types` - System config
- `exams` - Exam scheduling dan configuration
- `questions`, `options` - Question dan answer management
- `student_exam_sessions` - Exam session tracking
- `student_answers` - Student answer tracking
- `student_results` - Computed exam results
- `teacher_courses` - Teacher-class assignments
- `students` - Student-class enrollments
- `settings` - Application configuration
- `audit_log` - Action tracking

### Security Features
- **Row Level Security (RLS)**: Database-level access control
- **Database Triggers**: Auto profile creation
- **Audit Logging**: Track semua important actions

## CURRENT IMPLEMENTATION STATUS

### ✅ COMPLETED FEATURES
- Complete Authentication System dengan Supabase
- Navigation System dengan GoRouter role-based routing
- All major UI screens untuk Student, Teacher, Admin roles
- Theme System (minimalist blue theme)
- CBT Security Features (app lifecycle monitoring)
- Complete Database Schema dengan RLS policies
- Real-time monitoring untuk teachers
- Exam creation dan management system
- Student exam taking interface
- Results viewing dan analytics

### 🔄 RECENT CHANGES (Major Update - Nov 2025)
- **Advanced Activity System**: Implemented comprehensive system activities tracking
  - Admin dashboard: Complete system-wide activities (exams, users, sessions)
  - Teacher dashboard: Student-focused activities (exam starts & completions)
  - Time formatting with UTC timezone handling
- **Enhanced Management Screens**:
  - Class management with clickable cards and detail views
  - User management with detailed user profiles
  - Class detail screens with student lists and edit/delete functionality
- **Admin Service Refactoring**:
  - Separated admin-specific functions from exam operations
  - Clean architecture with role-based service separation
- **UI/UX Improvements**:
  - Percentage-based score display (using student_results.percentage)
  - Color-coded activity icons (Blue: Start, Green: Completion, Purple: Users)
  - Clickable navigation cards with proper routing
- **Database Integration**:
  - Fixed column references (started_at → created_at)
  - Proper timezone handling with UTC conversion
  - Enhanced error handling and null safety

## PATH DEFAULT

### Navigasi File System
**Format Perintah**: `pada path [folder]/[nama_file]`
**Default Base Path**: `lib\screens\`

### Contoh Penggunaan:
- `pada path teacher/exam_monitor_screen.dart` → Membuka `lib\screens\teacher\exam_monitor_screen.dart`
- `pada path student/exam_screen.dart` → Membuka `lib\screens\student\exam_screen.dart`
- `pada path admin/dashboard_screen.dart` → Membuka `lib\screens\admin\dashboard_screen.dart`

### Struktur Folder yang Tersedia:
```
lib\screens\
├── auth/                    # Authentication screens
│   ├── login_screen.dart
│   └── register_screen.dart
├── student/                 # Student-specific screens
│   ├── dashboard_screen.dart
│   ├── exam_list_screen.dart
│   ├── exam_screen.dart
│   ├── results_screen.dart
│   └── profile_screen.dart
├── teacher/                 # Teacher-specific screens
│   ├── dashboard_screen.dart
│   ├── exam_list_screen.dart
│   ├── exam_detail_screen.dart
│   ├── exam_monitor_screen.dart
│   ├── results_screen.dart
│   └── profile_screen.dart
└── admin/                   # Admin-specific screens
    ├── dashboard_screen.dart
    ├── user_management_screen.dart
    ├── user_detail_screen.dart
    ├── class_management_screen.dart
    ├── class_detail_screen.dart
    ├── classes_screen.dart
    ├── subjects_screen.dart
    └── settings_screen.dart
```

### Cara Menggunakan:
1. Sebutkan "pada path" diikuti dengan folder dan nama file
2. AI akan otomatis menambahkan base path `lib\screens\`
3. File akan dibaca dan siap untuk diedit atau dianalisis

### Notes:
- Gunakan forward slash (`/`) bukan backslash (`\`) dalam perintah
- Nama file bersifat case-sensitive
- Pastikan file ada dalam struktur proyek

## DEVELOPMENT COMMANDS

### Flutter Commands
```bash
flutter run                    # Run debug mode
flutter run -d chrome         # Run web version
flutter run -d windows        # Run Windows desktop
flutter build apk             # Build Android APK
flutter build web             # Build web version
flutter test                  # Run tests
flutter analyze               # Static analysis
flutter pub get              # Get dependencies
flutter clean                # Clean build cache
```

### Development Workflow
- Use `flutter pub get` setelah modify pubspec.yaml
- Use `flutter clean` untuk build issues
- Hot reload (press 'r') untuk faster iteration
- Hot restart (press 'R') untuk state changes
- Use `flutter debug` untuk debugging

## CONFIGURATION FILES

### Supabase Setup
Update credentials di `lib/services/auth_service.dart`:
```dart
await Supabase.initialize(
  url: 'YOUR_SUPABASE_URL',
  anonKey: 'YOUR_SUPABASE_ANON_KEY',
);
```

### SQL Scripts Available
1. `supabase_setup.sql` - Main database schema
2. `create_demo_accounts_simple.sql` - Demo accounts
3. `fix_user_profile_trigger.sql` - Profile trigger fix
4. `sync_existing_users.sql` - Sync existing users
5. `fix_rls_recursion.sql` - RLS recursion fix
6. `assign_student_to_class.sql` - Student class assignment
7. `get_system_activities.sql` - SQL queries for system activities tracking

## DESIGN PRINCIPLES

### UI/UX Guidelines
- **Minimalist Design**: Clean lines, ample whitespace
- **Blue Theme**: Primary blue (#0077B6) dengan accent yellow/orange (#FFB703)
- **High Legibility**: Text scaling locked to 1.0
- **Mobile-first**: Student interface mobile-optimized
- **Web-optimized**: Teacher/Admin interface web-optimized

### Code Quality Standards
- **Flutter Lints**: Strict code quality enforcement
- **Null Safety**: Full null safety implementation
- **Clean Architecture**: Clear layer separation
- **Error Handling**: Comprehensive error boundaries
- **Indonesian Localization**: Error messages in Indonesian

## TESTING STRUCTURE (To Be Implemented)

```
test/
├── unit/                   # Unit tests
│   ├── services/
│   └── providers/
├── widget/                 # Widget tests
│   ├── auth/
│   ├── student/
│   ├── teacher/
│   └── admin/
└── integration/            # Integration tests
    ├── auth_flow_test.dart
    └── exam_flow_test.dart
```

## CURRENT ISSUES & TODOs

### Known Issues
- [Check git status untuk modified files]
- [Review error logs untuk recurring issues]

### Development Priorities
- [Add user-defined priorities here]
- [Current sprint goals]

## IMPORTANT NOTES

### Production Considerations
- **Security**: CBT security features are critical
- **Real-time**: Teachers need live monitoring capabilities
- **Scalability**: Handle concurrent exam sessions
- **Reliability**: Ensure exam data integrity

### Performance Considerations
- **Network Error Handling**: Graceful handling of connectivity issues
- **Local Storage**: Secure offline capabilities
- **Memory Management**: Optimize for mobile devices
- **Database Queries**: Efficient data fetching patterns

## KEY IMPLEMENTATION DETAILS

### Activity System Architecture
- **AdminService.getSystemActivities()**: Complete system-wide activities
  - Exam creation (using updated_at for latest changes)
  - Student exam sessions (starts & completions)
  - User registrations with role indicators
  - Formatted time display with UTC handling
- **ExamService.getTeacherSystemActivities()**: Teacher-focused activities
  - Only student exam activities (filtered for teacher relevance)
  - Score display using student_results.percentage field
  - Clean separation from admin-specific functions

### UI Navigation Enhancements
- **Clickable Cards**: Management screens with navigation to detail views
- **Dynamic Routing**: GoRouter integration with role-based access
- **Activity Icons**: Color-coded by activity type
  - 🔵 Blue: Exam creation & start activities
  - 🟢 Green: Exam completion activities
  - 🟣 Purple: User registration activities

### Database Optimizations
- **Timezone Handling**: UTC parsing with local conversion
- **Column Updates**: Fixed references (started_at → created_at, completed_at → created_at)
- **Field Usage**: Score display using student_results.percentage instead of raw scores
- **Query Efficiency**: Optimized JOIN operations with proper error handling

## LAST UPDATED
**Date**: 2025-11-18
**Git Branch**: master
**Status**: 99% Complete - Production Ready

### Major Implementations (Nov 2025):
- ✅ **Advanced Activity Dashboard** - Real-time system activities with proper time formatting
- ✅ **Management Screen Enhancement** - Clickable cards with detail views for users & classes
- ✅ **Service Architecture Refactoring** - Clean separation of admin vs exam operations
- ✅ **Navigation System** - Complete GoRouter integration with role-based routing
- ✅ **Database Integration Fixes** - Proper column references and timezone handling
- ✅ **UI/UX Polish** - Color-coded activities, percentage scores, responsive layouts

### Technical Debt Resolved:
- ✅ **Time Display Issues** - Fixed UTC vs local time inconsistencies
- ✅ **Column Reference Errors** - Updated database field mappings
- ✅ **Service Separation** - Moved teacher activities to appropriate service layer
- ✅ **Navigation Flow** - Implemented proper routing for all management screens
- ✅ **Error Handling** - Comprehensive null safety and error boundaries

---
*File ini sebagai konteks utama untuk AI assistant dalam development CBT System. Update file ini saat ada perubahan signifikan pada architecture, features, atau configuration.*