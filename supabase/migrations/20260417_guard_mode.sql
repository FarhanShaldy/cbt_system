-- supabase/migrations/20260417_guard_mode.sql

-- Tambah kolom guard_mode ke tabel exams
ALTER TABLE exams
  ADD COLUMN IF NOT EXISTS guard_mode BOOLEAN DEFAULT false;

-- Tambah kolom violation_count ke tabel student_exam_sessions
ALTER TABLE student_exam_sessions
  ADD COLUMN IF NOT EXISTS violation_count INTEGER DEFAULT 0;
