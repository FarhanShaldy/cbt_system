# Exam Notification Scheduler Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Build automated exam reminder notification system using pg_cron scheduler and Supabase Edge Functions with Firebase FCM integration for Android devices.

**Architecture:** PostgreSQL pg_cron job runs every 5 minutes to queue notifications into `exam_notifications` table. Supabase Edge Function `send-exam-reminders` processes pending notifications, queries student FCM tokens, and sends Firebase Cloud Messaging notifications. System includes automatic cleanup 7 days after exam end time.

**Tech Stack:** PostgreSQL (pg_cron), Supabase Edge Functions (Deno/TypeScript), Firebase Cloud Messaging (FCM API v1), Flutter (existing FCM infrastructure)

---

## Prerequisites

1. Supabase project access (project ref: `ajwibhjevezggszfmbyj`)
2. Firebase project with Service Account JSON file
3. Flutter app with existing FCM integration
4. Database access via Supabase SQL Editor or psql

**Firebase Credentials Needed:**
- `FIREBASE_PROJECT_ID` - from Firebase Console
- `FIREBASE_CLIENT_EMAIL` - from service account JSON
- `FIREBASE_PRIVATE_KEY` - complete key with BEGIN/END markers

---

## Task 1: Create `exam_notifications` Table

**Files:**
- Create: Supabase SQL Editor (new query)

**Step 1: Open Supabase SQL Editor**

Navigate to: Supabase Dashboard → SQL Editor → New Query

**Step 2: Create the table with all constraints**

Copy and execute this SQL:

```sql
-- Create exam_notifications table
CREATE TABLE exam_notifications (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  exam_id UUID NOT NULL REFERENCES exams(id) ON DELETE CASCADE,

  notification_type TEXT NOT NULL CHECK (notification_type IN (
    'exam_created',
    'one_day_before',
    'two_hours_before',
    'thirty_min_before',
    'fifteen_min_before',
    'exam_started',
    'thirty_min_before_deadline'
  )),

  scheduled_for TIMESTAMPTZ NOT NULL,
  sent_at TIMESTAMPTZ,
  status TEXT DEFAULT 'pending' CHECK (status IN ('pending', 'sent', 'failed')),

  recipient_count INTEGER DEFAULT 0,
  error_message TEXT,

  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Create indexes for performance
CREATE INDEX idx_exam_notifications_exam_id ON exam_notifications(exam_id);
CREATE INDEX idx_exam_notifications_status ON exam_notifications(status);
CREATE INDEX idx_exam_notifications_scheduled_for ON exam_notifications(scheduled_for);
CREATE INDEX idx_exam_notifications_type_status ON exam_notifications(notification_type, status);

-- Prevent duplicates: one exam + one notification type = one record
CREATE UNIQUE INDEX idx_exam_notifications_unique
ON exam_notifications(exam_id, notification_type);

-- Enable auto-update of updated_at column
CREATE TRIGGER exam_notifications_updated_at
BEFORE UPDATE ON exam_notifications
FOR EACH ROW
EXECUTE FUNCTION update_updated_at_column();
```

Expected output: Table created successfully with all indexes and trigger

**Step 3: Verify table creation**

Run this query to verify:

```sql
SELECT column_name, data_type, is_nullable
FROM information_schema.columns
WHERE table_name = 'exam_notifications'
ORDER BY ordinal_position;
```

Expected: 11 columns with proper types and constraints

**Step 4: Document the schema**

No commit needed - database change is version controlled separately

---

## Task 2: Create Trigger Function for `exam_created`

**Files:**
- Create: Supabase SQL Editor (new query)

**Step 1: Create the trigger function**

Execute this SQL:

```sql
CREATE OR REPLACE FUNCTION handle_exam_created_notification()
RETURNS TRIGGER AS $$
BEGIN
  -- Insert exam_created notification when new exam is created
  INSERT INTO exam_notifications (exam_id, notification_type, scheduled_for, status)
  VALUES (NEW.id, 'exam_created', NEW.created_at, 'pending')
  ON CONFLICT (exam_id, notification_type) DO NOTHING;

  RAISE NOTICE 'Trigger: exam_created notification queued for exam %', NEW.id;

  RETURN NEW;
END;
$$ LANGUAGE plpgsql;
```

Expected: Function created successfully

**Step 3: Create the trigger**

Execute this SQL:

```sql
CREATE TRIGGER exam_created_notification_trigger
AFTER INSERT ON exams
FOR EACH ROW
EXECUTE FUNCTION handle_exam_created_notification();
```

Expected: Trigger created successfully

**Step 4: Test the trigger**

Execute this test query:

```sql
-- Create a test exam (use valid UUIDs from your database)
INSERT INTO exams (
  title,
  subject_id,
  class_id,
  start_time,
  end_time,
  created_by
) VALUES (
  'Test Exam for Trigger',
  (SELECT id FROM subjects LIMIT 1),
  (SELECT id FROM classes LIMIT 1),
  NOW() + INTERVAL '1 hour',
  NOW() + INTERVAL '2 hours',
  (SELECT id FROM users WHERE role = 'Teacher' LIMIT 1)
);

-- Check if notification was created
SELECT * FROM exam_notifications
WHERE notification_type = 'exam_created'
ORDER BY created_at DESC LIMIT 1;
```

Expected: 1 record with status `pending` and notification_type `exam_created`

**Step 5: Cleanup test data**

```sql
-- Delete test exam (cascade will delete notification)
DELETE FROM exams
WHERE title = 'Test Exam for Trigger';
```

---

## Task 3: Create Main Scheduler Function

**Files:**
- Create: Supabase SQL Editor (new query)

**Step 1: Create the scheduler function**

This is a large function - copy and execute this entire SQL block:

```sql
CREATE OR REPLACE FUNCTION check_and_queue_notifications()
RETURNS TABLE(
  exam_id UUID,
  notification_type TEXT,
  scheduled_for TIMESTAMPTZ,
  status TEXT
) AS $$
DECLARE
  current_time TIMESTAMPTZ := NOW();
  notification_record RECORD;
  queued_count INTEGER := 0;
BEGIN
  RAISE NOTICE '=== Notification Scheduler Started at % ===', current_time;

  -- 1. 1 DAY BEFORE EXAM
  FOR notification_record IN
    SELECT e.id, 'one_day_before' AS type, e.start_time - INTERVAL '24 hours' AS scheduled
    FROM exams e
    WHERE e.status IN ('Active', 'Scheduled')
      AND e.start_time BETWEEN current_time AND (current_time + INTERVAL '5 minutes')
      AND e.start_time - INTERVAL '24 hours' BETWEEN current_time AND (current_time + INTERVAL '5 minutes')
      AND NOT EXISTS (
        SELECT 1 FROM exam_notifications en
        WHERE en.exam_id = e.id
          AND en.notification_type = 'one_day_before'
      )
  LOOP
    INSERT INTO exam_notifications (exam_id, notification_type, scheduled_for, status)
    VALUES (notification_record.id, notification_record.type, notification_record.scheduled, 'pending')
    ON CONFLICT (exam_id, notification_type) DO NOTHING;

    queued_count := queued_count + 1;
    RAISE NOTICE 'Queued: one_day_before for exam %', notification_record.id;
  END LOOP;

  -- 2. 2 HOURS BEFORE EXAM (Today reminder)
  FOR notification_record IN
    SELECT e.id, 'two_hours_before' AS type, e.start_time - INTERVAL '2 hours' AS scheduled
    FROM exams e
    WHERE e.status IN ('Active', 'Scheduled')
      AND e.start_time BETWEEN current_time AND (current_time + INTERVAL '5 minutes')
      AND e.start_time - INTERVAL '2 hours' BETWEEN current_time AND (current_time + INTERVAL '5 minutes')
      AND NOT EXISTS (
        SELECT 1 FROM exam_notifications en
        WHERE en.exam_id = e.id
          AND en.notification_type = 'two_hours_before'
      )
  LOOP
    INSERT INTO exam_notifications (exam_id, notification_type, scheduled_for, status)
    VALUES (notification_record.id, notification_record.type, notification_record.scheduled, 'pending')
    ON CONFLICT (exam_id, notification_type) DO NOTHING;

    queued_count := queued_count + 1;
    RAISE NOTICE 'Queued: two_hours_before for exam %', notification_record.id;
  END LOOP;

  -- 3. 30 MINUTES BEFORE EXAM
  FOR notification_record IN
    SELECT e.id, 'thirty_min_before' AS type, e.start_time - INTERVAL '30 minutes' AS scheduled
    FROM exams e
    WHERE e.status IN ('Active', 'Scheduled')
      AND e.start_time BETWEEN current_time AND (current_time + INTERVAL '5 minutes')
      AND e.start_time - INTERVAL '30 minutes' BETWEEN current_time AND (current_time + INTERVAL '5 minutes')
      AND NOT EXISTS (
        SELECT 1 FROM exam_notifications en
        WHERE en.exam_id = e.id
          AND en.notification_type = 'thirty_min_before'
      )
  LOOP
    INSERT INTO exam_notifications (exam_id, notification_type, scheduled_for, status)
    VALUES (notification_record.id, notification_record.type, notification_record.scheduled, 'pending')
    ON CONFLICT (exam_id, notification_type) DO NOTHING;

    queued_count := queued_count + 1;
    RAISE NOTICE 'Queued: thirty_min_before for exam %', notification_record.id;
  END LOOP;

  -- 4. 15 MINUTES BEFORE EXAM
  FOR notification_record IN
    SELECT e.id, 'fifteen_min_before' AS type, e.start_time - INTERVAL '15 minutes' AS scheduled
    FROM exams e
    WHERE e.status IN ('Active', 'Scheduled')
      AND e.start_time BETWEEN current_time AND (current_time + INTERVAL '5 minutes')
      AND e.start_time - INTERVAL '15 minutes' BETWEEN current_time AND (current_time + INTERVAL '5 minutes')
      AND NOT EXISTS (
        SELECT 1 FROM exam_notifications en
        WHERE en.exam_id = e.id
          AND en.notification_type = 'fifteen_min_before'
      )
  LOOP
    INSERT INTO exam_notifications (exam_id, notification_type, scheduled_for, status)
    VALUES (notification_record.id, notification_record.type, notification_record.scheduled, 'pending')
    ON CONFLICT (exam_id, notification_type) DO NOTHING;

    queued_count := queued_count + 1;
    RAISE NOTICE 'Queued: fifteen_min_before for exam %', notification_record.id;
  END LOOP;

  -- 5. EXAM STARTED
  FOR notification_record IN
    SELECT e.id, 'exam_started' AS type, e.start_time AS scheduled
    FROM exams e
    WHERE e.status IN ('Active', 'Scheduled')
      AND e.start_time BETWEEN current_time AND (current_time + INTERVAL '5 minutes')
      AND NOT EXISTS (
        SELECT 1 FROM exam_notifications en
        WHERE en.exam_id = e.id
          AND en.notification_type = 'exam_started'
      )
  LOOP
    INSERT INTO exam_notifications (exam_id, notification_type, scheduled_for, status)
    VALUES (notification_record.id, notification_record.type, notification_record.scheduled, 'pending')
    ON CONFLICT (exam_id, notification_type) DO NOTHING;

    queued_count := queued_count + 1;
    RAISE NOTICE 'Queued: exam_started for exam %', notification_record.id;
  END LOOP;

  -- 6. 30 MINUTES BEFORE DEADLINE
  FOR notification_record IN
    SELECT e.id, 'thirty_min_before_deadline' AS type, e.end_time - INTERVAL '30 minutes' AS scheduled
    FROM exams e
    WHERE e.status IN ('Active', 'Scheduled')
      AND e.end_time BETWEEN current_time AND (current_time + INTERVAL '5 minutes')
      AND e.end_time - INTERVAL '30 minutes' BETWEEN current_time AND (current_time + INTERVAL '5 minutes')
      AND NOT EXISTS (
        SELECT 1 FROM exam_notifications en
        WHERE en.exam_id = e.id
          AND en.notification_type = 'thirty_min_before_deadline'
      )
  LOOP
    INSERT INTO exam_notifications (exam_id, notification_type, scheduled_for, status)
    VALUES (notification_record.id, notification_record.type, notification_record.scheduled, 'pending')
    ON CONFLICT (exam_id, notification_type) DO NOTHING;

    queued_count := queued_count + 1;
    RAISE NOTICE 'Queued: thirty_min_before_deadline for exam %', notification_record.id;
  END LOOP;

  RAISE NOTICE '=== Notification Scheduler Completed: % notifications queued ===', queued_count;

  RETURN QUERY;
END;
$$ LANGUAGE plpgsql;
```

Expected: Function created successfully

**Step 2: Test the function manually**

```sql
SELECT check_and_queue_notifications();
```

Expected: Returns table with exam_id, notification_type, scheduled_for, status (may be empty if no upcoming exams)

**Step 3: Verify function logic**

Create a test exam scheduled for 2 hours from now:

```sql
-- Get valid IDs first
SELECT id FROM subjects LIMIT 1;
SELECT id FROM classes LIMIT 1;
SELECT id FROM users WHERE role = 'Teacher' LIMIT 1;

-- Create exam 2 hours from now (replace UUIDs with actual values)
INSERT INTO exams (
  title, subject_id, class_id, start_time, end_time, created_by, status
) VALUES (
  'Test: 2 Hour Reminder',
  '<subject-uuid>',
  '<class-uuid>',
  NOW() + INTERVAL '2 hours',
  NOW() + INTERVAL '3 hours',
  '<user-uuid>',
  'Active'
);

-- Run scheduler
SELECT check_and_queue_notifications();

-- Check queued notifications
SELECT
  en.*,
  e.title
FROM exam_notifications en
JOIN exams e ON e.id = en.exam_id
WHERE e.title = 'Test: 2 Hour Reminder'
ORDER BY en.notification_type;
```

Expected: Multiple notifications queued including `two_hours_before`

**Step 4: Cleanup test data**

```sql
DELETE FROM exams WHERE title LIKE 'Test:%';
```

---

## Task 4: Create Cleanup Function

**Files:**
- Create: Supabase SQL Editor (new query)

**Step 1: Create the cleanup function**

```sql
CREATE OR REPLACE FUNCTION cleanup_old_notifications()
RETURNS INTEGER AS $$
DECLARE
  deleted_count INTEGER;
BEGIN
  DELETE FROM exam_notifications
  WHERE exam_id IN (
    SELECT id FROM exams
    WHERE end_time < NOW() - INTERVAL '7 days'
  );

  GET DIAGNOSTICS deleted_count = ROW_COUNT;

  RAISE NOTICE 'Cleanup: Deleted % old exam notifications', deleted_count;

  RETURN deleted_count;
END;
$$ LANGUAGE plpgsql;
```

Expected: Function created successfully

**Step 2: Create helper function for debugging**

```sql
CREATE OR REPLACE FUNCTION get_notification_summary(exam_id_param UUID DEFAULT NULL)
RETURNS TABLE(
  exam_title TEXT,
  notification_type TEXT,
  scheduled_for TIMESTAMPTZ,
  sent_at TIMESTAMPTZ,
  status TEXT,
  scheduled_for_wib TEXT
) AS $$
BEGIN
  RETURN QUERY
  SELECT
    e.title,
    en.notification_type,
    en.scheduled_for,
    en.sent_at,
    en.status,
    TO_CHAR(en.scheduled_for + INTERVAL '7 hours', 'DD/MM/YYYY HH24:MI:SS') AS scheduled_for_wib
  FROM exam_notifications en
  JOIN exams e ON e.id = en.exam_id
  WHERE (exam_id_param IS NULL OR en.exam_id = exam_id_param)
  ORDER BY en.scheduled_for DESC;
END;
$$ LANGUAGE plpgsql;
```

Expected: Function created successfully

**Step 3: Test the helper function**

```sql
-- Get all notifications summary
SELECT * FROM get_notification_summary();

-- Get notifications for specific exam (replace with actual UUID)
SELECT * FROM get_notification_summary('<exam-uuid>');
```

Expected: Returns notification summary with WIB timezone

---

## Task 5: Enable pg_cron and Schedule Jobs

**Files:**
- Create: Supabase SQL Editor (new query)

**Step 1: Enable pg_cron extension**

```sql
CREATE EXTENSION IF NOT EXISTS pg_cron;
```

Expected: Extension enabled successfully

**Step 2: Verify pg_cron is available**

```sql
SELECT * FROM pg_extension WHERE extname = 'pg_cron';
```

Expected: 1 row showing pg_cron extension

**Step 3: Schedule notification scheduler job (every 5 minutes)**

```sql
SELECT cron.schedule(
  'exam-notification-scheduler',
  '*/5 * * * *',
  $$SELECT check_and_queue_notifications();$$
);
```

Expected: Returns jobid (a number like 1234)

**Step 4: Schedule cleanup job (daily at 2 AM UTC)**

```sql
SELECT cron.schedule(
  'exam-notification-cleanup',
  '0 2 * * *',
  $$SELECT cleanup_old_notifications();$$
);
```

Expected: Returns jobid (a different number)

**Step 5: Verify scheduled jobs**

```sql
SELECT * FROM cron.job;
```

Expected: 2 rows with jobnames `exam-notification-scheduler` and `exam-notification-cleanup`

**Step 6: Check job run history**

```sql
SELECT
  jobid,
  status,
  start_time,
  end_time
FROM cron.job_run_details
ORDER BY start_time DESC
LIMIT 10;
```

Expected: Shows recent job executions (may be empty if jobs haven't run yet)

---

## Task 6: Create Edge Function Directory

**Files:**
- Create: `supabase/functions/send-exam-reminders/index.ts`

**Step 1: Create directory structure**

Create the folder structure locally:

```bash
mkdir -p supabase/functions/send-exam-reminders
```

**Step 2: Create Edge Function file**

Create `supabase/functions/send-exam-reminders/index.ts` with this content:

```typescript
import { serve } from 'https://deno.land/std@0.168.0/http/server.ts';
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
import { crypto } from 'https://deno.land/std@0.170.0/crypto/mod.ts';

// ============================================================
// FIREBASE CONFIGURATION
// TODO: Replace with your Firebase credentials
// ============================================================
const FIREBASE_PROJECT_ID = 'your-project-id';
const FIREBASE_CLIENT_EMAIL = 'your-client-email@your-project.iam.gserviceaccount.com';
const FIREBASE_PRIVATE_KEY = `-----BEGIN PRIVATE KEY-----
YOUR_PRIVATE_KEY_HERE
-----END PRIVATE KEY-----`;

// CORS Headers
const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, GET, OPTIONS',
};

// ============================================================
// Import Key function for Deno (from Firebase guide)
// ============================================================
async function importKey(key: string): Promise<CryptoKey> {
  const pemHeader = '-----BEGIN PRIVATE KEY-----';
  const pemFooter = '-----END PRIVATE KEY-----';
  const pemContents = key.substring(
    key.indexOf(pemHeader) + pemHeader.length,
    key.indexOf(pemFooter)
  ).trim();

  const binaryDerString = atob(pemContents.replace(/\s/g, ''));
  const binaryDer = new Uint8Array(binaryDerString.length);
  for (let i = 0; i < binaryDerString.length; i++) {
    binaryDer[i] = binaryDerString.charCodeAt(i);
  }

  return await crypto.subtle.importKey(
    'pkcs8',
    binaryDer.buffer,
    { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' },
    false,
    ['sign']
  );
}

// ============================================================
// Get OAuth2 Access Token for FCM API
// ============================================================
async function getAccessToken(): Promise<string> {
  const scope = 'https://www.googleapis.com/auth/firebase.messaging';
  const now = Math.floor(Date.now() / 1000);
  const expiry = now + 3600;

  const { SignJWT } = await import('https://deno.land/x/jose@v4.14.4/index.ts');
  const privateKey = await importKey(FIREBASE_PRIVATE_KEY);

  const jwt = await new SignJWT({
    iss: FIREBASE_CLIENT_EMAIL,
    scope: scope,
    aud: 'https://oauth2.googleapis.com/token',
    exp: expiry,
    iat: now,
  })
    .setProtectedHeader({ alg: 'RS256' })
    .setIssuedAt(now)
    .setExpirationTime(expiry)
    .sign(privateKey);

  const tokenResponse = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: {
      'Content-Type': 'application/x-www-form-urlencoded',
    },
    body: new URLSearchParams({
      grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
      assertion: jwt,
    }),
  });

  if (!tokenResponse.ok) {
    const errorText = await tokenResponse.text();
    throw new Error(`OAuth2 request failed: ${tokenResponse.status} - ${errorText}`);
  }

  const tokenData = await tokenResponse.json();
  return tokenData.access_token;
}

// ============================================================
// Send FCM notification (Android only)
// ============================================================
async function sendFCMNotification(
  token: string,
  title: string,
  body: string,
  data: Record<string, string> = {}
): Promise<boolean> {
  try {
    const accessToken = await getAccessToken();

    const fcmMessage = {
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
    };

    const response = await fetch(
      `https://fcm.googleapis.com/v1/projects/${FIREBASE_PROJECT_ID}/messages:send`,
      {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          'Authorization': `Bearer ${accessToken}`,
        },
        body: JSON.stringify(fcmMessage),
      }
    );

    if (!response.ok) {
      const errorText = await response.text();
      console.error(`❌ FCM API error: ${response.status} - ${errorText}`);

      if (response.status === 404 && errorText.includes('UNREGISTERED')) {
        console.warn('⚠️ Token is UNREGISTERED (invalid). User needs to reopen app.');
      }

      return false;
    }

    return true;
  } catch (error) {
    console.error('❌ Error sending FCM notification:', error);
    return false;
  }
}

// ============================================================
// Generate dynamic notification message based on exam type
// ============================================================
function generateNotificationMessage(
  exam: any,
  notificationType: string
): { title: string; body: string } {
  const examType = exam.exam_types.name;
  const subject = exam.subjects.name;
  const examTitle = exam.title;

  // Convert UTC to WIB for display (+7 hours)
  const startTimeWIB = new Date(exam.start_time);
  startTimeWIB.setHours(startTimeWIB.getHours() + 7);

  const endTimeWIB = new Date(exam.end_time);
  endTimeWIB.setHours(endTimeWIB.getHours() + 7);

  const formatTime = (date: Date) => {
    return date.toLocaleString('id-ID', {
      day: '2-digit',
      month: '2-digit',
      year: 'numeric',
      hour: '2-digit',
      minute: '2-digit',
    });
  };

  switch (notificationType) {
    case 'exam_created':
      return {
        title: `${examType} Baru Dijadwalkan`,
        body: `${examType} ${subject}: ${examTitle}\nMulai: ${formatTime(startTimeWIB)} WIB`
      };

    case 'one_day_before':
      return {
        title: `Pengingat ${examType}`,
        body: `${examType} ${subject}: ${examTitle}\nAkan dimulai besok pukul ${formatTime(startTimeWIB)} WIB`
      };

    case 'two_hours_before':
      return {
        title: `${examType} Akan Dimulai!`,
        body: `${examType} ${subject}: ${examTitle}\nAkan dimulai dalam 2 jam pada pukul ${formatTime(startTimeWIB)} WIB`
      };

    case 'thirty_min_before':
      return {
        title: `Persiapan! ${examType} 30 Menit Lagi`,
        body: `${examType} ${subject}: ${examTitle}\nSegera persiapkan diri Anda. Ujian dimulai pukul ${formatTime(startTimeWIB)} WIB`
      };

    case 'fifteen_min_before':
      return {
        title: `Terakhir! ${examType} 15 Menit Lagi`,
        body: `${examType} ${subject}: ${examTitle}\nPastikan koneksi internet stabil. Ujian dimulai pukul ${formatTime(startTimeWIB)} WIB`
      };

    case 'exam_started':
      return {
        title: `${examType} Telah Dimulai!`,
        body: `${examType} ${subject}: ${examTitle}\nSilakan login dan mulai mengerjakan sekarang.`
      };

    case 'thirty_min_before_deadline':
      return {
        title: `Waktu Hampir Habis!`,
        body: `${examType} ${subject}: ${examTitle}\n30 menit lagi selesai. Deadline: ${formatTime(endTimeWIB)} WIB`
      };

    default:
      return {
        title: `Notifikasi ${examType}`,
        body: `${examType} ${subject}: ${examTitle}`
      };
  }
}

// ============================================================
// MAIN HANDLER
// ============================================================
serve(async (req) => {
  // Handle CORS preflight
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  try {
    console.log('🔔 Exam Reminder Scheduler Started');

    const supabaseUrl = Deno.env.get('SUPABASE_URL')!;
    const supabaseKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
    const supabase = createClient(supabaseUrl, supabaseKey);

    // 1. Fetch pending notifications
    const { data: pendingNotifications, error: notificationError } = await supabase
      .from('exam_notifications')
      .select('*')
      .eq('status', 'pending')
      .lte('scheduled_for', new Date().toISOString());

    if (notificationError) {
      throw new Error(`Failed to fetch pending notifications: ${notificationError.message}`);
    }

    if (!pendingNotifications || pendingNotifications.length === 0) {
      console.log('✅ No pending notifications to send');
      return new Response(
        JSON.stringify({ message: 'No notifications to send', processed: 0 }),
        { status: 200, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      );
    }

    console.log(`📤 Found ${pendingNotifications.length} pending notifications`);

    let successCount = 0;
    let failedCount = 0;

    // 2. Process each notification
    for (const notification of pendingNotifications) {
      const examId = notification.exam_id;
      const notificationId = notification.id;
      const notificationType = notification.notification_type;

      try {
        // Fetch exam with relations
        const { data: examData } = await supabase
          .from('exams')
          .select('*, exam_types(name), subjects(name)')
          .eq('id', examId)
          .single();

        if (!examData) {
          throw new Error('Exam not found');
        }

        // Query students in class
        const { data: students } = await supabase
          .from('students')
          .select('user_id')
          .eq('class_id', examData.class_id);

        if (!students || students.length === 0) {
          console.log(`⚠️ No students found for class ${examData.class_id}`);
          await supabase
            .from('exam_notifications')
            .update({
              status: 'failed',
              error_message: 'No students in class'
            })
            .eq('id', notificationId);
          failedCount++;
          continue;
        }

        // Fetch FCM tokens
        const userIds = students.map((s) => s.user_id);
        const { data: tokens } = await supabase
          .from('user_fcm_tokens')
          .select('fcm_token')
          .in('user_id', userIds);

        if (!tokens || tokens.length === 0) {
          console.log(`⚠️ No FCM tokens found for exam ${examId}`);
          await supabase
            .from('exam_notifications')
            .update({
              status: 'failed',
              error_message: 'No FCM tokens found'
            })
            .eq('id', notificationId);
          failedCount++;
          continue;
        }

        // Generate dynamic message
        const { title, body } = generateNotificationMessage(
          examData,
          notificationType
        );

        console.log(`📝 Sending ${notificationType} for exam ${examId}`);
        console.log(`   Title: ${title}`);
        console.log(`   Body: ${body}`);

        // Send notifications to all students
        let notificationSuccess = 0;
        let notificationFailed = 0;

        for (const { fcm_token } of tokens) {
          const result = await sendFCMNotification(
            fcm_token,
            title,
            body,
            {
              type: 'exam_reminder',
              notification_type: notificationType,
              exam_id: examId,
              class_id: examData.class_id
            }
          );

          if (result) notificationSuccess++;
          else notificationFailed++;
        }

        // Update notification status
        await supabase
          .from('exam_notifications')
          .update({
            status: 'sent',
            sent_at: new Date().toISOString(),
            recipient_count: notificationSuccess
          })
          .eq('id', notificationId);

        console.log(`✅ Sent ${notificationType} for exam ${examId} to ${notificationSuccess} students`);

        successCount++;

      } catch (error: any) {
        console.error(`❌ Error processing notification ${notificationId}:`, error.message);

        await supabase
          .from('exam_notifications')
          .update({
            status: 'failed',
            error_message: error.message
          })
          .eq('id', notificationId);

        failedCount++;
      }
    }

    console.log(`🎉 Completed: ${successCount} sent, ${failedCount} failed`);

    return new Response(
      JSON.stringify({
        message: 'Notifications processed',
        processed: pendingNotifications.length,
        success: successCount,
        failed: failedCount
      }),
      { status: 200, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    );

  } catch (error: any) {
    console.error('❌ Error:', error);
    return new Response(
      JSON.stringify({ error: error.message }),
      { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    );
  }
});
```

---

## Task 7: Deploy Edge Function via Supabase Dashboard

**Files:**
- Modify: Supabase Dashboard (Edge Functions section)

**Step 1: Navigate to Edge Functions**

Go to: Supabase Dashboard → Edge Functions

**Step 2: Create new function**

Click "New Function" button

**Step 3: Enter function details**

- Name: `send-exam-reminders`
- Verify JWT: No (for testing, enable in production)

**Step 4: Paste the code**

Copy entire content from `supabase/functions/send-exam-reminders/index.ts` and paste into the editor

**Step 5: Configure Firebase credentials**

Replace these lines at the top of the file with your actual Firebase credentials:

```typescript
const FIREBASE_PROJECT_ID = 'your-actual-project-id';
const FIREBASE_CLIENT_EMAIL = 'your-actual-client-email@project.iam.gserviceaccount.com';
const FIREBASE_PRIVATE_KEY = `-----BEGIN PRIVATE KEY-----
YOUR_ACTUAL_PRIVATE_KEY_HERE
-----END PRIVATE KEY-----`;
```

Get these values from your Firebase service account JSON file

**Step 6: Deploy the function**

Click "Deploy" button

Expected: "Function deployed successfully" message

**Step 7: Verify deployment**

The function should appear in the Edge Functions list with status "Active"

---

## Task 8: Test Edge Function Manually

**Files:**
- None (testing via curl or Supabase Dashboard)

**Step 1: Create a test exam with upcoming time**

```sql
-- Replace UUIDs with actual values from your database
INSERT INTO exams (
  title,
  subject_id,
  class_id,
  exam_type_id,
  start_time,
  end_time,
  created_by,
  status
) VALUES (
  'Test: Manual Edge Function',
  '<subject-uuid>',
  '<class-uuid>',
  '<exam-type-uuid>',
  NOW() + INTERVAL '10 minutes',
  NOW() + INTERVAL '1 hour',
  '<user-uuid>',
  'Active'
);
```

**Step 2: Manually queue notifications**

```sql
SELECT check_and_queue_notifications();
```

**Step 3: Verify pending notifications**

```sql
SELECT * FROM exam_notifications WHERE status = 'pending';
```

Expected: At least 1 record with status `pending`

**Step 4: Invoke Edge Function via Dashboard**

Go to: Supabase Dashboard → Edge Functions → send-exam-reminders → Invoke

Click "Invoke" button with empty body (POST request)

**Step 5: Check function logs**

Go to: Logs tab in Edge Function page

Expected: See logs with 🔔, 📤, ✅ or ❌ emojis showing execution progress

**Step 6: Verify notification status**

```sql
SELECT
  en.*,
  e.title
FROM exam_notifications en
JOIN exams e ON e.id = en.exam_id
WHERE e.title = 'Test: Manual Edge Function';
```

Expected: Status changed from `pending` to `sent` or `failed`

**Step 7: Cleanup test data**

```sql
DELETE FROM exams WHERE title = 'Test: Manual Edge Function';
```

---

## Task 9: Test Complete Flow with Real Device

**Files:**
- None (end-to-end testing)

**Step 1: Prepare Android device**

- Ensure physical Android device or emulator is available
- Make sure device has internet connection
- Open Flutter app on device

**Step 2: Login as student**

- Open CBT System app
- Login with student account
- Verify FCM token is generated (check app logs)

**Step 3: Verify FCM token in database**

```sql
SELECT * FROM user_fcm_tokens ORDER BY created_at DESC;
```

Expected: At least 1 token for the logged-in student

**Step 4: Create exam via Flutter app (Teacher role)**

- Logout and login as Teacher
- Create new exam
- Set start_time = 15 minutes from now
- Set end_time = 1 hour from now
- Save exam

**Step 5: Check exam_created notification**

```sql
SELECT * FROM exam_notifications
WHERE notification_type = 'exam_created'
ORDER BY created_at DESC LIMIT 1;
```

Expected: 1 record with status `pending` (trigger worked!)

**Step 6: Wait for pg_cron to process**

Wait up to 5 minutes for pg_con job to run

**Step 7: Check for new pending notifications**

```sql
SELECT * FROM exam_notifications
WHERE status = 'pending'
ORDER BY created_at DESC;
```

Expected: New notifications for upcoming time triggers

**Step 8: Check device for notifications**

- Check Android notification tray
- Should see notifications for the exam

**Step 9: Tap notification**

- Tap on notification
- App should open (if deep link configured) or app comes to foreground

**Step 10: Verify notification statuses**

```sql
SELECT
  notification_type,
  status,
  sent_at
FROM exam_notifications
WHERE exam_id = '<your-exam-id>'
ORDER BY scheduled_for;
```

Expected: Multiple records with status `sent` and `sent_at` timestamps

---

## Task 10: Monitor and Verify System Health

**Files:**
- None (monitoring via SQL queries)

**Step 1: Check pg_cron job status**

```sql
SELECT * FROM cron.job;
```

Expected: 2 jobs (scheduler and cleanup) with schedule patterns

**Step 2: Check recent job executions**

```sql
SELECT
  jobid,
  command,
  status,
  start_time,
  end_time
FROM cron.job_run_details
ORDER BY start_time DESC
LIMIT 20;
```

Expected: Recent executions with status `succeeded`

**Step 3: Check notification statistics**

```sql
SELECT
  notification_type,
  status,
  COUNT(*) as count
FROM exam_notifications
GROUP BY notification_type, status
ORDER BY notification_type, status;
```

Expected: Breakdown of notifications by type and status

**Step 4: Check for failed notifications**

```sql
SELECT
  en.*,
  e.title,
  et.name AS exam_type
FROM exam_notifications en
JOIN exams e ON e.id = en.exam_id
JOIN exam_types et ON et.id = e.exam_type_id
WHERE en.status = 'failed'
ORDER BY en.created_at DESC;
```

Expected: Empty (no failed notifications)

**Step 5: Verify auto-cleanup works**

```sql
-- Manually test cleanup function
SELECT cleanup_old_notifications();
```

Expected: Returns count of deleted notifications (0 if none older than 7 days)

---

## Task 11: Add Optional Flutter Data Payload Logging

**Files:**
- Modify: `lib/services/fcm_service.dart`

**Step 1: Open FCM service file**

Open `lib/services/fcm_service.dart`

**Step 2: Find the onMessage listener**

Locate the `FirebaseMessaging.onMessage.listen` section (around line 234-238)

**Step 3: Add data payload logging**

Modify the onMessage handler:

```dart
// Setup foreground message handler
FirebaseMessaging.onMessage.listen((RemoteMessage message) {
  debugPrint('🔔 FCM: Foreground message received');
  debugPrint('  Title: ${message.notification?.title}');
  debugPrint('  Body: ${message.notification?.body}');

  // Log data payload for exam reminders
  if (message.data.isNotEmpty) {
    debugPrint('📦 Data Payload:');
    message.data.forEach((key, value) {
      debugPrint('  $key: $value');
    });
  }

  _showLocalNotification(message);
});
```

**Step 4: Commit changes**

```bash
git add lib/services/fcm_service.dart
git commit -m "feat: Add data payload logging for FCM notifications"
```

---

## Task 12: Final Documentation and Cleanup

**Files:**
- Create: `docs/guides/exam-notification-scheduler-guide.md`

**Step 1: Create user guide**

Create `docs/guides/exam-notification-scheduler-guide.md`:

```markdown
# Exam Notification Scheduler - User Guide

## Overview

This system automatically sends exam reminders to students via Firebase Cloud Messaging (FCM).

## Notification Types

1. **Exam Created** - Immediately when teacher creates exam
2. **1 Day Before** - 24 hours before exam starts
3. **2 Hours Before** - 2 hours before exam starts (day-of reminder)
4. **30 Minutes Before** - 30 minutes before exam starts
5. **15 Minutes Before** - Final 15-minute reminder
6. **Exam Started** - When exam begins
7. **30 Minutes Before Deadline** - Warning before exam ends

## Monitoring

### Check Scheduled Jobs

```sql
SELECT * FROM cron.job;
```

### View Recent Notifications

```sql
SELECT get_notification_summary();
```

### Check Failed Notifications

```sql
SELECT * FROM exam_notifications WHERE status = 'failed';
```

## Troubleshooting

### Students Not Receiving Notifications

1. Check FCM tokens: `SELECT * FROM user_fcm_tokens;`
2. Check Edge Function logs in Supabase Dashboard
3. Verify Firebase credentials are correct

### pg_cron Not Running

1. Check extension: `SELECT * FROM pg_extension WHERE extname = 'pg_cron';`
2. Check job status: `SELECT * FROM cron.job_run_details ORDER BY start_time DESC LIMIT 10;`

## Support

For issues, check:
- Supabase Dashboard → Edge Functions → Logs
- Design doc: `docs/plans/2026-02-02-exam-notification-scheduler-design.md`
- Implementation plan: `docs/plans/2026-02-02-exam-notification-scheduler-implementation.md`
```

**Step 2: Commit all changes**

```bash
git add docs/guides/exam-notification-scheduler-guide.md
git commit -m "docs: Add exam notification scheduler user guide"
```

**Step 3: Update main README**

Edit `README.md` to add notification feature to features list:

```markdown
## Features

### Student Features
- 📝 Exam taking interface with question navigation
- ⏱️ Real-time exam timer with color-coded warnings
- 🔒 CBT security features (app lifecycle monitoring)
- 📊 Exam results and performance analytics
- 🔔 **Automated exam reminders via push notifications** [NEW]
```

**Step 4: Commit README changes**

```bash
git add README.md
git commit -m "docs: Add notification scheduler to features list"
```

**Step 5: Create final summary**

All implementation tasks complete! System is ready for production use.

---

## Testing Checklist

Before considering this feature complete, verify:

- [ ] `exam_notifications` table created with all indexes
- [ ] Trigger for `exam_created` works
- [ ] pg_cron scheduler job runs every 5 minutes
- [ ] pg_cron cleanup job runs daily at 2 AM UTC
- [ ] Edge Function `send-exam-reminders` deployed
- [ ] Firebase credentials configured correctly
- [ ] Manual Edge Function test successful
- [ ] Real device receives notifications
- [ ] Dynamic messages work for different exam types
- [ ] Auto-cleanup removes old notifications after 7 days
- [ ] No failed notifications in production
- [ ] Documentation complete and committed

---

## Success Criteria

✅ **System Complete When:**
1. Students automatically receive all 7 types of exam reminders
2. No duplicate notifications (UNIQUE constraint working)
3. Messages are dynamic based on exam_type (UAS, UTS, Ujian Harian, Tugas)
4. Database stays clean (auto-cleanup working)
5. System runs without manual intervention
6. Easy to monitor and debug via SQL queries
7. Documentation available for future maintenance

---

**Implementation Plan Complete**

Total Tasks: 12
Estimated Time: 4-6 hours
Difficulty: Intermediate

**Next:** Use superpowers:executing-plans to implement this plan task-by-task.
