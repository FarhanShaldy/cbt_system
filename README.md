# CBT System - Computer-Based Test System

A minimalist Flutter application for computer-based testing with Supabase backend, designed for educational institutions with role-based access control.

---

## ⚠️ Security Notice & Disclaimer

### Project Context
This project was developed for **academic purposes (skripsi)** with the following characteristics:
- **Private repository** - Accessible only to supervisors and campus staff
- **Dummy data** - All data in the database is sample/test data, not production data
- **Academic use** - Developed for educational assessment and demonstration

### Current Implementation

For the purpose of this academic project, credentials are **hardcoded in the source code**:

**File:** `lib/services/auth_service.dart`
- Supabase URL
- Anonymous key
- Service role key (for administrative operations)

### ⚠️ Security Warning

**This approach is NOT suitable for production deployment.**

For production or public deployment, the following security measures MUST be implemented:

#### 1. Environment Variables
Never hardcode credentials in source code. Use environment variables:

**Example:**
```dart
// lib/config/app_config.dart
class AppConfig {
  static String get supabaseUrl =>
    const String.fromEnvironment('SUPABASE_URL');

  static String get supabaseAnonKey =>
    const String.fromEnvironment('SUPABASE_ANON_KEY');
}
```

**.env file (do not commit to git):**
```
SUPABASE_URL=https://your-project.supabase.co
SUPABASE_ANON_KEY=your-anon-key-here
```

**Update .gitignore:**
```
.env
.env.local
.env.*.local
```

#### 2. Service Role Key Protection
- Service role key should NEVER be exposed in client-side code
- Use service role only in server-side (Edge Functions, cloud functions)
- Implement proper backend for administrative operations

#### 3. Access Control
- Enable Row Level Security (RLS) properly
- Implement proper authentication flow
- Use JWT tokens with proper expiration
- Implement rate limiting

#### 4. Credential Rotation
- Rotate API keys regularly
- Revoke compromised keys immediately
- Use different credentials for development, staging, and production

#### 5. Code Security
- Never commit `.env` files or credentials to version control
- Use secrets management tools (AWS Secrets Manager, HashiCorp Vault, etc.)
- Implement proper audit logging
- Regular security audits

### Production Deployment Checklist

Before deploying to production:

- [ ] Remove all hardcoded credentials from source code
- [ ] Implement environment variable configuration
- [ ] Use different Supabase project for production
- [ ] Generate new API keys
- [ ] Configure proper RLS policies
- [ ] Implement SSL/TLS for all communications
- [ ] Set up monitoring and alerting
- [ ] Implement backup strategy
- [ ] Conduct security testing
- [ ] Enable two-factor authentication (if applicable)
- [ ] Review and update dependencies regularly

### Academic Use Notes

For **thesis/skripsi evaluation**:

**Current approach (hardcoded credentials) is acceptable for this academic project** because:
- ✅ Repository is private and access is limited
- ✅ Data is dummy/test data, not real user information
- ✅ Purpose is educational demonstration, not commercial use
- ✅ Stakeholders (supervisors, staff) are trusted individuals
- ✅ Simplifies setup for academic evaluation

**Recommended documentation for thesis:**
- Explain the security considerations
- Document production deployment requirements
- Show awareness of security best practices
- Include this in "Future Work" or "Recommendations" chapter

### Disclaimer

This software is provided as-is for academic purposes. The developer is not responsible for:
- Unauthorized access to Supabase project
- Data breaches or security incidents
- Misuse of credentials exposed in the code
- Any damages resulting from production deployment without proper security measures

Users of this codebase must:
- Obtain their own Supabase project and Firebase project
- Generate their own API keys and credentials
- Implement proper security measures for production use
- Comply with their institution's security policies

### Contact

For questions about security implementation or deployment guidance, consult:
- Supabase documentation: https://supabase.com/docs
- Firebase documentation: https://firebase.google.com/docs
- OWASP security guidelines: https://owasp.org/

---

## Features

### Student Features
- 📝 Exam taking interface with question navigation
- ⏱️ Real-time exam timer with color-coded warnings
- 🔒 CBT security features (app lifecycle monitoring)
- 📊 Exam results and performance analytics

### Teacher Features
- 📊 Dashboard with exam statistics
- ✏️ Create and manage exams
- 👥 Real-time exam monitoring
- 📈 View student results and analytics

### Admin Features
- 👥 User management (students, teachers, admins)
- 🏫 Class management
- ⚙️ System settings and configuration
- 📈 System-wide statistics and reports

## Technical Architecture

- **Frontend**: Flutter (Dart) - Cross-platform mobile and web
- **Backend**: Supabase - PostgreSQL database, authentication, realtime, and API
- **Design**: Minimalist blue theme with clean aesthetics
- **State Management**: Riverpod
- **Navigation**: Go Router
- **Security**: Row Level Security (RLS) and CBT monitoring

## Getting Started

### Prerequisites

- Flutter SDK (>=3.9.2)
- Dart SDK
- Supabase account and project

### Installation

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd cbt_system
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Configure Supabase**

   Create a Supabase project and update the following in `lib/services/auth_service.dart`:
   ```dart
   await Supabase.initialize(
     url: 'YOUR_SUPABASE_URL', // Replace with your Supabase URL
     anonKey: 'YOUR_SUPABASE_ANON_KEY', // Replace with your Supabase anon key
   );
   ```

4. **Run the application**
   ```bash
   flutter run
   ```

   For web:
   ```bash
   flutter run -d chrome
   ```

   For mobile:
   ```bash
   flutter run -d <device-id>
   ```

---

## Database Schema

The application requires the following Supabase tables:

### Users Table
```sql
CREATE TABLE users (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  email TEXT UNIQUE NOT NULL,
  full_name TEXT NOT NULL,
  role TEXT NOT NULL CHECK (role IN ('Student', 'Teacher', 'Admin')),
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

### Exams Table
```sql
CREATE TABLE exams (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  title TEXT NOT NULL,
  description TEXT,
  subject_id UUID REFERENCES subjects(id),
  class_id UUID REFERENCES classes(id),
  exam_type_id UUID REFERENCES exam_types(id),
  start_time TIMESTAMP WITH TIME ZONE NOT NULL,
  end_time TIMESTAMP WITH TIME ZONE NOT NULL,
  created_by UUID REFERENCES users(id),
  status TEXT DEFAULT 'Active',
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

### Questions Table
```sql
CREATE TABLE questions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  exam_id UUID REFERENCES exams(id) ON DELETE CASCADE,
  question_number INTEGER NOT NULL,
  question_text TEXT NOT NULL,
  question_type TEXT DEFAULT 'MultipleChoice',
  points INTEGER DEFAULT 1,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

### Options Table
```sql
CREATE TABLE options (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  question_id UUID REFERENCES questions(id) ON DELETE CASCADE,
  option_text TEXT NOT NULL,
  is_correct BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

### Student Exam Sessions Table
```sql
CREATE TABLE student_exam_sessions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  student_id UUID REFERENCES users(id),
  exam_id UUID REFERENCES exams(id),
  start_time TIMESTAMP WITH TIME ZONE NOT NULL,
  end_time TIMESTAMP WITH TIME ZONE,
  status TEXT DEFAULT 'In Progress',
  is_flagged BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

### Student Answers Table
```sql
CREATE TABLE student_answers (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  student_id UUID REFERENCES users(id),
  exam_id UUID REFERENCES exams(id),
  question_id UUID REFERENCES questions(id),
  selected_option_id UUID REFERENCES options(id),
  answer_time TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(student_id, exam_id, question_id)
);
```

### Student Results Table
```sql
CREATE TABLE student_results (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  student_id UUID REFERENCES users(id),
  exam_id UUID REFERENCES exams(id),
  score INTEGER,
  total_questions INTEGER,
  correct_answers INTEGER,
  percentage DECIMAL(5,2),
  completion_time TIMESTAMP WITH TIME ZONE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(student_id, exam_id)
);
```

## Row Level Security (RLS)

Enable RLS on all tables and create policies:

```sql
-- Enable RLS
ALTER TABLE users ENABLE ROW LEVEL SECURITY;
ALTER TABLE exams ENABLE ROW LEVEL SECURITY;
ALTER TABLE questions ENABLE ROW LEVEL SECURITY;
ALTER TABLE student_answers ENABLE ROW LEVEL SECURITY;
ALTER TABLE student_results ENABLE ROW LEVEL SECURITY;

-- Users can only see/update their own profile
CREATE POLICY "Users can view own profile" ON users
  FOR SELECT USING (auth.uid() = id);

CREATE POLICY "Users can update own profile" ON users
  FOR UPDATE USING (auth.uid() = id);

-- Students can only see exams for their class
CREATE POLICY "Students can view their exams" ON exams
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM students s
      WHERE s.user_id = auth.uid()
      AND s.class_id = exams.class_id
    )
  );

-- Students can only access their own answers and results
CREATE POLICY "Students can access own answers" ON student_answers
  FOR ALL USING (student_id = auth.uid());

CREATE POLICY "Students can access own results" ON student_results
  FOR ALL USING (student_id = auth.uid());
```

## Design System

The application follows a minimalist design principle with:

### Color Palette
- **Primary Blue**: #0077B6 (Headers, primary buttons, active states)
- **Accent Yellow/Orange**: #FFB703 (CTA buttons, warnings, progress indicators)
- **Background**: #F8F9FA / #FFFFFF (Main backgrounds, cards)
- **Text/Icons**: #023047 (Body text, navigation labels)

### Typography
- **Font**: Roboto (Material Design)
- **Spacing**: Consistent multiples of 8 pixels
- **Components**: Minimal elevation, rounded corners (8.0px radius)

## Security Features

### CBT Security
- **App Lifecycle Monitoring**: Detects when app is minimized/backgrounded
- **Real-time Monitoring**: Teachers can monitor active exam sessions
- **Suspicious Activity Logging**: Records unusual behavior during exams
- **Time Enforcement**: Strict time controls with automatic submission

### Data Security
- **Row Level Security**: Database-level access control
- **Authentication**: Secure user authentication with Supabase Auth
- **Role-based Access**: Different features based on user roles

## Development

### Current Status

✅ **Completed Features:**
- **Project Setup** - Complete Flutter project with dependencies
- **Design System** - Minimalist blue theme with consistent styling
- **Authentication Service** - Supabase Auth integration with role management
- **Navigation** - Role-based routing with Go Router
- **Student Interface** - Exam list, taking interface, and results screen
- **Teacher/Admin Dashboards** - Management interfaces for staff
- **CBT Security** - App lifecycle monitoring and suspicious activity logging
- **Database Schema** - Complete Supabase database structure with RLS
- **Build System** - Working Flutter build process

⚠️ **Known Issues:**
- Some Supabase integration features require production configuration for full functionality
- Navigation features currently use console logs (ready for GoRouter integration)
- Real-time monitoring requires Supabase project setup
- Some advanced features need production database configuration

### Common Commands

```bash
# Install dependencies
flutter pub get

# Run the app (main.dart)
flutter run

# Run on web
flutter run -d chrome

# Build web
flutter build web

# Build APK
flutter build apk

# Run tests
flutter test

# Analyze code
flutter analyze
```

## 🚀 Deployment & Distribution

### Firebase App Distribution

This project uses **Firebase App Distribution** for easy app distribution to testers. No more manual APK transfers via Google Drive!

#### Benefits

- ✅ **Auto-notifications**: Testers get email/push notifications for new updates
- ✅ **One-tap install**: Testers can download and install with a single click
- ✅ **Version management**: All versions organized in one place
- ✅ **Free**: No cost for distribution
- ✅ **Integrated**: Already connected to your Firebase project (cbt-system-a426d)

#### Setup (One-Time)

**1. Install Firebase CLI**
```bash
npm install -g firebase-tools
```

**2. Login to Firebase**
```bash
firebase login
```

**3. Enable App Distribution in Firebase Console**

- Go to: https://console.firebase.google.com/
- Select project: `cbt-system-a426d`
- Navigate to: **App Distribution**
- Click: **Get Started** → Select **Android**
- Enter your app ID (from `android/app/build.gradle`):
  ```gradle
  applicationId "com.sistematis.cbt_system"  // or your actual package name
  ```

#### Upload New Release

**Via Firebase CLI (Recommended):**
```bash
# Build APK
flutter build apk

# Upload to Firebase App Distribution
firebase appdistribution:distribute build/app/outputs/flutter-apk/app-release.apk \
  --app com.sistematis.cbt_system \
  --groups "siswa,guru,admin" \
  --release-notes "Versi 1.0.1: Perbaikan dark mode pada splash, login, dan register screen"
```

**Via Firebase Console:**
1. Go to Firebase Console → App Distribution
2. Click: **Upload & Distribute**
3. Drag & drop APK file
4. Add release notes
5. Select tester groups
6. Click: **Distribute**

#### Manage Testers

**Add Testers:**
1. Go to Firebase Console → App Distribution → **Testers & Groups**
2. Add testers with their email addresses
3. Assign them to groups (siswa, guru, admin, etc.)

**Tester Experience:**
1. Tester receives email: "New version available"
2. Click link in email
3. Install **Firebase App Tester App** from Play Store (one-time)
4. CBT System app installs automatically
5. For future updates: Just tap "Update" in Firebase App Tester App

#### Version Management

Update version in `android/app/build.gradle` before each release:

```gradle
defaultConfig {
    applicationId "com.sistematis.cbt_system"
    minSdkVersion 21
    targetSdkVersion 34
    versionCode 2        // Increment for each release
    versionName "1.0.1"  // Readable version name
}
```

#### Release Notes Best Practices

Always include clear release notes:
- **Version number**: e.g., "Versi 1.0.1"
- **New features**: What's new in this version
- **Bug fixes**: What issues were fixed
- **Breaking changes**: Any changes that affect users

**Example:**
```
Versi 1.0.1:
- Fixed: Dark mode support on splash, login, and register screens
- Fixed: Icon colors now adapt to system theme
- Improved: App performance and stability
```

#### Firebase Project Information

- **Project ID**: `cbt-system-a426d`
- **Project URL**: https://console.firebase.google.com/project/cbt-system-a426d
- **Package Name**: Check `android/app/build.gradle` → `applicationId`

#### Distribution Workflow

```bash
# 1. Make code changes
# 2. Update version in android/app/build.gradle
# 3. Build APK
flutter build apk

# 4. Upload to Firebase App Distribution
firebase appdistribution:distribute build/app/outputs/flutter-apk/app-release.apl \
  --app com.sistematis.cbt_system \
  --groups "siswa,guru,admin" \
  --release-notes "Your release notes here"

# 5. Done! Testers receive automatic notifications
```

**Total time: ~3 minutes** (including build)

### Project Structure

```
lib/
├── app_router.dart           # Navigation configuration
├── main.dart                 # App entry point
├── providers/                # State management
│   └── auth_provider.dart
├── services/                 # Business logic and API calls
│   ├── auth_service.dart
│   └── exam_service.dart
├── screens/                  # UI screens
│   ├── auth/
│   ├── student/
│   ├── teacher/
│   ├── admin/
│   └── profile/
├── theme/                    # App theming and design system
│   └── app_theme.dart
└── widgets/                  # Reusable UI components
```

## Contributing

1. Follow the minimalist design principles
2. Use consistent spacing (multiples of 8px)
3. Implement proper error handling with Snackbars
4. Add comprehensive error messages
5. Test thoroughly before submitting PRs

## License

This project is licensed under the MIT License.

## Support

For support and questions, please open an issue in the repository.
