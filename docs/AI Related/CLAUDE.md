# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This is a **Computer-Based Test (CBT) system** built with **Flutter** and **Supabase**, designed for educational institutions. The system is a **minimalist blue-themed application** supporting multiple user roles (students, teachers, and administrators) for exam creation, administration, and taking.

### Academic Context
- **Project Type**: Skripsi (Thesis) - Academic Project
- **Repository Status**: Private repository
- **Data**: All dummy/test data for demonstration purposes
- **Language**: Indonesian (Bahasa Indonesia)
- **Deployment**: Android mobile for students, Web for teachers/admins

### Current Status
- **Version**: 2.0 (with Firebase FCM integration)
- **Completion**: ~99% complete - Production Ready (Academic Context)
- **Last Major Update**: February 2026 - Push notification system

---

## Quick Reference

### Project URLs
- **Supabase Project**: https://ajwibhjevezggszfmbyj.supabase.co
- **Firebase Project**: cbt-system-a426d
- **Documentation**: See `docs/AI Related/` folder

### Key Files to Know
- `lib/main.dart` - App entry point (Firebase + Supabase initialization)
- `lib/services/auth_service.dart` - Authentication (hardcoded credentials for academic use)
- `lib/services/fcm_service.dart` - FCM push notifications
- `lib/services/edge_function_service.dart` - Edge Function HTTP client
- `lib/app_router.dart` - Navigation with role-based routing
- `supabase/functions/on-exam-created/index.ts` - Push notification trigger

---

## Development Commands

### Flutter Commands
```bash
# Run the application
flutter run                    # Debug mode
flutter run -d chrome         # Web version
flutter run -d windows        # Windows desktop
flutter run -d <device-id>    # Specific device

# Build for production
flutter build apk             # Android APK
flutter build appbundle       # Android App Bundle (Play Store)
flutter build web             # Web version
flutter build windows         # Windows executable

# Testing
flutter test                  # Run all tests
flutter test --coverage       # With coverage report
flutter test -j 1             # Single thread (debugging)

# Code quality
flutter analyze               # Static analysis
flutter doctor                # Check environment
```

### Supabase Edge Functions
```bash
# Deploy Edge Function
supabase functions deploy on-exam-created --project-ref ajwibhjevezggszfmbyj

# View Edge Function logs
supabase functions logs on-exam-created

# Invoke Edge Function for testing
supabase functions invoke on-exam-created --data '{"record": {...}}'
```

### Development Workflow
- Use `flutter pub get` after modifying `pubspec.yaml`
- Use `flutter clean` if encountering build issues
- **Hot reload**: Press 'r' during development (fast, preserves state)
- **Hot restart**: Press 'R' for state changes
- Use `flutter debug` for debugging with breakpoints
- Use `flutter logs` to view device logs

---

## Architecture and Project Structure

### Technology Stack
- **Frontend**: Flutter 3.x (Dart 3.x) - Cross-platform mobile and web
- **Backend**: Supabase - PostgreSQL 14+, Authentication, Realtime, API, Edge Functions
- **Push Notifications**: Firebase Cloud Messaging (HTTP v1 API)
- **State Management**: Riverpod 2.4.9
- **Navigation**: Go Router 12.1.3
- **Design**: Minimalist blue theme (#0077B6 primary, #FFB703 accent)
- **Target Platforms**: Android (students), Web (teachers/admins)

### Updated Dependencies
```yaml
# Core Backend
supabase_flutter: ^2.3.4

# State Management & Navigation
flutter_riverpod: ^2.4.9
go_router: ^12.1.3

# Security
flutter_secure_storage: ^9.0.0

# UI Components
table_calendar: ^3.0.9
data_table_2: ^2.5.8

# Localization ✨ NEW
intl: ^0.19.0

# Firebase & Push Notifications ✨ NEW
firebase_core: ^3.0.0
firebase_messaging: ^15.0.0
flutter_local_notifications: ^17.0.0

# HTTP Client ✨ NEW
http: ^1.2.0

# File Import ✨ NEW
file_picker: ^8.0.0+1
archive: ^3.4.10
```

### Current Project State

#### ✅ **Completed Features**
- **Complete Authentication System**: Supabase Auth with role-based access control
- **Navigation System**: Go Router with role-based route protection
- **All UI Screens**: Student, Teacher, and Admin interfaces
- **Theme System**: Minimalist blue theme + Dark mode support (ThemeMode.system)
- **CBT Security**: App lifecycle monitoring for exams
- **Database Schema**: Complete Supabase schema with 14 tables and RLS
- **Real-time Monitoring**: Teachers can monitor active exam sessions
- **Push Notifications** ✨: Firebase FCM integration for Android
- **Edge Functions** ✨: Supabase Edge Functions for notification triggers
- **Exam Import** ✨: Import soal ujian dari file (file_picker + archive)

#### 🔄 **Recently Implemented (Feb–Mar 2026)**
- **Firebase FCM Integration**: Complete push notification system
- **Supabase Edge Functions**: Deno-based serverless functions
  - `on-exam-created`: Notifikasi saat ujian dibuat
  - `send-exam-reminders` ✨: Reminder terjadwal sebelum ujian dimulai
  - `_shared/fcm.ts` ✨: Shared FCM utility
- **OAuth2 JWT Generation**: Firebase service account authentication
- **FCM Token Management**: Auto-upload and refresh handling
- **User FCM Tokens Table**: Database storage for notification tokens
- **Notification Trigger**: Automatic notifications when teachers create exams
- **Timezone Handling**: Proper UTC to WIB (+7 hours) conversion
- **Dark Mode**: Theme support mengikuti sistem (Light/Dark otomatis)
- **Screen Refactors (Mar 2026)**: Semua screen utama di-refactor ke Feature Folder + Riverpod Notifier pattern:
  - Student: dashboard, exam, exam_list, exam_result
  - Teacher: dashboard, exams, exam_detail, exam_monitor
  - ExamScreen: ConsumerStatefulWidget dengan dialog navigator, submit, keyboard shortcuts
- **Admin Screens Extended**: admin_exams_screen, admin_exam_edit_screen, admin_question_bank
- **Security Documentation**: Comprehensive security notice in README.md

### Key Directories
```
lib/
├── main.dart                    # App entry point (Firebase + Supabase + intl init)
├── app_router.dart              # Navigation with role-based routing
├── providers/
│   ├── auth_provider.dart       # Riverpod authentication state
│   ├── admin_provider.dart      # ✨ Admin state management
│   └── notification_provider.dart # ✨ Notification state management
├── services/                    # Business logic layer
│   ├── auth_service.dart        # Supabase authentication
│   ├── exam_service.dart        # Exam CRUD operations
│   ├── admin_service.dart       # Admin operations
│   ├── fcm_service.dart         # ✨ FCM push notifications
│   └── edge_function_service.dart # ✨ Edge Function HTTP client
├── screens/                     # UI screens organized by role (Feature Folder pattern)
│   ├── splash_screen.dart       # ✨ Splash screen
│   ├── auth/                    # Login and registration
│   ├── student/                 # Student screens — semua sudah feature folder
│   │   ├── dashboard/           # Feature folder: screen + notifier + sections
│   │   ├── exam/                # Feature folder: exam_screen + exam_notifier
│   │   ├── exam_list/           # Feature folder: screen + notifier + sections
│   │   └── exam_result/         # Feature folder: screen + notifier + sections
│   ├── teacher/                 # Teacher screens — semua sudah feature folder
│   │   ├── dashboard/
│   │   ├── exams/               # Ganti dari exam_list_screen.dart
│   │   ├── exam_creation/       # Feature folder (lama, sudah ada)
│   │   ├── exam_edit/           # Feature folder (lama, sudah ada)
│   │   ├── exam_detail/         # ✨ Feature folder
│   │   ├── exam_monitor/        # ✨ Feature folder
│   │   └── exam_import_screen.dart # ✨ Import soal dari file
│   ├── admin/                   # Admin screens
│   │   ├── admin_exams_screen.dart     # ✨ Manajemen ujian
│   │   ├── admin_exam_edit_screen.dart # ✨ Edit ujian
│   │   └── admin_question_bank.dart    # ✨ Bank soal
│   └── profile/                 # Shared profile screen
├── theme/
│   └── app_theme.dart           # ✨ Minimalist blue theme (Light + Dark)
└── widgets/                     # Reusable UI components
    ├── app_notification.dart           # ✨
    ├── app_notification_overlay.dart   # ✨
    ├── app_sidebar.dart                # ✨
    ├── loading_widget.dart             # ✨
    ├── responsive_layout_wrapper.dart  # ✨
    ├── admin_bottom_navigation.dart    # ✨
    └── error_widget.dart               # ✨

supabase/
├── migrations/
│   └── 20250201_add_fcm_tokens_table.sql
└── functions/
    ├── deno.json
    ├── _shared/
    │   └── fcm.ts                # ✨ Shared FCM utility
    ├── on-exam-created/
    │   └── index.ts              # ✨ FCM notification trigger (Deno)
    └── send-exam-reminders/      # ✨ Edge Function baru
        └── index.ts              # Reminder ujian terjadwal

docs/
├── AI Related/
│   ├── AI_CONTEXT.md            # Complete project context
│   ├── CLAUDE.md                # This file
│   ├── TECH_STACK.md            # Technology stack details
│   └── tech_spec_cbts.md        # Technical specifications
├── superpowers/                 # AI workflow docs
│   ├── specs/                   # Design specs
│   ├── plans/                   # Implementation plans
│   └── Blueprints/              # Reusable patterns
└── Guide/
    └── firebase-push-notification-guide.md  # ✨ FCM implementation guide
```

---

## User Roles and Features

### Students (Mobile - Android)
**Primary Platform**: Android mobile app

**Key Features**:
- Dashboard with course/subject grid
- Exam list with availability status
- Exam taking interface with:
  - Real-time color-coded timer (blue → orange → red)
  - Question navigation grid
  - Periodic answer auto-save
  - CBT security monitoring
- Results viewing with analytics
- Profile management

**CBT Security**:
- App lifecycle monitoring (backgrounding detection)
- Suspicious activity logging
- Auto-submit on threshold breach
- Session isolation and tracking

### Teachers (Web)
**Primary Platform**: Web browser

**Key Features**:
- Dashboard with exam statistics
- Exam creation and management:
  - Create exams with questions
  - Schedule exam times
  - Assign to classes
  - Triggers push notifications to students ✨
- Real-time exam monitoring
- Student results and analytics
- Question bank management

### Administrators (Web)
**Primary Platform**: Web browser

**Key Features**:
- System-wide dashboard with statistics
- User management (CRUD for students, teachers, admins)
- Class and subject management
- System activities audit log
- Settings configuration
- Performance reports
- **Exam management** ✨: Admin bisa lihat, edit, dan kelola semua ujian
- **Question bank** ✨: Admin bisa akses bank soal seluruh sistem

---

## Design System

### Color Palette
- **Primary Blue**: #0077B6 - Headers, buttons, active states
- **Accent Yellow/Orange**: #FFB703 - CTAs, warnings, timers
- **Background**: #F8F9FA / #FFFFFF - Main backgrounds, cards
- **Text/Icons**: #023047 - Body text, navigation
- **Success**: #4CAF50
- **Error**: #F44336
- **Warning**: #FF9800

### Typography
- **Font**: Roboto (Material Design default)
- **Spacing**: Multiples of 8 pixels (8, 16, 24, 32, 48)
- **Border Radius**: 8.0px for cards and buttons
- **Elevation**: Minimal (0-4px) for clean design

### Component Guidelines
- **Cards**: White background, subtle shadow, rounded corners
- **Buttons**: Primary blue for actions, accent for CTAs, outlined for secondary
- **Inputs**: Bordered with focus state color change
- **Navigation**: Bottom navigation for mobile, sidebar/rail for web

### Responsive Design
- **Mobile (< 600px)**: Single column, bottom navigation, touch-optimized
- **Tablet (600-1024px)**: Two columns, side navigation optional
- **Desktop (> 1024px)**: Multi-column, side navigation, mouse-optimized

---

## Database Architecture (Supabase)

### Complete Schema (14 Tables)

#### Core Tables
- **users** - User accounts with roles (Student, Teacher, Admin)
- **user_fcm_tokens** ✨ - Firebase push notification tokens
- **subjects** - Academic subjects/courses
- **classes** - Student classes/groups
- **exam_types** - Types of exams (midterm, final, quiz)

#### Exam Management
- **exams** - Exam scheduling and configuration
- **questions** - Exam questions
- **options** - Multiple choice options

#### Student Data
- **student_exam_sessions** - Exam session tracking with security flags
- **student_answers** - Student answer tracking
- **student_results** - Computed exam results

#### Assignments
- **teacher_courses** - Teacher-class assignments
- **students** - Student-class enrollments

#### System
- **settings** - Application configuration
- **audit_log** - Action tracking for security

### Row Level Security (RLS)

All tables have RLS enabled with policies:
- **Users**: View/update own profile
- **Students**: Can only access own data and class exams
- **Teachers**: Can manage exams for assigned classes
- **Admins**: Full access via service role

**Key RLS Policies**:
```sql
-- Students can view class exams
CREATE POLICY "Students can view class exams"
ON exams FOR SELECT
USING (
  class_id IN (
    SELECT class_id FROM students WHERE user_id = auth.uid()
  )
);

-- Users can manage own FCM tokens ✨
CREATE POLICY "Users can manage own FCM tokens"
ON user_fcm_tokens FOR ALL
USING (auth.uid() = user_id)
WITH CHECK (auth.uid() = user_id);
```

### Database Functions
- `calculate_exam_score()` - Auto-calculate student scores
- `auto_calculate_results()` - Trigger on exam completion
- `get_system_activities()` - Aggregate system activities

---

## Push Notification System ✨

### Architecture

The push notification system uses **Firebase Cloud Messaging (HTTP v1 API)** with **Supabase Edge Functions**:

**Flow**:
1. Teacher creates exam → Flutter app
2. Exam inserted to database → Supabase PostgreSQL
3. Edge Function triggered → Deno runtime
4. Query students by class_id → Get FCM tokens
5. Generate OAuth2 JWT → Firebase service account
6. Call FCM API → Send notifications to student devices
7. Students receive notification → Android device

### Key Components

#### Flutter Side
- **FCM Service** (`lib/services/fcm_service.dart`):
  - Initialize Firebase and request permissions
  - Get FCM token and upload to database
  - Handle token refresh automatically
  - Setup auth state listener for timing synchronization
  - Display foreground notifications

- **Edge Function Service** (`lib/services/edge_function_service.dart`):
  - HTTP client for calling Supabase Edge Functions
  - Non-blocking call after exam creation
  - Graceful error handling (notifications don't break exam creation)

#### Backend Side
- **Edge Function** (`supabase/functions/on-exam-created/index.ts`):
  - Receives exam data via HTTP POST
  - Queries students and FCM tokens from database
  - Generates OAuth2 JWT using Firebase service account
  - Sends FCM notifications to all students
  - Handles CORS for web access
  - Timezone conversion (UTC to WIB +7 hours)

### Implementation Details

**Auth State Listener for Token Upload**:
```dart
// KEY FIX: Upload token AFTER user signs in
Supabase.instance.client.auth.onAuthStateChange.listen((data) {
  if (data.event == AuthChangeEvent.signedIn) {
    FirebaseMessaging.instance.getToken().then((token) {
      if (token != null) {
        _uploadTokenToDatabase(token);
      }
    });
  }
});
```

**Notification Trigger**:
```dart
// exam_service.dart - After exam insertion
EdgeFunctionService.notifyExamCreated(response);
```

**OAuth2 JWT Generation**:
```typescript
// Deno Edge Function - Generate access token
async function getAccessToken(): Promise<string> {
  const privateKey = await importKey(FIREBASE_PRIVATE_KEY);
  const jwt = await new SignJWT({
    iss: FIREBASE_CLIENT_EMAIL,
    scope: 'https://www.googleapis.com/auth/firebase.messaging',
    aud: 'https://oauth2.googleapis.com/token',
    exp: expiry,
    iat: now,
  })
    .setProtectedHeader({ alg: 'RS256' })
    .sign(privateKey);

  // Exchange JWT for access token
  const tokenResponse = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
      assertion: jwt,
    }),
  });

  return tokenData.access_token;
}
```

### FCM Token Lifecycle

1. **Initial Generation**: App requests permission, Firebase generates token
2. **Upload to Database**: Token uploaded when user signs in (via auth state listener)
3. **Token Refresh**: Firebase refreshes token periodically, auto-uploaded
4. **Invalidation**: Old/invalid tokens handled gracefully

---

## Security Implementation

### CBT Security Features

#### App Lifecycle Monitoring
Implemented in exam screens to detect:
- App minimization/backgrounding
- Screen lock (future)
- Screenshot detection (Android - future)

```dart
class ExamScreen extends StatefulWidget {
  @override
  _ExamScreenState createState() => _ExamScreenState();
}

class _ExamScreenState extends State<ExamScreen>
    with WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      _logSuspiciousActivity('App backgrounded during exam');
    }
  }
}
```

#### Suspicious Activity Detection
- Logs when app is minimized/backgrounded
- Tracks violation count
- Displays warnings to students
- Auto-submits exam on threshold breach (configurable)

### Authentication Security

#### JWT Token Management
- Access token: 1 hour validity
- Refresh token: 30 days validity
- Auto-refresh mechanism
- Secure storage: flutter_secure_storage (AES encryption)

#### Session Management
- Real-time auth state monitoring
- Automatic redirect on session expiry
- Profile synchronization on signup

### Data Security

#### Encryption
- Supabase: TLS 1.3 for all connections
- Firebase: TLS 1.3 for FCM API calls
- Local storage: AES-256 encryption
- Passwords: Bcrypt hashing

#### Input Validation
- Email format validation with regex
- Password minimum length requirements
- Text sanitization
- SQL injection prevention (parameterized queries)

---

## Error Handling and Localization

### Error Handling Patterns

#### UI Error Display
```dart
try {
  await someAsyncOperation();
} catch (e) {
  if (!mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text('Gagal: ${_getErrorMessage(e)}'),
      backgroundColor: Colors.red,
    ),
  );
}
```

#### Service Layer Error Handling
```dart
try {
  final response = await _supabase.from('table').select();
  return response;
} catch (e) {
  debugPrint('Error: $e');
  throw Exception('Gagal memuat data');
}
```

### Indonesian Error Messages

**Authentication**:
- "Email tidak boleh kosong"
- "Password tidak boleh kosong"
- "Email atau password salah"
- "Gagal masuk. Periksa koneksi internet Anda."

**Network**:
- "Gagal terhubung ke server. Periksa koneksi internet."
- "Terjadi kesalahan jaringan. Silakan coba lagi."

**Validation**:
- "Nama lengkap tidak boleh kosong"
- "Email tidak valid"
- "Password harus minimal 6 karakter"

**Exam**:
- "Gagal membuat ujian. Silakan coba lagi."
- "Waktu ujian telah berakhir."
- "Ujian belum tersedia."

---

## Code Quality Standards

### Flutter Lints
- Uses `flutter_lints: ^5.0.0` for code quality
- Strict analysis rules in `analysis_options.yaml`
- Enforces:
  - `prefer_const_constructors`
  - `prefer_final_locals`
  - `avoid_print` (use `debugPrint` instead)
  - `prefer_single_quotes`

### Clean Architecture
- **Separation of Concerns**: Clear layer boundaries
- **Service Layer**: Business logic and API calls
- **State Management**: Riverpod providers for app state
- **UI Layer**: Screens and widgets

### Type Safety
- Full null safety implementation throughout
- Proper type annotations for function parameters
- Strong typing with custom models

---

## Testing

### Test Structure
The project is set up for testing but currently lacks formal test files.

**Recommended Structure**:
```
test/
├── unit/                   # Unit tests for business logic
│   ├── services/
│   │   ├── auth_service_test.dart
│   │   ├── exam_service_test.dart
│   │   ├── fcm_service_test.dart       # ✨
│   │   └── edge_function_service_test.dart  # ✨
│   └── providers/
│       └── auth_provider_test.dart
├── widget/                 # Widget tests for UI components
│   ├── auth/
│   ├── student/
│   ├── teacher/
│   └── admin/
└── integration/            # Integration tests
    ├── auth_flow_test.dart
    ├── exam_flow_test.dart
    └── notification_flow_test.dart     # ✨
```

### Testing Guidelines
- Use `flutter_test` for unit and widget tests
- Mock Supabase services for unit testing
- Test authentication state changes
- Test role-based routing
- Test CBT security features
- Test push notification flows
- Aim for >80% code coverage

---

## Supabase Configuration

### Current Setup
**Project URL**: https://ajwibhjevezggszfmbyj.supabase.co

### Initialization
**File**: `lib/services/auth_service.dart`
```dart
await Supabase.initialize(
  url: 'YOUR_SUPABASE_URL',
  anonKey: 'YOUR_SUPABASE_ANON_KEY',
);
```

⚠️ **Security Notice**: Hardcoded credentials are acceptable for this academic project (skripsi) with private repository and dummy data. For production, implement environment variables.

### Database Setup Scripts
The following SQL scripts are available for complete database setup:

1. **`supabase/migrations/`** - Database migration scripts
   - `20250201_add_fcm_tokens_table.sql` - FCM tokens table ✨

2. **`docs/` (Legacy - moved to migrations)**:
   - `supabase_setup.sql` - Main database schema
   - `create_demo_accounts_simple.sql` - Demo accounts
   - `fix_user_profile_trigger.sql` - Profile trigger fix
   - `sync_existing_users.sql` - Sync existing users
   - `fix_rls_recursion.sql` - RLS recursion fix
   - `assign_student_to_class.sql` - Student class assignment

### Edge Functions ✨

**Deployed Function**:
- `on-exam-created` - Send FCM notifications when exam is created

**Deployment Commands**:
```bash
# Deploy
supabase functions deploy on-exam-created --project-ref ajwibhjevezggszfmbyj

# View logs
supabase functions logs on-exam-created

# Test invocation
supabase functions invoke on-exam-created --data '{"record": {...}}'
```

---

## Key Implementation Patterns

### Pattern 1: Service Layer with Error Handling

```dart
class ExamService {
  static Future<Map<String, dynamic>> createExam(Map<String, dynamic> examData) async {
    try {
      final userId = AuthService.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      final examWithCreator = {
        ...examData,
        'created_by': userId,
        'created_at': DateTime.now().toIso8601String(),
        'status': 'Active',
      };

      final response = await _supabase
        .from('exams')
        .insert(examWithCreator)
        .select()
        .single();

      // Trigger notifications (non-blocking)
      EdgeFunctionService.notifyExamCreated(response);

      return response;
    } catch (e) {
      debugPrint('Error creating exam: $e');
      throw Exception('Gagal membuat ujian baru');
    }
  }
}
```

### Pattern 2: Auth State Listener for Timing

```dart
// FCM token upload synchronized with auth state
Supabase.instance.client.auth.onAuthStateChange.listen((data) {
  if (data.event == AuthChangeEvent.signedIn) {
    // CRITICAL: Upload token AFTER user successfully signs in
    FirebaseMessaging.instance.getToken().then((token) {
      if (token != null) {
        _uploadTokenToDatabase(token);
      }
    });
  }
});
```

### Pattern 3: Real-time Subscription

```dart
// Subscribe to exam monitoring
final subscription = Supabase.instance.client
  .channel('exam_monitoring')
  .on(
    'postgres_changes',
    event: EventType.all,
    schema: 'public',
    table: 'student_exam_sessions',
    filter: 'exam_id=eq.$examId',
    callback: (payload) {
      // Handle real-time updates
      _loadActiveSessions();
    },
  )
  .subscribe();
```

### Pattern 4: CBT Security Monitoring

```dart
class _ExamScreenState extends State<ExamScreen>
    with WidgetsBindingObserver {
  int suspiciousCount = 0;
  static const int maxSuspiciousCount = 3;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      _handleSuspiciousActivity('App backgrounded');
    }
  }

  Future<void> _handleSuspiciousActivity(String activity) async {
    suspiciousCount++;

    await Supabase.instance.client
      .from('student_exam_sessions')
      .update({
        'is_flagged': true,
        'flag_count': suspiciousCount,
      })
      .eq('id', sessionId);

    if (suspiciousCount >= maxSuspiciousCount) {
      await _autoSubmitExam();
    }
  }
}
```

---

## Common Tasks and Workflows

### Task 1: Adding a New Screen

1. Create screen file in appropriate `lib/screens/{role}/` directory
2. Build UI widgets following design system
3. Implement business logic in service layer if needed
4. Add route to `lib/app_router.dart`
5. Add role-based protection if needed

**Example**:
```dart
// lib/screens/student/new_screen.dart
class NewScreen extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: Text('New Screen')),
      body: Center(child: Text('Content here')),
    );
  }
}

// lib/app_router.dart
GoRoute(
  path: '/student/new-screen',
  builder: (context, state) => const NewScreen(),
),
```

### Task 2: Creating a New Service

1. Create service file in `lib/services/`
2. Implement static methods for business logic
3. Add proper error handling
4. Use Supabase client for database operations
5. Add debug logging for development

**Example**:
```dart
class MyService {
  static final _supabase = Supabase.instance.client;

  static Future<List<MyModel>> fetchItems() async {
    try {
      final response = await _supabase
        .from('my_table')
        .select()
        .order('created_at', ascending: false);

      return response;
    } catch (e) {
      debugPrint('Error fetching items: $e');
      throw Exception('Gagal memuat data');
    }
  }
}
```

### Task 3: Adding Push Notification ✨

**To add notifications for a new event**:

1. **Create Edge Function** (if needed):
   - Copy `on-exam-created/index.ts` as template
   - Modify notification logic for new event
   - Deploy function

2. **Trigger from Flutter**:
   ```dart
   // In your service after database operation
   EdgeFunctionService.notifyEventCreated(eventData);
   ```

3. **Add Edge Function Service method**:
   ```dart
   static Future<void> notifyEventCreated(Map<String, dynamic> eventData) async {
     try {
       await http.post(
         Uri.parse('$_functionUrl/your-event-name'),
         headers: {
           'Content-Type': 'application/json',
           'Authorization': 'Bearer ${_getAuthToken()}',
         },
         body: jsonEncode({'record': eventData}),
       );
     } catch (e) {
       debugPrint('❌ Error calling Edge Function: $e');
     }
   }
   ```

### Task 4: Adding Database Table

1. Create migration script in `supabase/migrations/`
2. Define table with proper constraints:
   ```sql
   CREATE TABLE new_table (
     id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
     name TEXT NOT NULL,
     created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
   );
   ```
3. Add RLS policies:
   ```sql
   ALTER TABLE new_table ENABLE ROW LEVEL SECURITY;
   CREATE POLICY "Users can view own data" ON new_table FOR SELECT USING (auth.uid() = user_id);
   ```
4. Add indexes for performance
5. Test in Supabase SQL Editor

### Task 5: Debugging Common Issues

#### Issue: Notifications Not Received
**Solutions**:
1. Check if app has notification permissions
2. Verify FCM token uploaded to database
3. Check device notification settings
4. Reinstall app to regenerate FCM token
5. Check Edge Function logs in Supabase dashboard
6. Verify OAuth2 JWT generation is working

#### Issue: Auth State Not Updating
**Solutions**:
1. Check auth state listener is properly set up
2. Verify Supabase credentials are correct
3. Check network connectivity
4. Look for authentication errors in logs

#### Issue: Build Errors
**Solutions**:
1. Run `flutter clean`
2. Run `flutter pub get`
3. Check for missing dependencies in `pubspec.yaml`
4. Verify Flutter version compatibility

#### Issue: RLS Policy Blocking Access
**Solutions**:
1. Check if user is authenticated
2. Verify user role in database
3. Test policy logic in Supabase SQL Editor
4. Check if foreign key relationships are correct

---

## Important Notes

### Security Context
This is a **skripsi (thesis) project** with specific characteristics:
- ✅ Private repository (limited access)
- ✅ Dummy/test data only
- ✅ Academic demonstration purpose
- ✅ Hardcoded credentials acceptable for this context
- ⚠️ NOT suitable for production without security improvements

### Before Production Deployment
- [ ] Remove hardcoded credentials
- [ ] Implement environment variables
- [ ] Use separate Supabase project
- [ ] Generate new API keys
- [ ] Configure proper RLS policies
- [ ] Implement monitoring and alerting
- [ ] Conduct security testing

### Key Principles to Follow
1. **Maintain Minimalist Design**: Keep UI clean and simple
2. **Preserve Blue Theme**: Use #0077B6 for primary actions
3. **Security First**: CBT features are critical
4. **Indonesian Language**: All user-facing text in Indonesian
5. **Error Handling**: Comprehensive error boundaries
6. **Null Safety**: Full null safety implementation
7. **Code Quality**: Follow lint rules and best practices

### Documentation Files
- `README.md` - Project overview and security notice (START HERE)
- `docs/AI Related/AI_CONTEXT.md` - Complete project context
- `docs/AI Related/TECH_STACK.md` - Technology stack details
- `docs/AI Related/tech_spec_cbts.md` - Technical specifications
- `docs/AI Related/CLAUDE.md` - This file
- `docs/firebase-push-notification-guide.md` - FCM implementation guide

---

## Superpowers Workflow — Folder Conventions

Setiap kali membuat fitur baru atau melakukan perubahan signifikan, ikuti konvensi folder berikut:

### Struktur Dokumen
```
docs/superpowers/
├── Blueprints/   ← Template/panduan reusable untuk halaman atau pola yang sudah terbukti
├── plans/        ← Implementation plan step-by-step (dibuat setelah spec diapprove)
└── specs/        ← Design spec formal (dibuat saat brainstorming, sebelum implementasi)
```

### Kapan Membuat Masing-masing

| Dokumen | Kapan dibuat | Tujuan |
|---|---|---|
| **Spec** (`specs/YYYY-MM-DD-<topic>-design.md`) | Saat brainstorming, sebelum implementasi | Mendokumentasikan desain, keputusan arsitektur, dan edge cases |
| **Plan** (`plans/YYYY-MM-DD-<feature>.md`) | Setelah spec diapprove | Langkah implementasi step-by-step dengan kode konkret |
| **Blueprint** (`Blueprints/<nama-pola>.md`) | Setelah fitur selesai diimplementasi | Template reusable untuk halaman/pola serupa di masa depan |

### Blueprint
Blueprint dibuat untuk mendokumentasikan **pola yang sudah terbukti bekerja** agar bisa dijadikan panduan saat membuat halaman baru yang serupa. Contoh: jika sudah membuat exam_edit_screen dengan pola Riverpod StateNotifier.family + section-based layout, blueprint-nya bisa dipakai sebagai template untuk screen baru di masa depan.

Format nama file blueprint: `<nama-pola-atau-screen-type>.md`
Contoh: `teacher-form-screen-pattern.md`, `student-list-screen-pattern.md`

---

## Last Updated

**Date**: 2026-03-31
**Version**: 1.11.0+alpha (pubspec) / 2.0 konseptual (dengan Firebase FCM)
**Status**: Production Ready (99% Complete)

### Recent Implementations (Feb 2026)
- ✅ **Firebase FCM Integration**: Complete push notification system
- ✅ **Supabase Edge Functions**: Deno-based serverless notification triggers
- ✅ **OAuth2 JWT Generation**: Firebase service account authentication
- ✅ **FCM Token Management**: Auto-upload with auth state synchronization
- ✅ **Dark Mode**: ThemeMode.system (Light/Dark otomatis)
- ✅ **Security Documentation**: Comprehensive security notice in README

### Recent Implementations (Mar 2026)
- ✅ **Screen Refactors**: Semua screen utama ke Feature Folder + Riverpod Notifier
  - Student: dashboard, exam, exam_list, exam_result
  - Teacher: dashboard, exams, exam_detail, exam_monitor
  - ExamScreen: ConsumerStatefulWidget + 3 dialog (navigator, submit, keyboard shortcuts)
- ✅ **send-exam-reminders**: Edge Function baru untuk reminder ujian
- ✅ **Shared FCM Utility**: `_shared/fcm.ts` untuk Edge Functions
- ✅ **Exam Import**: Import soal dari file (file_picker + archive)
- ✅ **Admin Extended**: admin_exams_screen, admin_exam_edit_screen, admin_question_bank
- ✅ **New Providers**: admin_provider, notification_provider
- ✅ **New Widgets**: 7 reusable widgets (notification overlay, sidebar, responsive wrapper, dll)

---

*This file serves as the primary guidance document for Claude Code working on the CBT System. For more details, refer to other documentation files in the `docs/AI Related/` folder.*
