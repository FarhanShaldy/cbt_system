# Panduan Lengkap Implementasi Push Notification (FCM) untuk Flutter CBT System

## Daftar Isi
1. [Setup Firebase Console](#1-setup-firebase-console)
2. [Add Aplikasi di Firebase](#2-add-aplikasi-di-firebase)
3. [Implementasi di Flutter](#3-implementasi-di-flutter)
4. [Integrasi dengan Supabase](#4-integrasi-dengan-supabase)
5. [Setup Supabase Edge Functions](#5-setup-supabase-edge-functions)
6. [Error yang Dialami & Solusi](#6-error-yang-dialami--solusi)
7. [Tips & Troubleshooting](#7-tips--troubleshooting)

---

## 1. Setup Firebase Console

### Langkah 1: Buat Firebase Project
1. Buka [Firebase Console](https://console.firebase.google.com/)
2. Klik **"Add project"** atau **"Buat proyek"**
3. Isi nama project: `cbt-system-a426d` (contoh)
4. Pilih/aktifkan Google Analytics
5. Klik **"Create project"**
6. Tunggu beberapa detik hingga project selesai dibuat

### Langkah 2: Buat Service Account (untuk Edge Function)
1. Di Firebase Console, klik icon **Gear/Settings** → **Project settings**
2. Pilih tab **Service accounts**
3. Klik **"Generate new private key"**
4. Simpan file JSON yang didownload
5. **PENTING**: Simpan file ini dengan aman! Jangan commit ke git!

### Langkah 3: Aktifkan Cloud Messaging
1. Di Firebase Console, klik **Build** → **Cloud Messaging**
2. Jika muncul prompt, klik **"Get started"**
3. Firebase FCM otomatis aktif untuk project baru

---

## 2. Add Aplikasi di Firebase

### Langkah 1: Add Android App
1. Di Firebase Console, klik icon **Android** (⊕)
2. Isi data:
   - **Android package name**: `com.example.cbt_system` (sesuai `android/app/build.gradle`)
   - **App nickname** (opsional): `CBT System Android`
   - **Debug signing certificate**: Skip dulu (opsional)
3. Klik **"Register app"**
4. **Download config file**: `google-services.json`
5. Pindahkan `google-services.json` ke:
   ```
   android/app/google-services.json
   ```

### Langkah 2: Konfigurasi Android Project

#### A. Edit `android/build.gradle` (Project level)
```gradle
buildscript {
    repositories {
        google()
        mavenCentral()
    }
    dependencies {
        classpath 'com.android.tools.build:gradle:8.1.0'
        classpath 'com.google.gms:google-services:4.4.0' // Tambah ini
    }
}

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}
```

#### B. Edit `android/app/build.gradle` (App level)
```gradle
plugins {
    id 'com.android.application'
    id 'kotlin-android'
    id 'com.google.gms.google-services' // Tambah ini
}

android {
    // ...
}

dependencies {
    // ...
    implementation platform('com.google.firebase:firebase-bom:32.7.0')
    implementation 'com.google.firebase:firebase-messaging'
    implementation 'com.google.firebase:firebase-core'
}
```

#### C. Edit `android/app/src/main/AndroidManifest.xml`
```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <application
        android:label="cbt_system"
        android:name="${applicationName}"
        android:icon="@mipmap/ic_launcher">

        <!-- Tambah ini -->
        <service
            android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver"
            android:permission="android.permission.RECEIVE_BOOT_COMPLETED"
            android:enabled="true"
            android:exported="true">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED" />
                <action android:name="android.intent.action.QUICKBOOT_POWERON" />
                <action android:name="com.htc.intent.action.QUICKBOOT_POWERON" />
            </intent-filter>
        </service>
    </application>
</manifest>
```

### Langkah 3: Sync Gradle
1. Di Android Studio, klik **"Sync Now"** (yang muncul otomatis)
2. Atau: **File** → **Sync Project with Gradle Files**
3. Tunggu sampai sync selesai

### Langkah 4: Build & Install
1. Di terminal, jalankan:
   ```bash
   flutter clean
   flutter pub get
   flutter build apk
   ```
2. Install ke device/emulator

---

## 3. Implementasi di Flutter

### Langkah 1: Tambah Dependencies

Edit `pubspec.yaml`:
```yaml
dependencies:
  flutter:
    sdk: flutter

  # Tambah packages ini
  firebase_core: ^3.0.0
  firebase_messaging: ^15.0.0
  flutter_local_notifications: ^17.0.0
```

Jalankan:
```bash
flutter pub get
```

### Langkah 2: Buat FCM Service

Buat file `lib/services/fcm_service.dart`:

```dart
import 'dart:ui';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'auth_service.dart';

/// Background message handler (harus top-level function)
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('🔔 FCM: Background message received');
  debugPrint('  Title: ${message.notification?.title}');
  debugPrint('  Body: ${message.notification?.body}');
}

/// Service untuk mengelola Firebase Cloud Messaging (Android Only)
class FCMService {
  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  /// Initialize FCM dan setup listeners
  static Future<void> initialize() async {
    // Skip untuk web platform
    if (kIsWeb) {
      debugPrint('🔔 FCM: Skipped for web platform');
      return;
    }

    debugPrint('🔔 FCM: Initializing...');

    // Initialize local notifications (untuk background/terminated state)
    try {
      await _initializeLocalNotifications();
      debugPrint('✅ FCM: Local notifications initialized');
    } catch (e) {
      debugPrint('⚠️  FCM: Local notifications init error: $e');
    }

    // Request permission untuk Android
    NotificationSettings settings = await FirebaseMessaging.instance.requestPermission();

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      debugPrint('✅ FCM: Permission granted');

      // Get FCM token
      String? token = await FirebaseMessaging.instance.getToken();
      debugPrint('✅ FCM Token: $token');

      // Upload token ke database
      if (token != null) {
        await _uploadTokenToDatabase(token);
      }

      // Setup auth state listener - upload token ketika user login
      Supabase.instance.client.auth.onAuthStateChange.listen((data) {
        final AuthChangeEvent event = data.event;
        if (event == AuthChangeEvent.signedIn) {
          debugPrint('🔐 FCM: User signed in, uploading token...');
          FirebaseMessaging.instance.getToken().then((token) {
            if (token != null) {
              _uploadTokenToDatabase(token);
            }
          });
        }
      });

      // Setup token refresh listener
      FirebaseMessaging.instance.onTokenRefresh.listen((newToken) {
        debugPrint('✅ FCM: Token refreshed: $newToken');
        _uploadTokenToDatabase(newToken);
      });

      // Setup foreground message handler
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        debugPrint('🔔 FCM: Foreground message received');
        _showLocalNotification(message);
      });

      // Setup background message handler
      FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

      // Setup handler ketika app dibuka dari notifikasi
      FirebaseMessaging.instance.getInitialMessage().then((message) {
        if (message != null) {
          debugPrint('🔔 FCM: App opened from terminated state');
        }
      });

      FirebaseMessaging.onMessageOpenedApp.listen((message) {
        debugPrint('🔔 FCM: App opened from background');
      });

      debugPrint('🔔 FCM: Initialization complete');
    } else {
      debugPrint('❌ FCM: Permission denied');
    }
  }

  /// Upload FCM token ke Supabase database
  static Future<void> _uploadTokenToDatabase(String token) async {
    try {
      final currentUser = AuthService.currentUser;

      if (currentUser != null) {
        await Supabase.instance.client
            .from('user_fcm_tokens')
            .upsert({
              'user_id': currentUser.id,
              'fcm_token': token,
              'device_info': 'Flutter App (Android)',
              'updated_at': DateTime.now().toIso8601String(),
            }, onConflict: 'fcm_token');

        debugPrint('✅ FCM: Token uploaded to database for user ${currentUser.id}');
      } else {
        debugPrint('⚠️  FCM: No user logged in, token not uploaded');
      }
    } catch (e) {
      debugPrint('❌ FCM: Error uploading token: $e');
    }
  }

  /// Initialize local notifications
  static Future<void> _initializeLocalNotifications() async {
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings initializationSettings =
        InitializationSettings(android: initializationSettingsAndroid);

    await _localNotifications.initialize(initializationSettings);
  }

  /// Tampilkan local notification
  static Future<void> _showLocalNotification(RemoteMessage message) async {
    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      'cbt_exam_channel',
      'CBT Exam Notifications',
      channelDescription: 'Notifikasi untuk ujian dan pengingat CBT',
      importance: Importance.max,
      priority: Priority.high,
      showWhen: true,
    );

    const NotificationDetails platformChannelSpecifics =
        NotificationDetails(android: androidPlatformChannelSpecifics);

    await _localNotifications.show(
      message.notification?.hashCode ?? 0,
      message.notification?.title ?? 'CBT System',
      message.notification?.body ?? '',
      platformChannelSpecifics,
      payload: message.data.toString(),
    );
  }

  /// Get current FCM token
  static Future<String?> getToken() async {
    if (kIsWeb) return null;
    return await FirebaseMessaging.instance.getToken();
  }
}
```

### Langkah 3: Initialize di main.dart

Edit `lib/main.dart`:

```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  await Firebase.initializeApp();

  // Initialize Supabase
  await Supabase.initialize(
    url: 'YOUR_SUPABASE_URL',
    anonKey: 'YOUR_SUPABASE_ANON_KEY',
  );

  // Initialize FCM
  await FCMService.initialize();

  runApp(const MyApp());
}
```

---

## 4. Integrasi dengan Supabase

### Langkah 1: Buat Tabel user_fcm_tokens

Di Supabase SQL Editor, jalankan:

```sql
-- Tabel untuk menyimpan FCM tokens per user
CREATE TABLE IF NOT EXISTS user_fcm_tokens (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  fcm_token TEXT NOT NULL UNIQUE,
  device_info TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Index untuk performa
CREATE INDEX IF NOT EXISTS idx_user_fcm_tokens_user_id ON user_fcm_tokens(user_id);
CREATE INDEX IF NOT EXISTS idx_user_fcm_tokens_fcm_token ON user_fcm_tokens(fcm_token);

-- RLS Policies
ALTER TABLE user_fcm_tokens ENABLE ROW LEVEL SECURITY;

-- User bisa lihat token mereka sendiri
CREATE POLICY "Users can view own tokens"
ON user_fcm_tokens FOR SELECT
USING (auth.uid() = user_id);

-- User bisa insert token mereka sendiri
CREATE POLICY "Users can insert own tokens"
ON user_fcm_tokens FOR INSERT
WITH CHECK (auth.uid() = user_id);

-- User bisa update token mereka sendiri
CREATE POLICY "Users can update own tokens"
ON user_fcm_tokens FOR UPDATE
USING (auth.uid() = user_id);

-- Service role bisa semua operasi (untuk Edge Functions)
CREATE POLICY "Service role can manage tokens"
ON user_fcm_tokens FOR ALL
USING (auth.role() = 'service_role');
```

### Langkah 2: Buat Service Layer

File `lib/services/edge_function_service.dart`:

```dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

/// Service untuk memanggil Supabase Edge Functions
class EdgeFunctionService {
  static const String _functionUrl =
      'https://YOUR_PROJECT.supabase.co/functions/v1';

  static String _getAuthToken() {
    return Supabase.instance.client.auth.currentSession?.accessToken ?? '';
  }

  /// Panggil Edge Function on-exam-created
  static Future<void> notifyExamCreated(Map<String, dynamic> examData) async {
    try {
      final response = await http.post(
        Uri.parse('$_functionUrl/on-exam-created'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${_getAuthToken()}',
        },
        body: jsonEncode({
          'record': examData,
        }),
      );

      if (response.statusCode == 200) {
        print('📤 Edge Function called successfully');
      } else {
        print('❌ Edge Function error: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error calling Edge Function: $e');
    }
  }
}
```

Edit `lib/services/exam_service.dart`, tambahkan di akhir method `createExam`:

```dart
static Future<Map<String, dynamic>> createExam(Map<String, dynamic> examData) async {
  try {
    final userId = AuthService.currentUser?.id;
    if (userId == null) throw Exception('User not authenticated');

    final examWithCreator = {
      ...examData,
      'created_by': userId,
      'created_at': DateTime.now().toIso8601String(),
      'status': 'Active',
    };

    final response = await _supabase
        .from('exams')
        .insert(examWithCreator)
        .select()
        .single();

    // Kirim notifikasi ke semua siswa setelah exam berhasil dibuat
    debugPrint('📤 Exam created successfully, notifying students...');
    EdgeFunctionService.notifyExamCreated(response);

    return response;
  } catch (e) {
    debugPrint('Error creating exam: $e');
    throw Exception('Gagal membuat ujian baru');
  }
}
```

---

## 5. Setup Supabase Edge Functions

### Langkah 1: Buat Edge Function Directory

```bash
mkdir -p supabase/functions/on-exam-created
```

### Langkah 2: Buat File index.ts

File `supabase/functions/on-exam-created/index.ts`:

```typescript
import { serve } from 'https://deno.land/std@0.168.0/http/server.ts';
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
import { crypto } from 'https://deno.land/std@0.170.0/crypto/mod.ts';

// Firebase Configuration - GANTI dengan nilai dari Firebase Service Account
const FIREBASE_PROJECT_ID = 'your-project-id';
const FIREBASE_CLIENT_EMAIL = 'your-client-email@your-project.iam.gserviceaccount.com';
const FIREBASE_PRIVATE_KEY = `-----BEGIN PRIVATE KEY-----
YOUR_PRIVATE_KEY_HERE
-----END PRIVATE KEY-----`;

// CORS Headers
const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, GET, OPTIONS, PUT, DELETE',
};

// Import Key function untuk Deno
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

// Get OAuth2 Access Token untuk FCM API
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

// Kirim FCM notification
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

    return response.ok;
  } catch (error) {
    console.error('❌ Error sending FCM notification:', error);
    return false;
  }
}

serve(async (req) => {
  // Handle CORS preflight
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  try {
    const bodyText = await req.text();
    if (!bodyText || bodyText.trim() === '') {
      throw new Error('Request body is empty');
    }

    const { record } = JSON.parse(bodyText);

    if (!record) {
      throw new Error('Missing record data');
    }

    const examId = record.id;
    const classId = record.class_id;
    const title = record.title;
    const startTime = record.start_time;

    const supabaseUrl = Deno.env.get('SUPABASE_URL')!;
    const supabaseKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
    const supabase = createClient(supabaseUrl, supabaseKey);

    // Query siswa di kelas
    const { data: students } = await supabase
      .from('students')
      .select('user_id')
      .eq('class_id', classId);

    if (!students || students.length === 0) {
      return new Response(
        JSON.stringify({ message: 'No students to notify' }),
        { status: 200, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      );
    }

    // Ambil FCM tokens
    const userIds = students.map((s) => s.user_id);
    const { data: tokens } = await supabase
      .from('user_fcm_tokens')
      .select('fcm_token')
      .in('user_id', userIds);

    if (!tokens || tokens.length === 0) {
      return new Response(
        JSON.stringify({ message: 'No tokens found' }),
        { status: 200, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      );
    }

    // Kirim notifikasi
    const notificationTitle = 'Ujian Baru Dibuat';
    const notificationBody = `${title} telah dijadwalkan. Mulai: ${new Date(startTime).toLocaleString('id-ID')}`;

    let success = 0;
    let failed = 0;

    for (const { fcm_token } of tokens) {
      const result = await sendFCMNotification(
        fcm_token,
        notificationTitle,
        notificationBody,
        { type: 'exam_created', exam_id: examId, class_id: classId }
      );

      if (result) success++;
      else failed++;
    }

    return new Response(
      JSON.stringify({ message: 'Notifications sent', success, failed }),
      { status: 200, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    );
  } catch (error) {
    console.error('❌ Error:', error);
    return new Response(
      JSON.stringify({ error: error.message }),
      { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    );
  }
});
```

### Langkah 3: Deploy Edge Function

**Via Supabase CLI:**
```bash
supabase functions deploy on-exam-created --project-ref YOUR_PROJECT_REF
```

**Via Supabase Dashboard:**
1. Buka Supabase Dashboard → Edge Functions
2. Klik **"New Function"**
3. Name: `on-exam-created`
4. Paste code dari `index.ts`
5. Klik **"Deploy"**

---

## 6. Error yang Dialami & Solusi

### Error 1: FCM Token Invalid (UNREGISTERED)
**Error Message:**
```
❌ FCM API error: 404 {
  "error": {
    "code": 404,
    "message": "Requested entity was not found.",
    "status": "NOT_FOUND",
    "details": [{
      "@type": "type.googleapis.com/google.firebase.fcm.v1.FcmError",
      "errorCode": "UNREGISTERED"
    }]
  }
}
```

**Penyebab:**
- FCM token di database sudah kadaluarsa/invalid
- Biasanya terjadi setelah aplikasi di-uninstall & install ulang
- Token berubah setiap reinstall

**Solusi:**
- Buka kembali aplikasi di HP
- FCM akan generate token baru
- Token baru akan otomatis di-upload ke database
- Token lama akan di-replace (karena `upsert` dengan `onConflict`)

---

### Error 2: No User Logged In
**Debug Message:**
```
⚠️  FCM: No user logged in, token not uploaded
```

**Penyebab:**
- FCM initialize lebih cepat dari Supabase auth
- Saat FCM mau upload token, auth session belum siap

**Solusi:**
- Tambah auth state listener:
```dart
Supabase.instance.client.auth.onAuthStateChange.listen((data) {
  if (data.event == AuthChangeEvent.signedIn) {
    FirebaseMessaging.instance.getToken().then((token) {
      if (token != null) {
        _uploadTokenToDatabase(token);
      }
    });
  }
});
```

---

### Error 3: Request Body Empty
**Debug Message:**
```
❌ Error parsing request body: Error: Request body is empty
```

**Penyebab:**
- CORS preflight request dari browser web
- Browser kirim OPTIONS request dulu (tanpa body)
- Edge Function tidak handle OPTIONS

**Solusi:**
- Tambah CORS headers di Edge Function:
```typescript
const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, GET, OPTIONS, PUT, DELETE',
};

// Handle OPTIONS
if (req.method === 'OPTIONS') {
  return new Response('ok', { headers: corsHeaders });
}

// Tambah corsHeaders ke semua Response
return new Response(JSON.stringify(data), {
  status: 200,
  headers: { ...corsHeaders, 'Content-Type': 'application/json' }
});
```

---

### Error 4: Failed to Fetch (CORS)
**Debug Message:**
```
❌ Error calling Edge Function: ClientException: Failed to fetch
```

**Penyebab:**
- Browser web memblokir cross-origin request
- Web di `localhost` → Edge Function di `supabase.co`
- Browser butuh CORS headers

**Solusi:**
- Sama seperti Error 3, tambahkan CORS headers
- Pastikan Edge Function return CORS headers di semua response

---

### Error 5: OAuth2 Token Generation Failed
**Debug Message:**
```
❌ OAuth2 request failed: 400 - Invalid JWT
```

**Penyebab:**
- Firebase private key tidak valid/salah
- Format PEM key salah
- Key encoding issue

**Solusi:**
- Download ulang service account key dari Firebase Console
- Pastikan copy SELURUH key termasuk header/footer:
```
-----BEGIN PRIVATE KEY-----
...isi key...
-----END PRIVATE KEY-----
```
- Gunakan `importKey` function yang benar untuk Deno

---

### Error 6: Module Not Found (Deno)
**Debug Message:**
```
❌ Error: Module not found: https://deno.land/x/jose@v4.14.4/node_util.ts
```

**Penyebab:**
- `createPrivateKey` dari `node_util.ts` tidak ada di Deno
- Jose library's node_util hanya untuk Node.js, bukan Deno

**Solusi:**
- Gunakan Deno's native Web Crypto API:
```typescript
async function importKey(key: string): Promise<CryptoKey> {
  // Parse PEM string
  const binaryDer = new Uint8Array([...]);

  return await crypto.subtle.importKey(
    'pkcs8',
    binaryDer.buffer,
    { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' },
    false,
    ['sign']
  );
}
```

---

## 7. Tips & Troubleshooting

### Tip 1: Selalu Cek FCM Token di Database

Jalankan query ini untuk memastikan token tersimpan:
```sql
SELECT * FROM user_fcm_tokens;
```

Kalau kosong, berarti:
- Aplikasi belum dibuka di device
- User belum login
- Ada error saat upload token

---

### Tip 2: Cek Edge Function Logs

Di Supabase Dashboard:
1. **Edge Functions** → **on-exam-created** → **Logs**
2. Lihat logs terbaru
3. Cari error dengan emoji ❌

---

### Tip 3: Test Manual dengan Curl

Test Edge Function tanpa perlu buat ujian:

```bash
curl -X POST "https://YOUR_PROJECT.supabase.co/functions/v1/on-exam-created" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer YOUR_ANON_KEY" \
  -d '{
    "record": {
      "id": "test-123",
      "class_id": "VALID_CLASS_UUID",
      "title": "Test Notification",
      "start_time": "2025-02-01T10:00:00Z"
    }
  }'
```

---

### Tip 4: Debug FCM di Flutter

Tambahkan logging ekstensif:
```dart
// Di FCMService
debugPrint('✅ FCM Token: $token');
debugPrint('✅ FCM: User logged in: ${currentUser?.id}');
debugPrint('✅ FCM: Token uploaded successfully');
```

Lihat logs di:
```bash
flutter logs
```

---

### Tip 5: Handle Token Refresh

FCM token bisa berubah sewaktu-waktu. Pastikan handle refresh:
```dart
FirebaseMessaging.instance.onTokenRefresh.listen((newToken) {
  debugPrint('✅ FCM: Token refreshed');
  _uploadTokenToDatabase(newToken);
});
```

---

### Tip 6: Production Checklist

Sebelum deploy ke production:

- [ ] Firebase private key disimpan dengan aman (jangan commit ke git)
- [ ] Gunakan `verify_jwt: true` di Edge Function
- [ ] Pastikan RLS policies aktif di Supabase
- [ ] Test dengan real device (bukan emulator)
- [ ] Test notification saat app di:
  - [ ] Foreground
  - [ ] Background
  - [ ] Terminated (closed)

---

### Tip 7: Notification Channel (Android 13+)

Untuk Android 13+, perlu request permission di runtime:

```dart
// Di FCMService.initialize()
NotificationSettings settings = await FirebaseMessaging.instance.requestPermission(
  alert: true,
  announcement: false,
  badge: true,
  carPlay: false,
  criticalAlert: false,
  provisional: false,
  sound: true,
);

if (settings.authorizationStatus == AuthorizationStatus.authorized) {
  // Permission granted
}
```

---

### Tip 8: Menangani Timezone di Notifikasi (WIB = UTC+7)

**Masalah:**
Waktu di notifikasi sering muncul **salah (selisih 7 jam)** karena perbedaan timezone:
- Database menyimpan waktu dalam **UTC** (Coordinated Universal Time)
- Indonesia menggunakan **WIB = UTC+7**
- Tanpa konversi, notifikasi akan menampilkan waktu UTC (lebih cepat 7 jam)

**Contoh Masalah:**
- Kamu buat ujian jam **10:00 WIB**
- Disimpan di database sebagai `03:00 UTC` (sudah dikonversi dengan benar)
- Notifikasi menampilkan: **"Mulai: 03:00"** ❌ (seharusnya 10:00)

**Penyebab:**
```typescript
// Di Edge Function - TANPA konversi timezone
const notificationBody = `Mulai: ${new Date(startTime).toLocaleString('id-ID')}`;
// Hasil: 03:00 (tidak ditambah 7 jam) ❌
```

**Solusi:**
Tambah +7 jam di Edge Function sebelum menampilkan waktu:

```typescript
// Di Edge Function - DENGAN konversi timezone
const examDate = new Date(startTime);
examDate.setHours(examDate.getHours() + 7);  // Tambah offset WIB
const notificationBody = `Mulai: ${examDate.toLocaleString('id-ID')}`;
// Hasil: 10:00 (sudah sesuai WIB) ✅
```

**Perhatian:**
- ✅ Solusi ini **AMAN** - hanya mengubah tampilan notifikasi
- ✅ Data di database **TIDAK berubah** - tetap UTC
- ✅ Sistem yang sudah ada **TIDAK terpengaruh**
- ⚠️ Kalau timezone server berubah, perlu sesuaikan offset-nya

**Implementasi Lengkap:**
```typescript
// Di supabase/functions/on-exam-created/index.ts

// Kirim notifikasi ke semua siswa
const notificationTitle = 'Ujian Baru Dibuat';

// Tambah 7 jam untuk timezone Indonesia (WIB = UTC+7)
const examDate = new Date(startTime);
examDate.setHours(examDate.getHours() + 7);
const notificationBody = `${title} telah dijadwalkan. Mulai: ${examDate.toLocaleString('id-ID')}`;

// Lanjut kirim notifikasi...
for (const token of fcmTokens) {
  await sendFCMNotification(
    token,
    notificationTitle,
    notificationBody,
    { type: 'exam_created', exam_id, class_id }
  );
}
```

**Untuk Timezone Lain:**
- **WIB (Indonesia Barat)**: UTC+7 → `hours + 7`
- **WITA (Indonesia Tengah)**: UTC+8 → `hours + 8`
- **WIT (Indonesia Timur)**: UTC+9 → `hours + 9`

---

## Summary

Alur lengkap sistem push notification:

1. **Siswa buka aplikasi** → FCM generate token → Token diupload ke `user_fcm_tokens`
2. **Guru buat ujian** → Exam disimpan di `exams` table
3. **Flutter app** panggil `EdgeFunctionService.notifyExamCreated()`
4. **Edge Function**:
   - Query siswa di kelas
   - Ambil FCM tokens siswa
   - Generate OAuth2 token untuk Firebase
   - Kirim FCM notification ke setiap device
5. **HP siswa** menerima notifikasi 🎉

---

## File Reference

**Flutter:**
- `lib/services/fcm_service.dart` - FCM initialization & token management
- `lib/services/edge_function_service.dart` - HTTP caller untuk Edge Functions
- `lib/services/exam_service.dart` - Trigger notifikasi setelah exam dibuat
- `lib/main.dart` - Initialize Firebase & FCM

**Android:**
- `android/app/google-services.json` - Firebase config
- `android/app/build.gradle` - Firebase dependencies
- `android/app/src/main/AndroidManifest.xml` - Notification service

**Supabase:**
- `user_fcm_tokens` table - Simpan FCM tokens
- `supabase/functions/on-exam-created/index.ts` - Kirim notifikasi

---

## Selamat! 🎉

Sistem push notification sudah siap digunakan. Guru sekarang bisa membuat ujian dan siswa akan menerima notifikasi real-time di device mereka!
