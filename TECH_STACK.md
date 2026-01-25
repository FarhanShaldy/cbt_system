# CBT SYSTEM - TECHNOLOGY STACK

**Project**: Computer-Based Test (CBT) System
**Last Updated**: 2025-01-08
**Status**: Production Ready (99% Complete)

---

## TABLE OF CONTENTS

1. [Programming Language](#1-programming-language)
2. [Framework](#2-framework)
3. [Backend Services](#3-backend-services)
4. [Database Language](#4-database-language)
5. [Core Libraries](#5-core-libraries)
6. [Development Tools](#6-development-tools)
7. [Data Flow Architecture](#7-data-flow-architecture)
8. [Why This Stack?](#8-why-this-stack)

---

## 1. PROGRAMMING LANGUAGE

### **Dart 3.x**

**Description**: Modern, client-optimized programming language for fast apps on any platform.

**Usage in CBT System**:
- Primary language for entire Flutter application
- Business logic implementation
- State management with Riverpod
- API integration and data handling

**Key Features**:
- ✅ **Type Safety**: Full null safety support eliminates null reference errors
- ✅ **Compiled Performance**: Compiles to native ARM/x64 code and JavaScript
- ✅ **Modern Syntax**: OOP + Functional programming paradigms
- ✅ **Hot Reload**: Instant feedback during development
- ✅ **Async/Await**: Elegant asynchronous programming
- ✅ **Strong Typing**: Catch errors at compile time
- ✅ **Garbage Collection**: Automatic memory management

**Why Dart for CBT?**
- Optimized for UI development (Flutter framework)
- Fast execution for exam timer and real-time features
- Excellent tooling support (Dart DevTools)
- Large ecosystem and community support

---

## 2. FRAMEWORK

### **Flutter 3.x**

**Description**: Google's UI toolkit for building natively compiled applications for mobile, web, and desktop from a single codebase.

**Version**: 3.x (stable)
**Developer**: Google

**Platform Support**:
- 📱 **Mobile**: Android, iOS - Primary for **Students**
- 🌐 **Web**: HTML5 browsers - Primary for **Teachers & Admins**
- 💻 **Desktop**: Windows, macOS, Linux - Optional

**Usage in CBT System**:
- Cross-platform UI for all user roles
- Custom widgets for exam interface
- Navigation system with Go Router
- State management with Riverpod
- Responsive design for multiple screen sizes

**Key Features**:
- ✅ **Single Codebase**: One codebase for mobile, web, and desktop
- ✅ **Rich Widget Library**: 50+ material design widgets
- ✅ **Hot Reload**: Sub-second reload times during development
- ✅ **Native Performance**: Compiled to native ARM/x64 machine code
- ✅ **Custom Rendering**: Skia graphics engine for pixel-perfect UI
- ✅ **Platform APIs**: Access to device features (camera, storage, etc.)
- ✅ **Flexible Layout**: Responsive design with MediaQuery, LayoutBuilder

**Flutter Architecture in CBT**:
```
lib/
├── main.dart                 # App entry point
├── app_router.dart          # Navigation configuration
├── providers/               # State management (Riverpod)
├── services/                # Business logic layer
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

---

## 3. BACKEND SERVICES

### **Supabase** (Backend-as-a-Service)

**Description**: Open source Firebase alternative with PostgreSQL, Auth, Realtime, and Storage.

**URL**: https://supabase.com
**Version**: 2.x SDK

**Core Components Used in CBT System**:

#### **a. Supabase PostgreSQL Database**

**Description**: Managed PostgreSQL database with auto-generated REST API.

**Features**:
- ✅ **Relational Database**: 13 interconnected tables
- ✅ **Row Level Security (RLS)**: Database-level access control
- ✅ **Auto-generated API**: PostgREST for instant REST API
- ✅ **Real-time Subscriptions**: PostgreSQL changes streamed to clients
- ✅ **Full SQL Support**: Complex queries, joins, aggregations
- ✅ **Database Functions**: Custom SQL functions for business logic
- ✅ **Triggers**: Auto-calculate results on exam completion
- ✅ **Views**: Pre-computed statistics and aggregations

**Tables in CBT**:
- `users` - User accounts with roles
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

// Listen to auth changes
supabase.auth.onAuthStateChange.listen((data) {
  // Handle auth state changes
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

#### **e. Supabase Edge Functions** (Optional)

**Description**: Serverless functions for custom business logic.

**Potential Usage**:
- Complex scoring algorithms
- Report generation (PDF/Excel)
- Batch processing for bulk operations
- Email notifications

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

**Why PostgreSQL for CBT?**
- **Data Integrity**: ACID compliance ensures exam data consistency
- **Scalability**: Handles concurrent exam sessions efficiently
- **Complex Queries**: Powerful SQL for analytics and reporting
- **Security**: RLS provides database-level access control
- **Reliability**: Proven, battle-tested database system

---

## 5. CORE LIBRARIES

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
  ),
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

### **Database Client**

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

---

## 6. DEVELOPMENT TOOLS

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

# Building
flutter build apk          # Build Android APK
flutter build web          # Build web version
flutter build windows      # Build Windows executable

# Testing
flutter test               # Run all tests
flutter analyze            # Static analysis
flutter doctor             # Check environment setup
```

---

## 7. DATA FLOW ARCHITECTURE

```
┌─────────────────────────────────────────────────────────────┐
│                    FLUTTER APP (Dart)                       │
│  ┌────────────────────────────────────────────────────┐    │
│  │              Riverpod State Management             │    │
│  │  ┌─────────────┐  ┌─────────────┐  ┌───────────┐  │    │
│  │  │ Auth State  │  │ User Data   │  │ App State │  │    │
│  │  └─────────────┘  └─────────────┘  └───────────┘  │    │
│  └────────────────────────────────────────────────────┘    │
│                           ↓                                 │
│  ┌────────────────────────────────────────────────────┐    │
│  │           Supabase Flutter SDK                     │    │
│  │  ┌──────────┐  ┌──────────┐  ┌─────────────────┐  │    │
│  │  │   Auth   │  │ Database │  │   Realtime      │  │    │
│  │  │  Client  │  │  Client  │  │   Subscriptions │  │    │
│  │  └──────────┘  └──────────┘  └─────────────────┘  │    │
│  └────────────────────────────────────────────────────┘    │
└─────────────────────────────────────────────────────────────┘
                              ↓
┌─────────────────────────────────────────────────────────────┐
│                      SUPABASE CLOUD                          │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────────┐  │
│  │ Supabase Auth│  │  PostgreSQL  │  │ Supabase Realtime│ │
│  │              │  │  Database    │  │                  │ │
│  │ - JWT Tokens │  │ - 13 Tables  │  │ - Live Updates   │ │
│  │ - Sessions   │  │ - RLS Policies│  │ - Subscriptions │ │
│  │ - Roles      │  │ - Functions  │  │ - Presence       │ │
│  └──────────────┘  │ - Triggers   │  └──────────────────┘  │
│                    │ - Views      │                         │
│                    │ - Indexes    │                         │
│                    └──────────────┘                         │
└─────────────────────────────────────────────────────────────┘
```

**Data Flow Example: Student Taking Exam**

1. **Login**: Supabase Auth → JWT Token → Secure Storage
2. **Fetch Exam**: Database query (filtered by RLS) → Riverpod state
3. **Start Exam**: Insert `student_exam_sessions` → Trigger auto-logging
4. **Submit Answers**: Insert `student_answers` → Trigger calculates results
5. **View Results**: Query `student_results` view → Display in UI

---

## 8. WHY THIS STACK?

### **Advantages for CBT System**

#### **1. Cross-Platform Efficiency**
- Single codebase for mobile + web
- Reduced development time by 50%+
- Consistent UI/UX across all platforms
- Easier maintenance and updates

#### **2. Performance**
- Native compiled code (Flutter)
- Database-level optimizations (PostgreSQL)
- Efficient state management (Riverpod)
- Minimal rebuilds and repaints

#### **3. Security**
- Row Level Security (database-level)
- Secure token storage (flutter_secure_storage)
- Role-based access control (RLS + Auth)
- Audit logging for all actions

#### **4. Real-time Capabilities**
- Live exam monitoring (Supabase Realtime)
- Instant activity updates
- Sub-second data synchronization
- WebSocket-based communication

#### **5. Scalability**
- Supabase auto-scaling
- PostgreSQL horizontal scaling
- Efficient database queries
- Connection pooling

#### **6. Developer Experience**
- Hot reload (Flutter)
- Type safety (Dart + Riverpod)
- Rich tooling (DevTools, VS Code)
- Large community support

#### **7. Cost-Effectiveness**
- Open-source technologies
- Supabase generous free tier
- No infrastructure management
- Reduced development costs

#### **8. Production-Ready**
- Battle-tested technologies
- Enterprise-grade security
- Proven scalability
- Active community support

---

## VERSION REQUIREMENTS

### **Minimum Versions**
- **Dart**: 3.0.0 or higher
- **Flutter**: 3.10.0 or higher
- **PostgreSQL**: 14+ (managed by Supabase)

### **Dependencies Version**
```yaml
# pubspec.yaml
dependencies:
  flutter:
    sdk: flutter
  supabase_flutter: ^2.3.4
  flutter_riverpod: ^2.4.9
  go_router: ^12.1.3
  flutter_secure_storage: ^9.0.0
  table_calendar: ^3.0.9
  data_table_2: ^2.5.8

dev_dependencies:
  flutter_lints: ^5.0.0
  flutter_test:
    sdk: flutter
```

---

## LEARNING RESOURCES

### **Official Documentation**
- [Flutter Documentation](https://docs.flutter.dev)
- [Dart Language](https://dart.dev/guides)
- [Supabase Docs](https://supabase.com/docs)
- [Riverpod Documentation](https://riverpod.dev)
- [Go Router Docs](https://gorouter.dev)

### **Community**
- [Flutter Community](https://flutter.dev/community)
- [Supabase Discord](https://supabase.com/chat)
- [Stack Overflow](https://stackoverflow.com/questions/tagged/flutter)

---

## FUTURE CONSIDERATIONS

### **Potential Additions**
- **Firebase**: Alternative to Supabase (if needed)
- **GraphQL**: For complex data fetching (PostgreSQL has graphql support)
- **Redis**: For advanced caching (if needed)
- **Microservices**: Edge functions for complex business logic

### **Performance Monitoring**
- **Firebase Crashlytics**: Error tracking
- **Sentry**: Performance monitoring
- **Custom Analytics**: Exam completion tracking

---

**Document Maintained By**: Development Team
**Last Review**: 2025-01-08
**Next Review**: When major technology updates occur

---

*This document provides comprehensive information about the technology stack used in the CBT System. For implementation details, refer to the source code and CLAUDE.md file.*
