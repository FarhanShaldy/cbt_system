-- =====================================================
-- CBT System Supabase Database Setup Script
-- Computer-Based Test System
-- Version: 2.0 (with Firebase FCM Support)
-- =====================================================
-- Execute this script in your Supabase SQL Editor
-- =====================================================

-- Enable necessary extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- =====================================================
-- 1. TABLES WITH RELATIONSHIPS
-- =====================================================

-- Users table - User management with roles
CREATE TABLE IF NOT EXISTS users (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  email TEXT UNIQUE NOT NULL,
  full_name TEXT NOT NULL,
  role TEXT NOT NULL CHECK (role IN ('Student', 'Teacher', 'Admin', 'student', 'teacher', 'admin')),
  phone TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Subjects table - Available subjects with icons
CREATE TABLE IF NOT EXISTS subjects (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT UNIQUE NOT NULL,
  description TEXT,
  icon TEXT, -- Material Icons name (e.g., 'calculate', 'science')
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Classes table - Student classes/grades
CREATE TABLE IF NOT EXISTS classes (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT UNIQUE NOT NULL,
  description TEXT,
  grade_level INTEGER,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Exam types table - Different types of exams
CREATE TABLE IF NOT EXISTS exam_types (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT UNIQUE NOT NULL,
  description TEXT,
  duration_minutes INTEGER NOT NULL DEFAULT 60,
  max_attempts INTEGER DEFAULT 1,
  passing_score INTEGER DEFAULT 70,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Exams table - Main exam information
CREATE TABLE IF NOT EXISTS exams (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  title TEXT NOT NULL,
  description TEXT,
  subject_id UUID REFERENCES subjects(id) ON DELETE CASCADE,
  class_id UUID REFERENCES classes(id) ON DELETE CASCADE,
  exam_type_id UUID REFERENCES exam_types(id) ON DELETE CASCADE,
  start_time TIMESTAMP WITH TIME ZONE NOT NULL,
  end_time TIMESTAMP WITH TIME ZONE NOT NULL,
  created_by UUID REFERENCES users(id),
  status TEXT DEFAULT 'Draft' CHECK (status IN ('Draft', 'Scheduled', 'Active', 'Inactive')),
  randomize_questions BOOLEAN DEFAULT false,
  show_results_immediately BOOLEAN DEFAULT true,
  max_attempts INTEGER DEFAULT 1,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  CONSTRAINT valid_time_range CHECK (end_time > start_time)
);

-- Questions table - Exam questions
CREATE TABLE IF NOT EXISTS questions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  exam_id UUID REFERENCES exams(id) ON DELETE CASCADE,
  question_number INTEGER NOT NULL,
  question_text TEXT NOT NULL,
  question_type TEXT DEFAULT 'MultipleChoice' CHECK (question_type IN ('MultipleChoice', 'TrueFalse', 'Essay')),
  points INTEGER DEFAULT 1,
  explanation TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(exam_id, question_number)
);

-- Options table - Multiple choice options
CREATE TABLE IF NOT EXISTS options (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  question_id UUID REFERENCES questions(id) ON DELETE CASCADE,
  option_text TEXT NOT NULL,
  is_correct BOOLEAN DEFAULT FALSE,
  option_letter CHAR(1), -- A, B, C, D, etc.
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Teacher courses relationship - Link teachers to classes they teach
CREATE TABLE IF NOT EXISTS teacher_courses (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  teacher_id UUID REFERENCES users(id) ON DELETE CASCADE,
  class_id UUID REFERENCES classes(id) ON DELETE CASCADE,
  subject_id UUID REFERENCES subjects(id) ON DELETE CASCADE,
  assigned_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(teacher_id, class_id, subject_id)
);

-- Students table - Link users to classes
CREATE TABLE IF NOT EXISTS students (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES users(id) ON DELETE CASCADE,
  class_id UUID REFERENCES classes(id) ON DELETE CASCADE,
  student_number TEXT UNIQUE,
  enrolled_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(user_id, class_id)
);

-- Student exam sessions - Track when students start exams
CREATE TABLE IF NOT EXISTS student_exam_sessions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  student_id UUID REFERENCES users(id) ON DELETE CASCADE,
  exam_id UUID REFERENCES exams(id) ON DELETE CASCADE,
  session_number INTEGER DEFAULT 1,
  start_time TIMESTAMP WITH TIME ZONE NOT NULL,
  end_time TIMESTAMP WITH TIME ZONE,
  status TEXT DEFAULT 'In Progress' CHECK (status IN ('In Progress', 'Completed', 'Terminated')),
  is_flagged BOOLEAN DEFAULT FALSE,
  flag_reason TEXT,
  device_info TEXT,
  ip_address INET,
  browser_info TEXT,
  remaining_time NUMERIC,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(student_id, exam_id, session_number)
);

-- Student answers - Track student responses
CREATE TABLE IF NOT EXISTS student_answers (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  student_id UUID REFERENCES users(id) ON DELETE CASCADE,
  exam_id UUID REFERENCES exams(id) ON DELETE CASCADE,
  question_id UUID REFERENCES questions(id) ON DELETE CASCADE,
  selected_option_id UUID REFERENCES options(id) ON DELETE SET NULL,
  answer_text TEXT, -- For essay questions
  time_spent_seconds INTEGER DEFAULT 0,
  answer_time TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  is_reviewed BOOLEAN DEFAULT FALSE,
  UNIQUE(student_id, exam_id, question_id)
);

-- Student results - Calculated exam results
CREATE TABLE IF NOT EXISTS student_results (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  student_id UUID REFERENCES users(id) ON DELETE CASCADE,
  exam_id UUID REFERENCES exams(id) ON DELETE CASCADE,
  score INTEGER NOT NULL DEFAULT 0,
  total_questions INTEGER NOT NULL DEFAULT 0,
  correct_answers INTEGER NOT NULL DEFAULT 0,
  wrong_answers INTEGER NOT NULL DEFAULT 0,
  unanswered_questions INTEGER NOT NULL DEFAULT 0,
  percentage NUMERIC DEFAULT 0.00,
  time_taken_minutes INTEGER,
  completion_time TIMESTAMP WITH TIME ZONE,
  grade TEXT,
  passed BOOLEAN DEFAULT FALSE,
  session_id UUID REFERENCES student_exam_sessions(id) ON DELETE SET NULL,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(student_id, exam_id)
);

-- System settings - Application configuration
CREATE TABLE IF NOT EXISTS settings (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  key TEXT UNIQUE NOT NULL,
  value TEXT,
  description TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Audit log - Track important actions
CREATE TABLE IF NOT EXISTS audit_log (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES users(id) ON DELETE SET NULL,
  action TEXT NOT NULL,
  table_name TEXT,
  record_id UUID,
  old_values JSONB,
  new_values JSONB,
  ip_address INET,
  user_agent TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- User FCM Tokens - Firebase Cloud Messaging tokens ✨ NEW
CREATE TABLE IF NOT EXISTS user_fcm_tokens (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  fcm_token TEXT UNIQUE NOT NULL,
  device_info TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- =====================================================
-- 2. SAMPLE DATA INSERTION
-- =====================================================

-- Insert default exam types
INSERT INTO exam_types (name, description, duration_minutes, passing_score) VALUES
('Quiz', 'Short quiz with 10-15 questions', 30, 70),
('Mid Term', 'Mid-term examination', 90, 60),
('Final Exam', 'Final semester examination', 120, 50),
('Assignment', 'Assignment with time limit', 45, 70)
ON CONFLICT DO NOTHING;

-- Insert sample subjects with icons
INSERT INTO subjects (name, description, icon) VALUES
('Mathematics', 'Mathematics courses', 'calculate'),
('Physics', 'Physics courses', 'science'),
('Chemistry', 'Chemistry courses', 'biotech'),
('Biology', 'Biology courses', 'eco'),
('English', 'English language courses', 'translate'),
('History', 'History courses', 'history_edu'),
('Computer Science', 'Computer science courses', 'computer')
ON CONFLICT DO NOTHING;

-- Insert sample classes
INSERT INTO classes (name, description, grade_level) VALUES
('10A', 'Grade 10 - Class A', 10),
('10B', 'Grade 10 - Class B', 10),
('11A', 'Grade 11 - Class A', 11),
('11B', 'Grade 11 - Class B', 11),
('12A', 'Grade 12 - Class A', 12),
('12B', 'Grade 12 - Class B', 12)
ON CONFLICT DO NOTHING;

-- Insert default system settings
INSERT INTO settings (key, value, description) VALUES
('app_name', 'CBT System', 'Application name'),
('app_version', '2.0.0', 'Application version'),
('max_exam_duration', '180', 'Maximum exam duration in minutes'),
('auto_submit_on_timeout', 'true', 'Auto submit exam when time expires'),
('enable_proctoring', 'true', 'Enable exam proctoring features'),
('max_suspicious_count', '3', 'Maximum app backgrounding violations before auto-submit'),
('exam_auto_submit_enabled', 'true', 'Enable auto-submit on security breach'),
('notification_enabled', 'true', 'Enable push notifications for exams')
ON CONFLICT DO NOTHING;

-- =====================================================
-- 3. INDEXES FOR PERFORMANCE
-- =====================================================

-- Create indexes for frequently queried columns
CREATE INDEX IF NOT EXISTS idx_users_email ON users(email);
CREATE INDEX IF NOT EXISTS idx_users_role ON users(role);

CREATE INDEX IF NOT EXISTS idx_exams_subject_id ON exams(subject_id);
CREATE INDEX IF NOT EXISTS idx_exams_class_id ON exams(class_id);

-- Performance indexes for automatic exam status trigger
CREATE INDEX IF NOT EXISTS idx_exams_start_time ON exams(start_time);
CREATE INDEX IF NOT EXISTS idx_exams_end_time ON exams(end_time);
CREATE INDEX IF NOT EXISTS idx_exams_status ON exams(status);

CREATE INDEX IF NOT EXISTS idx_subjects_icon ON subjects(icon);

CREATE INDEX IF NOT EXISTS idx_questions_exam_id ON questions(exam_id);
CREATE INDEX IF NOT EXISTS idx_options_question_id ON options(question_id);

CREATE INDEX IF NOT EXISTS idx_student_exam_sessions_student_id ON student_exam_sessions(student_id);
CREATE INDEX IF NOT EXISTS idx_student_exam_sessions_exam_id ON student_exam_sessions(exam_id);
CREATE INDEX IF NOT EXISTS idx_student_exam_sessions_status ON student_exam_sessions(status);

CREATE INDEX IF NOT EXISTS idx_student_answers_student_id ON student_answers(student_id);
CREATE INDEX IF NOT EXISTS idx_student_answers_exam_id ON student_answers(exam_id);
CREATE INDEX IF NOT EXISTS idx_student_answers_question_id ON student_answers(question_id);

CREATE INDEX IF NOT EXISTS idx_student_results_student_id ON student_results(student_id);
CREATE INDEX IF NOT EXISTS idx_student_results_exam_id ON student_results(exam_id);
CREATE INDEX IF NOT EXISTS idx_student_results_session_id ON student_results(session_id);

CREATE INDEX IF NOT EXISTS idx_teacher_courses_teacher_id ON teacher_courses(teacher_id);
CREATE INDEX IF NOT EXISTS idx_teacher_courses_class_id ON teacher_courses(class_id);
CREATE INDEX IF NOT EXISTS idx_teacher_courses_subject_id ON teacher_courses(subject_id);

CREATE INDEX IF NOT EXISTS idx_students_user_id ON students(user_id);
CREATE INDEX IF NOT EXISTS idx_students_class_id ON students(class_id);

CREATE INDEX IF NOT EXISTS idx_audit_log_user_id ON audit_log(user_id);
CREATE INDEX IF NOT EXISTS idx_audit_log_created_at ON audit_log(created_at);
CREATE INDEX IF NOT EXISTS idx_audit_log_action ON audit_log(action);

-- FCM Tokens indexes ✨ NEW
CREATE INDEX IF NOT EXISTS idx_user_fcm_tokens_user_id ON user_fcm_tokens(user_id);
CREATE UNIQUE INDEX IF NOT EXISTS idx_user_fcm_tokens_token ON user_fcm_tokens(fcm_token);

-- =====================================================
-- 4. DATABASE FUNCTIONS
-- =====================================================

-- Function to calculate exam score
CREATE OR REPLACE FUNCTION calculate_exam_score(
  p_student_id UUID,
  p_exam_id UUID
) RETURNS TABLE (
  score INTEGER,
  total_questions INTEGER,
  correct_answers INTEGER,
  wrong_answers INTEGER,
  unanswered_questions INTEGER,
  percentage NUMERIC,
  passed BOOLEAN,
  grade TEXT
) AS $$
DECLARE
  v_total_questions INTEGER;
  v_correct_answers INTEGER;
  v_wrong_answers INTEGER;
  v_unanswered_questions INTEGER;
  v_percentage NUMERIC;
  v_passed BOOLEAN;
  v_exam_type_passing_score INTEGER;
BEGIN
  -- Get exam details and passing score
  SELECT
    COUNT(q.id),
    et.passing_score
  INTO v_total_questions, v_exam_type_passing_score
  FROM exams e
  JOIN exam_types et ON e.exam_type_id = et.id
  LEFT JOIN questions q ON e.id = q.exam_id
  WHERE e.id = p_exam_id
  GROUP BY et.passing_score;

  -- Get correct answers
  SELECT COUNT(*)
  INTO v_correct_answers
  FROM student_answers sa
  JOIN options o ON sa.selected_option_id = o.id
  WHERE sa.student_id = p_student_id
    AND sa.exam_id = p_exam_id
    AND o.is_correct = true;

  -- Calculate wrong answers
  SELECT COUNT(*)
  INTO v_wrong_answers
  FROM student_answers sa
  JOIN options o ON sa.selected_option_id = o.id
  WHERE sa.student_id = p_student_id
    AND sa.exam_id = p_exam_id
    AND o.is_correct = false;

  -- Calculate unanswered questions
  v_unanswered_questions := v_total_questions - (v_correct_answers + v_wrong_answers);

  -- Calculate percentage
  IF v_total_questions > 0 THEN
    v_percentage := (v_correct_answers::NUMERIC / v_total_questions::NUMERIC) * 100;
  ELSE
    v_percentage := 0;
  END IF;

  -- Determine if passed
  v_passed := v_percentage >= v_exam_type_passing_score;

  -- Return results
  RETURN QUERY SELECT
    v_correct_answers AS score,
    v_total_questions,
    v_correct_answers,
    v_wrong_answers,
    v_unanswered_questions,
    v_percentage,
    v_passed,
    CASE
      WHEN v_percentage >= 90 THEN 'A'
      WHEN v_percentage >= 80 THEN 'B'
      WHEN v_percentage >= 70 THEN 'C'
      WHEN v_percentage >= 60 THEN 'D'
      ELSE 'F'
    END AS grade;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to automatically calculate and store exam results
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
      passed,
      grade,
      completion_time,
      session_id
    )
    SELECT
      NEW.student_id,
      NEW.exam_id,
      cr.*,
      NEW.end_time,
      NEW.id
    FROM calculate_exam_score(NEW.student_id, NEW.exam_id) cr
    ON CONFLICT (student_id, exam_id) DO UPDATE SET
      score = EXCLUDED.score,
      total_questions = EXCLUDED.total_questions,
      correct_answers = EXCLUDED.correct_answers,
      wrong_answers = EXCLUDED.wrong_answers,
      unanswered_questions = EXCLUDED.unanswered_questions,
      percentage = EXCLUDED.percentage,
      passed = EXCLUDED.passed,
      grade = EXCLUDED.grade,
      completion_time = EXCLUDED.completion_time,
      session_id = EXCLUDED.session_id,
      updated_at = NOW();
  END IF;

  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Helper function to check if current user is teacher
CREATE OR REPLACE FUNCTION is_current_user_teacher()
RETURNS BOOLEAN
LANGUAGE sql
SECURITY DEFINER
AS $$
  SELECT role = 'Teacher' FROM users WHERE id = auth.uid();
$$;

-- Helper function to check if current user is admin
CREATE OR REPLACE FUNCTION is_current_user_admin()
RETURNS BOOLEAN
LANGUAGE sql
SECURITY DEFINER
AS $$
  SELECT role = 'Admin' FROM users WHERE id = auth.uid();
$$;

-- =====================================================
-- 5. TRIGGERS
-- =====================================================

-- Trigger to automatically calculate results when exam sessions are completed
DROP TRIGGER IF EXISTS trigger_auto_calculate_results ON student_exam_sessions;
CREATE TRIGGER trigger_auto_calculate_results
AFTER UPDATE ON student_exam_sessions
FOR EACH ROW
WHEN (NEW.status = 'Completed' AND OLD.status != 'Completed')
EXECUTE FUNCTION auto_calculate_results();

-- =====================================================
-- 6. ROW LEVEL SECURITY (RLS) POLICIES
-- =====================================================

-- Enable RLS on all tables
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

-- Users table policies
CREATE POLICY "Users can view own profile" ON users
  FOR SELECT USING (auth.uid() = id);

CREATE POLICY "Users can update own profile" ON users
  FOR UPDATE USING (auth.uid() = id);

CREATE POLICY "Teachers can view student profiles" ON users
  FOR SELECT USING (is_current_user_teacher());

CREATE POLICY "Admins can manage all users" ON users
  FOR ALL USING (is_current_user_admin());

-- Subjects table policies
CREATE POLICY "Authenticated users can view subjects" ON subjects
  FOR SELECT USING (auth.role() IS NOT NULL);

-- Classes table policies
CREATE POLICY "Authenticated users can view classes" ON classes
  FOR SELECT USING (auth.role() IS NOT NULL);

-- Exam types table policies
CREATE POLICY "Authenticated users can view exam types" ON exam_types
  FOR SELECT USING (auth.role() IS NOT NULL);

-- Exams table policies
CREATE POLICY "Students can view class exams" ON exams
  FOR SELECT USING (
    class_id IN (
      SELECT class_id FROM students WHERE user_id = auth.uid()
    )
    AND status IN ('Active', 'Scheduled', 'Inactive')
  );

CREATE POLICY "Teachers can manage their exams" ON exams
  FOR ALL USING (
    created_by = auth.uid() OR
    EXISTS (
      SELECT 1 FROM teacher_courses
      WHERE teacher_id = auth.uid()
      AND (class_id = exams.class_id OR subject_id = exams.subject_id)
    )
  );

CREATE POLICY "Admins can manage all exams" ON exams
  FOR ALL USING (is_current_user_admin());

-- Questions table policies
CREATE POLICY "Students can view questions in their exams" ON questions
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM students s
      JOIN exams e ON s.class_id = e.class_id
      WHERE s.user_id = auth.uid() AND e.id = questions.exam_id
    )
  );

CREATE POLICY "Teachers can manage questions in their exams" ON questions
  FOR ALL USING (
    EXISTS (
      SELECT 1 FROM exams e
      WHERE e.created_by = auth.uid() AND e.id = questions.exam_id
    )
  );

CREATE POLICY "Admins can manage all questions" ON questions
  FOR ALL USING (is_current_user_admin());

-- Options table policies
CREATE POLICY "Students can view options in their exams" ON options
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM questions q
      JOIN exams e ON q.exam_id = e.id
      JOIN students s ON s.class_id = e.class_id
      WHERE s.user_id = auth.uid() AND q.id = options.question_id
    )
  );

CREATE POLICY "Teachers can manage options in their exams" ON options
  FOR ALL USING (
    EXISTS (
      SELECT 1 FROM questions q
      JOIN exams e ON q.exam_id = e.id
      WHERE e.created_by = auth.uid() AND q.id = options.question_id
    )
  );

CREATE POLICY "Admins can manage all options" ON options
  FOR ALL USING (is_current_user_admin());

-- Teacher courses policies
CREATE POLICY "Teachers can view their courses" ON teacher_courses
  FOR SELECT USING (teacher_id = auth.uid());

CREATE POLICY "Teachers can manage their courses" ON teacher_courses
  FOR ALL USING (teacher_id = auth.uid());

CREATE POLICY "Admins can manage all courses" ON teacher_courses
  FOR ALL USING (is_current_user_admin());

-- Students table policies
CREATE POLICY "Students can view own class" ON students
  FOR SELECT USING (user_id = auth.uid());

CREATE POLICY "Teachers can view their students" ON students
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM teacher_courses
      WHERE teacher_id = auth.uid() AND class_id = students.class_id
    )
  );

CREATE POLICY "Admins can manage all students" ON students
  FOR ALL USING (is_current_user_admin());

-- Student exam sessions policies
CREATE POLICY "Students can manage own sessions" ON student_exam_sessions
  FOR ALL USING (student_id = auth.uid());

CREATE POLICY "Teachers can view exam sessions" ON student_exam_sessions
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM exams e
      WHERE e.created_by = auth.uid() AND e.id = student_exam_sessions.exam_id
    )
  );

CREATE POLICY "Admins can manage all sessions" ON student_exam_sessions
  FOR ALL USING (is_current_user_admin());

-- Student answers policies
CREATE POLICY "Students can manage own answers" ON student_answers
  FOR ALL USING (student_id = auth.uid());

CREATE POLICY "Teachers can view exam answers" ON student_answers
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM exams e
      WHERE e.created_by = auth.uid() AND e.id = student_answers.exam_id
    )
  );

CREATE POLICY "Admins can manage all answers" ON student_answers
  FOR ALL USING (is_current_user_admin());

-- Student results policies
CREATE POLICY "Students can view own results" ON student_results
  FOR SELECT USING (student_id = auth.uid());

CREATE POLICY "Teachers can view exam results" ON student_results
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM exams e
      WHERE e.created_by = auth.uid() AND e.id = student_results.exam_id
    )
  );

CREATE POLICY "Admins can manage all results" ON student_results
  FOR ALL USING (is_current_user_admin());

-- Settings policies
CREATE POLICY "Authenticated users can view settings" ON settings
  FOR SELECT USING (auth.role() IS NOT NULL);

CREATE POLICY "Admins can manage settings" ON settings
  FOR ALL USING (is_current_user_admin());

-- Audit log policies
CREATE POLICY "Users can view own audit logs" ON audit_log
  FOR SELECT USING (user_id = auth.uid());

CREATE POLICY "Admins can view all audit logs" ON audit_log
  FOR ALL USING (is_current_user_admin());

-- User FCM Tokens policies ✨ NEW
CREATE POLICY "Users can manage own FCM tokens" ON user_fcm_tokens
  FOR ALL USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- =====================================================
-- 7. VIEWS FOR CONVENIENT ACCESS
-- =====================================================

-- View for exam statistics
CREATE OR REPLACE VIEW exam_statistics AS
SELECT
  e.id,
  e.title,
  e.start_time,
  e.end_time,
  s.name AS subject_name,
  s.icon AS subject_icon,
  c.name AS class_name,
  et.name AS exam_type_name,
  et.duration_minutes,
  COUNT(q.id) AS total_questions,
  COUNT(DISTINCT sr.student_id) AS total_participants,
  COUNT(DISTINCT CASE WHEN sr.passed THEN sr.student_id END) AS passed_participants,
  AVG(sr.percentage) AS average_score,
  MAX(sr.percentage) AS highest_score,
  MIN(sr.percentage) AS lowest_score
FROM exams e
LEFT JOIN subjects s ON e.subject_id = s.id
LEFT JOIN classes c ON e.class_id = c.id
LEFT JOIN exam_types et ON e.exam_type_id = et.id
LEFT JOIN questions q ON e.id = q.exam_id
LEFT JOIN student_results sr ON e.id = sr.exam_id
GROUP BY e.id, e.title, e.start_time, e.end_time, s.name, s.icon, c.name, et.name, et.duration_minutes;

-- View for student progress
CREATE OR REPLACE VIEW student_progress AS
SELECT
  u.id AS student_id,
  u.full_name,
  u.email,
  c.name AS class_name,
  COUNT(DISTINCT sr.exam_id) AS exams_taken,
  COUNT(DISTINCT CASE WHEN sr.passed THEN sr.exam_id END) AS exams_passed,
  AVG(sr.percentage) AS average_score,
  COUNT(DISTINCT ses.id) AS active_sessions,
  MAX(sr.created_at) AS last_exam_date
FROM users u
LEFT JOIN students s ON u.id = s.user_id
LEFT JOIN classes c ON s.class_id = c.id
LEFT JOIN student_results sr ON u.id = sr.student_id
LEFT JOIN student_exam_sessions ses ON u.id = ses.student_id AND ses.status = 'In Progress'
WHERE u.role IN ('Student', 'student')
GROUP BY u.id, u.full_name, u.email, c.name;

-- =====================================================
-- 8. FINAL SETUP
-- =====================================================

-- Grant permissions to authenticated users
GRANT USAGE ON SCHEMA public TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO authenticated;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO authenticated;
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA public TO authenticated;

-- Grant permissions to service role
GRANT USAGE ON SCHEMA public TO service_role;
GRANT ALL ON ALL TABLES IN SCHEMA public TO service_role;
GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO service_role;
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA public TO service_role;

-- =====================================================
-- 9. VALIDATION FUNCTIONS
-- =====================================================

-- Function to validate exam setup
CREATE OR REPLACE FUNCTION validate_exam_setup(p_exam_id UUID)
RETURNS TEXT AS $$
DECLARE
  v_question_count INTEGER;
  v_correct_options INTEGER;
  v_exam_title TEXT;
BEGIN
  -- Check if exam exists
  SELECT title INTO v_exam_title FROM exams WHERE id = p_exam_id;
  IF v_exam_title IS NULL THEN
    RETURN 'Error: Exam not found';
  END IF;

  -- Check if exam has questions
  SELECT COUNT(*) INTO v_question_count FROM questions WHERE exam_id = p_exam_id;
  IF v_question_count = 0 THEN
    RETURN 'Error: Exam has no questions';
  END IF;

  -- Check if questions have options
  IF NOT EXISTS (
    SELECT 1 FROM options o
    JOIN questions q ON o.question_id = q.id
    WHERE q.exam_id = p_exam_id
    LIMIT 1
  ) THEN
    RETURN 'Error: Some questions have no options';
  END IF;

  -- Check if questions have correct answers
  SELECT COUNT(*) INTO v_correct_options
  FROM options o
  JOIN questions q ON o.question_id = q.id
  WHERE q.exam_id = p_exam_id AND o.is_correct = true;

  IF v_correct_options = 0 THEN
    RETURN 'Error: No questions have correct answers marked';
  END IF;

  IF v_correct_options != v_question_count THEN
    RETURN 'Warning: Not all questions have correct answers marked';
  END IF;

  RETURN 'Success: Exam setup is valid';
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- =====================================================
-- 10. EXAMS STATUS ENHANCEMENT
-- =====================================================

-- Exam status lifecycle:
-- Draft -> Scheduled -> Active -> Inactive
--
-- Draft: Only teachers and admins can see
-- Scheduled: Teachers, admins, and students can see
-- Active: Teachers, admins, and students can see (within time window)
-- Inactive: No one can see (archived exams)

-- Update existing exams to appropriate status based on time
UPDATE exams
SET status = CASE
  WHEN status = 'Active' AND NOW() < start_time THEN 'Scheduled'
  WHEN status = 'Active' AND NOW() >= end_time THEN 'Inactive'
  ELSE status
END
WHERE status IN ('Active', 'Draft');

-- =====================================================
-- SCRIPT COMPLETION
-- =====================================================

-- Log script execution
INSERT INTO audit_log (action, table_name, new_values) VALUES
('Database Setup', 'ALL', '{"status": "CBT System database setup completed successfully", "version": "2.0", "features": "RLS policies, FCM tokens support, auto-calculation triggers"}')
ON CONFLICT DO NOTHING;

SELECT 'CBT System Database Setup Completed Successfully!' AS status,
       'Version 2.0 with Firebase FCM Support' AS version;
