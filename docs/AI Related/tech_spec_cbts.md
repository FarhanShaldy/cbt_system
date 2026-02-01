# **Technical Specification: Minimalist CBT System (Flutter + Supabase)**

## **1. System Overview and Stack**

| Component | Technology | Role |
| :---- | :---- | :---- |
| **Frontend (Mobile & Web)** | **Flutter (Dart 3.x)** | Cross-platform UI/UX, Business Logic, State Management |
| **Backend / Database** | **Supabase (PostgreSQL 14+)** | PostgreSQL Database, Authentication, Realtime, RLS, PostgREST API, Edge Functions |
| **Push Notifications** | **Firebase Cloud Messaging** | Cross-platform push notifications for Android (iOS future) |
| **Serverless Functions** | **Supabase Edge Functions (Deno)** | Custom business logic, FCM notification triggers |
| **Design Standard** | **Minimalist** | Clean lines, ample whitespace, high legibility |
| **Core Theme** | **Blue** | Primary color (#0077B6), associated with trust, stability, and intelligence |

### **1.1. System Architecture**

```
┌─────────────────────────────────────────────────────────────┐
│                    FLUTTER APPLICATION                       │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────────┐     │
│  │   Student   │  │   Teacher   │  │      Admin      │     │
│  │  (Mobile)   │  │   (Web)     │  │     (Web)       │     │
│  └─────────────┘  └─────────────┘  └─────────────────┘     │
│         ↓                 ↓                    ↓              │
│  ┌─────────────────────────────────────────────────────┐    │
│  │           Riverpod State Management                 │    │
│  │  ┌──────────┐  ┌──────────┐  ┌──────────────────┐  │    │
│  │  │   Auth   │  │  Exam    │  │      FCM         │  │    │
│  │  │  State   │  │  Logic   │  │   Notifications  │  │    │
│  │  └──────────┘  └──────────┘  └──────────────────┘  │    │
│  └─────────────────────────────────────────────────────┘    │
└─────────────────────────────────────────────────────────────┘
                          ↓ HTTPS
┌─────────────────────────────────────────────────────────────┐
│                      BACKEND SERVICES                       │
│  ┌──────────────────┐  ┌──────────────────┐                │
│  │   Supabase       │  │   Firebase       │                │
│  │  ┌────────────┐  │  │  ┌────────────┐  │                │
│  │  │PostgreSQL  │  │  │  │   FCM API   │  │                │
│  │  │14 Tables   │  │  │  │  HTTP v1    │  │                │
│  │  │RLS Policies│  │  │  │  OAuth2 JWT │  │                │
│  │  └────────────┘  │  │  └────────────┘  │                │
│  │  ┌────────────┐  │  └──────────────────┘                │
│  │  │   Edge     │  │                                       │
│  │  │Functions   │  │                                       │
│  │  │Deno Runtime│  │                                       │
│  │  └────────────┘  │                                       │
│  └──────────────────┘                                       │
└─────────────────────────────────────────────────────────────┘
```

### **1.2. Technology Details**

#### **Flutter Stack**
```yaml
Framework: Flutter 3.x (Dart 3.x)
State Management: Riverpod 2.4.9
Navigation: Go Router 12.1.3
Local Storage: flutter_secure_storage 9.0.0
UI Components: table_calendar 3.0.9, data_table_2 2.5.8
```

#### **Backend Stack**
```yaml
Database: PostgreSQL 14+ (managed by Supabase)
API: PostgREST (auto-generated REST API)
Authentication: Supabase Auth (JWT-based)
Realtime: Supabase Realtime (WebSockets)
Serverless: Deno 1.x (Edge Functions)
```

#### **Push Notification Stack**
```yaml
Service: Firebase Cloud Messaging (HTTP v1 API)
Project ID: cbt-system-a426d
Platform: Android (primary), iOS (future)
Dependencies: firebase_core 3.0.0, firebase_messaging 15.0.0
Local Notifications: flutter_local_notifications 17.0.0
```

---

## **2. Flutter Design Specification (Minimalist Blue Theme)**

The UI/UX must adhere to a clean, modern, and minimalist aesthetic for high focus and low cognitive load, especially during exams.

### **2.1. Color Palette**

| Usage | Color Name | Hex Code | Role in Design |
| :---- | :---- | :---- | :---- |
| **Primary** | **Primary Blue** | #0077B6 | Headers, primary buttons, active states, important icons |
| **Secondary** | **Accent Yellow/Orange** | #FFB703 | CTA buttons, warnings/timers (exam time left), progress indicators |
| **Background** | **Light Gray / White** | #F8F9FA / #FFFFFF | Main backgrounds, cards, containers. Maximize whitespace |
| **Text/Icons** | **Navy / Dark Gray** | #023047 | Body text, navigation labels, inactive icons |
| **Success** | **Material Green** | #4CAF50 | Success messages, passed exams |
| **Error** | **Material Red** | #F44336 | Error messages, failed exams, time warnings |
| **Warning** | **Orange** | #FF9800 | Low time warnings, important alerts |

### **2.2. Typography and Layout**

#### **Typography**
- **Font Family**: Roboto (Material Design default)
- **Font Sizes**:
  - Headlines (H1): 32sp
  - Headlines (H2): 24sp
  - Headlines (H3): 20sp
  - Body Text: 16sp
  - Caption: 12sp
- **Font Weights**:
  - Light (300): Secondary text
  - Regular (400): Body text
  - Medium (500): Emphasized text
  - Bold (700): Headers and titles

#### **Spacing System**
- **Base Unit**: 8 pixels
- **Spacing Scale**: 4, 8, 16, 24, 32, 48, 64 pixels
- **Padding**: Standard 16px for cards, 24px for screens
- **Margins**: 8px between related elements, 16px between sections

#### **Component Specifications**
- **Border Radius**: 8.0px for cards, buttons
- **Elevation**: Minimal (0-4px) for clean aesthetic
- **Icon Sizes**: 24px (standard), 32px (medium), 48px (large)
- **Button Heights**: 40px (standard), 48px (large touch targets)

### **2.3. Platform-Specific UI Components**

| Role | Access Platform | Key Flutter Widgets/Technique |
| :---- | :---- | :---- |
| **Siswa (Student)** | **Mobile App (Android)** | **PageView**: For navigating between questions<br>**Bottom Navigation Bar**: For main sections<br>**Floating Action Button (FAB)**: For submitting exams<br>**Circular Timer**: Color-coded exam timer<br>**Card Layout**: For questions and options |
| **Guru (Teacher)** | **Web App (Dashboard)** | **DataTable2**: For exam and result management<br>**Side Navigation Rail**: For dashboard navigation<br>**Responsive Layout**: Desktop/tablet views<br>**Calendar Widget**: For exam scheduling |
| **Admin** | **Web App (Dashboard)** | **DataTable2**: For user and class management<br>**Sidebar**: For full navigation<br>**Form Dialogs**: For CRUD operations<br>**Charts**: For analytics and statistics |

### **2.4. Responsive Design Guidelines**

#### **Mobile (Portrait)**
- Width: < 600px
- Single column layout
- Bottom navigation
- Touch-friendly targets (min 48x48px)
- Simplified information density

#### **Tablet (Landscape)**
- Width: 600px - 1024px
- Two-column layout where appropriate
- Side navigation optional
- Moderate information density

#### **Desktop (Web)**
- Width: > 1024px
- Multi-column layout
- Side navigation rail
- High information density
- Mouse-optimized interactions

---

## **3. Flutter Functional Requirements**

### **3.1. General (All Roles)**

#### **Authentication Flow**
```dart
// Authentication state management
1. User launches app → Check Supabase auth session
2. If no session → Redirect to /login
3. If session exists → Validate user role from users table
4. Redirect based on role:
   - Student → /student/dashboard
   - Teacher → /teacher/dashboard
   - Admin → /admin/dashboard
5. Auth state listener monitors session changes
6. On session expiry → Auto-redirect to /login
7. FCM token upload synchronized with auth state
```

#### **Error Handling**
```dart
// Standardized error handling across app
try {
  await operation();
} catch (e) {
  if (!mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text('Gagal: ${_getErrorMessage(e)}'),
      backgroundColor: Colors.red,
      behavior: SnackBarBehavior.floating,
    ),
  );
}
```

**Error Messages (Indonesian)**:
- Authentication: "Email atau password salah"
- Network: "Gagal terhubung ke server. Periksa koneksi internet."
- Validation: "Nama tidak boleh kosong"
- Permission: "Anda tidak memiliki izin untuk akses ini"

### **3.2. Student App: Exam Flow (Mobile)**

#### **3.2.1. Dashboard**
```dart
// Student Dashboard Screen
Widgets:
- AppBar with user greeting
- Quick stats cards:
  * Exams available
  * Exams completed
  * Average score
- Course/Subject grid (2 columns)
- Bottom navigation: Home, Exams, Results, Profile
```

#### **3.2.2. Exam List**
```dart
// Exam List Screen
Features:
- Filter by availability (Available, Upcoming, Completed)
- Search functionality
- Sort by start time
- Each exam card shows:
  * Title
  * Subject name
  * Start time (formatted: "DD/MM/YYYY HH:mm")
  * Duration (in minutes)
  * Status indicator
- Color coding:
  * Blue: Available now
  * Orange: Upcoming (within 24 hours)
  * Gray: Not yet available or completed
```

#### **3.2.3. Exam Taking Interface**

**Question Card Layout**:
```dart
Container(
  decoration: BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(8),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withOpacity(0.05),
        blurRadius: 4,
      ),
    ],
  ),
  padding: EdgeInsets.all(16),
  child: Column(
    children: [
      // Question header
      Text("Soal ${questionNumber}", style: headline3),
      SizedBox(height: 16),
      // Question text
      Text(questionText, style: bodyText),
      SizedBox(height: 24),
      // Options
      ...options.map((option) => OptionTile(option)),
    ],
  ),
)
```

**Timer Display**:
```dart
// Circular timer with color coding
CircularProgressIndicator(
  value: timeRemaining / totalTime,
  backgroundColor: _getTimerColor(timeRemaining),
  valueColor: AlwaysStoppedAnimation<Color>(
    _getTimerColor(timeRemaining),
  ),
)

Color _getTimerColor(int seconds) {
  if (seconds > 600) return Color(0xFF0077B6); // Blue: > 10 min
  if (seconds > 300) return Color(0xFFFFB703); // Orange: 5-10 min
  return Color(0xFFF44336); // Red: < 5 min
}
```

**Answer Submission**:
```dart
// Periodic save (every 30 seconds)
Timer.periodic(Duration(seconds: 30), (timer) {
  _saveCurrentAnswer();
});

// Save on navigation
void _goToNextQuestion() async {
  await _saveCurrentAnswer();
  setState(() {
    currentQuestionIndex++;
  });
}

// Save on option selection
Future<void> _selectOption(String optionId) async {
  setState(() {
    selectedOptionId = optionId;
  });
  await Supabase.instance.client
    .from('student_answers')
    .upsert({
      'student_id': userId,
      'exam_id': examId,
      'question_id': questionId,
      'selected_option_id': optionId,
      'answer_time': DateTime.now().toIso8601String(),
    },
    onConflict: 'student_id,exam_id,question_id'
  );
}
```

**Question Navigation**:
```dart
// Question navigation grid
GridView.builder(
  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: 5,
    crossAxisSpacing: 8,
    mainAxisSpacing: 8,
  ),
  itemCount: totalQuestions,
  itemBuilder: (context, index) {
    final isAnswered = answeredQuestions.contains(index);
    final isCurrent = index == currentQuestionIndex;
    return QuestionNumberButton(
      number: index + 1,
      isAnswered: isAnswered,
      isCurrent: isCurrent,
      onTap: () => _goToQuestion(index),
    );
  },
)
```

#### **3.2.4. CBT Security Features**

**App Lifecycle Monitoring**:
```dart
class ExamScreen extends StatefulWidget {
  @override
  _ExamScreenState createState() => _ExamScreenState();
}

class _ExamScreenState extends State<ExamScreen> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      // App is paused, hidden, or inactive
      _logSuspiciousActivity('App backgrounded during exam');
    }
  }

  Future<void> _logSuspiciousActivity(String activity) async {
    await Supabase.instance.client
      .from('student_exam_sessions')
      .update({'is_flagged': true})
      .eq('id', sessionId);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
```

**Security Indicators**:
- Log when app is minimized/backgrounded
- Log when screen is turned off
- Track suspicious activity count
- Display warning on first offense
- Auto-submit on repeated offenses (configurable)

### **3.3. Teacher/Admin Dashboard: Data Management (Web)**

#### **3.3.1. Dashboard Overview**

**Teacher Dashboard**:
```dart
Widgets:
- Welcome message with teacher name
- Statistics cards:
  * Total exams created
  * Active exams
  * Students enrolled
  * Average completion rate
- Recent activity feed
- Quick actions:
  * Create new exam
  * View all exams
  * Monitor active exams
- Upcoming exams list
```

**Admin Dashboard**:
```dart
Widgets:
- System statistics cards:
  * Total users (by role)
  * Total exams
  * Active sessions
  * System activity
- Recent system activities (from get_system_activities)
- Quick actions:
  * Create user
  * Create class
  * Manage subjects
- Charts/graphs (optional)
```

#### **3.3.2. Data Tables**

**User Management Table**:
```dart
DataTable2(
  columns: [
    DataColumn2(label: Text('Nama'), size: ColumnSize.L),
    DataColumn2(label: Text('Email'), size: ColumnSize.L),
    DataColumn2(label: Text('Role'), fixedWidth: 100),
    DataColumn2(label: Text('Kelas'), size: ColumnSize.M),
    DataColumn2(label: Text('Aksi'), fixedWidth: 120),
  ],
  rows: users.map((user) => DataRow(
    cells: [
      DataCell(Text(user.fullName)),
      DataCell(Text(user.email)),
      DataChip(label: user.role),
      DataCell(Text(user.className ?? '-')),
      DataCell(Row(
        children: [
          IconButton(icon: Icon(Icons.edit), onPressed: () {}),
          IconButton(icon: Icon(Icons.delete), onPressed: () {}),
        ],
      )),
    ],
  )).toList(),
)
```

**Features**:
- Sort by any column
- Filter/search functionality
- Pagination (20 items per page)
- Bulk actions (delete multiple)
- Export to CSV

#### **3.3.3. Real-time Monitoring**

**Exam Monitoring Screen**:
```dart
// Subscribe to active exam sessions
final subscription = Supabase.instance.client
  .channel('exam_monitoring')
  .on(
    'postgres_changes',
    event: EventType.all,
    schema: 'public',
    table: 'student_exam_sessions',
    filter: 'exam_id=eq.$examId',
    callback: (payload) {
      // Update UI with new session data
      _loadActiveSessions();
    },
  )
  .subscribe();

// Display in data table
DataTable2(
  columns: [
    DataColumn2(label: Text('Nama Siswa')),
    DataColumn2(label: Text('Status')),
    DataColumn2(label: Text('Waktu Tersisa')),
    DataColumn2(label: Text('Progress')),
    DataColumn2(label: Text('Flag')),
  ],
  rows: sessions.map((session) => DataRow(
    color: session.isFlagged ? MaterialStateProperty.all(Colors.red.withOpacity(0.1)) : null,
    cells: [
      DataCell(Text(session.studentName)),
      DataChip(label: session.status),
      DataCell(Text(_formatTime(session.timeRemaining))),
      DataCell(LinearProgressIndicator(value: session.progress)),
      DataCell(Icon(session.isFlagged ? Icons.warning : Icons.check)),
    ],
  )).toList(),
)
```

#### **3.3.4. Exam Creation Form**

**Form Structure**:
```dart
Form(
  key: _formKey,
  child: Column(
    children: [
      // Basic info
      TextFormField(
        decoration: InputDecoration(labelText: 'Judul Ujian'),
        validator: (value) => value?.isEmpty ?? true ? 'Judul wajib diisi' : null,
      ),
      TextFormField(
        decoration: InputDecoration(labelText: 'Deskripsi'),
        maxLines: 3,
      ),
      // Dropdowns
      DropdownButtonFormField(
        decoration: InputDecoration(labelText: 'Mata Pelajaran'),
        items: subjects.map((subject) => DropdownMenuItem(
          value: subject.id,
          child: Text(subject.name),
        )).toList(),
        onChanged: (value) => setState(() => selectedSubject = value),
      ),
      // Date/time pickers
      DateTimePicker(
        labelText: 'Waktu Mulai',
        value: startTime,
        onChanged: (value) => setState(() => startTime = value),
      ),
      DurationPicker(
        labelText: 'Durasi',
        value: duration,
        onChanged: (value) => setState(() => duration = value),
      ),
      // Questions section
      QuestionsBuilder(
        questions: questions,
        onAdd: () => _addQuestion(),
        onRemove: (index) => _removeQuestion(index),
        onEdit: (index, question) => _updateQuestion(index, question),
      ),
    ],
  ),
)
```

**Question Builder**:
```dart
// Add question dialog
showDialog(
  context: context,
  builder: (context) => QuestionDialog(
    onSave: (question) {
      setState(() {
        questions.add(question);
      });
    },
  ),
);
```

### **3.4. Push Notification Requirements**

#### **3.4.1. FCM Initialization**

**App Initialization**:
```dart
// main.dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Initialize Supabase
  await Supabase.initialize(
    url: 'YOUR_SUPABASE_URL',
    anonKey: 'YOUR_SUPABASE_ANON_KEY',
  );

  // Initialize FCM
  await FCMService.initialize();

  runApp(MyApp());
}
```

#### **3.4.2. Token Management**

**Permission Request**:
```dart
static Future<void> initialize() async {
  // Request permission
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
    // Get initial token
    String? token = await FirebaseMessaging.instance.getToken();
    if (token != null) {
      await _uploadTokenToDatabase(token);
    }
  }

  // Setup auth state listener for token upload
  Supabase.instance.client.auth.onAuthStateChange.listen((data) {
    if (data.event == AuthChangeEvent.signedIn) {
      FirebaseMessaging.instance.getToken().then((token) {
        if (token != null) {
          _uploadTokenToDatabase(token);
        }
      });
    }
  });

  // Token refresh listener
  FirebaseMessaging.instance.onTokenRefresh.listen((newToken) {
    _uploadTokenToDatabase(newToken);
  });

  // Foreground message handler
  FirebaseMessaging.onMessage.listen((RemoteMessage message) {
    _showLocalNotification(message);
  });

  // Background message handler
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
}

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
      },
      onConflict: 'fcm_token'
    );
  }
}
```

#### **3.4.3. Notification Handling**

**Foreground Notification**:
```dart
static Future<void> _showLocalNotification(RemoteMessage message) async {
  const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
    'cbt_exam_channel',
    'CBT Exam Notifications',
    importance: Importance.max,
    priority: Priority.high,
    showWhen: true,
  );

  const NotificationDetails platformDetails = NotificationDetails(
    android: androidDetails,
  );

  await _flutterLocalNotificationsPlugin.show(
    message.notification.hashCode,
    message.notification?.title,
    message.notification?.body,
    platformDetails,
    payload: jsonEncode(message.data),
  );
}
```

**Background Message Handler**:
```dart
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  // Handle background message
  // Save to local storage for later display
}
```

#### **3.4.4. Triggering Notifications**

**Exam Creation Flow**:
```dart
// exam_service.dart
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

    // Insert exam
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
```

**Edge Function Call**:
```dart
// edge_function_service.dart
static Future<void> notifyExamCreated(Map<String, dynamic> examData) async {
  try {
    final response = await http.post(
      Uri.parse('$_functionUrl/on-exam-created'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${_getAuthToken()}',
      },
      body: jsonEncode({'record': examData}),
    );

    if (response.statusCode == 200) {
      debugPrint('📤 Edge Function called successfully');
    }
  } catch (e) {
    debugPrint('❌ Error calling Edge Function: $e');
    // Don't throw - exam creation still succeeds
  }
}
```

---

## **4. Supabase Backend Requirements**

### **4.1. Database Schema**

#### **4.1.1. Core Tables**

**users table**:
```sql
CREATE TABLE users (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  email TEXT UNIQUE NOT NULL,
  full_name TEXT NOT NULL,
  role TEXT NOT NULL CHECK (role IN ('Student', 'Teacher', 'Admin')),
  phone TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- RLS Policies
ALTER TABLE users ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own profile"
ON users FOR SELECT USING (auth.uid() = id);

CREATE POLICY "Users can update own profile"
ON users FOR UPDATE USING (auth.uid() = id);
```

**user_fcm_tokens table** ✨ NEW:
```sql
CREATE TABLE user_fcm_tokens (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES users(id) ON DELETE CASCADE,
  fcm_token TEXT UNIQUE NOT NULL,
  device_info TEXT,
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(fcm_token)
);

-- RLS Policies
ALTER TABLE user_fcm_tokens ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can manage own FCM tokens"
ON user_fcm_tokens FOR ALL
USING (auth.uid() = user_id)
WITH CHECK (auth.uid() = user_id);

-- Indexes for performance
CREATE INDEX idx_user_fcm_tokens_user_id ON user_fcm_tokens(user_id);
CREATE INDEX idx_user_fcm_tokens_token ON user_fcm_tokens(fcm_token);
```

#### **4.1.2. System Configuration Tables**

**subjects table**:
```sql
CREATE TABLE subjects (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL UNIQUE,
  code TEXT,
  description TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

**classes table**:
```sql
CREATE TABLE classes (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL UNIQUE,
  grade_level INTEGER,
  academic_year TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

**exam_types table**:
```sql
CREATE TABLE exam_types (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL UNIQUE,
  description TEXT,
  duration_minutes INTEGER DEFAULT 60,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

#### **4.1.3. Exam Management Tables**

**exams table**:
```sql
CREATE TABLE exams (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  title TEXT NOT NULL,
  description TEXT,
  subject_id UUID REFERENCES subjects(id) ON DELETE CASCADE,
  class_id UUID REFERENCES classes(id) ON DELETE CASCADE,
  exam_type_id UUID REFERENCES exam_types(id) ON DELETE SET NULL,
  start_time TIMESTAMP WITH TIME ZONE NOT NULL,
  end_time TIMESTAMP WITH TIME ZONE NOT NULL,
  duration_minutes INTEGER NOT NULL,
  created_by UUID REFERENCES users(id),
  status TEXT DEFAULT 'Active' CHECK (status IN ('Draft', 'Scheduled', 'Active', 'Inactive', 'Completed')),
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  CONSTRAINT valid_time_range CHECK (end_time > start_time)
);

-- Indexes
CREATE INDEX idx_exams_start_time ON exams(start_time);
CREATE INDEX idx_exams_class_id ON exams(class_id);
CREATE INDEX idx_exams_subject_id ON exams(subject_id);
CREATE INDEX idx_exams_status ON exams(status);
```

**questions table**:
```sql
CREATE TABLE questions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  exam_id UUID REFERENCES exams(id) ON DELETE CASCADE,
  question_number INTEGER NOT NULL,
  question_text TEXT NOT NULL,
  question_type TEXT DEFAULT 'MultipleChoice' CHECK (question_type IN ('MultipleChoice', 'Essay', 'TrueFalse')),
  points INTEGER DEFAULT 1,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(exam_id, question_number)
);

-- Indexes
CREATE INDEX idx_questions_exam_id ON questions(exam_id);
```

**options table**:
```sql
CREATE TABLE options (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  question_id UUID REFERENCES questions(id) ON DELETE CASCADE,
  option_text TEXT NOT NULL,
  option_label TEXT NOT NULL, -- A, B, C, D, etc.
  is_correct BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Indexes
CREATE INDEX idx_options_question_id ON options(question_id);
```

#### **4.1.4. Student Exam Data Tables**

**student_exam_sessions table**:
```sql
CREATE TABLE student_exam_sessions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  student_id UUID REFERENCES users(id) ON DELETE CASCADE,
  exam_id UUID REFERENCES exams(id) ON DELETE CASCADE,
  start_time TIMESTAMP WITH TIME ZONE NOT NULL,
  end_time TIMESTAMP WITH TIME ZONE,
  status TEXT DEFAULT 'In Progress' CHECK (status IN ('In Progress', 'Completed', 'Flagged')),
  is_flagged BOOLEAN DEFAULT FALSE,
  flag_count INTEGER DEFAULT 0,
  suspicious_activities JSONB,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Indexes
CREATE INDEX idx_sessions_student_id ON student_exam_sessions(student_id);
CREATE INDEX idx_sessions_exam_id ON student_exam_sessions(exam_id);
CREATE INDEX idx_sessions_status ON student_exam_sessions(status);
```

**student_answers table**:
```sql
CREATE TABLE student_answers (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  student_id UUID REFERENCES users(id) ON DELETE CASCADE,
  exam_id UUID REFERENCES exams(id) ON DELETE CASCADE,
  question_id UUID REFERENCES questions(id) ON DELETE CASCADE,
  selected_option_id UUID REFERENCES options(id) ON DELETE SET NULL,
  essay_answer TEXT,
  answer_time TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(student_id, exam_id, question_id)
);

-- Indexes
CREATE INDEX idx_answers_student_id ON student_answers(student_id);
CREATE INDEX idx_answers_exam_id ON student_answers(exam_id);
CREATE INDEX idx_answers_question_id ON student_answers(question_id);
```

**student_results table**:
```sql
CREATE TABLE student_results (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  student_id UUID REFERENCES users(id) ON DELETE CASCADE,
  exam_id UUID REFERENCES exams(id) ON DELETE CASCADE,
  score INTEGER NOT NULL,
  total_questions INTEGER NOT NULL,
  correct_answers INTEGER NOT NULL,
  percentage DECIMAL(5,2) NOT NULL,
  completion_time TIMESTAMP WITH TIME ZONE,
  time_spent_seconds INTEGER,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(student_id, exam_id)
);

-- Indexes
CREATE INDEX idx_results_student_id ON student_results(student_id);
CREATE INDEX idx_results_exam_id ON student_results(exam_id);
CREATE INDEX idx_results_percentage ON student_results(percentage);
```

#### **4.1.5. Teacher & Student Assignment Tables**

**teacher_courses table**:
```sql
CREATE TABLE teacher_courses (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  teacher_id UUID REFERENCES users(id) ON DELETE CASCADE,
  class_id UUID REFERENCES classes(id) ON DELETE CASCADE,
  subject_id UUID REFERENCES subjects(id) ON DELETE CASCADE,
  assigned_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(teacher_id, class_id, subject_id)
);

-- Indexes
CREATE INDEX idx_teacher_courses_teacher_id ON teacher_courses(teacher_id);
CREATE INDEX idx_teacher_courses_class_id ON teacher_courses(class_id);
```

**students table**:
```sql
CREATE TABLE students (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES users(id) ON DELETE CASCADE,
  class_id UUID REFERENCES classes(id) ON DELETE CASCADE,
  student_number TEXT,
  enrolled_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(user_id)
);

-- Indexes
CREATE INDEX idx_students_user_id ON students(user_id);
CREATE INDEX idx_students_class_id ON students(class_id);
```

### **4.2. Row Level Security (RLS)**

#### **4.2.1. RLS Policies Matrix**

| Role | Table | SELECT | INSERT | UPDATE | DELETE | Policy Logic |
| :---- | :---- | :---- | :---- | :---- | :---- | :---- |
| **Student** | users | ✓ (own only) | ✗ | ✓ (own only) | ✗ | `auth.uid() = id` |
| **Student** | exams | ✓ (class only) | ✗ | ✗ | ✗ | `class_id IN (SELECT class_id FROM students WHERE user_id = auth.uid())` |
| **Student** | questions | ✓ (class exams) | ✗ | ✗ | ✗ | `exam_id IN (SELECT id FROM exams WHERE class_id IN (SELECT class_id FROM students WHERE user_id = auth.uid()))` |
| **Student** | student_answers | ✓ (own only) | ✓ (own only) | ✓ (own only) | ✗ | `student_id = auth.uid()` |
| **Student** | student_results | ✓ (own only) | ✗ | ✗ | ✗ | `student_id = auth.uid()` |
| **Student** | student_exam_sessions | ✓ (own only) | ✗ | ✓ (own only, status only) | ✗ | `student_id = auth.uid()` |
| **Student** | user_fcm_tokens | ✓ (own only) | ✓ (own only) | ✓ (own only) | ✓ (own only) | `user_id = auth.uid()` |
| **Teacher** | users | ✓ (class students) | ✗ | ✗ | ✗ | `id IN (SELECT user_id FROM students WHERE class_id IN (SELECT class_id FROM teacher_courses WHERE teacher_id = auth.uid()))` |
| **Teacher** | exams | ✓ (assigned classes) | ✓ (assigned classes) | ✓ (own exams) | ✓ (own exams) | `class_id IN (SELECT class_id FROM teacher_courses WHERE teacher_id = auth.uid()) OR created_by = auth.uid()` |
| **Teacher** | questions | ✓ (own exams) | ✓ (own exams) | ✓ (own exams) | ✓ (own exams) | `exam_id IN (SELECT id FROM exams WHERE created_by = auth.uid())` |
| **Teacher** | student_results | ✓ (class students) | ✗ | ✗ | ✗ | `student_id IN (SELECT user_id FROM students WHERE class_id IN (SELECT class_id FROM teacher_courses WHERE teacher_id = auth.uid()))` |
| **Teacher** | student_exam_sessions | ✓ (class students) | ✗ | ✓ (status only) | ✗ | `student_id IN (SELECT user_id FROM students WHERE class_id IN (SELECT class_id FROM teacher_courses WHERE teacher_id = auth.uid()))` |
| **Admin** | All tables | ✓ | ✓ | ✓ | ✓ | No restrictions (full access) |

#### **4.2.2. Sample RLS Policy Implementations**

**Student - View Own Exams**:
```sql
CREATE POLICY "Students can view class exams"
ON exams FOR SELECT
USING (
  class_id IN (
    SELECT class_id FROM students WHERE user_id = auth.uid()
  )
);
```

**Teacher - Manage Own Exams**:
```sql
CREATE POLICY "Teachers can manage own exams"
ON exams FOR ALL
USING (
  created_by = auth.uid() OR
  class_id IN (
    SELECT class_id FROM teacher_courses WHERE teacher_id = auth.uid()
  )
)
WITH CHECK (
  created_by = auth.uid() OR
  class_id IN (
    SELECT class_id FROM teacher_courses WHERE teacher_id = auth.uid()
  )
);
```

**Admin - Full Access**:
```sql
CREATE POLICY "Admins have full access"
ON exams FOR ALL
USING (EXISTS (
  SELECT 1 FROM users WHERE id = auth.uid() AND role = 'Admin'
))
WITH CHECK (EXISTS (
  SELECT 1 FROM users WHERE id = auth.uid() AND role = 'Admin'
));
```

### **4.3. Database Functions**

#### **4.3.1. Score Calculation Function**

```sql
CREATE OR REPLACE FUNCTION calculate_exam_score(
  p_student_id UUID,
  p_exam_id UUID
) RETURNS TABLE (
  score INTEGER,
  total_questions INTEGER,
  correct_answers INTEGER,
  percentage DECIMAL(5,2)
) AS $$
DECLARE
  v_total INTEGER;
  v_correct INTEGER;
  v_percentage DECIMAL(5,2);
BEGIN
  -- Count total questions
  SELECT COUNT(*) INTO v_total
  FROM questions
  WHERE exam_id = p_exam_id;

  -- Count correct answers
  SELECT COUNT(*) INTO v_correct
  FROM student_answers sa
  INNER JOIN options o ON sa.selected_option_id = o.id
  WHERE sa.student_id = p_student_id
    AND sa.exam_id = p_exam_id
    AND o.is_correct = true;

  -- Calculate percentage
  v_percentage := CASE
    WHEN v_total > 0 THEN (v_correct::DECIMAL / v_total::DECIMAL) * 100
    ELSE 0
  END;

  RETURN QUERY SELECT v_correct, v_total, v_correct, v_percentage;
END;
$$ LANGUAGE plpgsql;
```

#### **4.3.2. Auto-Create Result Trigger**

```sql
CREATE OR REPLACE FUNCTION auto_calculate_results()
RETURNS TRIGGER AS $$
BEGIN
  -- Only calculate when exam is completed
  IF NEW.status = 'Completed' AND OLD.status != 'Completed' THEN
    INSERT INTO student_results (
      student_id,
      exam_id,
      score,
      total_questions,
      correct_answers,
      percentage,
      completion_time
    )
    SELECT
      NEW.student_id,
      NEW.exam_id,
      s.score,
      s.total_questions,
      s.correct_answers,
      s.percentage,
      NEW.end_time
    FROM calculate_exam_score(NEW.student_id, NEW.exam_id) s
    ON CONFLICT (student_id, exam_id) DO UPDATE SET
      score = EXCLUDED.score,
      total_questions = EXCLUDED.total_questions,
      correct_answers = EXCLUDED.correct_answers,
      percentage = EXCLUDED.percentage,
      completion_time = EXCLUDED.completion_time;
  END IF;

  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_auto_calculate_results
AFTER INSERT OR UPDATE ON student_exam_sessions
FOR EACH ROW
EXECUTE FUNCTION auto_calculate_results();
```

#### **4.3.3. Get System Activities Function**

```sql
CREATE OR REPLACE FUNCTION get_system_activities(
  p_limit INTEGER DEFAULT 50,
  p_offset INTEGER DEFAULT 0
)
RETURNS TABLE (
  id UUID,
  activity_type TEXT,
  description TEXT,
  actor_name TEXT,
  actor_role TEXT,
  created_at TIMESTAMP WITH TIME ZONE
) AS $$
BEGIN
  RETURN QUERY
  WITH activities AS (
    -- Exam creation activities
    SELECT
      e.id,
      'exam_created' as activity_type,
      'Ujian dibuat: ' || e.title as description,
      u.full_name as actor_name,
      u.role as actor_role,
      e.created_at
    FROM exams e
    INNER JOIN users u ON e.created_by = u.id

    UNION ALL

    -- Student exam sessions
    SELECT
      ses.id,
      CASE
        WHEN ses.status = 'In Progress' THEN 'exam_started'
        WHEN ses.status = 'Completed' THEN 'exam_completed'
        ELSE 'exam_status_changed'
      END as activity_type,
      'Sesi ujian ' ||
        CASE
          WHEN ses.status = 'In Progress' THEN 'dimulai'
          WHEN ses.status = 'Completed' THEN 'selesai'
          ELSE 'berubah'
        END ||
        ': ' || COALESCE(su.full_name, 'Unknown') as description,
      su.full_name as actor_name,
      'Student' as actor_role,
      ses.created_at
    FROM student_exam_sessions ses
    INNER JOIN users su ON ses.student_id = su.id

    UNION ALL

    -- New user registrations
    SELECT
      u.id,
      'user_registered' as activity_type,
      'Pengguna baru terdaftar: ' || u.full_name as description,
      u.full_name as actor_name,
      u.role as actor_role,
      u.created_at
    FROM users u
  )
  SELECT *
  FROM activities
  ORDER BY created_at DESC
  LIMIT p_limit OFFSET p_offset;
END;
$$ LANGUAGE plpgsql;
```

### **4.4. Edge Functions**

#### **4.4.1. Push Notification Function**

**Function**: `on-exam-created`
**Location**: `supabase/functions/on-exam-created/index.ts`
**Purpose**: Send FCM notifications to students when teacher creates new exam

**Specifications**:

**Input**:
```typescript
{
  "record": {
    "id": "uuid",
    "title": "Exam Title",
    "class_id": "uuid",
    "start_time": "ISO8601 timestamp",
    // ... other exam fields
  }
}
```

**Output**:
```typescript
{
  "message": "Notifications sent successfully",
  "success": 25,  // Number of successful notifications
  "failed": 2    // Number of failed notifications
}
```

**Error Handling**:
- Return 400 if request body is empty or invalid
- Return 200 with success count even if some notifications fail
- Log all errors for debugging
- Handle missing students or tokens gracefully

**Key Requirements**:
1. CORS support for web browser access
2. OAuth2 JWT generation using Firebase service account
3. Timezone conversion (UTC to WIB +7 hours)
4. Batch notification sending (with error handling)
5. Database access via service role key
6. Environment variable configuration

**Dependencies**:
```typescript
// deno.json (if needed)
{
  "imports": {
    "supabase": "https://esm.sh/@supabase/supabase-js@2",
    "jose": "https://deno.land/x/jose@v4.14.4/index.ts"
  }
}
```

---

## **5. API Specifications**

### **5.1. REST API Endpoints (Supabase PostgREST)**

#### **5.1.1. Authentication**

**POST /auth/v1/signup**
```json
// Request
{
  "email": "student@example.com",
  "password": "securepassword",
  "data": {
    "full_name": "John Doe",
    "role": "Student"
  }
}

// Response
{
  "access_token": "jwt_token",
  "user": {
    "id": "uuid",
    "email": "student@example.com",
    "full_name": "John Doe",
    "role": "Student"
  }
}
```

**POST /auth/v1/token?grant_type=password**
```json
// Request
{
  "email": "student@example.com",
  "password": "securepassword"
}

// Response
{
  "access_token": "jwt_token",
  "refresh_token": "refresh_token",
  "user": { /* user object */ }
}
```

**POST /auth/v1/logout**
```json
// Request Headers
Authorization: Bearer {access_token}

// Response
{ "message": "Logged out successfully" }
```

#### **5.1.2. Exam Operations**

**GET /rest/v1/exams**
```
Query Parameters:
- select: *,subject:subjects(*),class:classes(*)
- class_id: eq.{class_id}
- status: eq.Active
- start_time: gte.{timestamp}
- order: start_time.asc
```

**POST /rest/v1/exams**
```json
// Request Body
{
  "title": "Ujian Matematika",
  "description": "Ujian tengah semester",
  "subject_id": "uuid",
  "class_id": "uuid",
  "exam_type_id": "uuid",
  "start_time": "2026-02-01T08:00:00Z",
  "end_time": "2026-02-01T10:00:00Z",
  "duration_minutes": 120,
  "status": "Active"
}

// Response
{
  "id": "new_uuid",
  "title": "Ujian Matematika",
  // ... other fields
}
```

**PATCH /rest/v1/exams?id=eq.{exam_id}**
```json
// Request Body
{
  "title": "Updated Title",
  "status": "Inactive"
}

// Response
{ "id": "uuid", "title": "Updated Title", "status": "Inactive" }
```

**DELETE /rest/v1/exams?id=eq.{exam_id}**
```
Response: 204 No Content
```

#### **5.1.3. Student Exam Operations**

**GET /rest/v1/student_exam_sessions**
```
Query Parameters:
- student_id: eq.{user_id}
- exam_id: eq.{exam_id}
- status: eq.In Progress
- select: *,exam:exams(*)
```

**POST /rest/v1/student_exam_sessions**
```json
// Request Body
{
  "student_id": "uuid",
  "exam_id": "uuid",
  "start_time": "2026-02-01T08:05:00Z",
  "status": "In Progress"
}
```

**POST /rest/v1/student_answers**
```json
// Request Body
{
  "student_id": "uuid",
  "exam_id": "uuid",
  "question_id": "uuid",
  "selected_option_id": "uuid",
  "answer_time": "2026-02-01T08:10:00Z"
}
```

**GET /rest/v1/student_results**
```
Query Parameters:
- student_id: eq.{user_id}
- exam_id: eq.{exam_id}
- select: *,exam:exams(*)
```

### **5.2. Edge Function API**

**POST /functions/v1/on-exam-created**
```json
// Request Body
{
  "record": {
    "id": "uuid",
    "title": "Exam Title",
    "class_id": "uuid",
    "start_time": "2026-02-01T08:00:00Z"
    // ... other exam fields
  }
}

// Request Headers
Content-Type: application/json
Authorization: Bearer {supabase_anon_key}

// Success Response (200)
{
  "message": "Notifications sent successfully",
  "success": 25,
  "failed": 0
}

// Error Response (400/500)
{
  "error": "Error message"
}
```

### **5.3. Real-time Subscriptions**

**Subscribe to Exam Sessions**:
```dart
supabase
  .channel('exam_monitoring')
  .on(
    'postgres_changes',
    event: EventType.all,
    schema: 'public',
    table: 'student_exam_sessions',
    filter: 'exam_id=eq.{exam_id}',
    callback: (payload) {
      switch (payload.eventType) {
        case EventType.insert:
          // Handle new session
          break;
        case EventType.update:
          // Handle session update
          break;
        case EventType.delete:
          // Handle session deletion
          break;
      }
    },
  )
  .subscribe();
```

---

## **6. Security Specifications**

### **6.1. Authentication Security**

#### **JWT Token Management**
- Access token validity: 1 hour
- Refresh token validity: 30 days
- Auto-refresh mechanism implemented
- Token storage: flutter_secure_storage (AES encrypted)

#### **Session Management**
```dart
// Auth state listener for session monitoring
Supabase.instance.client.auth.onAuthStateChange.listen((data) {
  final event = data.event;

  switch (event) {
    case AuthChangeEvent.signedIn:
      // Upload FCM token
      // Navigate to appropriate dashboard
      break;
    case AuthChangeEvent.signedOut:
      // Clear local storage
      // Navigate to login
      break;
    case AuthChangeEvent.tokenRefreshed:
      // Update stored token
      break;
    case AuthChangeEvent.userUpdated:
      // Refresh user data
      break;
  }
});
```

### **6.2. CBT Security Features**

#### **App Lifecycle Monitoring**
```dart
class ExamSecurityMonitor extends StatefulWidget {
  @override
  _ExamSecurityMonitorState createState() => _ExamSecurityMonitorState();
}

class _ExamSecurityMonitorState extends State<ExamSecurityMonitor>
    with WidgetsBindingObserver {
  int suspiciousCount = 0;
  static const int maxSuspiciousCount = 3;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      // App is backgrounded, inactive, or paused
      _handleSuspiciousActivity('App backgrounded');
    }
  }

  Future<void> _handleSuspiciousActivity(String activity) async {
    suspiciousCount++;

    // Log to database
    await Supabase.instance.client
      .from('student_exam_sessions')
      .update({
        'is_flagged': true,
        'flag_count': suspiciousCount,
        'suspicious_activities': jsonEncode({
          'timestamp': DateTime.now().toIso8601String(),
          'activity': activity,
          'count': suspiciousCount,
        }),
      })
      .eq('id', sessionId);

    // Show warning
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Peringatan: Aktivitas mencurigakan terdeteksi ($suspiciousCount/$maxSuspiciousCount)'),
        backgroundColor: suspiciousCount >= maxSuspiciousCount - 1
          ? Colors.red
          : Colors.orange,
      ),
    );

    // Auto-submit on threshold
    if (suspiciousCount >= maxSuspiciousCount) {
      await _autoSubmitExam();
    }
  }

  Future<void> _autoSubmitExam() async {
    // Submit all current answers
    // Complete exam session
    // Navigate to results
  }
}
```

#### **Security Features Checklist**
- ✅ App lifecycle monitoring (background detection)
- ✅ Screen lock detection (future)
- ✅ Screenshot detection (Android - future)
- ✅ Network connectivity monitoring
- ✅ Automatic submission on security breach
- ✅ Activity logging for audit trail

### **6.3. Data Security**

#### **Encryption**
- Supabase: TLS 1.3 for all connections
- Firebase: TLS 1.3 for FCM API calls
- Local storage: AES-256 encryption (flutter_secure_storage)
- Passwords: Bcrypt hashing (Supabase Auth)

#### **Input Validation**
```dart
// Email validation
final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
if (!emailRegex.hasMatch(email)) {
  throw Exception('Format email tidak valid');
}

// Password validation
if (password.length < 6) {
  throw Exception('Password harus minimal 6 karakter');
}

// Text sanitization
final sanitizedName = text.trim().replaceAll(RegExp(r'\s+'), ' ');
```

#### **SQL Injection Prevention**
- Use Supabase client parameterized queries
- Never concatenate user input into SQL
- Validate all user input before database operations

---

## **7. Performance Requirements**

### **7.1. Response Time Targets**

| Operation | Target Response Time | Max Acceptable |
| :---- | :---- | :---- |
| **Login** | < 1 second | 2 seconds |
| **Load Dashboard** | < 2 seconds | 5 seconds |
| **Load Exam List** | < 1 second | 3 seconds |
| **Load Question** | < 500ms | 1 second |
| **Submit Answer** | < 500ms | 1 second |
| **Submit Exam** | < 2 seconds | 5 seconds |
| **Send Notification** | < 3 seconds | 10 seconds |
| **Real-time Update** | < 100ms | 500ms |

### **7.2. Scalability Requirements**

**Concurrent Users**:
- Support 100+ concurrent exam takers
- Support 50+ concurrent teacher monitoring sessions
- Handle 1000+ push notifications per batch

**Database Performance**:
- Connection pooling enabled
- Query optimization with indexes
- Materialized views for complex aggregations
- Database function for score calculation

**Caching Strategy**:
- Cache exam questions during active session
- Cache user profile data (1 hour TTL)
- Cache class and subject lists (24 hour TTL)

---

## **8. Testing Requirements**

### **8.1. Unit Tests**

**Services to Test**:
- `AuthService` - Authentication flows
- `ExamService` - CRUD operations
- `FCMService` - Token management
- `EdgeFunctionService` - HTTP calls

**Example Test**:
```dart
test('Authentication - Login with valid credentials', () async {
  // Arrange
  final mockSupabase = MockSupabaseClient();
  when(mockSupabase.auth.signInWithPassword(
    email: any,
    password: any,
  )).thenAnswer((_) async => AuthResponse(...));

  // Act
  final result = await AuthService.login('test@example.com', 'password');

  // Assert
  expect(result, isNotNull);
  expect(result?.email, 'test@example.com');
});
```

### **8.2. Widget Tests**

**Widgets to Test**:
- Login screen
- Exam list screen
- Exam taking screen
- Dashboard screens

**Example Test**:
```dart
testWidgets('Exam Screen - Displays question correctly', (tester) async {
  await tester.pumpWidget(MaterialApp(
    home: ExamScreen(examId: 'test-exam-id'),
  ));

  expect(find.text('Soal 1'), findsOneWidget);
  expect(find.byType(OptionTile), findsNWidgets(4));
});
```

### **8.3. Integration Tests**

**Flows to Test**:
1. Complete exam flow (login → take exam → submit → view results)
2. Teacher exam creation flow
3. Push notification flow (with mocked Edge Function)

**Example Test**:
```dart
testWidgets('Complete exam flow', (tester) async {
  // Login
  await tester.pumpWidget(MyApp());
  await tester.enterText(find.byKey('email-field'), 'student@example.com');
  await tester.enterText(find.byKey('password-field'), 'password');
  await tester.tap(find.byKey('login-button'));
  await tester.pumpAndSettle();

  // Verify dashboard
  expect(find.text('Dashboard'), findsOneWidget);

  // Select exam
  await tester.tap(find.byKey('exam-1'));
  await tester.pumpAndSettle();

  // Take exam
  await tester.tap(find.byKey('option-a'));
  await tester.tap(find.byKey('next-button'));
  await tester.pumpAndSettle();

  // Submit exam
  await tester.tap(find.byKey('submit-button'));
  await tester.pumpAndSettle();

  // Verify results
  expect(find.text('Nilai Anda'), findsOneWidget);
});
```

---

## **9. Deployment Requirements**

### **9.1. Environment Configuration**

#### **Development Environment**
```env
# .env.development
SUPABASE_URL=https://dev-project.supabase.co
SUPABASE_ANON_KEY=dev_anon_key
FIREBASE_PROJECT_ID=dev-cbt-system
```

#### **Production Environment**
```env
# .env.production
SUPABASE_URL=https://prod-project.supabase.co
SUPABASE_ANON_KEY=prod_anon_key
FIREBASE_PROJECT_ID=prod-cbt-system
```

### **9.2. Build Requirements**

**Android**:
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

**Web**:
- Modern browser support (Chrome 90+, Firefox 88+, Safari 14+)
- Web Crypto API support required
- PWA configuration (manifest.json)

### **9.3. Edge Function Deployment**

**Deploy Command**:
```bash
supabase functions deploy on-exam-created \
  --project-ref ajwibhjevezggszfmbyj
```

**Environment Variables**:
```bash
# Set in Supabase Dashboard
SUPABASE_URL=https://ajwibhjevezggszfmbyj.supabase.co
SUPABASE_SERVICE_ROLE_KEY=service_role_key

# Firebase service account (set in Edge Function code)
FIREBASE_PROJECT_ID=cbt-system-a426d
FIREBASE_CLIENT_EMAIL=firebase-adminsdk-fbsvc@cbt-system-a426d.iam.gserviceaccount.com
FIREBASE_PRIVATE_KEY="-----BEGIN PRIVATE KEY-----\n...\n-----END PRIVATE KEY-----\n"
```

---

## **10. Maintenance and Monitoring**

### **10.1. Logging Requirements**

**Client-Side Logging**:
```dart
// Use debugPrint for development
debugPrint('User logged in: ${user.email}');

// Use structured logging for production
Logger.log(
  level: LogLevel.info,
  message: 'Exam created',
  data: {
    'exam_id': examId,
    'teacher_id': teacherId,
    'timestamp': DateTime.now().toIso8601String(),
  },
);
```

**Edge Function Logging**:
```typescript
console.log('✅ Exam created:', record.id);
console.error('❌ Error sending notification:', error);
```

### **10.2. Error Monitoring**

**Tools to Implement**:
- Firebase Crashlytics for crash reporting
- Sentry for error tracking and performance monitoring
- Custom error logging to Supabase audit_log table

### **10.3. Performance Monitoring**

**Metrics to Track**:
- API response times
- Exam submission success rate
- Push notification delivery rate
- Concurrent user count
- Database query performance

---

## **11. Documentation Requirements**

### **11.1. User Documentation**

**Student Guide**:
- How to login
- How to take an exam
- How to view results
- Troubleshooting common issues

**Teacher Guide**:
- How to create exams
- How to add questions
- How to monitor students
- How to view results

**Admin Guide**:
- How to manage users
- How to manage classes
- How to configure settings
- System maintenance

### **11.2. Developer Documentation**

**Available Documents**:
- `README.md` - Project overview and security notice
- `docs/AI Related/AI_CONTEXT.md` - Complete project context
- `docs/AI Related/TECH_STACK.md` - Technology stack details
- `docs/AI Related/tech_spec_cbts.md` - This document
- `docs/firebase-push-notification-guide.md` - FCM implementation guide
- `CLAUDE.md` - Code-specific guidance for AI assistants

---

## **12. Change Log**

| Version | Date | Changes |
| :---- | :---- | :---- |
| **1.0** | 2025-01-08 | Initial technical specification |
| **2.0** | 2026-02-01 | Added Firebase FCM integration<br>Added Supabase Edge Functions<br>Added push notification specifications<br>Added OAuth2 JWT generation<br>Updated database schema with user_fcm_tokens<br>Added security specifications<br>Added API specifications<br>Added testing requirements<br>Added deployment requirements |

---

## **13. Approval and Sign-off**

| Role | Name | Signature | Date |
| :---- | :---- | :---- | :---- |
| **Developer** | [Your Name] | ________________ | _______ |
| **Thesis Supervisor** | [Supervisor Name] | ________________ | _______ |
| **Technical Reviewer** | [Reviewer Name] | ________________ | _______ |

---

*This technical specification is a living document and should be updated as the CBT System evolves.*

**Last Updated**: 2026-02-01
**Status**: Production Ready (99% Complete)
**Next Review**: When major features are added
