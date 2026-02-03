import { serve } from 'https://deno.land/std@0.168.0/http/server.ts';
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
import { crypto } from 'https://deno.land/std@0.170.0/crypto/mod.ts';

// ============================================================
// FIREBASE CONFIGURATION
// Credentials from Firebase Service Account
// Project: cbt-system-a426d
// ============================================================
const FIREBASE_PROJECT_ID = 'cbt-system-a426d';
const FIREBASE_CLIENT_EMAIL = 'firebase-adminsdk-fbsvc@cbt-system-a426d.iam.gserviceaccount.com';
const FIREBASE_PRIVATE_KEY = `-----BEGIN PRIVATE KEY-----
MIIEvgIBADANBgkqhkiG9w0BAQEFAASCBKgwggSkAgEAAoIBAQC8BlR1cYUdWfnd
l9mpR7iTTphfiLmsMrXzMIH002PQ0zcuChQYjyy02S8GDZ7tQy+jcX3omK0/D1Yu
yyce6wCkCovQOVet5KEYU+sAz+kK6L8XwSHH+ttPLsnAgDYpiyFPjmgNJ4MvT2Jv
Ic5NrolbjEiUzYhDBAdCFTJGIMhf7D54dVbNtUW2LaDeKAyTwMYbXPK0gvavj55p
m2V4SRSP86ynB3E/etxY/lE8rmXcL/10g7MRyke8OwQALzbpsIDlDtSqF94OAtCX
c21ngSFb2MFnnBBeILJBaiXXini5XAFA4YKnnI8hOW8YmwshkDTeuitR4UojQKuH
qN6z3YfnAgMBAAECggEANkSvcNxMet3C1/nhiVHZjK7FHOHGEVTrnh7Ui3jN2PJ1
fTTMexAr66C5yUn6ImnfYJG7sPwMGOTQz520E2DppO8kTnuWemrAMljaPbhEf3EQ
4obMPL+DN/X9pjF7MH9nJGKqVo2ed/O2KfQ8asBjBcjWFBjEaO9LNwAOLB5/Juv2
leArBt27daooUmvYTYD5+w/7BXWvgTmY5QwFketiF0061zNzJU1LAM5KZ7E3ekdY
J4fbA3UnGDJ+ZU+tpSSsLQTzZvInRY6hy+xdx4rq7fkzH7vT7vZjkJOZLjtQHRva
QLwIxcN0loenHah+hbT+s04501IEhUFZ063IE0HuGQKBgQDkbDfh9yAVXl+tDhJc
SNHBK1GYv1Ab/0ei0MgJJkjqdo1fxJhTheJQAPd1ws2eDVDP38+DrbI+GH2qY4/6
KA41oQ+VuOiDWpHmYDnwvblw/xNMVhjlt3PZ7qYSWnqUst7vuRLVTCowj1JZQH6i
f1PxXyKw/YNU7+ioFqGPCBuZvwKBgQDSuYtu4gI04NOd0wTxt65sHNXRKIC1VhjJ
3x8nz0cPvwsKG/ugeqaSa1J2InmCCoEjilmtPrmAuegtPl8Bkz4H3v+xjGJJPUju
WX14vVcwX788ttl/NqvWHGljkGG7bnn9zAOg3IXjJCV+rGGsMumLvrN/eoOtysoj
AIpQ0GML2QKBgQC4A+ZRB4C1Nj3lb/yik5dHAtrNLvIeW90d8Qv1Mv5yw+bIS9xb
DPRwdxbjq3dx6FA95pOKBRgepiQ2a9bFNBeeZI3lk/zcNM5sxQBoTK9jtFmbmZCd
HtkZrAPlrTYrLJ4kiPf/FUi3rf4tIKPjzKeXP4j3BIQUnODU6MZmL6XsiQKBgFzy
QGFBSS3fuReVG0ou9b10Ho+qKNNTTY3FX62kjLiSUKE95IhNcSmGMxIudJ/6WCm/
/Xwf/Zyc458JMsi0FJlOMEQ1IqkhYgjX6jMWeN26bdSu5lJpX/QKBiZHagRNX3ul
wDf07Q1aRTuRd2eH8WGVVQE2ndxLZUt5EolA0V9JAoGBAMMpLtEhqyhfVzXTPVfI
YpcWRGWbMfoIWWg69dNryyBv5F3rJmw7wDn5ol0o2Y7l4O3bM5QcEC+171lfRVDW
I9ng5PlMMQA4wjsObqdsRg8Jc/O26xV8sdgjDxRoJS9T5urUA5+TfIvQw/Ft9d3k
55oIYdPBQ3X4S7o1xz4SCW9s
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
// Updated: Personalisasi nama, tone adaptif, emoji minimalis
// ============================================================
function generateNotificationMessage(
  examTitle: string,
  examType: string,
  firstName: string,
  notificationType: string,
  startTimeWIB: Date,
  endTimeWIB?: Date
): { title: string; body: string } {
  // Generate greeting dengan nama depan
  const trimmedName = firstName?.trim() || '';
  const greeting = trimmedName !== '' ? `Halo, ${trimmedName}!` : 'Halo!';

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
        title: `${examType} Baru Nih!`,
        body: `${greeting} ${examTitle} sudah dijadwalkan.\nMulai: ${formatTime(startTimeWIB)} WIB. Jangan lupa ya!`
      };

    case 'one_day_before':
      return {
        title: `Reminder: ${examType} Besok`,
        body: `${greeting} ${examTitle} akan dimulai besok.\nMulai: ${formatTime(startTimeWIB)} WIB. Siapkan diri ya!`
      };

    case 'two_hours_before':
      return {
        title: `${examType} 2 Jam Lagi!`,
        body: `${greeting} ${examTitle} akan dimulai 2 jam lagi.\nMulai: ${formatTime(startTimeWIB)} WIB. Siap-siap ya!`
      };

    case 'thirty_min_before':
      return {
        title: `⏰ ${examType} 30 Menit Lagi!`,
        body: `${greeting} ${examTitle} akan dimulai 30 menit lagi.\nMulai: ${formatTime(startTimeWIB)} WIB. Pastikan koneksi internet stabil ya!`
      };

    case 'fifteen_min_before':
      return {
        title: `🚀 ${examType} 15 Menit Lagi!`,
        body: `${greeting} ${examTitle} akan dimulai 15 menit lagi.\nSegera login dan siap mengerjakan!`
      };

    case 'exam_started':
      return {
        title: `🎉 ${examType} Telah Dimulai!`,
        body: `${greeting} ${examTitle} sudah dimulai.\nSegera login dan kerjakan sekarang. Semangat!`
      };

    case 'thirty_min_before_deadline':
      return {
        title: `⏰ Waktu Hampir Habis!`,
        body: `${greeting} ${examTitle} akan berakhir 30 menit lagi.\nDeadline: ${formatTime(endTimeWIB!)} WIB. Ayo selesaikan sekarang!`
      };

    default:
      return {
        title: `Notifikasi ${examType}`,
        body: `${greeting} ${examTitle}`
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

    // 1. Fetch pending notifications (exclude exam_created - handled by on-exam-created)
    const { data: pendingNotifications, error: notificationError } = await supabase
      .from('exam_notifications')
      .select('*')
      .eq('status', 'pending')
      .lte('scheduled_for', new Date().toISOString())
      .not('notification_type', 'eq', 'exam_created');  // Skip exam_created (real-time only)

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
        // Fetch exam with relations (tanpa subjects join untuk simplifikasi)
        const { data: examData } = await supabase
          .from('exams')
          .select('*, exam_types(name)')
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

        // NEW: Filter students who already completed the exam
        let eligibleStudentIds = students.map((s) => s.user_id);

        // Hanya untuk thirty_min_before_deadline
        if (notificationType === 'thirty_min_before_deadline') {
          try {
            // Query students who already have exam results
            const { data: completedStudents } = await supabase
              .from('student_results')
              .select('student_id')
              .eq('exam_id', examId);

            if (completedStudents && completedStudents.length > 0) {
              const completedIds = completedStudents.map((s) => s.student_id);

              // Exclude students who already completed
              eligibleStudentIds = eligibleStudentIds.filter(
                (id) => !completedIds.includes(id)
              );

              console.log(`📊 Skipped ${completedIds.length} students who already completed the exam`);
            }
          } catch (error) {
            console.error('⚠️ Failed to query student_results, sending to all students:', error);
            // Fall back: Send to all students (safe default)
          }
        }

        // MODIFIED: Use eligibleStudentIds instead of all students
        const userIds = eligibleStudentIds;

        // Edge case: All students already completed
        if (userIds.length === 0) {
          console.log(`✅ All students completed. No notifications needed.`);

          await supabase
            .from('exam_notifications')
            .update({
              status: 'sent',
              sent_at: new Date().toISOString(),
              recipient_count: 0
            })
            .eq('id', notificationId);

          successCount++;
          continue;
        }
        const { data: tokens } = await supabase
          .from('user_fcm_tokens')
          .select('fcm_token, first_name')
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
        // Convert UTC to WIB for display (+7 hours)
        const startTimeWIB = new Date(examData.start_time);
        startTimeWIB.setHours(startTimeWIB.getHours() + 7);

        const endTimeWIB = new Date(examData.end_time);
        endTimeWIB.setHours(endTimeWIB.getHours() + 7);

        console.log(`📝 Sending ${notificationType} for exam ${examId}`);

        // Send notifications to all students dengan personalisasi nama
        let notificationSuccess = 0;
        let notificationFailed = 0;

        for (const { fcm_token, first_name } of tokens) {
          // Generate pesan personalized per siswa
          const { title, body } = generateNotificationMessage(
            examData.title,
            examData.exam_types.name,
            first_name || '',
            notificationType,
            startTimeWIB,
            endTimeWIB
          );

          console.log(`   To: ${first_name || '(tanpa nama)'} | Title: ${title}`);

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
