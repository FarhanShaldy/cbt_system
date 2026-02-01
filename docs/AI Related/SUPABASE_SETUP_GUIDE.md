# Supabase Database Setup Guide

This guide will help you set up the complete database for the CBT System using the provided SQL scripts.

---

## 🚀 Quick Setup

### 1. Create Supabase Project
1. Go to https://supabase.com
2. Click **New Project**
3. Choose organization: **ichbflcrrfbdrcbkpybn**
4. Enter project name: **cbt system**
5. Select region: **ap-southeast-1** (Singapore)
6. Wait for project provisioning (~2 minutes)

### 2. Run Setup Scripts
After your project is ready, open the **SQL Editor** tab in Supabase dashboard and execute the scripts in order:

#### Core Schema
1. **`supabase_setup.sql`** - Complete database schema with all tables, RLS policies, and functions

#### Data Setup
2. **`create_demo_accounts_simple.sql`** - Create demo student, teacher, and admin accounts
3. **`assign_student_to_class.sql`** - Assign students to classes for testing

#### Fixes & Updates (if needed)
4. **`fix_user_profile_trigger.sql`** - Fixes user profile creation trigger issues
5. **`sync_existing_users.sql`** - Syncs existing auth users with the users table
6. **`fix_rls_recursion.sql`** - Fixes Row Level Security recursion issues

### 3. Verify Setup
After running the scripts, verify in **Table Editor**:
- ✅ All 14 tables created
- ✅ RLS enabled on all tables
- ✅ Sample data inserted
- ✅ Demo accounts created

---

## 📋 Database Schema

### Core Tables (14 tables total)

#### 1. **users**
User accounts with role-based access control.

```sql
CREATE TABLE users (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  email TEXT UNIQUE NOT NULL,
  full_name TEXT NOT NULL,
  role TEXT NOT NULL CHECK (role IN ('Admin', 'Teacher', 'Student')),
  phone TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

**RLS Policies**:
- Users can view/update own profile
- Admins can view all users

**Rows**: 1 (demo data)

---

#### 2. **subjects**
Academic subjects/courses with visual icons.

```sql
CREATE TABLE subjects (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT UNIQUE NOT NULL,
  description TEXT,
  icon TEXT,  -- Material Icons name (e.g., 'calculate', 'science')
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

**Columns**:
- `icon`: Nama icon dari Material Icons untuk representasi visual (opsional)

**Sample Data**: Mathematics, Physics, Chemistry, Biology, Indonesian, English

---

#### 3. **classes**
Student classes or grade groups.

```sql
CREATE TABLE classes (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT UNIQUE NOT NULL,
  description TEXT,
  grade_level INTEGER,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

**Sample Data**: 10A, 10B, 11A, 11B, 12A, 12B

---

#### 4. **exam_types**
Types of exams with default configurations.

```sql
CREATE TABLE exam_types (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT UNIQUE NOT NULL,
  description TEXT,
  duration_minutes INTEGER DEFAULT 60,
  max_attempts INTEGER DEFAULT 1,
  passing_score INTEGER DEFAULT 70,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

**Sample Data**: Quiz, Mid-term, Final, Assignment

---

#### 5. **exams**
Main exam scheduling and configuration.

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
  status TEXT DEFAULT 'Draft' CHECK (status IN ('Draft', 'Scheduled', 'Active', 'Inactive')),
  randomize_questions BOOLEAN DEFAULT false,
  show_results_immediately BOOLEAN DEFAULT true,
  max_attempts INTEGER DEFAULT 1,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

**RLS Policies**:
- Students can view exams for their class only
- Teachers can manage exams for their assigned classes
- Admins have full access

**Current Rows**: 3 exams

---

#### 6. **questions**
Individual questions for each exam.

```sql
CREATE TABLE questions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  exam_id UUID REFERENCES exams(id) ON DELETE CASCADE,
  question_number INTEGER NOT NULL,
  question_text TEXT NOT NULL,
  question_type TEXT DEFAULT 'MultipleChoice' CHECK (question_type IN ('MultipleChoice', 'TrueFalse', 'Essay')),
  points INTEGER DEFAULT 1,
  explanation TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

**Current Rows**: 9 questions

---

#### 7. **options**
Multiple choice options for questions.

```sql
CREATE TABLE options (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  question_id UUID REFERENCES questions(id) ON DELETE CASCADE,
  option_text TEXT NOT NULL,
  is_correct BOOLEAN DEFAULT false,
  option_letter CHAR,  -- A, B, C, D, etc.
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

**Current Rows**: 36 options

---

#### 8. **teacher_courses**
Links teachers to classes and subjects they teach.

```sql
CREATE TABLE teacher_courses (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  teacher_id UUID REFERENCES users(id),
  class_id UUID REFERENCES classes(id),
  subject_id UUID REFERENCES subjects(id),
  assigned_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

**RLS Policies**:
- Teachers can view their own assignments
- Admins can view all assignments

---

#### 9. **students**
Links users to classes as enrolled students.

```sql
CREATE TABLE students (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES users(id),
  class_id UUID REFERENCES classes(id),
  student_number TEXT UNIQUE,
  enrolled_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

**RLS Policies**:
- Students can view own enrollment
- Teachers can view students in their classes
- Admins have full access

---

#### 10. **student_exam_sessions**
Tracks exam sessions with security monitoring.

```sql
CREATE TABLE student_exam_sessions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  student_id UUID REFERENCES users(id),
  exam_id UUID REFERENCES exams(id),
  session_number INTEGER DEFAULT 1,
  start_time TIMESTAMP WITH TIME ZONE NOT NULL,
  end_time TIMESTAMP WITH TIME ZONE,
  status TEXT DEFAULT 'In Progress' CHECK (status IN ('In Progress', 'Completed', 'Terminated')),
  is_flagged BOOLEAN DEFAULT false,
  flag_reason TEXT,
  device_info TEXT,
  ip_address INET,
  browser_info TEXT,
  remaining_time NUMERIC,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

**Security Features**:
- `is_flagged`: Marks suspicious activity
- `flag_reason`: Records why session was flagged
- `device_info`, `ip_address`, `browser_info`: CBT security tracking
- `remaining_time`: Timer tracking for exam

**Current Rows**: 2 sessions

---

#### 11. **student_answers**
Stores student responses to questions.

```sql
CREATE TABLE student_answers (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  student_id UUID REFERENCES users(id),
  exam_id UUID REFERENCES exams(id),
  question_id UUID REFERENCES questions(id),
  selected_option_id UUID REFERENCES options(id),
  answer_text TEXT,  -- For essay questions
  time_spent_seconds INTEGER DEFAULT 0,
  answer_time TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  is_reviewed BOOLEAN DEFAULT false
);
```

**RLS Policies**:
- Students can access own answers only
- Teachers can view answers from their classes

---

#### 12. **student_results**
Computed exam results with grades.

```sql
CREATE TABLE student_results (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  student_id UUID REFERENCES users(id),
  exam_id UUID REFERENCES exams(id),
  score INTEGER DEFAULT 0,
  total_questions INTEGER DEFAULT 0,
  correct_answers INTEGER DEFAULT 0,
  wrong_answers INTEGER DEFAULT 0,
  unanswered_questions INTEGER DEFAULT 0,
  percentage NUMERIC DEFAULT 0.00,
  time_taken_minutes INTEGER,
  completion_time TIMESTAMP WITH TIME ZONE,
  grade TEXT,
  passed BOOLEAN DEFAULT false,
  session_id UUID REFERENCES student_exam_sessions(id),
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

**Features**:
- Auto-calculated on exam completion
- Tracks correct, wrong, and unanswered counts
- Percentage and grade calculation
- Pass/fail determination

**Current Rows**: 2 results

---

#### 13. **settings**
Application configuration key-value store.

```sql
CREATE TABLE settings (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  key TEXT UNIQUE NOT NULL,
  value TEXT,
  description TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

**Sample Settings**:
- `max_suspicious_count`: Maximum app backgrounding violations
- `exam_auto_submit_enabled`: Enable/disable auto-submit
- `notification_enabled`: Enable push notifications

---

#### 14. **audit_log**
Action tracking for security and compliance.

```sql
CREATE TABLE audit_log (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES users(id),
  action TEXT NOT NULL,
  table_name TEXT,
  record_id UUID,
  old_values JSONB,
  new_values JSONB,
  ip_address INET,
  user_agent TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

**Tracks**:
- User logins/logouts
- Exam creation/modification
- Student enrollment changes
- Settings modifications
- Suspicious activity events

---

#### 15. **user_fcm_tokens** ✨ NEW (Feb 2026)
Firebase Cloud Messaging tokens for push notifications.

```sql
CREATE TABLE user_fcm_tokens (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  fcm_token TEXT UNIQUE NOT NULL,
  device_info TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

**Purpose**:
- Stores FCM registration tokens for each user device
- Enables push notifications for exam announcements
- Supports multiple devices per user

**RLS Policies**:
- Users can manage own FCM tokens only
```sql
CREATE POLICY "Users can manage own FCM tokens"
ON user_fcm_tokens FOR ALL
USING (auth.uid() = user_id)
WITH CHECK (auth.uid() = user_id);
```

**Current Rows**: 2 tokens

---

## 🔐 Row Level Security (RLS)

### RLS Enabled Tables
All 14 tables in the `public` schema have RLS enabled:

```sql
ALTER TABLE users ENABLE ROW LEVEL SECURITY;
ALTER TABLE subjects ENABLE ROW LEVEL SECURITY;
ALTER TABLE classes ENABLE ROW LEVEL SECURITY;
ALTER TABLE exam_types ENABLE ROW LEVEL SECURITY;
ALTER TABLE exams ENABLE ROW LEVEL SECURITY;
ALTER TABLE questions ENABLE ROW LEVEL SECURITY;
ALTER TABLE options ENABLE ROW LEVEL SECURITY;
ALTER TABLE teacher_courses ENABLE ROW LEVEL SECURITY;
ALTER TABLE students ENABLE ROW LEVEL SECURITY;
ALTER TABLE student_exam_sessions ENABLE ROW LEVEL SECURITY;
ALTER TABLE student_answers ENABLE ROW LEVEL SECURITY;
ALTER TABLE student_results ENABLE ROW LEVEL SECURITY;
ALTER TABLE settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE audit_log ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_fcm_tokens ENABLE ROW LEVEL SECURITY;
```

### Key RLS Policies

#### Students
```sql
-- Can view own profile
CREATE POLICY "Students can view own profile"
ON users FOR SELECT
USING (auth.uid() = id);

-- Can view exams for their class
CREATE POLICY "Students can view class exams"
ON exams FOR SELECT
USING (
  class_id IN (
    SELECT class_id FROM students WHERE user_id = auth.uid()
  )
);

-- Can access own answers
CREATE POLICY "Students can access own answers"
ON student_answers FOR ALL
USING (student_id = auth.uid());

-- Can access own results
CREATE POLICY "Students can access own results"
ON student_results FOR ALL
USING (student_id = auth.uid());

-- Can manage own FCM tokens ✨
CREATE POLICY "Users can manage own FCM tokens"
ON user_fcm_tokens FOR ALL
USING (auth.uid() = user_id)
WITH CHECK (auth.uid() = user_id);
```

#### Teachers
```sql
-- Can view exams for their assigned classes
CREATE POLICY "Teachers can view assigned class exams"
ON exams FOR SELECT
USING (
  EXISTS (
    SELECT 1 FROM teacher_courses
    WHERE teacher_id = auth.uid()
    AND class_id = exams.class_id
  )
);

-- Can manage exams for their subjects
CREATE POLICY "Teachers can manage own exams"
ON exams FOR ALL
USING (
  created_by = auth.uid() OR
  EXISTS (
    SELECT 1 FROM teacher_courses
    WHERE teacher_id = auth.uid()
    AND subject_id = exams.subject_id
  )
);
```

#### Admins
```sql
-- Full access via service role key
-- Admins bypass RLS when using service role authentication
```

---

## 📊 Database Functions

### 1. calculate_exam_score()
Automatically calculates student exam scores.

```sql
CREATE OR REPLACE FUNCTION calculate_exam_score(
  p_student_id UUID,
  p_exam_id UUID
)
RETURNS TABLE (
  score INTEGER,
  total_questions INTEGER,
  correct_answers INTEGER,
  wrong_answers INTEGER,
  unanswered_questions INTEGER,
  percentage NUMERIC
)
AS $$
BEGIN
  RETURN QUERY
  SELECT
    COALESCE(COUNT(*) FILTER (WHERE o.is_correct = true), 0) AS score,
    COUNT(*) AS total_questions,
    COALESCE(COUNT(*) FILTER (WHERE o.is_correct = true), 0) AS correct_answers,
    COALESCE(COUNT(*) FILTER (WHERE o.is_correct = false AND sa.selected_option_id IS NOT NULL), 0) AS wrong_answers,
    COALESCE(COUNT(*) FILTER (WHERE sa.selected_option_id IS NULL), 0) AS unanswered_questions,
    CASE
      WHEN COUNT(*) > 0 THEN
        ROUND((COALESCE(COUNT(*) FILTER (WHERE o.is_correct = true), 0)::NUMERIC / COUNT(*)) * 100, 2)
      ELSE 0
    END AS percentage
  FROM questions q
  LEFT JOIN student_answers sa ON sa.question_id = q.id AND sa.student_id = p_student_id
  LEFT JOIN options o ON o.id = sa.selected_option_id
  WHERE q.exam_id = p_exam_id;
END;
$$ LANGUAGE plpgsql;
```

### 2. auto_calculate_results()
Trigger function to auto-calculate results on exam completion.

```sql
CREATE OR REPLACE FUNCTION auto_calculate_results()
RETURNS TRIGGER AS $$
BEGIN
  -- Only calculate if session is marked as completed
  IF NEW.status = 'Completed' AND OLD.status != 'Completed' THEN
    INSERT INTO student_results (
      student_id,
      exam_id,
      score,
      total_questions,
      correct_answers,
      wrong_answers,
      unanswered_questions,
      percentage,
      completion_time,
      session_id
    )
    SELECT
      NEW.student_id,
      NEW.exam_id,
      score.*,
      NOW(),
      NEW.id
    FROM calculate_exam_score(NEW.student_id, NEW.exam_id) AS score
    ON CONFLICT (student_id, exam_id) DO UPDATE SET
      score = EXCLUDED.score,
      total_questions = EXCLUDED.total_questions,
      correct_answers = EXCLUDED.correct_answers,
      wrong_answers = EXCLUDED.wrong_answers,
      unanswered_questions = EXCLUDED.unanswered_questions,
      percentage = EXCLUDED.percentage,
      completion_time = EXCLUDED.completion_time,
      updated_at = NOW();
  END IF;

  RETURN NEW;
END;
$$ LANGUAGE plpgsql;
```

**Trigger**:
```sql
CREATE TRIGGER trigger_auto_calculate_results
AFTER UPDATE ON student_exam_sessions
FOR EACH ROW
EXECUTE FUNCTION auto_calculate_results();
```

### 3. validate_exam_setup()
Validates exam configuration before creation.

```sql
CREATE OR REPLACE FUNCTION validate_exam_setup(p_exam_id UUID)
RETURNS TABLE (
  is_valid BOOLEAN,
  message TEXT
) AS $$
BEGIN
  -- Check if exam has questions
  IF NOT EXISTS (
    SELECT 1 FROM questions WHERE exam_id = p_exam_id
  ) THEN
    RETURN QUERY SELECT false, 'Exam has no questions'::TEXT;
    RETURN;
  END IF;

  -- Check if all questions have options
  IF EXISTS (
    SELECT 1 FROM questions q
    WHERE q.exam_id = p_exam_id
    AND NOT EXISTS (
      SELECT 1 FROM options WHERE question_id = q.id
    )
  ) THEN
    RETURN QUERY SELECT false, 'Some questions have no options'::TEXT;
    RETURN;
  END IF;

  -- Check if all questions have correct answers
  IF EXISTS (
    SELECT 1 FROM questions q
    WHERE q.exam_id = p_exam_id
    AND NOT EXISTS (
      SELECT 1 FROM options
      WHERE question_id = q.id AND is_correct = true
    )
  ) THEN
    RETURN QUERY SELECT false, 'Some questions have no correct answer'::TEXT;
    RETURN;
  END IF;

  RETURN QUERY SELECT true, 'Exam setup is valid'::TEXT;
END;
$$ LANGUAGE plpgsql;
```

---

## 🔧 Edge Functions ✨ NEW

### on-exam-created
Sends FCM push notifications to students when a teacher creates an exam.

**Location**: `supabase/functions/on-exam-created/index.ts`

**Functionality**:
1. Receives exam data via HTTP POST webhook
2. Queries all students enrolled in the exam's class
3. Retrieves their FCM tokens from `user_fcm_tokens` table
4. Generates OAuth2 JWT for Firebase authentication
5. Sends push notifications via Firebase FCM HTTP v1 API
6. Converts UTC time to WIB (+7 hours) for display

**Environment Variables Required**:
```bash
FIREBASE_PROJECT_ID=cbt-system-a426d
FIREBASE_CLIENT_EMAIL=firebase-adminsdk-xxx@cbt-system-a426d.iam.gserviceaccount.com
FIREBASE_PRIVATE_KEY="-----BEGIN PRIVATE KEY-----\n...\n-----END PRIVATE KEY-----\n"
```

**Deploy**:
```bash
supabase functions deploy on-exam-created --project-ref ajwibhjevezggszfmbyj
```

**Test**:
```bash
supabase functions invoke on-exam-created \
  --project-ref ajwibhjevezggszfmbyj \
  --data '{"record": {"id": "...", "title": "Math Quiz", "class_id": "...", "start_time": "2026-02-01T10:00:00Z"}}'
```

---

## 🧪 Testing the Setup

### 1. Create Test Users

```sql
-- Create admin user
INSERT INTO users (id, email, full_name, role) VALUES
(gen_random_uuid(), 'admin@cbt.test', 'Admin User', 'Admin');

-- Create teacher user
INSERT INTO users (id, email, full_name, role) VALUES
(gen_random_uuid(), 'teacher@cbt.test', 'Teacher User', 'Teacher');

-- Create student user
INSERT INTO users (id, email, full_name, role) VALUES
(gen_random_uuid(), 'student@cbt.test', 'Student User', 'Student');
```

### 2. Link Users to Classes

```sql
-- Link teacher to class 10A for Mathematics
INSERT INTO teacher_courses (teacher_id, class_id, subject_id) VALUES
((SELECT id FROM users WHERE email = 'teacher@cbt.test'),
 (SELECT id FROM classes WHERE name = '10A'),
 (SELECT id FROM subjects WHERE name = 'Mathematics'));

-- Link student to class 10A
INSERT INTO students (user_id, class_id, student_number) VALUES
((SELECT id FROM users WHERE email = 'student@cbt.test'),
 (SELECT id FROM classes WHERE name = '10A'),
 '2024001');
```

### 3. Create Sample Exam

```sql
-- Create a sample exam
INSERT INTO exams (title, description, subject_id, class_id, exam_type_id, start_time, end_time, created_by) VALUES
('Mathematics Quiz 1', 'Introduction to Algebra',
 (SELECT id FROM subjects WHERE name = 'Mathematics'),
 (SELECT id FROM classes WHERE name = '10A'),
 (SELECT id FROM exam_types WHERE name = 'Quiz'),
 NOW(),
 NOW() + INTERVAL '30 minutes',
 (SELECT id FROM users WHERE email = 'teacher@cbt.test'));

-- Add questions to the exam
INSERT INTO questions (exam_id, question_number, question_text) VALUES
((SELECT id FROM exams WHERE title = 'Mathematics Quiz 1'), 1, 'What is 2 + 2?'),
((SELECT id FROM exams WHERE title = 'Mathematics Quiz 1'), 2, 'What is 5 × 5?'),
((SELECT id FROM exams WHERE title = 'Mathematics Quiz 1'), 3, 'What is 10 ÷ 2?');

-- Add options for the first question
INSERT INTO options (question_id, option_text, is_correct, option_letter) VALUES
((SELECT id FROM questions WHERE question_number = 1), '3', false, 'A'),
((SELECT id FROM questions WHERE question_number = 1), '4', true, 'B'),
((SELECT id FROM questions WHERE question_number = 1), '5', false, 'C'),
((SELECT id FROM questions WHERE question_number = 1), '6', false, 'D');
```

### 4. Test the Functions

```sql
-- Test the validation function
SELECT * FROM validate_exam_setup((SELECT id FROM exams WHERE title = 'Mathematics Quiz 1'));

-- Test the score calculation (after student submits answers)
SELECT * FROM calculate_exam_score(
  (SELECT id FROM users WHERE email = 'student@cbt.test'),
  (SELECT id FROM exams WHERE title = 'Mathematics Quiz 1')
);
```

### 5. Test Push Notifications ✨

```sql
-- Add FCM token for student (get from Firebase console or app)
INSERT INTO user_fcm_tokens (user_id, fcm_token, device_info) VALUES
((SELECT id FROM users WHERE email = 'student@cbt.test'),
 'dummy_fcm_token_for_testing',
 'Pixel 6 - Android 14');
```

Then create an exam from the Flutter app to trigger the notification.

---

## 🚨 Important Notes

### Security
1. **Row Level Security** is enabled - users can only access authorized data
2. **Automatic Score Calculation** - Results calculated when exams completed
3. **Audit Logging** - All important actions tracked for security
4. **Referential Integrity** - Foreign key constraints ensure data consistency
5. **CBT Security** - App lifecycle monitoring detects suspicious activity

### Indexes
The following indexes are created for performance:

```sql
-- Users
CREATE INDEX idx_users_email ON users(email);
CREATE INDEX idx_users_role ON users(role);

-- Exams
CREATE INDEX idx_exams_class_id ON exams(class_id);
CREATE INDEX idx_exams_subject_id ON exams(subject_id);
CREATE INDEX idx_exams_start_time ON exams(start_time);
CREATE INDEX idx_exams_status ON exams(status);

-- Questions
CREATE INDEX idx_questions_exam_id ON questions(exam_id);

-- Student Data
CREATE INDEX idx_student_exam_sessions_student_id ON student_exam_sessions(student_id);
CREATE INDEX idx_student_exam_sessions_exam_id ON student_exam_sessions(exam_id);
CREATE INDEX idx_student_answers_student_id ON student_answers(student_id);
CREATE INDEX idx_student_results_student_id ON student_results(student_id);

-- FCM Tokens ✨
CREATE INDEX idx_user_fcm_tokens_user_id ON user_fcm_tokens(user_id);
CREATE UNIQUE INDEX idx_user_fcm_tokens_token ON user_fcm_tokens(fcm_token);
```

---

## 🔍 Troubleshooting

### Common Issues

#### 1. Permission Denied Errors
**Solutions**:
- Make sure RLS policies are enabled
- Check if user has correct role in users table
- Verify user is authenticated in Supabase Auth
- Test policy logic in Supabase SQL Editor

#### 2. Exams Not Showing
**Solutions**:
- Check if student is enrolled in correct class
- Verify exam status is 'Active'
- Check exam start and end times
- Ensure teacher is assigned to class and subject

#### 3. Score Calculation Issues
**Solutions**:
- Ensure questions have correct answers marked
- Verify student has submitted answers
- Check if exam session is marked as 'Completed'
- Test `calculate_exam_score()` function manually

#### 4. Notifications Not Received ✨
**Solutions**:
- Check app has notification permissions
- Verify FCM token uploaded to `user_fcm_tokens`
- Check device notification settings
- Reinstall app to regenerate FCM token
- Check Edge Function logs in Supabase dashboard
- Verify Firebase service account credentials
- Test OAuth2 JWT generation

---

## 📞 Support

If you encounter issues with database setup:

1. **Check Supabase logs** in the dashboard
2. **Verify all tables created** successfully in Table Editor
3. **Test with provided sample data** first
4. **Ensure Flutter app has correct** Supabase credentials
5. **Check Edge Function logs** for notification issues

---

## ✅ Setup Checklist

- [ ] Supabase project created
- [ ] `supabase_setup.sql` executed
- [ ] All 14 tables visible in Table Editor
- [ ] RLS enabled on all tables
- [ ] Demo accounts created
- [ ] Students assigned to classes
- [ ] Sample exam created with questions
- [ ] Test validation function works
- [ ] FCM tokens table created ✨
- [ ] Edge Function deployed ✨
- [ ] Push notification tested ✨

The database is now ready for your CBT System! 🎉

---

**Project**: cbt system
**Project ID**: ajwibhjevezggszfmbyj
**Region**: ap-southeast-1 (Singapore)
**Database Version**: PostgreSQL 17.6.1
**Last Updated**: February 2026 (Version 2.0 - with FCM support)
