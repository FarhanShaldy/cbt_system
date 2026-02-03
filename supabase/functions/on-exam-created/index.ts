// Edge Function: on-exam-created (REACTIVATED)
// Real-time notification when exam is created
// Accepts both formats: { record: {...} } from trigger OR { examId, title, startTime } from manual call

import { serve } from 'https://deno.land/std@0.168.0/http/server.ts';
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
import { crypto } from 'https://deno.land/std@0.170.0/crypto/mod.ts';

// Firebase Configuration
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
  'Access-Control-Allow-Methods': 'POST, GET, OPTIONS, PUT, DELETE',
};

// Import Key function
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

// Get OAuth2 Access Token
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
    console.error('OAuth2 error response:', errorText);
    throw new Error(`OAuth2 request failed: ${tokenResponse.status} - ${errorText}`);
  }

  const responseText = await tokenResponse.text();
  if (!responseText || responseText.trim() === '') {
    throw new Error('OAuth2 response body is empty');
  }

  const tokenData = JSON.parse(responseText);

  if (tokenData.error) {
    throw new Error(`Error getting access token: ${tokenData.error}`);
  }

  return tokenData.access_token;
}

// Send FCM Notification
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
      console.error('FCM API error:', response.status, errorText);
      return false;
    }

    return true;
  } catch (error) {
    console.error('Error sending FCM notification:', error);
    return false;
  }
}

serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  try {
    const body = await req.json();

    // Handle both formats: from trigger { record: {...} } OR manual { examId, title, startTime }
    let examId, title, startTime, classId;

    if (body.record) {
      // Format from database trigger
      examId = body.record.id;
      title = body.record.title;
      startTime = body.record.start_time;
      classId = body.record.class_id;
      console.log('Exam created via trigger:', { examId, title, startTime });
    } else {
      // Format from manual call
      examId = body.examId;
      title = body.title;
      startTime = body.startTime;

      if (!examId || !title || !startTime) {
        throw new Error('Missing required fields: examId, title, startTime');
      }

      console.log('Exam created via manual call:', { examId, title, startTime });
    }

    const supabaseUrl = Deno.env.get('SUPABASE_URL')!;
    const supabaseKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
    const supabase = createClient(supabaseUrl, supabaseKey);

    // If classId not provided, query it
    if (!classId) {
      const { data: exam } = await supabase
        .from('exams')
        .select('class_id')
        .eq('id', examId)
        .single();

      if (!exam) {
        throw new Error('Exam not found');
      }
      classId = exam.class_id;
    }

    // Query students
    const { data: students } = await supabase
      .from('students')
      .select('user_id')
      .eq('class_id', classId);

    if (!students || students.length === 0) {
      console.log('No students in this class');
      return new Response(
        JSON.stringify({ message: 'No students to notify' }),
        { status: 200, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      );
    }

    console.log(`Found ${students.length} students`);

    // Query FCM tokens dengan first_name
    const userIds = students.map((s) => s.user_id);
    const { data: tokens } = await supabase
      .from('user_fcm_tokens')
      .select('fcm_token, first_name')
      .in('user_id', userIds);

    if (!tokens || tokens.length === 0) {
      console.log('No FCM tokens found');
      return new Response(
        JSON.stringify({ message: 'No FCM tokens' }),
        { status: 200, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      );
    }

    console.log(`Found ${tokens.length} FCM tokens`);

    // Convert UTC to WIB for display
    const examDateWIB = new Date(startTime);
    examDateWIB.setHours(examDateWIB.getHours() + 7);

    const formatTime = examDateWIB.toLocaleString('id-ID', {
      day: '2-digit',
      month: '2-digit',
      year: 'numeric',
      hour: '2-digit',
      minute: '2-digit',
    });

    console.log(`Sending: ${title} Telah Dijadwalkan`);

    // Kirim FCM notifications dengan personalisasi nama
    let successCount = 0;
    let failedCount = 0;

    for (const { fcm_token, first_name } of tokens) {
      // Generate greeting dengan nama
      const trimmedName = first_name?.trim() || '';
      const greeting = trimmedName !== '' ? `Halo, ${trimmedName}!` : 'Halo!';

      // Generate pesan personalized
      const notificationTitle = `Ujian Baru Nih!`;
      const notificationBody = `${greeting} ${title} sudah dijadwalkan.\nMulai: ${formatTime} WIB. Jangan lupa ya!`;

      console.log(`   To: ${first_name || '(tanpa nama)'} | ${notificationBody.substring(0, 50)}...`);

      const result = await sendFCMNotification(
        fcm_token,
        notificationTitle,
        notificationBody,
        {
          type: 'exam_created',
          exam_id: examId,
          class_id: classId
        }
      );

      if (result) successCount++;
      else failedCount++;
    }

    console.log(`Notifications sent: ${successCount} success, ${failedCount} failed`);

    // Insert audit trail ke exam_notifications
    const { error: insertError } = await supabase
      .from('exam_notifications')
      .insert({
        exam_id: examId,
        notification_type: 'exam_created',
        scheduled_for: new Date().toISOString(),
        sent_at: successCount > 0 ? new Date().toISOString() : null,
        status: successCount > 0 ? 'sent' : 'pending',
        recipient_count: successCount,
        error_message: failedCount > 0 ? `${failedCount} failed` : null
      });

    if (insertError) {
      console.error('Failed to insert notification record:', insertError);
      // Don't fail the request - FCM already sent
    } else {
      console.log('✅ Audit trail inserted to exam_notifications');
    }

    return new Response(
      JSON.stringify({
        message: 'Notifications sent',
        success: successCount,
        failed: failedCount
      }),
      { status: 200, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    );

  } catch (error) {
    console.error('Error in on-exam-created:', error);
    return new Response(
      JSON.stringify({ error: error.message }),
      { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    );
  }
});
