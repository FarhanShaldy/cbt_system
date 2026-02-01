-- Migration: Fix exam trigger to use pg_net correctly
-- Created: 2025-02-01
-- Purpose: Perbaiki trigger untuk memanggil Edge Function dengan pg_net

-- 1. Drop function lama
DROP FUNCTION IF EXISTS notify_exam_created();

-- 2. Buat ulang function dengan SECURITY DEFINER
CREATE OR REPLACE FUNCTION notify_exam_created()
RETURNS TRIGGER
SECURITY DEFINER
SET search_path = public
LANGUAGE plpgsql
AS $$
DECLARE
  edge_function_url TEXT := 'https://ajwibhjevezggszfmbyj.supabase.co/functions/v1/on-exam-created';
  payload JSON;
  response TEXT;
BEGIN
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

  -- Kirim HTTP request asynchronously (background)
  -- Menggunakan pg_net dengan mode async
  PERFORM net.http_post(
    edge_function_url,
    payload,
    jsonb_build_object(
      'Content-Type', 'application/json',
      'Authorization', 'Bearer ' || current_setting('app.service_role_key')
    )::jsonb
  );

  -- Jangan tunggu response (fire and forget)
  RETURN NEW;
END;
$$;

-- 3. Recreate trigger
DROP TRIGGER IF EXISTS on_exam_created_trigger ON exams;
CREATE TRIGGER on_exam_created_trigger
  AFTER INSERT ON exams
  FOR EACH ROW
  EXECUTE FUNCTION notify_exam_created();

COMMENT ON FUNCTION notify_exam_created() IS 'Trigger function untuk mengirim notifikasi saat exam baru dibuat (dengan pg_net)';
