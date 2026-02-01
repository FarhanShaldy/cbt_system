// Edge Function: on-exam-created
// Deploy ke Supabase Dashboard → Edge Functions
// Trigger via Supabase Webhook atau pg_net

import { serve } from 'https://deno.land/std@0.168.0/http/server.ts';
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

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

/**
 * Get OAuth2 Access Token untuk FCM API
 */
async function getAccessToken(): Promise<string> {
  const scope = 'https://www.googleapis.com/auth/firebase.messaging';
  const now = Math.floor(Date.now() / 1000);
  const expiry = now + 3600;

  // Import required libraries
  const { SignJWT } = await import('https://deno.land/x/jose@v4.14.4/index.ts');
  const { createPrivateKey } = await import('https://deno.land/x/jose@v4.14.4/node_util.ts');

  // Convert PEM string to CryptoKey
  const privateKey = createPrivateKey(FIREBASE_PRIVATE_KEY);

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

  const tokenData = await tokenResponse.json();

  if (tokenData.error) {
    throw new Error(`Error getting access token: ${tokenData.error}`);
  }

  return tokenData.access_token;
}

/**
 * Kirim FCM notification ke single device
 */
async function sendFCMNotification(
  token: string,
  title: string,
  body: string,
  data: Record<string, string> = {}
): Promise<boolean> {
  try {
    console.log('📤 Sending FCM notification to:', token.substring(0, 20) + '...');

    const accessToken = await getAccessToken();

    const fcmMessage = {
      message: {
        token: token,
        notification: {
          title: title,
          body: body,
        },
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
      console.error('❌ FCM API error:', response.status, errorText);
      return false;
    }

    console.log('✅ FCM notification sent successfully');
    return true;
  } catch (error) {
    console.error('❌ Error sending FCM notification:', error);
    return false;
  }
}

serve(async (req) => {
  try {
    // Parse request body
    const { record } = await req.json();

    console.log('📝 New exam created:', record);

    const examId = record.id;
    const classId = record.class_id;
    const title = record.title;
    const startTime = record.start_time;

    const supabaseUrl = Deno.env.get('SUPABASE_URL')!;
    const supabaseKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
    const supabase = createClient(supabaseUrl, supabaseKey);

    // Query semua siswa di kelas tersebut
    const { data: students, error: studentsError } = await supabase
      .from('students')
      .select('user_id')
      .eq('class_id', classId);

    if (studentsError) {
      console.error('❌ Error fetching students:', studentsError);
      throw studentsError;
    }

    if (!students || students.length === 0) {
      console.log('⚠️  No students found for this class');
      return new Response(JSON.stringify({ message: 'No students to notify' }), {
        status: 200,
        headers: { 'Content-Type': 'application/json' },
      });
    }

    console.log(`👥 Found ${students.length} students`);

    // Ambil FCM tokens untuk semua siswa
    const userIds = students.map((s) => s.user_id);

    const { data: tokens, error: tokensError } = await supabase
      .from('user_fcm_tokens')
      .select('fcm_token')
      .in('user_id', userIds);

    if (tokensError) {
      console.error('❌ Error fetching tokens:', tokensError);
      throw tokensError;
    }

    if (!tokens || tokens.length === 0) {
      console.log('⚠️  No FCM tokens found');
      return new Response(JSON.stringify({ message: 'No tokens found' }), {
        status: 200,
        headers: { 'Content-Type': 'application/json' },
      });
    }

    const fcmTokens = tokens.map((t) => t.fcm_token);
    console.log(`📱 Found ${fcmTokens.length} FCM tokens`);

    // Kirim notifikasi ke semua siswa
    const notificationTitle = 'Ujian Baru Dibuat';
    const notificationBody = `${title} telah dijadwalkan. Mulai: ${new Date(startTime).toLocaleString('id-ID')}`;

    let success = 0;
    let failed = 0;

    for (const token of fcmTokens) {
      const result = await sendFCMNotification(
        token,
        notificationTitle,
        notificationBody,
        {
          type: 'exam_created',
          exam_id: examId,
          class_id: classId,
        }
      );

      if (result) {
        success++;
      } else {
        failed++;
      }
    }

    console.log(`✅ Notifications sent: ${success} success, ${failed} failed`);

    return new Response(
      JSON.stringify({
        message: 'Notifications sent successfully',
        success: success,
        failed: failed,
      }),
      {
        status: 200,
        headers: { 'Content-Type': 'application/json' },
      }
    );
  } catch (error) {
    console.error('❌ Error in on-exam-created:', error);
    return new Response(JSON.stringify({ error: error.message }), {
      status: 500,
      headers: { 'Content-Type': 'application/json' },
    });
  }
});
