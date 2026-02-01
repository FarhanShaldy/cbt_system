-- Migration: Create trigger for exam created notification
-- Created: 2025-02-01
-- Purpose: Trigger Edge Function saat exam baru dibuat

-- 1. Enable pg_net extension untuk HTTP requests
CREATE EXTENSION IF NOT EXISTS pg_net;

-- 2. Buat trigger function
CREATE OR REPLACE FUNCTION notify_exam_created()
RETURNS TRIGGER AS $$
DECLARE
  edge_function_url TEXT;
  payload JSON;
BEGIN
  -- URL Edge Function
  edge_function_url := 'https://ajwibhjevezggszfmbyj.supabase.co/functions/v1/on-exam-created';

  -- Construct payload
  payload := json_build_object(
    'record', json_build_object(
      'id', NEW.id,
      'title', NEW.title,
      'class_id', NEW.class_id,
      'start_time', NEW.start_time,
      'end_time', NEW.end_time
    )
  );

  -- Kirim POST request ke Edge Function (fire and forget)
  PERFORM net.http_post(
    edge_function_url,
    payload,
    json_build_object(
      'Content-Type', 'application/json'
    )
  );

  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- 3. Buat trigger
DROP TRIGGER IF EXISTS on_exam_created_trigger ON exams;
CREATE TRIGGER on_exam_created_trigger
  AFTER INSERT ON exams
  FOR EACH ROW
  EXECUTE FUNCTION notify_exam_created();

-- Comment
COMMENT ON FUNCTION notify_exam_created() IS 'Trigger function untuk mengirim notifikasi saat exam baru dibuat';
