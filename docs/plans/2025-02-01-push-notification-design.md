# Push Notification System Design

**Date:** 2025-02-01
**Author:** Claude (Sonnet 4.5)
**Status:** Design Approved - Ready for Implementation

## Overview

Implement push notification system for CBT application using Firebase Cloud Messaging (FCM) to send exam-related notifications to students' mobile devices.

## Problem Statement

Students need timely notifications about exams:
- When exam is scheduled
- Reminders before exam starts
- Notification when exam starts
- Deadline warnings

Current app has in-app notifications (top bar), but students need notifications when app is closed/background.

## Solution

Firebase Cloud Messaging (FCM) integrated with Supabase Edge Functions and pg_cron for automated scheduled notifications.

## Architecture & Components

### 1. Database Schema (Supabase)

**New Table: `user_fcm_tokens`**

```sql
CREATE TABLE user_fcm_tokens (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  fcm_token TEXT NOT NULL UNIQUE,
  device_info TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_user_fcm_tokens_user_id ON user_fcm_tokens(user_id);
CREATE INDEX idx_user_fcm_tokens_token ON user_fcm_tokens(fcm_token);
```

**Purpose:**
- Store FCM tokens for each device
- One-to-many relationship: 1 user can have multiple tokens (multiple devices)
- ON DELETE CASCADE: Tokens automatically removed when user deleted

**New Table: `notification_logs`**

```sql
CREATE TABLE notification_logs (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  exam_id UUID,
  notification_type TEXT,
  status TEXT, -- 'success', 'failed', 'partial'
  recipients_count INT,
  success_count INT,
  failed_count INT,
  error_message TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW()
);
```

**Purpose:**
- Log all notification sends for monitoring
- Track success/failure rates
- Debug failed notifications

### 2. Firebase Cloud Messaging Setup

**Configuration:**
- Create Firebase project
- Generate Server Key for Edge Functions
- Configure FCM in Flutter client
- Enable FCM API

**Push Notification Types:**
1. Exam Scheduled (when teacher creates exam)
2. 1 Day Before Reminder (at 08:00)
3. 30 Minutes Before Reminder
4. 15 Minutes Before Reminder
5. Exam Started (when start_time == now)
6. Deadline Warning (30 minutes before end_time)

### 3. Supabase Edge Functions

**Function 1: `on-exam-created`**

- **Trigger:** Database Webhook (INSERT on `exams` table)
- **Purpose:** Send notification when teacher creates exam
- **Logic:**
  - Calculate minutes until exam starts
  - If < 15 minutes: Send "Ujian Akan Segera Dimulai"
  - If > 15 minutes: Send "Ujian Baru Dijadwalkan"
- **Target:** Students in the exam's class

**Function 2: `check-exam-reminders`**

- **Trigger:** pg_cron (every minute)
- **Purpose:** Send reminder notifications
- **Schedule Checks:**
  - 1 day before (at 08:00): Check if `DATE(start_time) == CURRENT_DATE + INTERVAL '1 day'`
  - 30 minutes before: Check if `start_time - NOW() == INTERVAL '30 minutes'`
  - 15 minutes before: Check if `start_time - NOW() == INTERVAL '15 minutes'`
- **Target:** Students in specific exam's class

**Function 3: `check-exam-status`**

- **Trigger:** pg_cron (every minute)
- **Purpose:** Send exam status notifications
- **Schedule Checks:**
  - Exam started: Check if `NOW() BETWEEN start_time AND start_time + INTERVAL '1 minute'`
  - Deadline warning: Check if `end_time - NOW() == INTERVAL '30 minutes'`
- **Target:** Students in specific exam's class

### 4. Flutter Client Components

**Service: `FCMService`**

Responsibilities:
- Initialize Firebase Messaging
- Request FCM token from Firebase
- Handle token generation
- Handle incoming notifications
- Subscribe to token refresh events

**Service: `TokenService`**

Responsibilities:
- Upload FCM token to Supabase `user_fcm_tokens` table
- Handle token refresh (when Firebase updates token)
- Sync token when student logs in
- Delete invalid tokens

**Implementation:**
```dart
// On login/become_stream_listener
Future<void> _syncFCMToken() async {
  String? fcmToken = await FirebaseMessaging.instance.getToken();

  if (fcmToken != null) {
    await supabase.from('user_fcm_tokens').upsert({
      'user_id': userId,
      'fcm_token': fcmToken,
      'device_info': Platform.deviceInfo,
    });
  }
}

// Handle token refresh
FirebaseMessaging.instance.onTokenRefresh.listen((newToken) async {
  await supabase.from('user_fcm_tokens').upsert({
    'user_id': userId,
    'fcm_token': newToken,
  });
});
```

## Data Flow

### Flow 1: Teacher Creates Exam (Real-time)

```
1. Teacher creates exam via UI
2. INSERT into exams table
3. Database Webhook triggers on-exam-created Edge Function
4. Edge Function:
   - Query students in exam's class
   - Query FCM tokens for those students
   - Calculate timing (check if < 15 minutes before)
   - Call FCM API to send notifications
5. FCM delivers to student devices
6. Students receive notification
```

### Flow 2: Scheduled Reminders (Automated)

```
1. pg_cron triggers every minute at XX:XX
2. check-exam-reminders Edge Function executes
3. Function queries database:
   - Exam tomorrow at 08:00? → Send "1 Day Before" reminder
   - Exam starts in 30 min? → Send "30 Min Before" reminder
   - Exam starts in 15 min? → Send "15 Min Before" reminder
4. For each matching exam:
   - Query students in class
   - Query FCM tokens
   - Send notifications via FCM
5. Log results to notification_logs table
```

### Flow 3: Exam Status (Automated)

```
1. pg_cron triggers every minute at XX:XX
2. check-exam-status Edge Function executes
3. Function queries database:
   - Exam just started (within last minute)? → Send "Exam Started"
   - 30 min before deadline? → Send "Deadline Warning"
4. Send notifications via FCM
5. Log results
```

## Notification Templates

| Type | Title | Body | Timing |
|------|-------|------|--------|
| exam_starting_soon | Ujian Akan Segera Dimulai | Ujian {subject} akan segera dimulai! | < 15 min before |
| exam_scheduled | Ujian Baru Dijadwalkan | {title}\nHari: {date}\nJam: {start} - {end} | > 15 min before |
| 1_day_before | Reminder Ujian | Besok {startTime} ada ujian {subject}. Persiapkan diri. | 1 day before (08:00) |
| 30_min_before | Ujian Akan Dimulai | Ujian {subject} akan dimulai 30 menit lagi. Segera menuju lokasi. | 30 min before |
| 15_min_before | Ujian Akan Dimulai | Ujian {subject} akan dimulai 15 menit lagi. Pastikan koneksi stabil. | 15 min before |
| exam_started | Ujian Telah Dimulai | Ujian {subject} telah dimulai. Kerjakan dengan jujur! | When started |
| deadline_30_min | Deadline Ujian | Sisa 30 menit lagi untuk menyelesaikan ujian {subject}. | 30 min before end |

## Technical Specifications

### Timing Logic (SQL)

**Function 2: check-exam-reminders**
```sql
SELECT exam_id, title, start_time,
  CASE
    WHEN DATE(start_time) = CURRENT_DATE + INTERVAL '1 day'
      AND EXTRACT(HOUR FROM NOW()) = 8
      THEN '1_day_before'
    WHEN start_time - NOW() BETWEEN '29 minutes' AND '31 minutes'
      THEN '30_min_before'
    WHEN start_time - NOW() BETWEEN '14 minutes' AND '16 minutes'
      THEN '15_min_before'
  END as reminder_type
FROM exams
WHERE status = 'scheduled'
  AND (
    DATE(start_time) = CURRENT_DATE + INTERVAL '1 day'
    OR start_time - NOW() BETWEEN '29 minutes' AND '31 minutes'
    OR start_time - NOW() BETWEEN '14 minutes' AND '16 minutes'
  );
```

**Function 3: check-exam-status**
```sql
SELECT exam_id, title, start_time, end_time,
  CASE
    WHEN NOW() BETWEEN start_time AND start_time + INTERVAL '1 minute'
      THEN 'exam_started'
    WHEN end_time - NOW() BETWEEN '29 minutes' AND '31 minutes'
      THEN 'deadline_30_min'
  END as status_type
FROM exams
WHERE status = 'active'
  AND (
    NOW() BETWEEN start_time AND start_time + INTERVAL '1 minute'
    OR end_time - NOW() BETWEEN '29 minutes' AND '31 minutes'
  );
```

### Token Management Strategy

**Approach:** Query Token Individual (Solution #3) + Sync saat Login (Solution #1)

**Why:**
- No topic subscription management
- Always sync with current class data
- Simple and reliable
- Automatic when student moves class

**Query Pattern:**
```typescript
// Get all tokens for students in a class
const { data: tokens } = await supabase
  .from('user_fcm_tokens')
  .select('fcm_token')
  .in('user_id',
    supabase.from('students')
      .select('user_id')
      .eq('class_id', '10A')
  );
```

**Benefits:**
- Student moves class → Automatically gets notification for new class
- No need to unsubscribe/subscribe topics
- One user can have multiple devices
- More flexible for future requirements

## Error Handling

### 1. FCM Token Errors

**Invalid Token (messaging/registration-token-not-registered):**
- Delete token from `user_fcm_tokens` table
- Log to notification_logs
- Continue processing other tokens

**Expired Token:**
- Firebase handles automatically
- Client generates new token via onTokenRefresh
- New token synced to database

### 2. Database Errors

**Connection Timeout:**
- Retry with backoff (max 3 retries)
- Log error to notification_logs
- Alert admin if persistent failures

**Query Returns Empty:**
- No students in class → Log warning, skip FCM call
- Invalid class_id → Log error, skip FCM call

### 3. Scheduled Job Failures

**pg_cron Job Failure:**
- Log error to notification_logs table
- Continue to next exam (batch processing)
- Don't fail entire batch

**Edge Function Timeout:**
- Limit execution time (Edge Functions have 150s limit)
- Process in batches if needed
- Log partial success/failure

### 4. Edge Cases

**Case 1: Exam Created < 15 Minutes Before Start**
- Send "Ujian Akan Segera Dimulai" notification
- Don't send 15/30 min reminders (too late)

**Case 2: Exam Created After Start Time**
- Don't send "Ujian Baru" notification
- Send "Ujian Sedang Berlangsung" if within time range
- Skip if already ended

**Case 3: Student Moves Class**
- Query current class assignment at send time
- Old class: No notification
- New class: Gets notification

**Case 4: No Students in Class**
- Log: "Tidak ada siswa di kelas {class_id}"
- Skip FCM call (don't waste quota)

**Case 5: Multiple Devices Per Student**
- Send to all tokens for that user
- All devices receive notification
- No limit on device count

## Testing Strategy

### Unit Testing

**Token Management:**
- Test token generation
- Test token upload to database
- Test token refresh handling
- Test token deletion on invalid tokens

**Edge Functions:**
- Test notification message templates
- Test timing logic calculations
- Test database queries
- Test FCM API calls

### Integration Testing

**Flow 1: Create Exam → Notification Sent**
1. Insert exam to database
2. Verify trigger fires
3. Verify Edge Function executes
4. Verify FCM called with correct tokens
5. Verify notification received on device

**Flow 2: Scheduled Reminders**
1. Create exam for tomorrow
2. Wait/trigger cron job
3. Verify notification sent at 08:00
4. Verify correct message

**Flow 3: Multiple Devices**
1. Login student on device 1
2. Login student on device 2
3. Create exam
4. Verify both devices receive notification

### Manual Testing Checklist

**Token Generation:**
- [ ] Install app → Generate token
- [ ] Token stored in database
- [ ] Multiple devices → Multiple tokens
- [ ] Token refresh handled correctly

**Notification Delivery:**
- [ ] Exam > 15 min before → "Ujian Baru Dijadwalkan"
- [ ] Exam < 15 min before → "Ujian Akan Segera Dimulai"
- [ ] 1 day reminder (08:00)
- [ ] 30 min reminder
- [ ] 15 min reminder
- [ ] Exam started notification
- [ ] 30 min deadline warning

**Error Scenarios:**
- [ ] Empty class → No notification
- [ ] Invalid token → Token deleted
- [ ] Network error → Retry logic
- [ ] Student moves class → Correct notification

**Load Testing:**
- [ ] 100 students in class → All notified
- [ ] 5 concurrent exams → All sent correctly
- [ ] Delivery rate > 95%

## Implementation Overview

### Files to Create

**Flutter (Client):**
1. `lib/services/fcm_service.dart` - FCM initialization and handling
2. `lib/services/token_service.dart` - Token sync to database
3. `lib/screens/splash_screen.dart` - Modify to initialize FCM

**Supabase (Backend):**
1. `supabase/functions/on-exam-created/index.ts` - Exam created webhook
2. `supabase/functions/check-exam-reminders/index.ts` - Scheduled reminders
3. `supabase/functions/check-exam-status/index.ts` - Exam status checks

**Database:**
1. `supabase/migrations/XXXXXX_add_fcm_tokens.sql` - Create user_fcm_tokens table
2. `supabase/migrations/XXXXXX_add_notification_logs.sql` - Create notification_logs table
3. `supabase/migrations/XXXXXX_add_cron_jobs.sql` - Setup pg_cron schedules

### Dependencies

**Flutter (pubspec.yaml):**
```yaml
firebase_core: ^3.0.0
firebase_messaging: ^15.0.0
flutter_local_notifications: ^17.0.0 # Optional: For local notifications
```

**Supabase Edge Functions:**
```typescript
import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import * as messaging from "https://www.gstatic.com/firebasejs/10.7.1/firebase-app.js";
```

### Implementation Order

1. **Setup Firebase Project**
   - Create Firebase project
   - Generate Server Key
   - Configure Android (google-services.json)
   - Configure iOS (GoogleService-Info.plist)

2. **Database Schema**
   - Run migration to create `user_fcm_tokens` table
   - Run migration to create `notification_logs` table
   - Verify schema

3. **Flutter Client Implementation**
   - Implement FCMService
   - Implement TokenService
   - Integrate with login flow
   - Test token generation and sync

4. **Edge Functions - Function 1**
   - Implement on-exam-created
   - Set up database webhook
   - Test with manual exam creation
   - Verify notification sent

5. **Edge Functions - Functions 2 & 3**
   - Implement check-exam-reminders
   - Implement check-exam-status
   - Setup pg_cron schedules
   - Test timing logic
   - Verify scheduled notifications

6. **Testing & Refinement**
   - Unit tests
   - Integration tests
   - Manual testing checklist
   - Load testing

## Benefits

- ✅ **Real-time Notifications** - Students receive instant updates
- ✅ **Automated Reminders** - No manual intervention needed
- ✅ **Multi-device Support** - Students can use multiple devices
- ✅ **Class Changes** - Automatically sync when student moves
- ✅ **Exam Alerts** - Critical timing notifications (deadline warnings)
- ✅ **Scalable** - FCM handles large numbers of users
- ✅ **Reliable** - Firebase infrastructure ensures delivery

## Future Enhancements

- Rich notifications with images and action buttons
- Notification history/log for students
- Teacher can send custom announcements to class
- Student can pause notifications (quiet hours)
- Support for web push notifications (laptop/desktop)
- Analytics: Notification open rates, click tracking
- A/B testing for notification content
