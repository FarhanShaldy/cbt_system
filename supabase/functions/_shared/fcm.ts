/**
 * FCM Service Helper
 * Helper functions untuk mengirim Firebase Cloud Notifications menggunakan FCM HTTP v1 API
 */

interface FCMNotification {
  title: string;
  body: string;
}

interface FCMMessageData {
  [key: string]: string;
}

interface FCMMessage {
  token: string;
  notification: FCMNotification;
  data?: FCMMessageData;
  android?: {
    priority?: 'high' | 'normal';
    notification?: {
      channelId?: string;
      sound?: string;
    };
  };
}

// Firebase Service Account Configuration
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

  // Create JWT
  const header = {
    alg: 'RS256',
    typ: 'JWT',
  };

  const now = Math.floor(Date.now() / 1000);
  const expiry = now + 3600;

  const payload = {
    iss: FIREBASE_CLIENT_EMAIL,
    scope: scope,
    aud: 'https://oauth2.googleapis.com/token',
    exp: expiry,
    iat: now,
  };

  // Import crypto for signing
  const encoder = new TextEncoder();
  const headerEncoded = btoa(JSON.stringify(header));
  const payloadEncoded = btoa(JSON.stringify(payload));

  // Note: Di Deno runtime, kita perlu approach berbeda untuk signing
  // Untuk sekarang, kita gunakan HTTP request ke Google token endpoint dengan JWT assertion

  // Import jose library untuk JWT
  const { SignJWT } = await import('https://deno.land/x/jose@v4.14.4/index.ts');

  const jwt = await new SignJWT({ ...payload })
    .setProtectedHeader({ alg: 'RS256' })
    .setIssuedAt(now)
    .setExpirationTime(expiry)
    .sign(FIREBASE_PRIVATE_KEY);

  // Exchange JWT for access token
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
export async function sendFCMNotification(message: FCMMessage): Promise<boolean> {
  try {
    console.log('📤 Sending FCM notification to token:', message.token.substring(0, 20) + '...');

    // Get access token
    const accessToken = await getAccessToken();

    // Construct FCM v1 API message
    const fcmMessage = {
      message: {
        token: message.token,
        notification: {
          title: message.notification.title,
          body: message.notification.body,
        },
        data: message.data || {},
        android: message.android || {
          priority: 'high',
          notification: {
            channel_id: 'cbt_exam_channel',
            sound: 'default',
          },
        },
      },
    };

    // Send to FCM API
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

    const responseData = await response.json();
    console.log('✅ FCM notification sent successfully:', responseData);

    return true;
  } catch (error) {
    console.error('❌ Error sending FCM notification:', error);
    return false;
  }
}

/**
 * Kirim FCM notification ke multiple devices (batch)
 */
export async function sendFCMBatchNotifications(
  tokens: string[],
  title: string,
  body: string,
  data?: FCMMessageData
): Promise<{ success: number; failed: number }> {
  let success = 0;
  let failed = 0;

  for (const token of tokens) {
    const result = await sendFCMNotification({
      token,
      notification: { title, body },
      data,
      android: {
        priority: 'high',
        notification: {
          channelId: 'cbt_exam_channel',
          sound: 'default',
        },
      },
    });

    if (result) {
      success++;
    } else {
      failed++;
    }
  }

  return { success, failed };
}
