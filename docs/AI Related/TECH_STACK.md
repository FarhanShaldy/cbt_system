# CBT SYSTEM - TECHNOLOGY STACK

**Project**: Computer-Based Test (CBT) System
**Last Updated**: 2026-02-01
**Status**: Production Ready (99% Complete)
**Project Type**: Skripsi (Thesis) - Academic Project

---

## TABLE OF CONTENTS

1. [Programming Language](#1-programming-language)
2. [Framework](#2-framework)
3. [Backend Services](#3-backend-services)
4. [Database Language](#4-database-language)
5. [Push Notification System](#5-push-notification-system)
6. [Core Libraries](#6-core-libraries)
7. [Development Tools](#7-development-tools)
8. [Data Flow Architecture](#8-data-flow-architecture)
9. [Why This Stack?](#9-why-this-stack)

---

## 1. PROGRAMMING LANGUAGE

### **Dart 3.x**

**Description**: Modern, client-optimized programming language for fast apps on any platform.

**Usage in CBT System**:
- Primary language for entire Flutter application
- Business logic implementation
- State management with Riverpod
- API integration and data handling
- Firebase integration for push notifications

**Key Features**:
- ✅ **Type Safety**: Full null safety support eliminates null reference errors
- ✅ **Compiled Performance**: Compiles to native ARM/x64 code and JavaScript
- ✅ **Modern Syntax**: OOP + Functional programming paradigms
- ✅ **Hot Reload**: Instant feedback during development
- ✅ **Async/Await**: Elegant asynchronous programming
- ✅ **Strong Typing**: Catch errors at compile time
- ✅ **Garbage Collection**: Automatic memory management
- ✅ **Sound Null Safety**: Compile-time null checks

**Why Dart for CBT?**
- Optimized for UI development (Flutter framework)
- Fast execution for exam timer and real-time features
- Excellent tooling support (Dart DevTools)
- Large ecosystem and community support
- Seamless Firebase integration

---

## 2. FRAMEWORK

### **Flutter 3.x**

**Description**: Google's UI toolkit for building natively compiled applications for mobile, web, and desktop from a single codebase.

**Version**: 3.x (stable)
**Developer**: Google

**Platform Support**:
- 📱 **Mobile**: Android, iOS - Primary for **Students** (Android implemented, iOS pending)
- 🌐 **Web**: HTML5 browsers - Primary for **Teachers & Admins**
- 💻 **Desktop**: Windows, macOS, Linux - Optional

**Usage in CBT System**:
- Cross-platform UI for all user roles
- Custom widgets for exam interface
- Navigation system with Go Router
- State management with Riverpod
- Responsive design for multiple screen sizes
- Firebase integration for push notifications

**Key Features**:
- ✅ **Single Codebase**: One codebase for mobile, web, and desktop
- ✅ **Rich Widget Library**: 50+ material design widgets
- ✅ **Hot Reload**: Sub-second reload times during development
- ✅ **Native Performance**: Compiled to native ARM/x64 machine code
- ✅ **Custom Rendering**: Skia graphics engine for pixel-perfect UI
- ✅ **Platform APIs**: Access to device features (notifications, storage, etc.)
- ✅ **Flexible Layout**: Responsive design with MediaQuery, LayoutBuilder

**Flutter Architecture in CBT**:
```
lib/
├── main.dart                 # App entry point (Firebase + Supabase init)
├── app_router.dart          # Navigation configuration
├── providers/               # State management (Riverpod)
├── services/                # Business logic layer
│   ├── auth_service.dart    # Supabase authentication
│   ├── exam_service.dart    # Exam operations
│   ├── admin_service.dart   # Admin operations
│   ├── fcm_service.dart     # Firebase push notifications
│   └── edge_function_service.dart # Edge Functions HTTP client
├── screens/                 # UI screens by role
│   ├── auth/               # Authentication screens
│   ├── student/            # Student screens (mobile-focused)
│   ├── teacher/            # Teacher screens (web-focused)
│   └── admin/              # Admin screens (web-focused)
├── widgets/                # Reusable components
└── theme/                  # App theming (minimalist blue)
```

**Why Flutter for CBT?**
- **Cross-platform efficiency**: Reach all users with one codebase
- **Performance**: Native performance for exam timer and real-time updates
- **Consistency**: Same UI/UX across all platforms
- **Development Speed**: Fast development with hot reload
- **Cost-effective**: Reduced development and maintenance costs
- **Firebase Integration**: Seamless push notification support

---

## 3. BACKEND SERVICES

### **Supabase** (Backend-as-a-Service)

**Description**: Open source Firebase alternative with PostgreSQL, Auth, Realtime, and Storage.

**URL**: https://supabase.com
**Version**: 2.x SDK
**Project URL**: https://ajwibhjevezggszfmbyj.supabase.co

**Core Components Used in CBT System**:

#### **a. Supabase PostgreSQL Database**

**Description**: Managed PostgreSQL database with auto-generated REST API.

**Features**:
- ✅ **Relational Database**: 14 interconnected tables
- ✅ **Row Level Security (RLS)**: Database-level access control
- ✅ **Auto-generated API**: PostgREST for instant REST API
- ✅ **Real-time Subscriptions**: PostgreSQL changes streamed to clients
- ✅ **Full SQL Support**: Complex queries, joins, aggregations
- ✅ **Database Functions**: Custom SQL functions for business logic
- ✅ **Triggers**: Auto-calculate results on exam completion
- ✅ **Views**: Pre-computed statistics and aggregations

**Tables in CBT**:
- `users` - User accounts with roles
- `user_fcm_tokens` - Firebase push notification tokens
- `subjects`, `classes`, `exam_types` - System configuration
- `exams` - Exam scheduling and configuration
- `questions`, `options` - Question bank
- `student_exam_sessions` - Exam session tracking
- `student_answers` - Student responses
- `student_results` - Computed exam results
- `teacher_courses` - Teacher-class assignments
- `students` - Student enrollments
- `settings` - App configuration
- `audit_log` - Action tracking

#### **b. Supabase Authentication**

**Description**: Enterprise-grade authentication system.

**Features**:
- ✅ **Email/Password Auth**: Primary authentication method
- ✅ **JWT Sessions**: Secure token-based sessions
- ✅ **Role-based Access**: Student, Teacher, Admin roles
- ✅ **OAuth Providers**: Google, GitHub, etc. (future-ready)
- ✅ **Session Management**: Auto-refresh tokens
- ✅ **Security**: Password hashing, rate limiting, brute-force protection

**Usage in CBT**:
```dart
// Login
final response = await supabase.auth.signInWithPassword(
  email: email,
  password: password,
);

// Get current user
final user = supabase.auth.currentUser;

// Listen to auth changes (CRITICAL for FCM token upload timing)
supabase.auth.onAuthStateChange.listen((data) {
  if (data.event == AuthChangeEvent.signedIn) {
    // Upload FCM token AFTER user successfully signs in
    FirebaseMessaging.instance.getToken().then((token) {
      if (token != null) {
        _uploadTokenToDatabase(token);
      }
    });
  }
});
```

#### **c. Supabase Realtime**

**Description**: Real-time data synchronization using PostgreSQL logical replication.

**Features**:
- ✅ **PostgreSQL Changes**: Listen to database changes
- ✅ **Broadcast**: Send messages between clients
- ✅ **Presence**: Track online users
- ✅ **Low Latency**: Sub-100ms updates

**Usage in CBT**:
- **Live Exam Monitoring**: Teachers see student progress in real-time
- **Activity Dashboard**: Real-time system activities
- **Session Updates**: Instant status changes

```dart
// Subscribe to exam sessions
final subscription = supabase
    .channel('exam_monitoring')
    .on('postgres_changes',
        event: EventType.all,
        schema: 'public',
        table: 'student_exam_sessions',
        filter: 'exam_id=eq.${examId}',
        callback: (payload) {
          // Handle real-time updates
        })
    .subscribe();
```

#### **d. Supabase Storage** (Future-ready)

**Description**: Secure file storage with CDN integration.

**Planned Usage**:
- Question images and diagrams
- Exam attachments and resources
- Student uploads (for essay questions)
- Profile pictures

#### **e. Supabase Edge Functions** ✨ NEW

**Description**: Serverless functions running on Deno runtime for custom business logic.

**Runtime**: Deno (TypeScript/JavaScript)
**Version**: Deno 1.x

**Current Implementation in CBT**:

**Function**: `on-exam-created`
**Location**: `supabase/functions/on-exam-created/index.ts`
**Purpose**: Send FCM push notifications to students when teacher creates new exam

**Key Features**:
- ✅ **Deno Runtime**: Secure TypeScript execution
- ✅ **CORS Support**: Cross-origin requests for web access
- ✅ **Environment Variables**: Secure credential management
- ✅ **Database Access**: Direct PostgreSQL access with service role
- ✅ **External APIs**: Firebase FCM HTTP v1 API integration

**Architecture**:
```typescript
// Edge Function Flow
1. Receive HTTP POST from Flutter app (exam data)
2. Query students by class_id from database
3. Fetch FCM tokens from user_fcm_tokens table
4. Generate OAuth2 JWT using Firebase service account
5. Exchange JWT for OAuth2 access token
6. Call Firebase FCM API for each student token
7. Return success/failure count
```

**Technical Implementation**:
```typescript
// OAuth2 JWT Generation for Firebase
async function getAccessToken(): Promise<string> {
  const scope = 'https://www.googleapis.com/auth/firebase.messaging';
  const { SignJWT } = await import('https://deno.land/x/jose@v4.14.4/index.ts');

  // Import RSA private key (PEM format)
  const privateKey = await importKey(FIREBASE_PRIVATE_KEY);

  // Create signed JWT
  const jwt = await new SignJWT({
    iss: FIREBASE_CLIENT_EMAIL,
    scope: scope,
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

// Send FCM notification
async function sendFCMNotification(token, title, body, data) {
  const accessToken = await getAccessToken();

  await fetch(
    `https://fcm.googleapis.com/v1/projects/${FIREBASE_PROJECT_ID}/messages:send`,
    {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Authorization': `Bearer ${accessToken}`,
      },
      body: JSON.stringify({
        message: {
          token: token,
          notification: { title, body },
          data: data,
          android: {
            priority: 'high',
            notification: {
              channel_id: 'cbt_exam_channel',
              sound: 'default',
            },
          },
        },
      }),
    }
  );
}
```

**Challenges Solved**:
1. **CryptoKey Import**: Manual PEM to CryptoKey conversion using Deno Web Crypto API
2. **CORS Handling**: Added CORS headers for web browser access
3. **Timezone Conversion**: UTC to WIB (+7 hours) for Indonesian timezone
4. **Auth Timing**: FCM token upload synchronized with Supabase auth state

---

## 4. DATABASE LANGUAGE

### **PostgreSQL** (via Supabase)

**Version**: PostgreSQL 14+ (managed by Supabase)
**Type**: Relational Database Management System (RDBMS)

**Description**: Powerful, open-source object-relational database system.

**Usage in CBT System**:
- Primary data persistence layer
- Business logic implementation (functions, triggers)
- Access control (Row Level Security)
- Data integrity enforcement

**Key Features Used**:

#### **a. Table Design**
```sql
-- Example: Exams table
CREATE TABLE exams (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  title TEXT NOT NULL,
  subject_id UUID REFERENCES subjects(id) ON DELETE CASCADE,
  class_id UUID REFERENCES classes(id) ON DELETE CASCADE,
  start_time TIMESTAMP WITH TIME ZONE NOT NULL,
  end_time TIMESTAMP WITH TIME ZONE NOT NULL,
  status TEXT CHECK (status IN ('Draft', 'Scheduled', 'Active', 'Inactive')),
  created_by UUID REFERENCES users(id),
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  CONSTRAINT valid_time_range CHECK (end_time > start_time)
);

-- Example: FCM tokens table (NEW)
CREATE TABLE user_fcm_tokens (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES users(id) ON DELETE CASCADE,
  fcm_token TEXT UNIQUE NOT NULL,
  device_info TEXT,
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(fcm_token)
);

-- RLS for FCM tokens
ALTER TABLE user_fcm_tokens ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can manage own FCM tokens"
ON user_fcm_tokens
FOR ALL
USING (auth.uid() = user_id)
WITH CHECK (auth.uid() = user_id);
```

#### **b. Row Level Security (RLS)**
```sql
-- Example: Students can only view their class exams
CREATE POLICY "Students can view class exams" ON exams
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM students
      WHERE user_id = auth.uid()
      AND class_id = exams.class_id
    )
  );
```

#### **c. Database Functions**
```sql
-- Calculate exam score
CREATE OR REPLACE FUNCTION calculate_exam_score(
  p_student_id UUID,
  p_exam_id UUID
) RETURNS TABLE (
  score INTEGER,
  percentage DECIMAL(5,2),
  passed BOOLEAN,
  grade TEXT
) AS $$
BEGIN
  -- Complex scoring logic
END;
$$ LANGUAGE plpgsql;
```

#### **d. Triggers**
```sql
-- Auto-calculate results on exam completion
CREATE TRIGGER trigger_auto_calculate_results
AFTER INSERT OR UPDATE ON student_exam_sessions
FOR EACH ROW
WHEN (NEW.status = 'Completed')
EXECUTE FUNCTION auto_calculate_results();
```

#### **e. Views**
```sql
-- Exam statistics view
CREATE VIEW exam_statistics AS
SELECT
  e.id, e.title,
  COUNT(q.id) AS total_questions,
  AVG(sr.percentage) AS average_score,
  MAX(sr.percentage) AS highest_score
FROM exams e
LEFT JOIN questions q ON e.id = q.exam_id
LEFT JOIN student_results sr ON e.id = sr.exam_id
GROUP BY e.id;
```

#### **f. Indexes**
```sql
-- Performance optimization
CREATE INDEX idx_exams_start_time ON exams(start_time);
CREATE INDEX idx_student_exam_sessions_student_id
  ON student_exam_sessions(student_id);
CREATE INDEX idx_student_results_exam_id
  ON student_results(exam_id);
CREATE INDEX idx_user_fcm_tokens_user_id
  ON user_fcm_tokens(user_id);
CREATE INDEX idx_user_fcm_tokens_token
  ON user_fcm_tokens(fcm_token);
```

**Advanced PostgreSQL Features Used**:
- ✅ **UUID**: Secure primary keys
- ✅ **JSONB**: Flexible data storage (audit_log)
- ✅ **TIMESTAMP WITH TIME ZONE**: Timezone-aware timestamps
- ✅ **INET**: IP address storage (audit_log)
- ✅ **CHECK Constraints**: Data validation
- ✅ **FOREIGN Keys**: Referential integrity
- ✅ **CASCADE Operations**: Automatic cleanup
- ✅ **Transactions**: ACID compliance
- ✅ **RLS (Row Level Security)**: Database-level access control

**Why PostgreSQL for CBT?**
- **Data Integrity**: ACID compliance ensures exam data consistency
- **Scalability**: Handles concurrent exam sessions efficiently
- **Complex Queries**: Powerful SQL for analytics and reporting
- **Security**: RLS provides database-level access control
- **Reliability**: Proven, battle-tested database system

---

## 5. PUSH NOTIFICATION SYSTEM

### **Firebase Cloud Messaging (FCM)**

**Description**: Cross-platform messaging solution for reliably delivering messages at no cost.

**Version**: HTTP v1 API
**Project ID**: cbt-system-a426d
**Platform**: Android (primary), iOS (future)

**Architecture Components**:

#### **a. Firebase Services**

**1. Firebase Core**
```dart
// Initialization in main.dart
await Firebase.initializeApp(
  options: DefaultFirebaseOptions.currentPlatform,
);
```

**2. Firebase Cloud Messaging (FCM)**
```dart
// lib/services/fcm_service.dart

// Get FCM token
String? token = await FirebaseMessaging.instance.getToken();

// Listen to token refresh
FirebaseMessaging.instance.onTokenRefresh.listen((newToken) {
  _uploadTokenToDatabase(newToken);
});

// Foreground message handler
FirebaseMessaging.onMessage.listen((RemoteMessage message) {
  // Show notification when app is in foreground
  _showLocalNotification(message);
});

// Background message handler (top-level function)
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  // Handle background messages
}
```

**3. Firebase Service Account**
- **Client Email**: firebase-adminsdk-fbsvc@cbt-system-a426d.iam.gserviceaccount.com
- **Private Key**: RSA private key (PEM format) for OAuth2 JWT generation
- **Use**: Generate OAuth2 access tokens for FCM API calls

#### **b. Flutter Dependencies**

```yaml
# pubspec.yaml
dependencies:
  firebase_core: ^3.0.0              # Firebase initialization
  firebase_messaging: ^15.0.0        # FCM push notifications
  flutter_local_notifications: ^17.0.0  # Local notifications (foreground)
  http: ^1.2.0                       # HTTP client for Edge Functions
```

**Implementation Details**:

**1. Permission Request**
```dart
// Request notification permission
NotificationSettings settings = await FirebaseMessaging.instance.requestPermission(
  alert: true,
  announcement: false,
  badge: true,
  carPlay: false,
  criticalAlert: false,
  provisional: false,
  sound: true,
);

if (settings.authorizationStatus == AuthorizationStatus.authorized) {
  // Permission granted
}
```

**2. Token Management**
```dart
// Upload FCM token to Supabase
static Future<void> _uploadTokenToDatabase(String token) async {
  final currentUser = AuthService.currentUser;
  if (currentUser != null) {
    await Supabase.instance.client
        .from('user_fcm_tokens')
        .upsert({
          'user_id': currentUser.id,
          'fcm_token': token,
          'device_info': 'Flutter App (Android)',
          'updated_at': DateTime.now().toIso8601String(),
        }, onConflict: 'fcm_token');
  }
}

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

**3. Local Notifications (Foreground)**
```dart
// Show notification when app is in foreground
static Future<void> _showLocalNotification(RemoteMessage message) async {
  const AndroidNotificationDetails androidPlatformChannelSpecifics =
      AndroidNotificationDetails(
    'cbt_exam_channel',
    'CBT Exam Notifications',
    importance: Importance.max,
    priority: Priority.high,
    showWhen: true,
  );

  const NotificationDetails platformChannelSpecifics =
      NotificationDetails(android: androidPlatformChannelSpecifics);

  await _flutterLocalNotificationsPlugin.show(
    message.notification.hashCode,
    message.notification?.title,
    message.notification?.body,
    platformChannelSpecifics,
    payload: jsonEncode(message.data),
  );
}
```

#### **c. Notification Flow**

```
┌─────────────────────────────────────────────────────────────┐
│                    TEACHER (Web)                             │
│              Creates New Exam                                │
└────────────────────────┬────────────────────────────────────┘
                         ↓
┌─────────────────────────────────────────────────────────────┐
│              Flutter App (Teacher)                          │
│         exam_service.dart                                    │
│    1. Insert exam to Supabase                                │
│    2. Call EdgeFunctionService.notifyExamCreated(examData)  │
└────────────────────────┬────────────────────────────────────┘
                         ↓
┌─────────────────────────────────────────────────────────────┐
│           Edge Function (Deno)                               │
│      supabase/functions/on-exam-created/index.ts            │
│    1. Receive exam data via HTTP POST                       │
│    2. Query students by class_id                            │
│    3. Fetch FCM tokens from user_fcm_tokens                 │
│    4. Generate OAuth2 JWT (Firebase service account)        │
│    5. Exchange JWT for access token                         │
│    6. Call FCM API for each student token                   │
└────────────────────────┬────────────────────────────────────┘
                         ↓
┌─────────────────────────────────────────────────────────────┐
│              Firebase FCM Server                             │
│         fcm.googleapis.com/v1/projects/...                  │
│    1. Validate OAuth2 access token                          │
│    2. Send push notifications to Android devices            │
└────────────────────────┬────────────────────────────────────┘
                         ↓
┌─────────────────────────────────────────────────────────────┐
│                 STUDENT (Android)                           │
│           Receives Notification                             │
│    1. System notification displayed                         │
│    2. Tapping notification opens app                        │
│    3. Optional: Navigate to exam detail                    │
└─────────────────────────────────────────────────────────────┘
```

#### **d. Notification Payload**

**Structure**:
```json
{
  "message": {
    "token": "device_fcm_token",
    "notification": {
      "title": "Ujian Baru Dibuat",
      "body": "Matematika telah dijadwalkan. Mulai: 1/2/2026, 08:00:00"
    },
    "data": {
      "type": "exam_created",
      "exam_id": "uuid",
      "class_id": "uuid"
    },
    "android": {
      "priority": "high",
      "notification": {
        "channel_id": "cbt_exam_channel",
        "sound": "default",
        "click_action": "FLUTTER_NOTIFICATION_CLICK"
      }
    }
  }
}
```

#### **e. OAuth2 JWT Generation**

**Flow**:
1. **Import Service Account Private Key** (PEM format) → CryptoKey
2. **Create JWT** with claims:
   - `iss`: Firebase client email
   - `scope`: https://www.googleapis.com/auth/firebase.messaging
   - `aud`: https://oauth2.googleapis.com/token
   - `exp`: Current time + 3600 seconds
   - `iat`: Current time
3. **Sign JWT** with private key using RS256 algorithm
4. **Exchange JWT** for OAuth2 access token via OAuth2 endpoint
5. **Use Access Token** to call FCM API (valid for 1 hour)

**Why FCM for CBT?**
- **Real-time Updates**: Instant exam notifications to students
- **Cross-platform**: Works on Android, iOS (future), Web (future)
- **Reliable Delivery**: Google's infrastructure ensures message delivery
- **Free Service**: No cost for push notifications
- **Rich Notifications**: Support for title, body, data payload
- **High Priority**: Can mark notifications as high priority for exams

---

## 6. CORE LIBRARIES

### **State Management**

#### **Riverpod 2.4.9**

**Description**: Reactive caching and data-binding framework for Flutter/Dart.

**Usage in CBT**:
- Authentication state management
- User session persistence
- Global application state
- Dependency injection

**Key Features**:
- ✅ **Compile-safe**: Catch errors at compile time
- ✅ **Testable**: Easy unit testing
- ✅ **No Boilerplate**: Minimal code required
- ✅ **Reactive**: Automatic UI updates on state changes

**Example**:
```dart
// Provider definition
final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier();
});

// Usage in widget
class LoginScreen extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    return ElevatedButton(
      onPressed: () => ref.read(authProvider.notifier).login(),
      child: Text('Login'),
    );
  }
}
```

**Why Riverpod?**
- Modern replacement for Provider
- Better performance with selective rebuilds
- Excellent for large-scale applications
- Strong typing and null safety

---

### **Navigation**

#### **Go Router 12.1.3**

**Description**: Declarative routing for Flutter.

**Usage in CBT**:
- Route definition and navigation
- Deep linking support
- Role-based route protection
- Redirect logic

**Key Features**:
- ✅ **Declarative**: Define routes as data
- ✅ **Type-safe**: Compile-time route checking
- ✅ **Deep Linking**: Handle URLs and app links
- ✅ **Route Guards**: Protect routes based on auth state

**Example**:
```dart
final router = GoRouter(
  routes: [
    GoRoute(
      path: '/',
      redirect: (state) {
        final isAuthenticated = /* check auth */;
        if (!isAuthenticated) return '/login';
        return null;
      },
      routes: [
        GoRoute(
          path: 'student',
          builder: (context, state) => StudentDashboardScreen(),
        ),
        GoRoute(
          path: 'teacher',
          builder: (context, state) => TeacherDashboardScreen(),
        ),
      ],
    ),
  ],
);
```

**Why Go Router?**
- Official recommendation from Flutter team
- Deep linking support out of the box
- Excellent for complex navigation flows
- Web-friendly navigation

---

### **Security**

#### **flutter_secure_storage 9.0.0**

**Description**: Secure key-value storage for Flutter.

**Usage in CBT**:
- Store auth tokens securely
- Persist user session data
- Save refresh tokens
- Cache sensitive user data

**Key Features**:
- ✅ **Platform-specific Encryption**:
  - iOS: Keychain Services
  - Android: Keystore (AES encryption)
  - Web: Encrypted localStorage (Web Crypto API)
  - Desktop: Encrypted file storage
- ✅ **Secure Storage**: Data encrypted at rest
- ✅ **Simple API**: Easy to use

**Example**:
```dart
final storage = FlutterSecureStorage();

// Store token
await storage.write(key: 'auth_token', value: token);

// Read token
final token = await storage.read(key: 'auth_token');

// Delete token
await storage.delete(key: 'auth_token');
```

**Why flutter_secure_storage?**
- Platform-standard security practices
- AES encryption for sensitive data
- Essential for CBT security requirements
- Prevents unauthorized access to exam data

---

### **UI Components**

#### **table_calendar 3.0.9**

**Description**: Highly customizable calendar widget for Flutter.

**Usage in CBT**:
- Exam schedule visualization
- Calendar-based navigation
- Event display for exam dates

**Key Features**:
- ✅ **Multiple Views**: Month, week, day
- ✅ **Customizable Events**: Show exam indicators
- ✅ **Gesture Control**: Swipe to navigate
- ✅ **Locale Support**: Indonesian language

**Example**:
```dart
TableCalendar(
  focusedDay: _focusedDay,
  firstDay: DateTime.utc(2020, 1, 1),
  lastDay: DateTime.utc(2030, 12, 31),
  eventLoader: (day) {
    return _getEventsForDay(day); // Exams on this day
  },
);
```

#### **data_table_2 2.5.8**

**Description**: Enhanced data table component for Flutter.

**Usage in CBT**:
- User management tables
- Student results display
- Exam lists with sorting/filtering
- Analytics dashboards

**Key Features**:
- ✅ **Sorting**: Sort by any column
- ✅ **Filtering**: Search and filter data
- ✅ **Pagination**: Handle large datasets
- ✅ **Fixed Columns**: Lock important columns
- ✅ **Responsive**: Adapt to screen size

**Example**:
```dart
DataTable2(
  columns: [
    DataColumn2(label: Text('Name'), size: ColumnSize.L),
    DataColumn2(label: Text('Email'), size: ColumnSize.L),
    DataColumn2(label: Text('Role'), fixedWidth: 100),
  ],
  rows: users.map((user) {
    return DataRow(cells: [
      DataCell(Text(user.fullName)),
      DataCell(Text(user.email)),
      DataCell(Text(user.role)),
    ]);
  }).toList(),
);
```

---

### **Database & Backend Integration**

#### **supabase_flutter 2.3.4**

**Description**: Official Supabase client for Flutter.

**Usage in CBT**:
- Authentication operations
- Database CRUD operations
- Real-time subscriptions
- File storage operations
- Function calls

**Key Features**:
- ✅ **Type-safe**: Strongly-typed API
- ✅ **Dart-native**: Idiomatic Dart API
- ✅ **Reactive**: Stream-based updates
- ✅ **Offline Support**: Local caching (future)

**Example**:
```dart
// Database query
final data = await supabase
    .from('exams')
    .select()
    .eq('class_id', classId)
    .order('start_time');

// Real-time subscription
supabase.channel('public:exams').on(
  RealtimeListenEventType.all,
  Filter('class_id', classId),
  (payload) {
    // Handle updates
  },
).subscribe();

// Authentication
final response = await supabase.auth.signInWithPassword(
  email: email,
  password: password,
);
```

#### **http 1.2.0** ✨ NEW

**Description**: Composable HTTP client library for Flutter/Dart.

**Usage in CBT**:
- Call Supabase Edge Functions
- HTTP POST requests for triggering notifications
- Error handling for network requests

**Key Features**:
- ✅ **Simple API**: Easy to use
- ✅ **Async/Await**: Native Dart async support
- ✅ **Error Handling**: Comprehensive error responses
- ✅ **JSON Support**: Built-in JSON encoding/decoding

**Example**:
```dart
// lib/services/edge_function_service.dart

final response = await http.post(
  Uri.parse('https://ajwibhjevezggszfmbyj.supabase.co/functions/v1/on-exam-created'),
  headers: {
    'Content-Type': 'application/json',
    'Authorization': 'Bearer $_authToken',
  },
  body: jsonEncode({
    'record': examData,
  }),
);

if (response.statusCode == 200) {
  print('📤 Edge Function called successfully');
} else {
  print('❌ Edge Function failed: ${response.statusCode}');
}
```

---

### **Push Notifications**

#### **firebase_core 3.0.0** ✨ NEW

**Description**: Core Firebase SDK for Flutter.

**Usage in CBT**:
- Initialize Firebase in main.dart
- Configure Firebase project
- Provide Firebase options for each platform

**Example**:
```dart
// main.dart
await Firebase.initializeApp(
  options: DefaultFirebaseOptions.currentPlatform,
);
```

#### **firebase_messaging 15.0.0** ✨ NEW

**Description**: FCM plugin for Flutter.

**Usage in CBT**:
- Get FCM token
- Handle incoming messages
- Request notification permissions
- Token refresh handling

**Key Features**:
- ✅ **Cross-platform**: Android, iOS, Web
- ✅ **Token Management**: Automatic token refresh
- ✅ **Message Handling**: Foreground and background
- ✅ **Permission Handling**: Request notification permissions

**Example**:
```dart
// Get token
String? token = await FirebaseMessaging.instance.getToken();

// Listen to messages
FirebaseMessaging.onMessage.listen((RemoteMessage message) {
  // Handle foreground message
});

// Background message handler
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  // Handle background message
}
```

#### **flutter_local_notifications 17.0.0** ✨ NEW

**Description**: Plugin for displaying local notifications.

**Usage in CBT**:
- Show notifications when app is in foreground
- Customize notification appearance
- Handle notification taps

**Key Features**:
- ✅ **Rich Notifications**: Support for images, buttons, etc.
- ✅ **Scheduled Notifications**: Schedule future notifications
- ✅ **Customizable**: Full control over notification appearance
- ✅ **Cross-platform**: Android, iOS

**Example**:
```dart
const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
  'cbt_exam_channel',
  'CBT Exam Notifications',
  importance: Importance.max,
  priority: Priority.high,
);

await _notificationsPlugin.show(
  0,
  'Notification Title',
  'Notification Body',
  NotificationDetails(android: androidDetails),
);
```

---

## 7. DEVELOPMENT TOOLS

### **Code Quality**

#### **flutter_lints 5.0.0**
- Official Flutter linting rules
- Enforce code quality standards
- Catch common errors early

#### **analysis_options.yaml**
```yaml
include: package:flutter_lints/flutter.yaml

linter:
  rules:
    - prefer_const_constructors
    - prefer_final_locals
    - avoid_print
    - prefer_single_quotes
    # ... more rules
```

### **Build Tools**

**Flutter Commands**:
```bash
# Development
flutter run                 # Run app in debug mode
flutter run -d chrome      # Run web version
flutter run -d windows     # Run desktop version
flutter run -d <device-id> # Run on specific device

# Building
flutter build apk          # Build Android APK
flutter build appbundle    # Build Android App Bundle (Play Store)
flutter build web          # Build web version
flutter build windows      # Build Windows executable

# Testing
flutter test               # Run all tests
flutter test --coverage    # Run tests with coverage
flutter analyze            # Static analysis
flutter doctor             # Check environment setup

# Maintenance
flutter pub get            # Install dependencies
flutter clean              # Clean build cache
```

### **Edge Function Deployment**

**Supabase CLI Commands**:
```bash
# Install Supabase CLI
npm install -g supabase

# Login to Supabase
supabase login

# Link to project
supabase link --project-ref ajwibhjevezggszfmbyj

# Deploy Edge Function
supabase functions deploy on-exam-created

# View Edge Function logs
supabase functions logs on-exam-created

# Invoke Edge Function for testing
supabase functions invoke on-exam-created --data '{"record": {...}}'
```

---

## 8. DATA FLOW ARCHITECTURE

### **Complete System Architecture**

```
┌────────────────────────────────────────────────────────────────────┐
│                         FLUTTER APP (Dart)                         │
│  ┌──────────────────────────────────────────────────────────┐     │
│  │              Riverpod State Management                   │     │
│  │  ┌─────────────┐  ┌─────────────┐  ┌─────────────────┐ │     │
│  │  │ Auth State  │  │ User Data   │  │  App State      │ │     │
│  │  └─────────────┘  └─────────────┘  └─────────────────┘ │     │
│  └──────────────────────────────────────────────────────────┘     │
│                              ↓                                     │
│  ┌──────────────────────────────────────────────────────────┐     │
│  │           Services Layer (Business Logic)                │     │
│  │  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐  │     │
│  │  │   Auth       │  │    Exam      │  │     FCM       │  │     │
│  │  │  Service     │  │  Service     │  │   Service     │  │     │
│  │  └──────────────┘  └──────────────┘  └──────────────┘  │     │
│  │  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐  │     │
│  │  │    Admin     │  │    Edge      │  │  Local        │  │     │
│  │  │  Service     │  │  Function    │  │  Notification │  │     │
│  │  │              │  │  Service     │  │               │  │     │
│  │  └──────────────┘  └──────────────┘  └──────────────┘  │     │
│  └──────────────────────────────────────────────────────────┘     │
│                              ↓                                     │
│  ┌──────────────────────────────────────────────────────────┐     │
│  │                 SDK & HTTP Clients                        │     │
│  │  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐  │     │
│  │  │  Supabase    │  │   Firebase   │  │  HTTP Client │  │     │
│  │  │  Flutter     │  │   Messaging  │  │              │  │     │
│  │  │  SDK         │  │              │  │              │  │     │
│  │  └──────────────┘  └──────────────┘  └──────────────┘  │     │
│  └──────────────────────────────────────────────────────────┘     │
└────────────────────────────────────────────────────────────────────┘
                                  ↓
┌────────────────────────────────────────────────────────────────────┐
│                         BACKEND SERVICES                           │
│  ┌────────────────────┐  ┌────────────────────┐                  │
│  │   Supabase Cloud   │  │   Firebase Cloud    │                  │
│  │  ┌──────────────┐  │  │  ┌──────────────┐  │                  │
│  │  │  Supabase    │  │  │  │   FCM API    │  │                  │
│  │  │  Auth        │  │  │  │  (HTTP v1)   │  │                  │
│  │  │  - JWT       │  │  │  │  - Push      │  │                  │
│  │  │  - Sessions  │  │  │  │  - OAuth2    │  │                  │
│  │  └──────────────┘  │  │  └──────────────┘  │                  │
│  │  ┌──────────────┐  │  │  ┌──────────────┐  │                  │
│  │  │ PostgreSQL   │  │  │  │  Service     │  │                  │
│  │  │  Database    │  │  │  │  Account     │  │                  │
│  │  │  - 14 Tables │  │  │  │  - RSA Keys  │  │                  │
│  │  │  - RLS       │  │  │  └──────────────┘  │                  │
│  │  │  - Functions │  │  └────────────────────┘                  │
│  │  │  - Triggers  │  │                                            │
│  │  └──────────────┘  │                                            │
│  │  ┌──────────────┐  │                                            │
│  │  │ Supabase     │  │                                            │
│  │  │ Realtime     │  │                                            │
│  │  │ - Live       │  │                                            │
│  │  │   Updates    │  │                                            │
│  │  └──────────────┘  │                                            │
│  │  ┌──────────────┐  │                                            │
│  │  │  Edge        │  │                                            │
│  │  │  Functions   │  │                                            │
│  │  │  - Deno      │  │                                            │
│  │  │  - FCM       │  │                                            │
│  │  │    Trigger   │  │                                            │
│  │  └──────────────┘  │                                            │
│  └────────────────────┘                                            │
└────────────────────────────────────────────────────────────────────┘
```

### **Data Flow Examples**

#### **Example 1: Student Login**
```
1. User enters email/password → Login Screen
2. AuthService.login() → Supabase Auth
3. Supabase validates credentials → Returns JWT token
4. Store JWT securely → flutter_secure_storage
5. Update Riverpod auth state → UI rebuilds
6. FCMService uploads token → Supabase user_fcm_tokens table
7. Navigate to dashboard → Go Router
```

#### **Example 2: Teacher Creates Exam (With Notification)**
```
1. Teacher fills exam form → Exam Create Screen
2. ExamService.createExam() → Supabase Database
3. Insert exam record → exams table
4. EdgeFunctionService.notifyExamCreated() → Supabase Edge Function
5. Edge Function (Deno) executes:
   a. Query students by class_id
   b. Fetch FCM tokens
   c. Generate OAuth2 JWT (Firebase)
   d. Call FCM API for each token
6. Firebase sends push notifications → Student Android devices
7. Students receive notification → System displays alert
```

#### **Example 3: Student Takes Exam**
```
1. Student selects exam → Exam List Screen
2. Fetch questions → Supabase (filtered by RLS)
3. Start exam session → Insert student_exam_sessions
4. Start timer → Timer widget
5. Student answers questions → Update local state
6. Submit exam → Insert student_answers
7. Trigger calculates result → Auto-insert student_results
8. Navigate to results → Results Screen
```

---

## 9. WHY THIS STACK?

### **Advantages for CBT System**

#### **1. Cross-Platform Efficiency**
- Single codebase for mobile + web
- Reduced development time by 50%+
- Consistent UI/UX across all platforms
- Easier maintenance and updates
- **Push notifications work across platforms**

#### **2. Performance**
- Native compiled code (Flutter)
- Database-level optimizations (PostgreSQL)
- Efficient state management (Riverpod)
- Minimal rebuilds and repaints
- **Real-time updates for exam monitoring**

#### **3. Security**
- Row Level Security (database-level)
- Secure token storage (flutter_secure_storage)
- Role-based access control (RLS + Auth)
- Audit logging for all actions
- **CBT security features (app lifecycle monitoring)**

#### **4. Real-time Capabilities**
- Live exam monitoring (Supabase Realtime)
- Instant activity updates
- Sub-second data synchronization
- WebSocket-based communication
- **Push notifications for immediate alerts**

#### **5. Push Notifications** ✨ NEW
- **Firebase FCM**: Reliable cross-platform messaging
- **Edge Functions**: Serverless notification trigger
- **OAuth2 JWT**: Secure Firebase authentication
- **Token Management**: Automatic upload and refresh
- **Graceful Degradation**: Notifications don't break core features

#### **6. Scalability**
- Supabase auto-scaling
- PostgreSQL horizontal scaling
- Efficient database queries
- Connection pooling
- **Firebase infrastructure for notifications**

#### **7. Developer Experience**
- Hot reload (Flutter)
- Type safety (Dart + Riverpod)
- Rich tooling (DevTools, VS Code)
- Large community support
- **Edge Functions for business logic**

#### **8. Cost-Effectiveness**
- Open-source technologies
- Supabase generous free tier
- **Firebase free tier for FCM (unlimited notifications)**
- No infrastructure management
- Reduced development costs

#### **9. Production-Ready**
- Battle-tested technologies
- Enterprise-grade security
- Proven scalability
- Active community support
- **Complete push notification system**

#### **10. Academic Context**
- Simple setup for thesis demonstration
- Private repository acceptable
- Hardcoded credentials allowed (with documentation)
- Dummy data only
- **Complete documentation for future developers**

---

## VERSION REQUIREMENTS

### **Minimum Versions**
- **Dart**: 3.0.0 or higher
- **Flutter**: 3.10.0 or higher
- **PostgreSQL**: 14+ (managed by Supabase)
- **Deno**: 1.x (for Edge Functions)
- **Firebase**: Latest (for FCM)

### **Dependencies Version**
```yaml
# pubspec.yaml
dependencies:
  flutter:
    sdk: flutter

  # Backend
  supabase_flutter: ^2.3.4

  # State Management
  flutter_riverpod: ^2.4.9

  # Navigation
  go_router: ^12.1.3

  # Security
  flutter_secure_storage: ^9.0.0

  # UI Components
  table_calendar: ^3.0.9
  data_table_2: ^2.5.8

  # Firebase & Push Notifications ✨ NEW
  firebase_core: ^3.0.0
  firebase_messaging: ^15.0.0
  flutter_local_notifications: ^17.0.0

  # HTTP Client ✨ NEW
  http: ^1.2.0

dev_dependencies:
  flutter_lints: ^5.0.0
  flutter_test:
    sdk: flutter
```

### **Platform-Specific Requirements**

#### **Android**
```gradle
// android/app/build.gradle
minSdkVersion 21
targetSdkVersion 34
compileSdkVersion 34

dependencies {
  implementation platform('com.google.firebase:firebase-bom:32.0.0')
  implementation 'com.google.firebase:firebase-messaging'
}
```

#### **Web**
- Modern browser with Web Crypto API support
- Firebase JavaScript SDK compatibility

#### **Edge Functions**
```typescript
// deno.json (if needed)
{
  "compilerOptions": {
    "allowJs": true,
    "lib": ["deno.window"]
  }
}
```

---

## LEARNING RESOURCES

### **Official Documentation**
- [Flutter Documentation](https://docs.flutter.dev)
- [Dart Language](https://dart.dev/guides)
- [Supabase Docs](https://supabase.com/docs)
- [Riverpod Documentation](https://riverpod.dev)
- [Go Router Docs](https://gorouter.dev)
- [Firebase Cloud Messaging](https://firebase.google.com/docs/cloud-messaging) ✨
- [Deno Runtime](https://deno.land/manual) ✨

### **Tutorials & Guides**
- [Flutter Fire (Firebase plugins)](https://firebase.flutter.dev)
- [Supabase Edge Functions](https://supabase.com/docs/guides/functions) ✨
- [Firebase Admin SDK](https://firebase.google.com/docs/admin/setup) ✨
- [OAuth2 for Firebase](https://firebase.google.com/docs/auth/admin/verify-id-tokens) ✨

### **Community**
- [Flutter Community](https://flutter.dev/community)
- [Supabase Discord](https://supabase.com/chat)
- [Firebase Community](https://firebase.google.com/community) ✨
- [Stack Overflow - Flutter](https://stackoverflow.com/questions/tagged/flutter)
- [Stack Overflow - Supabase](https://stackoverflow.com/questions/tagged/supabase)
- [Stack Overflow - Firebase](https://stackoverflow.com/questions/tagged/firebase) ✨

---

## FUTURE CONSIDERATIONS

### **Potential Additions**
- **iOS Support**: Add Firebase FCM for iOS (requires Apple Developer account - $99/year)
- **GraphQL**: For complex data fetching (PostgreSQL has graphql support)
- **Redis**: For advanced caching (if needed)
- **Microservices**: More Edge Functions for complex business logic
- **Email Notifications**: Use Edge Functions to send email notifications

### **Performance Monitoring**
- **Firebase Crashlytics**: Error tracking and crash reporting
- **Sentry**: Performance monitoring and error tracking
- **Firebase Analytics**: User behavior and engagement tracking
- **Custom Analytics**: Exam completion tracking and statistics

### **Enhanced Push Notifications**
- **Rich Notifications**: Add images and action buttons
- **Scheduled Notifications**: Remind students before exams
- **Topic-based Messaging**: Notify all students in a class without individual tokens
- **Web Push Notifications**: Extend to web platform

---

## MAINTENANCE & SUPPORT

### **Document Maintained By**: Development Team
### **Last Review**: 2026-02-01
### **Next Review**: When major technology updates occur
### **Changelog**:
- **2026-02-01**: Added Firebase FCM, Edge Functions, OAuth2 JWT, push notification system
- **2025-01-08**: Initial tech stack documentation

---

## SECURITY CONSIDERATIONS

### **Current Implementation (Academic Context)**
- ⚠️ **Hardcoded Credentials**: Acceptable for private repository (skripsi)
- ⚠️ **Service Role Key**: Exposed in Edge Function (acceptable for academic use)
- ⚠️ **Firebase Keys**: Service account private key in Edge Function (dummy data)

### **Production Requirements**
Before deploying to production, implement:
- ✅ Environment variables for all credentials
- ✅ Separate Firebase project for production
- ✅ Rotate all API keys and tokens
- ✅ Enable Firebase App Check
- ✅ Implement rate limiting
- ✅ Set up proper error monitoring
- ✅ Regular security audits

**Reference**: See README.md for comprehensive security notice

---

*This document provides comprehensive information about the technology stack used in the CBT System. For implementation details, refer to the source code, AI_CONTEXT.md, and CLAUDE.md files.*

**Related Documentation**:
- `docs/AI Related/AI_CONTEXT.md` - Complete project context
- `docs/AI Related/CLAUDE.md` - Code-specific guidance
- `docs/firebase-push-notification-guide.md` - FCM implementation guide
- `README.md` - Project overview and security notice
