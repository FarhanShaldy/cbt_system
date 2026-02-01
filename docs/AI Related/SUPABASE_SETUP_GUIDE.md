# Supabase Database Setup Guide

This guide will help you set up the complete database for the CBT System using the provided SQL script.

## 🚀 Quick Setup

### 1. Open Supabase SQL Editor
1. Go to your Supabase project dashboard
2. Click on the **SQL Editor** tab in the sidebar
3. Copy the entire content from `supabase_setup.sql`
4. Paste it into the SQL editor
5. Click **Run** to execute the script

### 2. Verify Setup
After running the script, you should see:
```
CBT System Database Setup Completed Successfully!
```

## 📋 What the Script Does

### ✅ **Tables Created**
- **users** - User management with roles (Student/Teacher/Admin)
- **subjects** - Available subjects (Math, Physics, etc.)
- **classes** - Student classes/grades
- **exam_types** - Different exam types (Quiz, Mid-term, Final)
- **exams** - Main exam information with scheduling
- **questions** - Individual questions for each exam
- **options** - Multiple choice options
- **teacher_courses** - Links teachers to classes they teach
- **students** - Links users to classes
- **student_exam_sessions** - Tracks exam start/end times
- **student_answers** - Stores student responses
- **student_results** - Calculated exam results
- **settings** - Application configuration
- **audit_log** - Action tracking for security

### ✅ **Sample Data Inserted**
- Default exam types (Quiz, Mid-term, Final, Assignment)
- Sample subjects (Math, Physics, Chemistry, etc.)
- Sample classes (10A, 10B, 11A, 11B, 12A, 12B)
- Default system settings
- Admin user placeholder (for testing)

### ✅ **Security Features**
- **Row Level Security (RLS)** - Users can only access appropriate data
- **Role-based permissions** - Different access levels for Students, Teachers, Admins
- **Audit logging** - Tracks all important actions
- **Data validation** - Prevents unauthorized access

### ✅ **Database Functions**
- `calculate_exam_score()` - Automatically calculates exam scores
- `auto_calculate_results()` - Trigger for automatic result calculation
- `validate_exam_setup()` - Validates exam configuration

### ✅ **Helpful Views**
- `exam_statistics` - Aggregate exam data for reporting
- `student_progress` - Student performance overview

## 🔐 Security & Permissions

### **Students Can:**
- View exams for their class only
- Take exams and submit answers
- View their own results
- See anonymized class results

### **Teachers Can:**
- Create and manage exams for their classes
- View exam statistics and results
- Monitor active exam sessions
- Manage student enrollment

### **Admins Can:**
- Manage all users and permissions
- Create and manage classes and subjects
- Access all exam data and reports
- Configure system settings

## 🔧 Configuration Needed in Flutter App

Update your Supabase credentials in `lib/services/auth_service.dart`:

```dart
await Supabase.initialize(
  url: 'YOUR_SUPABASE_URL',     // From Supabase Settings > API
  anonKey: 'YOUR_SUPABASE_ANON_KEY', // From Supabase Settings > API
);
```

## 🧪 Testing the Setup

### 1. Create Test Users
Run these SQL commands to create test users:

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
SELECT validate_exam_setup((SELECT id FROM exams WHERE title = 'Mathematics Quiz 1'));

-- Test the score calculation (after student submits answers)
SELECT * FROM calculate_exam_score(
  (SELECT id FROM users WHERE email = 'student@cbt.test'),
  (SELECT id FROM exams WHERE title = 'Mathematics Quiz 1')
);
```

## 🚨 Important Notes

1. **Row Level Security** is enabled - users can only access data they're authorized for
2. **Automatic Score Calculation** - Results are calculated when exams are completed
3. **Audit Logging** - All important actions are tracked for security
4. **Referential Integrity** - Foreign key constraints ensure data consistency
5. **Indexing** - Frequently queried columns are indexed for performance

## 🔍 Troubleshooting

### Common Issues:

1. **Permission Denied Errors**
   - Make sure RLS policies are enabled
   - Check if user has the correct role in the users table
   - Verify user is authenticated in Supabase Auth

2. **Exams Not Showing**
   - Check if student is enrolled in the correct class
   - Verify exam status is 'Active'
   - Check exam start and end times

3. **Score Calculation Issues**
   - Ensure questions have correct answers marked
   - Verify student has submitted answers
   - Check if exam session is marked as 'Completed'

## 📞 Support

If you encounter any issues with the database setup:

1. Check the Supabase logs in the dashboard
2. Verify all tables were created successfully
3. Test with the provided sample data first
4. Ensure the Flutter app has correct Supabase credentials

The database is now ready for your CBT System! 🎉