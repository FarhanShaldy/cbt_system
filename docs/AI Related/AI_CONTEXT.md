# CBT SYSTEM - AI CONTEXT FILE

## PROJECT CONTEXT & PURPOSE

### Academic Context
**Project Type**: Skripsi (Thesis) Project for Academic Institution
**Language**: Indonesian (Bahasa Indonesia)
**Purpose**: Computer-Based Test (CBT) system for educational assessment with role-based access control
**Repository Status**: Private repository - Access limited to thesis supervisors and campus staff
**Data Nature**: All data in database is dummy/test data for demonstration purposes

### Project Overview
This is a **minimalist blue-themed Flutter application** with Supabase backend, designed for educational institutions. The system supports three user roles (Students, Teachers, Administrators) with different interfaces and permissions for exam creation, administration, and taking.

**Target Platforms**:
- **Mobile (Android)**: Primary focus for students taking exams
- **Web**: Primary focus for teachers and administrators managing exams
- **Desktop**: Available but not optimized

**Design Philosophy**: Minimalist design with clean aesthetics, high legibility, and intuitive user experience

---

## SECURITY & DEPLOYMENT CONTEXT

### ⚠️ CRITICAL SECURITY NOTICE

**Current Implementation Status**: This is an **academic/thesis project** with the following characteristics:

#### Acceptable for Academic Context
- ✅ Private repository with limited access
- ✅ Dummy/test data only - no real user information
- ✅ Educational demonstration purpose
- ✅ Trusted stakeholders (supervisors, campus staff)
- ✅ Simplified setup for thesis evaluation

#### NOT Suitable for Production
- ❌ Hardcoded credentials in source code (`lib/services/auth_service.dart`)
- ❌ Service role key exposed in client-side code
- ❌ No environment variable configuration
- ❌ Firebase service account private key in Edge Functions

### Production Deployment Requirements

Before deploying to production, the following MUST be implemented:

1. **Environment Variables**: Never hardcode credentials
   ```dart
   // Use environment variables instead
   class AppConfig {
     static String get supabaseUrl =>
       const String.fromEnvironment('SUPABASE_URL');
     static String get supabaseAnonKey =>
       const String.fromEnvironment('SUPABASE_ANON_KEY');
   }
   ```

2. **Service Role Key Protection**: Service role key should only be used in server-side code (Edge Functions, cloud functions), never in client-side Flutter app

3. **Credential Rotation**: Generate new API keys for production environment

4. **Access Control**: Enable proper RLS policies, implement rate limiting, use JWT with expiration

5. **Security Audits**: Regular security reviews, implement monitoring and alerting

**Reference**: See README.md for comprehensive security notice and deployment checklist

---

## ARCHITECTURE & TECHNOLOGY STACK

### Frontend Stack
- **Framework**: Flutter 3.x with Dart SDK
- **State Management**: Riverpod 2.4.9 - Reactive state management
- **Navigation**: Go Router 12.1.3 - Declarative routing with role-based protection
- **Local Storage**: flutter_secure_storage 9.0.0 - Secure token storage
- **Theme**: Custom minimalist blue theme (#0077B6 primary, #FFB703 accent) — ✨ mendukung Light & Dark mode (ThemeMode.system)
- **Text Scaling**: Locked to 1.0 to maintain UI consistency
- **Localization**: `intl` package untuk format tanggal Bahasa Indonesia (`id`)

### Backend Stack
- **Backend-as-a-Service**: Supabase (PostgreSQL database)
- **Authentication**: Supabase Auth with role-based access control
- **Realtime**: Supabase Realtime for live exam monitoring
- **API**: Supabase REST API with PostgREST
- **Edge Functions**: Deno-based serverless functions for push notifications

### Push Notification System (Firebase FCM)
- **Service**: Firebase Cloud Messaging (HTTP v1 API)
- **Approach**: Direct token-based (not topics) for personalized notifications
- **Platform**: Android (primary), iOS possible but not implemented due to Apple Developer fee
- **Trigger**: Automatic notification when teachers create new exams
- **Token Management**: Auto-upload on sign-in, refresh handling, invalid token cleanup
- **Edge Functions**:
  - `on-exam-created/index.ts` — notifikasi saat ujian dibuat
  - `send-exam-reminders/index.ts` — ✨ reminder terjadwal sebelum ujian dimulai
  - `_shared/fcm.ts` — ✨ shared FCM utility antar Edge Functions

### Key Dependencies
```yaml
dependencies:
  supabase_flutter: ^2.3.4      # Backend integration
  flutter_riverpod: ^2.4.9       # State management
  go_router: ^12.1.3             # Navigation
  flutter_secure_storage: ^9.0.0 # Secure storage
  table_calendar: ^3.0.9         # Calendar components
  data_table_2: ^2.5.8           # Enhanced data tables
  intl: ^0.19.0                  # ✨ Indonesian date formatting
  firebase_core: ^3.0.0          # Firebase core
  firebase_messaging: ^15.0.0    # FCM push notifications
  flutter_local_notifications: ^17.0.0  # Local notifications
  http: ^1.2.0                   # HTTP client
  file_picker: ^8.0.0+1          # ✨ File picker for exam import
  archive: ^3.4.10               # ✨ Archive/zip handling for import
```

---

## USER ROLES & ACCESS CONTROL

### 1. Students (Mobile-focused)
**Primary Platform**: Android mobile app

**Features**:
- Dashboard with quick stats and available exams
- Course/subject grid view with exam listings
- Exam list filtered by availability
- Exam taking interface with:
  - Real-time timer with color-coded warnings (green → orange → red)
  - Question navigation grid
  - Answer selection and modification
  - CBT security monitoring (app lifecycle detection)
- Results viewing with:
  - Score display and percentage
  - Answer review
  - Performance analytics
- Profile management

**Security Restrictions**:
- Can only view exams for their enrolled classes
- CBT security logs suspicious activity (app backgrounding)
- Cannot modify or delete exam data
- Read-only access to results

### 2. Teachers (Web-focused)
**Primary Platform**: Web browser

**Features**:
- Dashboard with exam statistics:
  - Total exams created
  - Active exams
  - Upcoming exams
  - Student completion rates
- Exam creation and management:
  - Create new exams with questions
  - Schedule exam start/end times
  - Assign to classes
  - Manage question bank
- Real-time exam monitoring:
  - View active exam sessions
  - Monitor student progress
  - Detect suspicious activity
- Student results and analytics:
  - View student scores
  - Export results
  - Performance analysis
- Profile management

**Permissions**:
- Can create exams for their assigned classes
- Can view results for their students
- Can monitor active exam sessions
- Cannot manage users or system settings

### 3. Administrators (Web-focused)
**Primary Platform**: Web browser

**Features**:
- Complete system dashboard:
  - Total users, exams, sessions
  - System-wide statistics
  - Recent activities
- User management:
  - Create users (students, teachers, admins)
  - Assign roles and permissions
  - View user profiles
  - Manage user status
- Class management:
  - Create/edit/delete classes
  - Assign students to classes
  - Assign teachers to classes
- Subject and exam type management
- Settings configuration:
  - System settings
  - View audit logs
  - Database management
- Profile management

**Permissions**:
- Full system access
- Can manage all users, classes, subjects
- Can view all exam results and sessions
- Can modify system settings

---

## PROJECT STRUCTURE

### Directory Layout
```
lib/
├── main.dart                    # App entry point, Firebase/Supabase init + intl init
├── app_router.dart              # Go Router configuration with role-based routing
├── providers/
│   ├── auth_provider.dart       # Riverpod authentication state provider
│   ├── admin_provider.dart      # ✨ Admin state management
│   └── notification_provider.dart # ✨ Notification state management
├── services/
│   ├── auth_service.dart        # Supabase authentication, user management
│   ├── exam_service.dart        # Exam CRUD, teacher operations
│   ├── admin_service.dart       # Admin operations, system activities
│   ├── fcm_service.dart         # FCM initialization, token management
│   └── edge_function_service.dart # Edge Function HTTP client
├── screens/
│   ├── splash_screen.dart       # ✨ Splash screen (initial route)
│   ├── auth/
│   │   ├── login_screen.dart
│   │   └── register_screen.dart
│   ├── student/
│   │   ├── student_course_screen.dart
│   │   ├── student_subject_detail_screen.dart
│   │   ├── student_results_screen.dart
│   │   ├── student_result_detail_screen.dart
│   │   ├── student_answer_review.dart
│   │   ├── dashboard/                        # ✨ Feature folder
│   │   │   ├── dashboard_screen.dart
│   │   │   ├── dashboard_notifier.dart
│   │   │   └── sections/
│   │   │       ├── welcome_section.dart
│   │   │       ├── quick_stats_section.dart
│   │   │       ├── bottom_nav_section.dart
│   │   │       ├── available_exams/
│   │   │       │   ├── available_exams_section.dart
│   │   │       │   └── exam_card.dart
│   │   │       └── recent_results/
│   │   │           ├── recent_results_section.dart
│   │   │           └── result_card.dart
│   │   ├── exam/                             # ✨ Feature folder (pindah dari root)
│   │   │   ├── exam_screen.dart              # Exam taking with CBT security
│   │   │   └── exam_notifier.dart
│   │   ├── exam_list/                        # ✨ Feature folder
│   │   │   ├── exam_list_screen.dart
│   │   │   ├── exam_list_notifier.dart
│   │   │   └── sections/
│   │   │       ├── exam_list_section.dart
│   │   │       ├── exam_card.dart
│   │   │       ├── bottom_nav_section.dart
│   │   │       └── search_filter/
│   │   │           ├── search_filter_section.dart
│   │   │           ├── subject_filter_dialog.dart
│   │   │           └── exam_type_filter_dialog.dart
│   │   └── exam_result/                      # ✨ Feature folder
│   │       ├── exam_result_screen.dart
│   │       ├── exam_result_notifier.dart
│   │       └── sections/
│   │           ├── score_card_section.dart
│   │           └── stats_section.dart
│   ├── teacher/
│   │   ├── results_screen.dart
│   │   ├── question_bank_screen.dart
│   │   ├── exam_import_screen.dart           # ✨ Import exam dari file
│   │   ├── dashboard/                        # ✨ Feature folder
│   │   │   ├── dashboard_screen.dart
│   │   │   ├── dashboard_notifier.dart
│   │   │   └── sections/
│   │   │       ├── welcome_section.dart
│   │   │       ├── statistics_section.dart
│   │   │       ├── quick_actions_section.dart
│   │   │       ├── recent_activities_section.dart
│   │   │       └── bottom_nav_section.dart
│   │   ├── exams/                            # ✨ Feature folder (ganti exam_list_screen)
│   │   │   ├── exams_screen.dart
│   │   │   ├── exams_notifier.dart
│   │   │   └── sections/
│   │   │       ├── exam_list_section.dart
│   │   │       ├── exam_card.dart
│   │   │       ├── bottom_nav_section.dart
│   │   │       └── search_filter/
│   │   │           ├── search_filter_section.dart
│   │   │           ├── class_filter_dialog.dart
│   │   │           ├── subject_filter_dialog.dart
│   │   │           ├── exam_type_filter_dialog.dart
│   │   │           └── status_filter_dialog.dart
│   │   ├── exam_creation/                    # Feature folder + Riverpod
│   │   │   ├── exam_creation_screen.dart
│   │   │   ├── exam_creation_notifier.dart
│   │   │   └── sections/
│   │   │       ├── basic_info_section.dart
│   │   │       ├── config_section.dart
│   │   │       ├── schedule_section.dart
│   │   │       ├── settings_section.dart
│   │   │       ├── status_indicator_section.dart
│   │   │       ├── file_upload_section.dart  # ✨ Upload soal dari file
│   │   │       └── questions/
│   │   │           ├── question_section.dart
│   │   │           ├── mc_question_dialog.dart
│   │   │           └── essay_question_dialog.dart
│   │   ├── exam_edit/                        # Feature folder + Riverpod
│   │   │   ├── exam_edit_screen.dart
│   │   │   ├── exam_edit_notifier.dart
│   │   │   └── sections/
│   │   │       ├── basic_info_section.dart
│   │   │       ├── config_section.dart
│   │   │       ├── schedule_section.dart
│   │   │       ├── settings_section.dart
│   │   │       ├── status_indicator_section.dart
│   │   │       └── questions/
│   │   │           ├── question_section.dart
│   │   │           ├── mc_question_dialog.dart
│   │   │           └── essay_question_dialog.dart
│   │   ├── exam_detail/                      # ✨ Feature folder
│   │   │   ├── exam_detail_screen.dart
│   │   │   ├── exam_detail_notifier.dart
│   │   │   └── sections/
│   │   │       ├── exam_info_section.dart
│   │   │       ├── questions_section.dart
│   │   │       └── sessions_section.dart
│   │   └── exam_monitor/                     # ✨ Feature folder
│   │       ├── exam_monitor_screen.dart
│   │       ├── exam_monitor_notifier.dart
│   │       └── sections/
│   │           ├── exam_header_section.dart
│   │           ├── active_sessions_section.dart
│   │           ├── all_sessions_section.dart
│   │           ├── completed_sessions_section.dart
│   │           ├── empty_state_widget.dart
│   │           └── session_cards/
│   │               ├── active_session_card.dart
│   │               ├── completed_session_card.dart
│   │               └── end_session_dialog.dart
│   ├── admin/
│   │   ├── admin_dashboard_screen.dart
│   │   ├── admin_exams_screen.dart           # ✨ Manajemen ujian oleh admin
│   │   ├── admin_exam_edit_screen.dart       # ✨ Edit ujian oleh admin
│   │   ├── admin_question_bank.dart          # ✨ Bank soal oleh admin
│   │   ├── exam_detail_screen.dart
│   │   ├── user_management_screen.dart
│   │   ├── user_detail_screen.dart
│   │   ├── class_management_screen.dart
│   │   ├── class_detail_screen.dart
│   │   └── admin_screens.dart               # ✨ Barrel export admin screens
│   └── profile/
│       └── profile_screen.dart
├── theme/
│   └── app_theme.dart           # Minimalist blue theme (Light + Dark mode)
└── widgets/
    ├── app_notification.dart           # ✨ Notifikasi widget
    ├── app_notification_overlay.dart   # ✨ Overlay notifikasi
    ├── app_sidebar.dart                # ✨ Sidebar/navigation
    ├── loading_widget.dart             # ✨ Loading spinner
    ├── responsive_layout_wrapper.dart  # ✨ Responsive layout
    ├── admin_bottom_navigation.dart    # ✨ Admin bottom nav
    └── error_widget.dart               # ✨ Error display

supabase/
├── migrations/
│   ├── 20250201_add_fcm_tokens_table.sql
│   └── [future migrations]
└── functions/
    ├── deno.json                          # Konfigurasi Deno
    ├── _shared/
    │   └── fcm.ts                         # ✨ Shared FCM utility
    ├── on-exam-created/
    │   ├── index.ts                       # Trigger notifikasi saat ujian dibuat
    │   └── deploy-ready.ts
    └── send-exam-reminders/               # ✨ Edge Function baru
        └── index.ts                       # Kirim reminder ujian ke siswa

docs/
├── AI Related/
│   ├── AI_CONTEXT.md            # This file
│   ├── CLAUDE.md                # Development guidance
│   ├── TECH_STACK.md            # Technology stack details
│   └── tech_spec_cbts.md        # Technical specifications
├── superpowers/
│   ├── specs/                   # Design specs (pre-implementation)
│   ├── plans/                   # Implementation plans (step-by-step)
│   └── Blueprints/              # Reusable patterns (post-implementation)
├── Fitur/                       # Dokumentasi fitur per role
├── Guide/                       # Panduan implementasi
├── sql/                         # SQL scripts & migrations
└── [other documentation]
```

---

## DATABASE ARCHITECTURE (Supabase)

### Database Tables

#### Core Tables
- **users** - User authentication and profile data
  - id (UUID, primary key)
  - email (unique)
  - full_name
  - role ('Student', 'Teacher', 'Admin')
  - phone
  - created_at, updated_at

- **user_fcm_tokens** - FCM push notification tokens
  - user_id (references users.id)
  - fcm_token (unique)
  - device_info
  - updated_at
  - RLS: Users can only manage their own tokens

#### System Configuration
- **subjects** - Academic subjects/courses
- **classes** - Student classes/groups
- **exam_types** - Types of exams (midterm, final, quiz, etc.)
- **settings** - Application-wide configuration

#### Exam Management
- **exams** - Exam scheduling and configuration
  - id, title, description
  - subject_id, class_id, exam_type_id
  - start_time, end_time
  - created_by (references users.id)
  - status ('Active', 'Inactive', 'Completed')
  - created_at, updated_at

- **questions** - Exam questions
  - id, exam_id
  - question_number
  - question_text
  - question_type ('MultipleChoice', 'Essay', etc.)
  - points
  - created_at

- **options** - Multiple choice options
  - id, question_id
  - option_text
  - is_correct (boolean)
  - created_at

#### Student Exam Data
- **student_exam_sessions** - Exam session tracking
  - id, student_id, exam_id
  - start_time, end_time
  - status ('In Progress', 'Completed', 'Flagged')
  - is_flagged (boolean - suspicious activity)
  - created_at

- **student_answers** - Student answer tracking
  - id, student_id, exam_id, question_id
  - selected_option_id
  - answer_time
  - UNIQUE constraint on (student_id, exam_id, question_id)

- **student_results** - Computed exam results
  - id, student_id, exam_id
  - score, total_questions, correct_answers
  - percentage (decimal)
  - completion_time
  - created_at
  - UNIQUE constraint on (student_id, exam_id)

#### Teacher & Student Assignments
- **teacher_courses** - Teacher-class assignments
  - id, teacher_id, class_id, subject_id
  - assigned_at

- **students** - Student-class enrollments
  - id, user_id (references users.id)
  - class_id
  - enrolled_at

#### Audit & Security
- **audit_log** - Action tracking for security
  - id, user_id, action
  - table_name, record_id
  - old_values, new_values (jsonb)
  - ip_address, user_agent
  - created_at

### Row Level Security (RLS) Policies

All tables have RLS enabled with policies:
- **Users**: Can view/update own profile
- **Exams**: Students can only see exams for their class; teachers can see exams for their assigned classes
- **Student Data**: Students can only access their own answers, sessions, and results
- **Admin**: Full access to all data via service role

### Database Triggers
- **User Profile Creation**: Automatically creates user profile when Supabase Auth user signs up
- **Timestamp Updates**: Automatically updates updated_at timestamp on row modification
- **Result Calculation**: Can trigger automatic result calculation after exam completion

---

## PUSH NOTIFICATION SYSTEM (FCM)

### Architecture Overview

The push notification system uses **Firebase Cloud Messaging (HTTP v1 API)** with **Supabase Edge Functions** as the backend orchestrator.

### Flow Diagram
```
1. Teacher creates exam → Flutter app
                        ↓
2. Exam inserted to database → Supabase PostgreSQL
                        ↓
3. Edge Function triggered → exam_service.dart calls EdgeFunctionService
                        ↓
4. Edge Function queries students → by class_id
                        ↓
5. Fetch FCM tokens → user_fcm_tokens table
                        ↓
6. Generate OAuth2 JWT → Firebase service account private key
                        ↓
7. Call FCM API → Send notifications to all student devices
                        ↓
8. Students receive notification → Android device shows notification
```

### Key Components

#### 1. Flutter Side (lib/services/)

**fcm_service.dart**:
- Initializes Firebase Messaging on app startup
- Requests notification permissions
- Gets FCM token from Firebase
- Uploads token to Supabase user_fcm_tokens table
- Sets up auth state listener to upload token when user signs in
- Handles token refresh automatically
- Displays foreground notifications using flutter_local_notifications
- Registers background message handler

**Critical Implementation Details**:
```dart
// Auth state listener - KEY FIX for timing issue
Supabase.instance.client.auth.onAuthStateChange.listen((data) {
  if (data.event == AuthChangeEvent.signedIn) {
    // Upload token AFTER user successfully signs in
    FirebaseMessaging.instance.getToken().then((token) {
      if (token != null) {
        _uploadTokenToDatabase(token);
      }
    });
  }
});
```

**edge_function_service.dart**:
- HTTP client for calling Supabase Edge Functions
- Handles authorization headers
- Error handling to prevent exam creation failure if notification fails

**exam_service.dart**:
- Modified to call EdgeFunctionService.notifyExamCreated() after successful exam insertion
- Graceful degradation: exam creation succeeds even if notification fails

#### 2. Supabase Side (supabase/functions/on-exam-created/)

**index.ts** - Edge Function (Deno):
- Receives exam data from Flutter app via HTTP POST
- Queries students by class_id
- Fetches FCM tokens for all students in the class
- Generates OAuth2 access token using Firebase service account private key
- Sends FCM notifications to each student device
- Handles CORS for web access
- Timezone conversion: UTC +7 hours for WIB (Indonesia)

**Key Technical Challenges Solved**:

1. **CryptoKey Import Error**:
   - Problem: TypeError using PEM string with jose library
   - Solution: Manual PEM to CryptoKey conversion using Deno's native Web Crypto API
   ```typescript
   async function importKey(key: string): Promise<CryptoKey> {
     // Remove PEM headers, decode base64, create Uint8Array
     return await crypto.subtle.importKey(
       'pkcs8',
       binaryDer.buffer,
       { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' },
       false,
       ['sign']
     );
   }
   ```

2. **Request Body Empty Error**:
   - Problem: CORS preflight OPTIONS request has no body
   - Solution: Added CORS headers and OPTIONS handler
   ```typescript
   if (req.method === 'OPTIONS') {
     return new Response('ok', { headers: corsHeaders });
   }
   ```

3. **Timezone Issue**:
   - Problem: Notification time showing -7 hours from expected
   - Solution: Add +7 hours before displaying for WIB timezone
   ```typescript
   const examDate = new Date(startTime);
   examDate.setHours(examDate.getHours() + 7);
   const notificationBody = `${title} telah dijadwalkan. Mulai: ${examDate.toLocaleString('id-ID')}`;
   ```

4. **Auth Timing Issue**:
   - Problem: FCM initializes before Supabase auth state, token not uploaded
   - Solution: Added auth state change listener to upload token AFTER sign-in

### OAuth2 JWT Generation Flow

1. **Import Service Account Private Key** (PEM format) → CryptoKey
2. **Create JWT** with claims:
   - iss: Firebase client email
   - scope: https://www.googleapis.com/auth/firebase.messaging
   - aud: https://oauth2.googleapis.com/token
   - exp: Current time + 3600 seconds
   - iat: Current time
3. **Sign JWT** with private key using RS256
4. **Exchange JWT for Access Token** via OAuth2 endpoint
5. **Use Access Token** to call FCM API (valid for 1 hour)

### Notification Payload Structure
```typescript
{
  message: {
    token: "device_fcm_token",
    notification: {
      title: "Ujian Baru Dibuat",
      body: "Matematika telah dijadwalkan. Mulai: 1/2/2026, 08:00:00"
    },
    data: {
      type: "exam_created",
      exam_id: "uuid",
      class_id: "uuid"
    },
    android: {
      priority: "high",
      notification: {
        channel_id: "cbt_exam_channel",
        sound: "default"
      }
    }
  }
}
```

### FCM Token Lifecycle

1. **Initial Token Generation**: App requests permission, Firebase generates token
2. **Token Upload**: Token uploaded to user_fcm_tokens table when user signs in
3. **Token Refresh**: Firebase may refresh token, listener auto-uploads new token
4. **Token Invalidation**: If token becomes invalid (UNREGISTERED error), device needs to regenerate by opening app

### Error Handling

- **Graceful Degradation**: Exam creation succeeds even if notification fails
- **Invalid Token Handling**: UNREGISTERED errors logged, don't block other notifications
- **Network Errors**: Caught and logged, don't crash the app
- **Empty Results**: Students found but no FCM tokens → return success (no one to notify)

---

## SECURITY IMPLEMENTATION

### CBT (Computer-Based Test) Security

#### App Lifecycle Monitoring
Implemented in `lib/screens/student/exam_screen.dart`:
```dart
// Detects when app is minimized or backgrounded
WidgetsBinding.instance.didChangeAppLifecycleState.listen((state) {
  if (state != AppLifecycleState.resumed) {
    // Log suspicious activity
    _logSuspiciousActivity('App backgrounded during exam');
  }
});
```

#### Suspicious Activity Detection
- Logs when app is minimized/backgrounded
- Detects navigation away from exam interface
- Records timestamps of suspicious events
- Teachers can view flagged sessions in monitoring dashboard

#### Time Enforcement
- Strict timer controls with automatic submission
- Timer color-coded warnings:
  - Green: > 10 minutes remaining
  - Orange: 5-10 minutes remaining
  - Red: < 5 minutes remaining
- Auto-submit when timer reaches zero

#### Session Isolation
- Each exam session tracked independently
- Start and end timestamps recorded
- Session status: 'In Progress', 'Completed', 'Flagged'
- Teachers can monitor active sessions in real-time

### Authentication Security

#### Real-time Auth State
```dart
Supabase.instance.client.auth.onAuthStateChange.listen((data) {
  // Immediate session state updates
  // Redirect to login on session expiry
});
```

#### Secure Token Storage
```dart
// Uses flutter_secure_storage for persistent auth tokens
final storage = FlutterSecureStorage();
await storage.write(key: 'supabase_session', value: sessionToken);
```

#### Role-based Route Protection
```dart
// GoRouter redirect logic
redirect: (context, state) {
  final user = authProvider.currentUser;
  if (user == null) return '/login';
  if (!state.path.contains(user.role.toLowerCase())) {
    return '/${user.role.toLowerCase()}/dashboard';
  }
  return null;
}
```

### Data Security

#### Row Level Security (RLS)
- Database-level access control based on user roles
- Students can only access their own data
- Teachers can only access their assigned classes
- Admins have full access via service role

#### Input Validation
- All forms include validation and sanitization
- Email format validation
- Password strength requirements
- Text input length limits

#### Error Boundaries
- Comprehensive error handling with try-catch blocks
- User-friendly error messages in Indonesian
- Console logging for debugging
- Graceful fallback for failed operations

---

## DESIGN SYSTEM

### Color Palette
- **Primary Blue**: #0077B6 - Headers, primary buttons, active states
- **Accent Yellow/Orange**: #FFB703 - CTA buttons, warnings, progress indicators
- **Background**: #F8F9FA / #FFFFFF - Main backgrounds, cards
- **Text/Icons**: #023047 - Body text, navigation labels
- **Success**: #4CAF50
- **Error**: #F44336
- **Warning**: #FF9800

### Typography
- **Font**: Roboto (Material Design default)
- **Spacing**: Consistent multiples of 8 pixels (8, 16, 24, 32, 48)
- **Border Radius**: 8.0px for cards and buttons
- **Elevation**: Minimal elevation (0-4px) for clean design

### Component Guidelines
- **Cards**: White background, subtle shadow, rounded corners
- **Buttons**: Primary blue for actions, accent for CTAs, outlined for secondary
- **Inputs**: Bordered with focus state color change
- **Navigation**: Bottom navigation for mobile, sidebar for web
- **Loading**: CircularProgressIndicator for primary, LinearIndicator for lists

### Responsive Design
- **Mobile**: Portrait-optimized, bottom navigation, compact cards
- **Web**: Landscape-optimized, sidebar navigation, data tables
- **Desktop**: Same as web but with max width constraints

---

## DEVELOPMENT WORKFLOW

### Flutter Commands
```bash
# Development
flutter run                    # Run in debug mode
flutter run -d chrome         # Run web version
flutter run -d windows        # Run Windows desktop
flutter run -d <device-id>    # Run on specific device

# Building
flutter build apk             # Build Android APK
flutter build web             # Build web version
flutter build windows         # Build Windows desktop

# Testing
flutter test                  # Run all tests
flutter test --coverage       # Run with coverage
flutter analyze               # Static analysis
flutter doctor                # Check environment

# Maintenance
flutter pub get              # Install dependencies
flutter clean                # Clean build cache
```

### Hot Reload Tips
- Press 'r' in terminal for hot reload (fast, preserves state)
- Press 'R' in terminal for hot restart (slower, resets state)
- Hot reload works for UI changes, not for logic changes
- Hot restart required for:
  - New dependencies
  - initState changes
  - Native code changes
  - Navigator changes

### Debugging
- Use `flutter debug` for debugging with breakpoints
- Use `flutter logs` to view device logs
- Use `print()` or `debugPrint()` for console logging
- Use DevTools for advanced debugging (memory, performance)

---

## ERROR HANDLING & LOCALIZATION

### Error Messages (Indonesian)

#### Authentication Errors
- "Email tidak boleh kosong" - Email cannot be empty
- "Password tidak boleh kosong" - Password cannot be empty
- "Email atau password salah" - Invalid email or password
- "Gagal masuk. Periksa koneksi internet Anda." - Login failed. Check internet connection.
- "Pendaftaran berhasil. Silakan masuk." - Registration successful. Please login.
- "Gagal mendaftar. Email mungkin sudah terdaftar." - Registration failed. Email may already exist.

#### Network Errors
- "Gagal terhubung ke server. Periksa koneksi internet." - Failed to connect to server. Check internet connection.
- "Terjadi kesalahan jaringan. Silakan coba lagi." - Network error occurred. Please try again.
- "Request timeout. Periksa koneksi internet Anda." - Request timeout. Check your internet connection.

#### Form Validation
- "Nama lengkap tidak boleh kosong" - Full name cannot be empty
- "Email tidak valid" - Invalid email format
- "Password harus minimal 6 karakter" - Password must be at least 6 characters
- "Password tidak cocok" - Passwords do not match

#### Exam Errors
- "Gagal membuat ujian. Silakan coba lagi." - Failed to create exam. Please try again.
- "Gagal memuat soal. Periksa koneksi internet." - Failed to load questions. Check internet connection.
- "Waktu ujian telah berakhir." - Exam time has expired.
- "Ujian belum tersedia." - Exam is not available yet.

### Error Handling Patterns

#### UI Error Display
```dart
try {
  await someAsyncOperation();
} catch (e) {
  if (!mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text('Gagal: $e')),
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

---

## TESTING GUIDELINES

### Test Structure (To Be Implemented)
```
test/
├── unit/                   # Unit tests for business logic
│   ├── services/
│   │   ├── auth_service_test.dart
│   │   ├── exam_service_test.dart
│   │   ├── fcm_service_test.dart
│   │   └── edge_function_service_test.dart
│   └── providers/
│       └── auth_provider_test.dart
├── widget/                 # Widget tests for UI components
│   ├── auth/
│   │   ├── login_screen_test.dart
│   │   └── register_screen_test.dart
│   ├── student/
│   │   ├── exam_screen_test.dart
│   │   └── dashboard_screen_test.dart
│   ├── teacher/
│   │   └── exam_create_screen_test.dart
│   └── admin/
│       └── user_management_screen_test.dart
└── integration/            # Integration tests for complete flows
    ├── auth_flow_test.dart
    ├── exam_creation_flow_test.dart
    ├── exam_taking_flow_test.dart
    └── notification_flow_test.dart
```

### Testing Guidelines
- Use `flutter_test` for unit and widget tests
- Mock Supabase services using `mockito` or `mocktail`
- Mock Firebase Messaging for FCM tests
- Test authentication state changes
- Test role-based routing
- Test CBT security features (app lifecycle)
- Include integration tests for critical flows
- Aim for >80% code coverage

---

## DEPLOYMENT

### Current Status: Academic/Skripsi Environment

#### Production Deployment Checklist
Before deploying to production:

- [ ] Remove hardcoded credentials from `lib/services/auth_service.dart`
- [ ] Implement environment variable configuration
- [ ] Use different Supabase project for production
- [ ] Generate new API keys (don't use development keys)
- [ ] Configure proper RLS policies (test thoroughly)
- [ ] Implement SSL/TLS for all communications
- [ ] Set up monitoring and alerting (Sentry, Firebase Crashlytics)
- [ ] Implement backup strategy (database backups, code repository)
- [ ] Conduct security testing (penetration testing)
- [ ] Enable two-factor authentication for admin accounts
- [ ] Review and update dependencies regularly
- [ ] Set up CI/CD pipeline (GitHub Actions, GitLab CI)
- [ ] Configure app signing keys for Play Store release

### Platform-Specific Deployment

#### Android (Google Play Store)
1. Generate signing key: `keytool -genkey`
2. Configure signing in `android/app/build.gradle`
3. Build release APK: `flutter build apk --release`
4. Or build App Bundle: `flutter build appbundle --release`
5. Create Play Store listing
6. Upload to Play Console
7. Complete app review process

#### Web (Firebase Hosting / Vercel / Netlify)
1. Build web version: `flutter build web`
2. Deploy to Firebase Hosting:
   ```bash
   firebase login
   firebase init hosting
   firebase deploy
   ```
3. Configure domain name
4. Enable SSL certificate

#### Desktop (Windows)
1. Build Windows executable: `flutter build windows`
2. Create installer using Inno Setup or similar
3. Sign executable (code signing certificate)
4. Distribute via website or Microsoft Store

---

## COMMON ISSUES & SOLUTIONS

### Build Issues

#### "flutter pub get" fails
**Solution**:
```bash
flutter clean
flutter pub get
```

#### Build fails on Windows
**Solution**:
- Ensure Visual Studio with C++ desktop development tools installed
- Run `flutter doctor -v` to diagnose issues
- Check Android SDK and Java installation

#### Hot reload not working
**Solution**:
- Try hot restart (press 'R')
- Check for syntax errors
- Some changes require full rebuild (initState, new dependencies)

### Runtime Issues

#### Authentication session expires
**Solution**: App should automatically redirect to login. If not, check auth state listener in main.dart.

#### Exam timer not accurate
**Solution**: Timer uses DateTime difference for accuracy, not just Tick. Check device time settings.

#### Notifications not received
**Solution**:
1. Check if app has notification permissions
2. Verify FCM token uploaded to database
3. Check device notification settings
4. Reinstall app to regenerate FCM token
5. Check Edge Function logs in Supabase dashboard

#### CBT security not detecting app backgrounding
**Solution**:
- Ensure WidgetsBindingObserver is mixed in
- Check if didChangeAppLifecycleState is registered
- Test on physical device (may not work on emulator)

### Database Issues

#### RLS policy blocking legitimate access
**Solution**:
- Check RLS policy logic in Supabase dashboard
- Use `SELECT * FROM auth.users()` to check current user context
- Temporarily disable RLS for testing (only in development)

#### Query returns empty results
**Solution**:
- Check if user has access to requested data (RLS)
- Verify foreign key relationships
- Check query filters and join conditions

---

## DOCUMENTATION FILES

### Key Documentation
- **README.md**: Project overview, security notice, quick start guide
- **docs/AI Related/AI_CONTEXT.md**: This file - comprehensive AI context
- **docs/AI Related/CLAUDE.md**: Additional context for Claude Code
- **docs/firebase-push-notification-guide.md**: Complete FCM implementation guide
- **CLAUDE.md**: Project-specific guidance for Claude Code

### SQL Scripts
- **supabase/migrations/20250201_add_fcm_tokens_table.sql**: FCM tokens table
- **supabase/migrations/**: Future database migrations
- **docs/supabase_setup.sql**: Complete database schema (legacy, moved to migrations)

---

## GIT & VERSION CONTROL

### Branching Strategy
- **master**: Main production branch
- **feature/***: Feature branches (e.g., feature/push-notifications)
- **fix/***: Bug fix branches (e.g., fix/timer-issue)
- **refactor/***: Refactoring branches

### Commit Message Convention
```
feat: Add new feature
fix: Fix bug
refactor: Refactor code
docs: Update documentation
test: Add or update tests
chore: Maintenance tasks

Examples:
feat: Implement FCM push notification system
fix: Correct timezone calculation in notifications
docs: Update AI_CONTEXT.md with project context
```

### Recent Major Commits
```
19555b3 feat: complete exam_edit screen refactor to Riverpod StateNotifier.family
9129155 feat: update app_router import to new exam_edit folder
ec98037 feat: add new TeacherExamEditScreen using Riverpod StateNotifier.family
cf84fc7 feat: add QuestionSection for exam edit
a83c43b feat: add EssayQuestionDialog for exam edit
31ca55c feat: add MCQuestionDialog for exam edit
e60ae14 Merge feat/flexible-question-parser into master
5861618 feat: update template dialog and docs for flexible parser format
12a82e1 feat: refactor _parseAnswersRaw — flexible headers with fallback
94c29ed feat: refactor _parseQuestionsRaw — flexible headers + auto-detect mode
```

---

## FUTURE ENHANCEMENTS

### Planned Features
- [ ] **iOS Support**: Add iOS push notifications (requires Apple Developer account)
- [ ] **Offline Mode**: Allow viewing downloaded exams offline
- [ ] **Exam Analytics**: Advanced analytics for teachers (time spent per question, difficult questions)
- [ ] **AI Question Generation**: Use AI to generate questions from text
- [ ] **Proctoring**: Webcam monitoring during exams (privacy concerns)
- [ ] **Accessibility**: Screen reader support, high contrast mode
- [ ] **Multi-language**: English and Indonesian language toggle
- [ ] **Dark Mode**: Complete dark theme implementation
- [ ] **Export Results**: PDF/Excel export for teachers
- [ ] **Question Bank**: Shared question bank across teachers
- [ ] **Exam Templates**: Pre-defined exam templates for quick creation
- [ ] **Practice Mode**: Students can take practice exams without time limit
- [ ] **Performance Improvements**: Optimize database queries, implement caching
- [ ] **Automated Testing**: Add unit, widget, and integration tests
- [ ] **CI/CD Pipeline**: GitHub Actions for automated testing and deployment

---

## CONTACT & SUPPORT

### For Questions About:
- **Supabase**: https://supabase.com/docs
- **Firebase FCM**: https://firebase.google.com/docs/cloud-messaging
- **Flutter**: https://flutter.dev/docs
- **Project-Specific Issues**: Open GitHub issue (if public) or contact thesis supervisor

### Useful Resources
- Supabase Edge Functions: https://supabase.com/docs/guides/functions
- Firebase Admin SDK: https://firebase.google.com/docs/admin/setup
- Deno Runtime: https://deno.land/manual
- Flutter Riverpod: https://riverpod.dev/
- Go Router: https://gorouter.dev/

---

## LAST UPDATED

**Date**: 2026-03-22
**Git Branch**: master
**Status**: Production-Ready (Academic/Skripsi Context)
**Completion**: ~99% complete

### Major Features Implemented:
- ✅ Complete authentication system with role-based access
- ✅ Full CRUD for exams, questions, users, classes, subjects
- ✅ CBT security features (app lifecycle monitoring)
- ✅ Real-time exam monitoring for teachers
- ✅ FCM push notification system (Android)
- ✅ Minimalist blue theme with responsive design
- ✅ Admin dashboard with system-wide statistics
- ✅ Comprehensive security documentation
- ✅ **Essay Question Feature**: Support for MultipleChoice, Essay, and Campuran (mixed) exams
- ✅ **Flexible Question Parser**: DOCX import with keyword-based section detection and auto-detect mode
- ✅ **ExamCreationScreen Refactor**: Feature Folder + Riverpod StateNotifier
- ✅ **ExamEditScreen Refactor**: Feature Folder + Riverpod StateNotifier.autoDispose.family

### Recent Implementations (Mar 2026):
- ✅ **ExamCreationScreen Refactor** (2026-03-21): File monolitik ±2.473 baris dipecah menjadi 11 file terstruktur menggunakan Riverpod `StateNotifierProvider.autoDispose<ExamCreationNotifier, ExamCreationState>`. Fitur baru: `hasUnsavedData` dirty flag, `PopScope` back gesture interception, file upload & parsing DOCX/TXT terintegrasi di `file_upload_section.dart`. Sections tidak membutuhkan `examId` (bukan family). Docs: `docs/Fitur/Teacher/exam_creation_refactor_design.md`.
- ✅ **ExamEditScreen Refactor** (2026-03-22): File monolitik ±1.719 baris dipecah menjadi 10 file terstruktur menggunakan Riverpod `StateNotifier.autoDispose.family<ExamEditNotifier, ExamEditState, String>`. Fitur baru: `hasUnsavedData` dirty flag, `PopScope` back gesture interception, sentinel pattern untuk nullable `copyWith`, bug fix `_updateQuestions` existingMaxNumber. Docs: `docs/Fitur/Teacher/exam_edit_refactor_design.md`.
- ✅ **Flexible Question Parser** (2026-03-22): Parser DOCX direfactor agar mendukung header fleksibel (keyword-based detection) dengan fallback posisional. Auto-detect mode untuk tipe soal.

### Bug Fixes (2026-02-19):
- ✅ **Edit Essay Question loads wrong data**: Fixed using `_mcQuestions[index]` and `_essayQuestions[index]` directly instead of combined `_questions` getter
- ✅ **question_number conflict**: Fixed by calculating `existingMaxNumber` from database before assigning new question_numbers
- ✅ **New question not showing in UI**: Fixed by using `this.setState()` instead of StatefulBuilder's `setState()`
- ✅ **Edit question changes not saved**: Fixed by deleting old options and re-inserting updated ones during UPDATE
- ✅ **JSON parsing error**: Fixed `calculate_keyword_match` function with safe JSON validation using `jsonb_valid()`

### Bug Fixes (2026-02-20):
- ✅ **Duplicate weight input in edit screen**: Removed duplicate weight input from Pengaturan section in both teacher and admin exam edit screens
- ✅ **mc_weight not loaded from database**: Added `mc_weight` to SELECT query in both exam edit screens so weight loads correctly when editing exams

### Bug Fixes (2026-03-22):
- ✅ **_updateQuestions existingMaxNumber**: Excludes IDs scheduled for deletion before computing max question number to avoid conflict on edit
- ✅ **DropdownButtonFormField deprecation**: Replaced all `value:` with `initialValue:` in config_section.dart (Flutter 3.33+)

### UI Enhancements (2026-02-19):
- ✅ **Separate MC and Essay sections**: Added in exam_detail_screen.dart with two container sections
- ✅ **Expandable/Collapsible sections**: Added AnimatedCrossFade for smooth expand/collapse animation

### UI Enhancements (2026-03-22):
- ✅ **question_section.dart UI/UX parity**: exam_edit QuestionSection kini identik dengan exam_creation — weight field inline di header, empty state dengan icon besar + ElevatedButton, item Card per soal, delete icon merah, tombol Tambah di bawah list.

### Technical Debt Resolved:
- ✅ **Auth Timing Issue**: Fixed FCM token upload timing with auth state listener
- ✅ **CORS Issues**: Added CORS headers for web access
- ✅ **CryptoKey Error**: Implemented proper RSA key handling for Deno
- ✅ **Timezone Display**: Fixed UTC to WIB conversion
- ✅ **Error Handling**: Graceful degradation for notification failures
- ✅ **Monolithic screens**: ExamCreationScreen dan ExamEditScreen telah direfactor ke Feature Folder

---

*This file serves as the primary context document for AI assistants working on the CBT System. Update this file when there are significant changes to architecture, features, security, or deployment.*

*For detailed code-specific guidance, refer to CLAUDE.md in the same directory.*
