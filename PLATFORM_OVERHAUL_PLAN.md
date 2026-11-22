# ZealChat Platform Overhaul - Research & Implementation Plan

**Date:** September 11, 2026  
**Status:** Research Phase Complete - Awaiting Implementation Approval

---

## 🎯 Overview of Changes

This document analyzes the current system and provides a detailed plan for implementing 5 major architectural changes to the ZealChat platform:

1. **Storage Migration**: Cloudflare R2 → Firebase Storage
2. **Authentication Upgrade**: Phone number primary, email/password secondary
3. **FCM Notifications**: Background notifications for entire platform
4. **FCM Call Notifications**: Background call notifications + minimize support
5. **Voice Notes**: Record and send voice messages in chat

---

## 📊 Current System Analysis

### 1. Current Storage System (Cloudflare R2)

**Files Involved:**
- `lib/core/config/r2_config.dart` - Configuration
- `lib/core/services/r2_storage_service.dart` - Upload/download service (AWS Signature V4)

**Current Usage:**
```
├─ Profile avatars (avatars/)
├─ Merchant logos (merchants/logos/)
├─ Merchant banners (merchants/banners/)
├─ Product images (products/)
├─ Status images/videos (products/status/{userId}/)
└─ Chat media (documents/chat/{userId}/)
```

**Services Using R2:**
- `lib/features/profile/services/profile_service.dart` - Profile pictures
- `lib/features/merchants/services/merchant_service.dart` - Business logos/banners
- `lib/features/status/services/status_service.dart` - Status images/videos
- `lib/features/chats/screens/chat_screens.dart` - Chat media (images, videos, files)

**Technical Details:**
- Uses AWS S3-compatible API with Signature V4
- Public URL: `https://pub-576d9850d57f427f8df58d861021dac1.r2.dev`
- Retry logic: 2 attempts with exponential backoff
- Supports: Images, videos, PDFs, and generic files

---

### 2. Current Authentication System

**Files Involved:**
- `lib/features/authentication/services/auth_service.dart`
- `lib/features/authentication/screens/register_screen.dart`
- `lib/features/authentication/screens/login_screen.dart`

**Current Method:**
- **Primary**: Email + Password only
- Firebase Auth: `createUserWithEmailAndPassword()` / `signInWithEmailAndPassword()`
- Creates 2 Firestore documents:
  - `users/{uid}` - Auth metadata (email, username, role, is_suspended)
  - `profiles/{uid}` - Profile data (full_name, avatar_url, bio, phone_number)

**Registration Fields:**
- Full Name
- Username (unique)
- Email
- Password
- Confirm Password

**User Model:**
```dart
{
  uid: string,
  email: string,
  username: string,
  full_name: string,
  role: 'customer' | 'merchant' | 'admin',
  is_suspended: bool,
  account_verified: bool,
  created_at: Timestamp,
}
```

**Profile Model:**
```dart
{
  id: string (matches uid),
  username: string,
  full_name: string,
  avatar_url: string?,
  bio: string?,
  phone_number: string?, // Currently optional, not used for auth
  is_merchant: bool,
  last_seen_at: Timestamp,
  is_online: bool,
}
```

---

### 3. Current Notification System

**Files Involved:**
- `lib/features/notifications/services/local_push_notification_service.dart`
- `lib/features/notifications/services/notification_stream_watcher.dart`

**Current Architecture:**
```
Firestore Collection: notifications
    ↓ (Stream Listener)
NotificationStreamWatcher (foreground only)
    ↓
LocalPushNotificationService
    ↓
flutter_local_notifications (OS notification)
    + just_audio (in-app sound)
```

**Current Channels:**
- `zealchat_orders` - Orders & Payments
- `zealchat_messages` - Messages
- `zealchat_reviews` - Reviews
- `zealchat_general` - General

**Current Limitation:**
- ❌ **App must be open** (foreground or background process alive)
- ❌ **Does NOT work if app terminated**
- ❌ **Uses Firestore stream listener** (requires app process)

**How it works now:**
1. Admin/system creates notification doc in Firestore
2. `NotificationStreamWatcher` listens to collection (user-specific query)
3. When new doc detected → trigger local notification
4. **Problem**: No Firestore listener when app closed

---

### 4. Current Call Notification System

**Files Involved:**
- `lib/features/calls/services/call_ringtone_service.dart`
- `lib/app/main_screen.dart` (IncomingCallDialog listener)

**Current Architecture:**
```
Firestore Collection: calls
    ↓ (Stream Listener)
MainScreen.incomingCallsProvider
    ↓
IncomingCallDialog (full-screen dialog)
    +
CallRingtoneService (high-priority notification + vibration)
```

**Current Call Flow:**
1. Caller creates call doc in Firestore with status=RINGING
2. Receiver's app watches `calls WHERE receiver_id==X AND status==ringing`
3. When new call detected → show incoming call dialog + ringtone
4. **Problem**: Receiver app must be open/backgrounded

**Current Limitation:**
- ❌ **Receiver must have app open or recently backgrounded**
- ❌ **If app force-closed, no incoming call notification**
- ❌ **Minimizing call works, but only if ActiveCallScreen already open**

**Minimized Call Feature:**
- Uses `MinimizedCallOverlay` widget
- Floats on top of other screens
- Shows minimal info + end call button
- **Already working** when app is open

---

### 5. Current Chat System

**Files Involved:**
- `lib/features/chats/screens/chat_screens.dart`
- `lib/features/chats/models/chat_models.dart`

**Current Message Types:**
- ✅ Text messages
- ✅ Images (with R2 upload)
- ✅ Videos (with R2 upload, placeholder player)
- ✅ Files (with R2 upload, placeholder downloader)
- ❌ **Voice notes NOT implemented**

**Message Model:**
```dart
{
  id: string,
  conversation_id: string,
  sender_id: string,
  content: string, // Text or media URL
  type: 'text' | 'image' | 'video' | 'file',
  is_read: bool,
  created_at: Timestamp,
}
```

**Current Audio Support:**
- `just_audio` package installed (used for notification sounds)
- No recording capability

---

## 🔧 Implementation Plan

### CHANGE 1: Migrate from Cloudflare R2 to Firebase Storage

#### Why This Change?
- User has Blaze plan (pay-as-you-go, no hard limits)
- Simpler API (no AWS Signature V4 complexity)
- Better integration with Firebase ecosystem
- Easier debugging and monitoring in Firebase Console

#### Impact Analysis

**Files to Modify:**
1. ✏️ `lib/core/services/r2_storage_service.dart` → **REPLACE** with `firebase_storage_service.dart`
2. ✏️ `lib/core/config/r2_config.dart` → **DELETE** (no longer needed)
3. ✏️ `lib/features/profile/services/profile_service.dart` - Change imports
4. ✏️ `lib/features/merchants/services/merchant_service.dart` - Change imports
5. ✏️ `lib/features/status/services/status_service.dart` - Change imports
6. ✏️ `lib/features/chats/screens/chat_screens.dart` - Change imports
7. ✏️ `lib/core/config/firebase_config.dart` - Remove R2 initialization

**Storage Structure in Firebase Storage:**
```
gs://zealchat.appspot.com/
├── avatars/{userId}.{ext}
├── merchants/
│   ├── logos/{merchantId}.{ext}
│   └── banners/{merchantId}.{ext}
├── products/
│   ├── {merchantId}/{filename}
│   └── status/{userId}/{filename}
└── chat/{userId}/{timestamp}_{filename}
```

**API Comparison:**

| Operation | R2 (Current) | Firebase Storage (New) |
|-----------|-------------|----------------------|
| Upload | `R2StorageService.uploadBytes()` + AWS Signature | `storageRef.putFile()` or `storageRef.putData()` |
| Download | `R2StorageService.downloadFile()` + AWS Signature | `storageRef.getDownloadURL()` |
| Delete | `R2StorageService.deleteFile()` + AWS Signature | `storageRef.delete()` |
| Get URL | `R2Config.getFileUrl()` (public dev URL) | `ref.getDownloadURL()` (signed, time-limited) |

**New Service Implementation:**
```dart
// lib/core/services/firebase_storage_service.dart
import 'package:firebase_storage/firebase_storage.dart';

class FirebaseStorageService {
  static final _storage = FirebaseStorage.instance;

  /// Upload file from bytes
  static Future<String> uploadBytes({
    required Uint8List bytes,
    required String remoteFilePath,
    String? contentType,
  }) async {
    final ref = _storage.ref().child(remoteFilePath);
    
    final metadata = SettableMetadata(
      contentType: contentType,
      cacheControl: 'max-age=31536000', // 1 year cache
    );
    
    await ref.putData(bytes, metadata);
    return await ref.getDownloadURL();
  }

  /// Upload file from path
  static Future<String> uploadFile({
    required String filePath,
    required String remoteFilePath,
  }) async {
    final file = File(filePath);
    final ref = _storage.ref().child(remoteFilePath);
    
    await ref.putFile(file);
    return await ref.getDownloadURL();
  }

  /// Delete file
  static Future<void> deleteFile(String remoteFilePath) async {
    final ref = _storage.ref().child(remoteFilePath);
    await ref.delete();
  }

  /// Get download URL
  static Future<String> getFileUrl(String remoteFilePath) async {
    final ref = _storage.ref().child(remoteFilePath);
    return await ref.getDownloadURL();
  }
}
```

**Migration Strategy:**
1. ✅ Create `FirebaseStorageService` (simpler than R2)
2. ✅ Update all services to use new service (find/replace imports)
3. ✅ Test each upload type (avatar, logo, banner, product, status, chat)
4. ✅ Keep R2 files accessible temporarily (in case of rollback)
5. ✅ Remove R2 config and service files

**Risks:**
- 🟡 Firebase Storage URLs are signed (time-limited by default) - may need to configure long-lived tokens
- 🟡 Existing R2 URLs in Firestore documents will break - may need data migration
- 🟢 Firebase Storage has generous free tier (5GB storage, 1GB/day download)

**Firebase Storage Security Rules:**
```javascript
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    // Allow authenticated users to upload their own content
    match /avatars/{userId}.{ext} {
      allow write: if request.auth != null && request.auth.uid == userId;
      allow read: if true; // Public read
    }
    
    match /merchants/logos/{merchantId}.{ext} {
      allow write: if request.auth != null && request.auth.uid == merchantId;
      allow read: if true;
    }
    
    match /merchants/banners/{merchantId}.{ext} {
      allow write: if request.auth != null && request.auth.uid == merchantId;
      allow read: if true;
    }
    
    match /products/{merchantId}/{filename} {
      allow write: if request.auth != null && request.auth.uid == merchantId;
      allow read: if true;
    }
    
    match /chat/{userId}/{filename} {
      allow write: if request.auth != null && request.auth.uid == userId;
      allow read: if request.auth != null; // Only authenticated users
    }
  }
}
```

---

### CHANGE 2: Phone Number Authentication (Primary) + Email (Secondary)

#### Why This Change?
- Phone numbers are more reliable for identity verification
- Easier for users (no password to remember)
- Better for SMS-based features (OTP, 2FA)
- Common in African markets (mobile-first)

#### Impact Analysis

**Files to Modify:**
1. ✏️ `lib/features/authentication/services/auth_service.dart` - Add phone auth methods
2. ✏️ `lib/features/authentication/screens/register_screen.dart` - Add phone input + OTP
3. ✏️ `lib/features/authentication/screens/login_screen.dart` - Add phone login option
4. ✏️ `lib/features/authentication/models/user_profile.dart` - Update models
5. ✏️ `pubspec.yaml` - Add `firebase_auth` (already installed), possibly `pin_code_fields` for OTP UI

**New Registration Flow:**

```
User Opens App
    ↓
Register Screen
    ├─ Option 1: Phone Number (PRIMARY)
    │   ├─ Enter phone (+234...)
    │   ├─ Click "Send OTP"
    │   ├─ Firebase sends SMS
    │   ├─ Enter 6-digit OTP
    │   ├─ Verify OTP
    │   ├─ Enter: Full Name, Username
    │   └─ Account created
    │
    └─ Option 2: Email (SECONDARY)
        ├─ Enter: Email, Password
        ├─ Enter: Full Name, Username
        └─ Account created
```

**New Login Flow:**

```
User Opens App
    ↓
Login Screen
    ├─ Option 1: Phone Number (PRIMARY)
    │   ├─ Enter phone
    │   ├─ Send OTP
    │   ├─ Enter OTP
    │   └─ Logged in
    │
    └─ Option 2: Email (SECONDARY)
        ├─ Enter: Email, Password
        └─ Logged in
```

**Firebase Auth Methods:**
```dart
// Phone Auth
Future<void> verifyPhoneNumber({
  required String phoneNumber,
  required Function(String verificationId) codeSent,
  required Function(PhoneAuthCredential) verificationCompleted,
  required Function(FirebaseAuthException) verificationFailed,
}) async {
  await _firebaseAuth.verifyPhoneNumber(
    phoneNumber: phoneNumber,
    verificationCompleted: verificationCompleted,
    verificationFailed: verificationFailed,
    codeSent: (String verificationId, int? resendToken) {
      codeSent(verificationId);
    },
    codeAutoRetrievalTimeout: (String verificationId) {},
  );
}

Future<UserCredential> signInWithPhoneCredential({
  required String verificationId,
  required String smsCode,
}) async {
  final credential = PhoneAuthProvider.credential(
    verificationId: verificationId,
    smsCode: smsCode,
  );
  return await _firebaseAuth.signInWithCredential(credential);
}
```

**Updated User Model:**
```dart
{
  uid: string,
  phone_number: string?, // Primary auth method
  email: string?, // Secondary auth method
  username: string, // Unique
  full_name: string,
  role: 'customer' | 'merchant' | 'admin',
  is_suspended: bool,
  account_verified: bool, // Phone verified or email verified
  phone_verified: bool, // New field
  email_verified: bool, // New field
  created_at: Timestamp,
}
```

**UI Components Needed:**
1. Phone input field with country code picker
2. OTP input (6-digit PIN)
3. Tab switcher: "Phone" / "Email"

**Required Package:**
```yaml
dependencies:
  pin_code_fields: ^8.0.1 # For OTP input UI
  # OR
  pinput: ^5.0.0 # Alternative, more customizable
```

**Security Considerations:**
- Firebase handles SMS sending (no external SMS gateway needed)
- Phone numbers stored in both Firebase Auth and Firestore
- Rate limiting: Firebase limits OTP requests (prevent spam)
- Verification: Must verify phone before allowing sensitive operations

**Migration Strategy:**
1. ✅ Add phone_number field to existing users (nullable)
2. ✅ Create new registration flow with phone option
3. ✅ Update login screen to support both methods
4. ✅ Encourage existing users to add phone number
5. ✅ Eventually deprecate email-only accounts (optional)

---

### CHANGE 3: Firebase Cloud Messaging (FCM) - Background Notifications

#### Why This Change?
- **Works when app is terminated** (not just backgrounded)
- Push notifications from Firebase Console or backend
- Better user experience (no need to keep app open)
- Industry standard for mobile push notifications

#### Current Problem Recap

```
Current System (Firestore Stream):
    App Open → Listener Active → Notifications Work ✅
    App Closed → Listener Dead → Notifications Fail ❌

New System (FCM):
    App Open → FCM works ✅
    App Closed → FCM works ✅
    App Uninstalled → No notifications (expected)
```

#### Impact Analysis

**Files to Add:**
1. ➕ `lib/core/services/fcm_service.dart` - FCM initialization & token management
2. ➕ `android/app/src/main/AndroidManifest.xml` - FCM permissions & intent filters
3. ➕ `android/app/google-services.json` - Firebase config (already exists)

**Files to Modify:**
1. ✏️ `pubspec.yaml` - Add `firebase_messaging`
2. ✏️ `lib/core/config/firebase_config.dart` - Initialize FCM
3. ✏️ `lib/features/notifications/services/notification_stream_watcher.dart` - Integrate FCM
4. ✏️ `lib/app/main_screen.dart` - Handle FCM message tap

**Architecture Change:**

**OLD (Firestore Stream - Foreground Only):**
```
Backend Creates Notification Doc
    ↓
Firestore Collection
    ↓ (Stream Listener - App Must Be Open)
NotificationStreamWatcher
    ↓
LocalPushNotificationService
    ↓
User sees notification
```

**NEW (FCM - Background + Foreground):**
```
Backend Sends FCM Message
    ↓
Firebase Cloud Messaging (FCM Server)
    ↓
Device receives push (even if app closed)
    ↓
   ┌─────────────┬─────────────┐
   │             │             │
App Open     App Closed   App Terminated
   │             │             │
onMessage    onBackgroundMessage  onBackgroundMessage
   │             │             │
   └─────────────┴─────────────┘
                 ↓
         Show notification
                 ↓
         User taps notification
                 ↓
         App opens to relevant screen
```

#### Implementation Steps

**1. Add Dependencies:**
```yaml
dependencies:
  firebase_messaging: ^15.1.3 # Latest
```

**2. Create FCM Service:**
```dart
// lib/core/services/fcm_service.dart
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Background message handler (top-level function required)
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  print('📬 Background message: ${message.messageId}');
  // Show notification using flutter_local_notifications
  await _showNotification(message);
}

class FCMService {
  static final FCMService _instance = FCMService._internal();
  factory FCMService() => _instance;
  FCMService._internal();

  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  String? _fcmToken;

  /// Initialize FCM
  Future<void> initialize() async {
    // Request permission (iOS only, Android granted by default)
    NotificationSettings settings = await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      print('✅ FCM permission granted');
      
      // Get FCM token
      _fcmToken = await _fcm.getToken();
      print('📱 FCM Token: $_fcmToken');
      
      // Save token to Firestore (associate with user)
      await _saveTokenToFirestore(_fcmToken!);
      
      // Listen for token refresh
      _fcm.onTokenRefresh.listen(_saveTokenToFirestore);
      
      // Setup message handlers
      FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
      FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageTap);
      FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
      
      // Check if app opened from terminated state via notification
      RemoteMessage? initialMessage = await _fcm.getInitialMessage();
      if (initialMessage != null) {
        _handleMessageTap(initialMessage);
      }
    } else {
      print('❌ FCM permission denied');
    }
  }

  /// Handle foreground message (app open)
  void _handleForegroundMessage(RemoteMessage message) {
    print('📬 Foreground message: ${message.notification?.title}');
    _showNotification(message);
  }

  /// Handle notification tap (app opened from background/terminated)
  void _handleMessageTap(RemoteMessage message) {
    print('👆 Notification tapped: ${message.data}');
    // Navigate to relevant screen based on message.data
    final notificationType = message.data['type'];
    switch (notificationType) {
      case 'message':
        // Navigate to chat screen
        break;
      case 'order':
        // Navigate to order screen
        break;
      case 'call':
        // Navigate to incoming call screen
        break;
    }
  }

  /// Show local notification
  static Future<void> _showNotification(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;

    final androidDetails = AndroidNotificationDetails(
      'zealchat_fcm',
      'FCM Notifications',
      importance: Importance.high,
      priority: Priority.high,
    );

    final details = NotificationDetails(android: androidDetails);

    await FlutterLocalNotificationsPlugin().show(
      message.hashCode,
      notification.title,
      notification.body,
      details,
      payload: jsonEncode(message.data),
    );
  }

  /// Save FCM token to Firestore
  Future<void> _saveTokenToFirestore(String token) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .update({'fcm_token': token, 'fcm_updated_at': FieldValue.serverTimestamp()});
  }
}
```

**3. Update Firebase Config:**
```dart
// lib/core/config/firebase_config.dart
import '../services/fcm_service.dart';

class FirebaseConfig {
  static Future<void> initialize() async {
    await Firebase.initializeApp(...);
    
    // Initialize FCM
    await FCMService().initialize();
  }
}
```

**4. Update AndroidManifest.xml:**
```xml
<!-- android/app/src/main/AndroidManifest.xml -->
<manifest>
  <application>
    <!-- FCM Default Channel -->
    <meta-data
        android:name="com.google.firebase.messaging.default_notification_channel_id"
        android:value="zealchat_fcm" />
    
    <!-- FCM Icon -->
    <meta-data
        android:name="com.google.firebase.messaging.default_notification_icon"
        android:resource="@mipmap/ic_launcher" />
  </application>
</manifest>
```

**5. Send FCM from Backend:**

**Option A: Firebase Admin SDK (Node.js/Python/Java)**
```javascript
// Node.js example
const admin = require('firebase-admin');

async function sendNotification(userId, title, body, data) {
  // Get user's FCM token from Firestore
  const userDoc = await admin.firestore().collection('users').doc(userId).get();
  const fcmToken = userDoc.data().fcm_token;

  const message = {
    notification: {
      title: title,
      body: body,
    },
    data: data, // Custom payload
    token: fcmToken,
  };

  await admin.messaging().send(message);
}

// Example: New message notification
await sendNotification(
  receiverId,
  'New message from John',
  'Hey, how are you?',
  { type: 'message', conversation_id: 'conv_123' }
);
```

**Option B: Firebase Console (Manual Testing)**
- Go to Firebase Console → Cloud Messaging
- Click "Send test message"
- Enter FCM token (from app logs)
- Enter title, body, data

**6. Notification Types:**

| Type | Title | Body | Data |
|------|-------|------|------|
| Message | "New message from {name}" | Message content | `{type: 'message', conversation_id: '...'}` |
| Order | "Order Update" | Status change | `{type: 'order', order_id: '...'}` |
| Call | "Incoming call from {name}" | "Tap to answer" | `{type: 'call', call_id: '...'}` |
| Review | "New review" | Rating & comment | `{type: 'review', review_id: '...'}` |

**Migration Strategy:**
1. ✅ Keep Firestore stream notifications (backward compatible)
2. ✅ Add FCM alongside existing system
3. ✅ Test FCM notifications (foreground, background, terminated)
4. ✅ Gradually migrate notification creation to use FCM
5. ✅ Eventually remove Firestore stream (optional)

**Testing Checklist:**
- [ ] Foreground: App open, notification shows
- [ ] Background: App minimized, notification shows
- [ ] Terminated: App force-closed, notification shows
- [ ] Tap notification: App opens to correct screen
- [ ] Multiple users: Each gets correct notifications
- [ ] Token refresh: Works after reinstall/update

---

### CHANGE 4: FCM for Call Notifications + Minimize Support

#### Why This Change?
- Users can receive calls even if app is terminated
- Call experience continues even if user switches apps
- Industry standard (WhatsApp, Telegram behavior)

#### Current Problem Recap

```
Current Call System:
    Caller creates call doc in Firestore
    ↓ (Firestore stream listener)
    Receiver's app detects new call (IF APP OPEN)
    ↓
    Show IncomingCallDialog + Ringtone

Problem:
    - If receiver's app is closed → No notification ❌
    - If receiver switches apps during call → Call ends ❌
```

#### New Architecture

```
Caller initiates call
    ↓
Backend creates call doc + sends FCM
    ↓ (FCM push)
Receiver's device (even if app closed)
    ↓
Show full-screen incoming call notification
    ↓
User taps "Accept"
    ↓
App opens to ActiveCallScreen
    ↓
User can minimize call
    ↓
Call continues in background (LiveKit handles media)
```

#### Implementation Steps

**1. Modify Call Creation:**
```dart
// lib/features/calls/services/call_service.dart
Future<Call> createCall({
  required String callerId,
  required String callerName,
  required String receiverId,
  ...
}) async {
  // Create call doc (existing logic)
  final call = await _createCallDocument(...);

  // NEW: Send FCM to receiver
  await _sendCallNotification(
    receiverId: receiverId,
    callerName: callerName,
    callId: call.id,
  );

  return call;
}

Future<void> _sendCallNotification({
  required String receiverId,
  required String callerName,
  required String callId,
}) async {
  // Get receiver's FCM token
  final receiverDoc = await FirebaseFirestore.instance
      .collection('users')
      .doc(receiverId)
      .get();
  
  final fcmToken = receiverDoc.data()?['fcm_token'];
  if (fcmToken == null) return;

  // Send FCM via backend endpoint or Firebase Admin SDK
  await _fcmService.sendMessage(
    token: fcmToken,
    notification: RemoteNotification(
      title: 'Incoming call',
      body: '$callerName is calling...',
    ),
    data: {
      'type': 'call',
      'call_id': callId,
      'caller_name': callerName,
      'action': 'incoming',
    },
    android: AndroidConfig(
      priority: AndroidMessagePriority.high,
      notification: AndroidNotification(
        channelId: 'zealchat_calls',
        sound: 'default',
        importance: AndroidNotificationImportance.max,
        defaultSound: true,
        defaultVibrateTimings: false,
        vibrateTimingsMillis: [0, 1000, 500, 1000, 500, 1000],
      ),
    ),
  );
}
```

**2. Handle Incoming Call FCM:**
```dart
// lib/core/services/fcm_service.dart
void _handleMessageTap(RemoteMessage message) {
  final type = message.data['type'];
  
  if (type == 'call') {
    final callId = message.data['call_id'];
    final action = message.data['action'];
    
    if (action == 'incoming') {
      // Navigate to incoming call screen
      navigatorKey.currentState?.pushNamed('/call/incoming/$callId');
    }
  }
}
```

**3. Full-Screen Call Notification (Android 12+):**
```xml
<!-- android/app/src/main/AndroidManifest.xml -->
<manifest>
  <!-- Permission for full-screen intent (incoming call) -->
  <uses-permission android:name="android.permission.USE_FULL_SCREEN_INTENT"/>
  <uses-permission android:name="android.permission.WAKE_LOCK"/>
  
  <application>
    <!-- Activity for incoming call (full-screen) -->
    <activity
        android:name=".IncomingCallActivity"
        android:showWhenLocked="true"
        android:turnScreenOn="true"
        android:excludeFromRecents="true"
        android:exported="false" />
  </application>
</manifest>
```

**4. Background Call Continuation:**

**Problem:** ActiveCallScreen uses LiveKit WebRTC, which continues in background

**Solution:** Use Android Foreground Service

```dart
// lib/features/calls/services/call_foreground_service.dart
import 'package:flutter_foreground_task/flutter_foreground_task.dart';

class CallForegroundService {
  static Future<void> startService({
    required String callId,
    required String participantName,
  }) async {
    await FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'zealchat_call_service',
        channelName: 'Ongoing Call',
        channelDescription: 'Shows when you are in a call',
        channelImportance: NotificationChannelImportance.LOW,
        priority: NotificationPriority.LOW,
        iconData: const NotificationIconData(
          resType: ResourceType.mipmap,
          resPrefix: ResourcePrefix.ic,
          name: 'launcher',
        ),
      ),
      iosNotificationOptions: const IOSNotificationOptions(),
      foregroundTaskOptions: const ForegroundTaskOptions(
        interval: 5000,
        autoRunOnBoot: false,
        allowWakeLock: false,
        allowWifiLock: false,
      ),
    );

    await FlutterForegroundTask.startService(
      notificationTitle: 'In call with $participantName',
      notificationText: 'Tap to return to call',
      callback: callForegroundTaskCallback,
    );
  }

  static Future<void> stopService() async {
    await FlutterForegroundTask.stopService();
  }
}

@pragma('vm:entry-point')
void callForegroundTaskCallback() {
  // Keep service alive, update notification periodically
  FlutterForegroundTask.setTaskHandler((timestamp) async {
    // Check if call is still active
    final callStateManager = CallStateManager();
    if (!callStateManager.isInCall) {
      await FlutterForegroundTask.stopService();
    }
    return true;
  });
}
```

**5. Update ActiveCallScreen:**
```dart
// lib/features/calls/screens/active_call_screen.dart
@override
void initState() {
  super.initState();
  
  // Start foreground service
  CallForegroundService.startService(
    callId: widget.callId,
    participantName: _participantName,
  );
}

@override
void dispose() {
  // Stop foreground service
  CallForegroundService.stopService();
  super.dispose();
}
```

**Required Package:**
```yaml
dependencies:
  flutter_foreground_task: ^8.14.0
```

**6. Minimize Call (Already Partially Working):**

Current `MinimizedCallOverlay` shows on top of other screens within the app. We need to ensure it persists across app backgrounding.

**Solution:** The foreground service notification serves as the "minimized call" when app is in background. When user taps notification, app reopens to ActiveCallScreen.

**Flow:**
```
User in ActiveCallScreen
    ↓
User minimizes call (within app)
    ↓
MinimizedCallOverlay shows (can navigate to other screens)
    ↓
User backgrounds app
    ↓
Foreground service notification shows (Android notification shade)
    ↓
User taps notification
    ↓
App reopens to ActiveCallScreen
```

---

### CHANGE 5: Voice Notes in Chat

#### Why This Change?
- Voice messages are popular in messaging apps (WhatsApp, Telegram)
- Faster than typing for some users
- More personal/expressive than text

#### Current Chat System

```dart
// lib/features/chats/models/chat_models.dart
enum MessageType {
  text,
  image,
  video,
  file,
  // voice NOT implemented
}
```

#### Implementation Steps

**1. Add Dependencies:**
```yaml
dependencies:
  record: ^5.1.2 # Audio recording
  audioplayers: ^6.1.0 # Playback (or use just_audio)
  path_provider: ^2.1.0 # Already installed
```

**2. Update Message Model:**
```dart
// lib/features/chats/models/chat_models.dart
enum MessageType {
  text,
  image,
  video,
  file,
  voice, // NEW
}

class Message {
  final String id;
  final String conversationId;
  final String senderId;
  final String content; // For voice: Firebase Storage URL
  final MessageType type;
  final int? duration; // NEW: Voice note duration in seconds
  final bool isRead;
  final DateTime createdAt;
}
```

**3. Create Voice Recorder Widget:**
```dart
// lib/features/chats/widgets/voice_recorder_widget.dart
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';

class VoiceRecorderWidget extends StatefulWidget {
  final Function(File audioFile, int duration) onRecordComplete;
  
  const VoiceRecorderWidget({required this.onRecordComplete});

  @override
  State<VoiceRecorderWidget> createState() => _VoiceRecorderWidgetState();
}

class _VoiceRecorderWidgetState extends State<VoiceRecorderWidget> {
  final _recorder = AudioRecorder();
  bool _isRecording = false;
  int _recordDuration = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _checkPermission();
  }

  Future<void> _checkPermission() async {
    final hasPermission = await _recorder.hasPermission();
    if (!hasPermission) {
      // Show permission dialog
    }
  }

  Future<void> _startRecording() async {
    try {
      final tempDir = await getTemporaryDirectory();
      final filePath = '${tempDir.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
      
      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          bitRate: 128000,
          sampleRate: 44100,
        ),
        path: filePath,
      );

      setState(() {
        _isRecording = true;
        _recordDuration = 0;
      });

      // Start duration timer
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        setState(() => _recordDuration++);
      });
    } catch (e) {
      print('Error starting recording: $e');
    }
  }

  Future<void> _stopRecording() async {
    try {
      final path = await _recorder.stop();
      _timer?.cancel();

      if (path != null) {
        final file = File(path);
        widget.onRecordComplete(file, _recordDuration);
      }

      setState(() {
        _isRecording = false;
        _recordDuration = 0;
      });
    } catch (e) {
      print('Error stopping recording: $e');
    }
  }

  String _formatDuration(int seconds) {
    final minutes = seconds ~/ 60;
    final secs = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _isRecording ? 'Recording...' : 'Hold to record',
            style: const TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 8),
          Text(
            _formatDuration(_recordDuration),
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (_isRecording)
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  iconSize: 48,
                  onPressed: () async {
                    await _recorder.stop();
                    _timer?.cancel();
                    setState(() {
                      _isRecording = false;
                      _recordDuration = 0;
                    });
                    Navigator.pop(context);
                  },
                ),
              const SizedBox(width: 24),
              GestureDetector(
                onLongPress: _startRecording,
                onLongPressEnd: (_) => _stopRecording(),
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: _isRecording ? Colors.red : Colors.blue,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _isRecording ? Icons.stop : Icons.mic,
                    color: Colors.white,
                    size: 40,
                  ),
                ),
              ),
              const SizedBox(width: 24),
              if (_isRecording)
                IconButton(
                  icon: const Icon(Icons.check, color: Colors.green),
                  iconSize: 48,
                  onPressed: _stopRecording,
                ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _recorder.dispose();
    _timer?.cancel();
    super.dispose();
  }
}
```

**4. Voice Note Player Widget:**
```dart
// lib/features/chats/widgets/voice_note_player.dart
import 'package:audioplayers/audioplayers.dart';

class VoiceNotePlayer extends StatefulWidget {
  final String audioUrl;
  final int duration;
  
  const VoiceNotePlayer({
    required this.audioUrl,
    required this.duration,
  });

  @override
  State<VoiceNotePlayer> createState() => _VoiceNotePlayerState();
}

class _VoiceNotePlayerState extends State<VoiceNotePlayer> {
  final _player = AudioPlayer();
  bool _isPlaying = false;
  Duration _currentPosition = Duration.zero;
  Duration _totalDuration = Duration.zero;

  @override
  void initState() {
    super.initState();
    _totalDuration = Duration(seconds: widget.duration);
    
    _player.onPlayerStateChanged.listen((state) {
      setState(() {
        _isPlaying = state == PlayerState.playing;
      });
    });

    _player.onPositionChanged.listen((position) {
      setState(() {
        _currentPosition = position;
      });
    });

    _player.onPlayerComplete.listen((_) {
      setState(() {
        _isPlaying = false;
        _currentPosition = Duration.zero;
      });
    });
  }

  Future<void> _playPause() async {
    if (_isPlaying) {
      await _player.pause();
    } else {
      await _player.play(UrlSource(widget.audioUrl));
    }
  }

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes.remainder(60);
    final seconds = d.inSeconds.remainder(60);
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.blue.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: Icon(_isPlaying ? Icons.pause : Icons.play_arrow),
            onPressed: _playPause,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                LinearProgressIndicator(
                  value: _totalDuration.inSeconds > 0
                      ? _currentPosition.inSeconds / _totalDuration.inSeconds
                      : 0,
                  backgroundColor: Colors.grey[300],
                  valueColor: const AlwaysStoppedAnimation<Color>(Colors.blue),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_formatDuration(_currentPosition)} / ${_formatDuration(_totalDuration)}',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }
}
```

**5. Integrate into Chat Screen:**
```dart
// lib/features/chats/screens/chat_screens.dart
class _Composer extends StatelessWidget {
  // ... existing code

  Future<void> _onVoiceNote() async {
    showModalBottomSheet(
      context: context,
      builder: (context) => VoiceRecorderWidget(
        onRecordComplete: (file, duration) async {
          Navigator.pop(context);
          
          // Upload to Firebase Storage
          final uid = ref.read(currentUserProvider)?.uid;
          if (uid == null) return;

          final fileName = 'voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
          final remoteFilePath = 'chat/$uid/$fileName';
          
          final url = await FirebaseStorageService.uploadFile(
            filePath: file.path,
            remoteFilePath: remoteFilePath,
          );

          // Send message
          await ref.read(chatServiceProvider).sendMessage(
            conversationId: conversationId,
            senderId: uid,
            content: url,
            type: MessageType.voice,
            duration: duration,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          icon: const Icon(Icons.attach_file),
          onPressed: _onAttach,
        ),
        IconButton(
          icon: const Icon(Icons.mic), // NEW
          onPressed: _onVoiceNote,
        ),
        // ... rest of composer
      ],
    );
  }
}
```

**6. Display Voice Note in Message Bubble:**
```dart
// lib/features/chats/screens/chat_screens.dart
class _MessageBubble extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    // ... existing code

    Widget messageContent;
    switch (message.type) {
      case MessageType.text:
        messageContent = Text(message.content);
        break;
      case MessageType.voice:
        messageContent = VoiceNotePlayer(
          audioUrl: message.content,
          duration: message.duration ?? 0,
        );
        break;
      // ... other types
    }

    return Container(
      // ... bubble styling
      child: messageContent,
    );
  }
}
```

**7. Update Chat Service:**
```dart
// lib/features/chats/services/chat_service.dart
Future<void> sendMessage({
  required String conversationId,
  required String senderId,
  required String content,
  required MessageType type,
  int? duration, // NEW
}) async {
  final messageData = {
    'conversation_id': conversationId,
    'sender_id': senderId,
    'content': content,
    'type': type.name,
    'duration': duration, // NEW
    'is_read': false,
    'created_at': FieldValue.serverTimestamp(),
  };

  await _firestore.collection('messages').add(messageData);
}
```

**Android Permissions:**
```xml
<!-- android/app/src/main/AndroidManifest.xml -->
<uses-permission android:name="android.permission.RECORD_AUDIO" />
```

---

## 🚦 Implementation Order & Timeline

### Phase 1: Storage Migration (Estimated: 2-3 days)
**Why First?** Foundation for other features, minimal dependencies

1. Create `FirebaseStorageService`
2. Update profile service
3. Update merchant service
4. Update status service
5. Update chat screens
6. Test all upload types
7. Deploy & verify

**Deliverable:** All new uploads go to Firebase Storage

---

### Phase 2: Phone Authentication (Estimated: 3-4 days)
**Why Second?** Independent of other features, improves user onboarding

1. Add `pin_code_fields` package
2. Create phone input UI
3. Implement OTP verification
4. Update registration screen
5. Update login screen
6. Update user model
7. Test registration & login flows

**Deliverable:** Users can register/login with phone number

---

### Phase 3: FCM Background Notifications (Estimated: 4-5 days)
**Why Third?** Foundation for call notifications

1. Add `firebase_messaging` package
2. Create `FCMService`
3. Update Firebase config
4. Update AndroidManifest
5. Test foreground/background/terminated
6. Integrate with existing notification channels
7. Test notification tap navigation

**Deliverable:** Notifications work when app is closed

---

### Phase 4: FCM Call Notifications (Estimated: 3-4 days)
**Why Fourth?** Depends on FCM setup

1. Add `flutter_foreground_task` package
2. Update call service to send FCM
3. Create `CallForegroundService`
4. Update `ActiveCallScreen` to start service
5. Handle FCM call message
6. Test incoming calls when app closed
7. Test call minimize & background

**Deliverable:** Users receive calls even if app closed, can minimize calls

---

### Phase 5: Voice Notes (Estimated: 2-3 days)
**Why Last?** Independent feature, lowest priority

1. Add `record` and `audioplayers` packages
2. Create `VoiceRecorderWidget`
3. Create `VoiceNotePlayer`
4. Update message model
5. Update chat service
6. Integrate into chat screen
7. Test recording & playback

**Deliverable:** Users can send/receive voice notes in chat

---

## 🔍 Testing Strategy

### Storage Migration Tests
- [ ] Upload profile picture
- [ ] Upload merchant logo
- [ ] Upload merchant banner
- [ ] Upload product image
- [ ] Upload status image/video
- [ ] Upload chat image/video/file
- [ ] Download file
- [ ] Delete file
- [ ] Verify URLs are accessible
- [ ] Test large files (>10MB)

### Phone Auth Tests
- [ ] Register with valid phone
- [ ] Receive OTP SMS
- [ ] Verify OTP (correct code)
- [ ] Verify OTP (wrong code)
- [ ] Login with phone
- [ ] Rate limiting (too many OTP requests)
- [ ] Invalid phone format
- [ ] Register with email (secondary method)
- [ ] Login with email

### FCM Notification Tests
- [ ] Foreground: Notification shows
- [ ] Background: Notification shows
- [ ] Terminated: Notification shows
- [ ] Tap notification: Navigate to correct screen
- [ ] Multiple notifications: All show
- [ ] Token refresh: Works after reinstall
- [ ] iOS vs Android: Both work

### FCM Call Tests
- [ ] Incoming call: App closed, notification shows
- [ ] Incoming call: App open, dialog shows
- [ ] Accept call: App opens to ActiveCallScreen
- [ ] Minimize call: Foreground service starts
- [ ] Background app: Call continues
- [ ] Return to call: Tap notification
- [ ] End call: Service stops

### Voice Note Tests
- [ ] Request microphone permission
- [ ] Start recording
- [ ] Stop recording
- [ ] Cancel recording
- [ ] Send voice note
- [ ] Play voice note
- [ ] Pause playback
- [ ] Seek playback
- [ ] Multiple voice notes
- [ ] Large voice note (>1 minute)

---

## ⚠️ Risks & Mitigation

### Risk 1: Firebase Storage URL Changes
**Problem:** Existing R2 URLs in Firestore will break  
**Mitigation:**
- Add migration script to update URLs
- Or keep R2 accessible temporarily
- Or use URL mapping service

### Risk 2: Phone Auth SMS Costs
**Problem:** Firebase charges for SMS after free tier (10/day)  
**Mitigation:**
- Monitor usage in Firebase Console
- Set budget alerts
- Consider alternative: Email OTP for now

### Risk 3: FCM Token Expiry
**Problem:** Tokens can expire, users won't receive notifications  
**Mitigation:**
- Listen to `onTokenRefresh` event
- Re-save token to Firestore
- Test token refresh flow

### Risk 4: Background Call Interruptions
**Problem:** Android may kill background service to save battery  
**Mitigation:**
- Request battery optimization exemption
- Use high-priority foreground service
- Test on various Android versions

### Risk 5: Voice Note Large Files
**Problem:** Long recordings = large files = slow upload/download  
**Mitigation:**
- Limit recording to 2 minutes
- Compress audio (use low bitrate)
- Show upload progress

---

## 📦 Dependencies to Add

```yaml
dependencies:
  # Firebase Messaging (FCM)
  firebase_messaging: ^15.1.3

  # Phone Auth UI
  pin_code_fields: ^8.0.1

  # Voice Recording
  record: ^5.1.2

  # Audio Playback
  audioplayers: ^6.1.0

  # Background Service (for calls)
  flutter_foreground_task: ^8.14.0
```

**Total New Dependencies:** 5 packages

---

## 🎯 Success Criteria

### Storage Migration Success
- ✅ All new uploads go to Firebase Storage
- ✅ Existing features still work (profile, merchant, status, chat)
- ✅ URLs are accessible from any device
- ✅ No errors in logs

### Phone Auth Success
- ✅ Users can register with phone number
- ✅ OTP SMS received within 30 seconds
- ✅ Users can login with phone number
- ✅ Email auth still works (secondary)
- ✅ No broken existing users

### FCM Notifications Success
- ✅ Notifications work when app is closed
- ✅ Notifications work when app is terminated
- ✅ Tapping notification opens correct screen
- ✅ All notification types working (message, order, review, general)
- ✅ iOS and Android both work

### FCM Calls Success
- ✅ Incoming call notification when app closed
- ✅ Call continues when app backgrounded
- ✅ Foreground service shows in notification shade
- ✅ Minimize/maximize works seamlessly
- ✅ LiveKit audio quality maintained

### Voice Notes Success
- ✅ Users can record voice notes
- ✅ Recording UI is intuitive
- ✅ Voice notes upload to Firebase Storage
- ✅ Voice notes play correctly
- ✅ Playback controls work (play/pause/seek)
- ✅ Voice notes show in message bubbles

---

## 📝 Next Steps

1. **Review this document** - Ensure all changes are understood
2. **Approve implementation plan** - Confirm priorities and timeline
3. **Set up staging environment** - Test changes before production
4. **Begin Phase 1** - Storage migration (lowest risk)
5. **Iterate and test** - Each phase thoroughly tested before next
6. **Deploy incrementally** - Roll out features one by one
7. **Monitor metrics** - Watch for errors, crashes, user feedback

---

**Ready to begin implementation?** Confirm approval and I'll start with Phase 1: Firebase Storage migration.

---

**Document Version:** 1.0  
**Last Updated:** September 11, 2026  
**Author:** AI Development Assistant  
**Status:** ✅ Research Complete, Awaiting Implementation Approval
