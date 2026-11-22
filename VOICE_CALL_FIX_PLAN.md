# Voice Call System - Complete Fix Implementation Plan

## Current Issues
1. ❌ Calls only work when app is open (foreground)
2. ❌ No incoming call UI when app is closed/background
3. ❌ Hijacks microphone from other apps (WhatsApp)
4. ❌ FCM push notifications not integrated with calls
5. ❌ No full-screen incoming call activity

## Required Implementation

### 1. FCM Call Notifications (HIGH PRIORITY)

#### A. Update FCM Service to Handle Call Notifications
**File: `lib/core/services/fcm_service.dart`**

Add call notification channel:
```dart
// Call notification channel (HIGH priority)
const callChannel = AndroidNotificationChannel(
  'incoming_calls',
  'Incoming Calls',
  description: 'Notifications for incoming voice/video calls',
  importance: Importance.max,
  priority: Priority.high,
  playSound: true,
  enableVibration: true,
  showBadge: true,
);

await _localNotifications
    .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
    ?.createNotificationChannel(callChannel);
```

Handle incoming call messages:
```dart
Future<void> _handleForegroundMessage(RemoteMessage message) async {
  final data = message.data;
  final type = data['type'];
  
  if (type == 'incoming_call') {
    // Show full-screen incoming call activity
    await _showIncomingCallScreen(data);
  } else if (type == 'chat_message') {
    // Show chat notification
    await _showChatNotification(message);
  }
}
```

#### B. Background Message Handler
**File: `lib/main.dart`**

Add top-level background handler:
```dart
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  
  final data = message.data;
  if (data['type'] == 'incoming_call') {
    // Launch full-screen incoming call activity
    await _launchIncomingCallActivity(data);
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  
  // Register background handler
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  
  runApp(MyApp());
}
```

### 2. Full-Screen Incoming Call UI

#### A. Android Native Implementation (CRITICAL)
**Why:** Flutter cannot show full-screen activities when app is killed. Must use Android native code.

**File: `android/app/src/main/kotlin/IncomingCallActivity.kt`**

```kotlin
class IncomingCallActivity : AppCompatActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        
        // Show on lock screen
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        } else {
            window.addFlags(
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON
            )
        }
        
        // Get call data from intent
        val callerName = intent.getStringExtra("callerName") ?: "Unknown"
        val callerId = intent.getStringExtra("callerId") ?: ""
        val callType = intent.getStringExtra("callType") ?: "voice"
        
        setContent {
            IncomingCallScreen(
                callerName = callerName,
                callerId = callerId,
                callType = callType,
                onAccept = { acceptCall() },
                onDecline = { declineCall() }
            )
        }
    }
    
    private fun acceptCall() {
        // Launch main app with call acceptance
        val intent = Intent(this, MainActivity::class.java).apply {
            putExtra("action", "accept_call")
            putExtra("callId", intent.getStringExtra("callId"))
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        startActivity(intent)
        finish()
    }
    
    private fun declineCall() {
        // Send decline to Firestore
        // ...
        finish()
    }
}
```

**File: `android/app/src/main/AndroidManifest.xml`**

Add activity + permissions:
```xml
<manifest>
    <!-- Call permissions -->
    <uses-permission android:name="android.permission.RECORD_AUDIO" />
    <uses-permission android:name="android.permission.CAMERA" />
    <uses-permission android:name="android.permission.USE_FULL_SCREEN_INTENT" />
    <uses-permission android:name="android.permission.VIBRATE" />
    <uses-permission android:name="android.permission.WAKE_LOCK" />
    <uses-permission android:name="android.permission.DISABLE_KEYGUARD" />
    <uses-permission android:name="android.permission.FOREGROUND_SERVICE" />
    <uses-permission android:name="android.permission.FOREGROUND_SERVICE_PHONE_CALL" />
    
    <application>
        <!-- Incoming Call Activity -->
        <activity
            android:name=".IncomingCallActivity"
            android:exported="true"
            android:launchMode="singleTop"
            android:showWhenLocked="true"
            android:turnScreenOn="true"
            android:excludeFromRecents="false" />
    </application>
</manifest>
```

#### B. Flutter Incoming Call Screen
**File: `lib/features/calls/screens/incoming_call_screen.dart`**

```dart
class IncomingCallScreen extends ConsumerStatefulWidget {
  final String callerName;
  final String callerId;
  final String? callerAvatar;
  final String callType; // 'voice' or 'video'
  final String callId;
  
  @override
  State<IncomingCallScreen> createState() => _IncomingCallScreenState();
}

class _IncomingCallScreenState extends ConsumerState<IncomingCallScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgDark,
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Caller info
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircleAvatar(
                    radius: 60,
                    backgroundImage: widget.callerAvatar != null
                        ? CachedNetworkImageProvider(widget.callerAvatar!)
                        : null,
                    child: widget.callerAvatar == null
                        ? Text(widget.callerName[0].toUpperCase())
                        : null,
                  ),
                  SizedBox(height: 24),
                  Text(
                    widget.callerName,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Incoming ${widget.callType} call...',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 18,
                    ),
                  ),
                ],
              ),
            ),
            
            // Action buttons
            Padding(
              padding: EdgeInsets.all(32),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  // Decline button (red)
                  _CallActionButton(
                    icon: Icons.call_end_rounded,
                    color: Colors.red,
                    size: 70,
                    onTap: _declineCall,
                  ),
                  
                  // Accept button (green)
                  _CallActionButton(
                    icon: widget.callType == 'video' 
                        ? Icons.videocam_rounded 
                        : Icons.call_rounded,
                    color: Colors.green,
                    size: 70,
                    onTap: _acceptCall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Future<void> _acceptCall() async {
    // Navigate to call screen
    context.go('/call/${widget.callId}');
  }
  
  Future<void> _declineCall() async {
    // Update call status in Firestore
    await ref.read(callServiceProvider).declineCall(widget.callId);
    context.pop();
  }
}
```

### 3. Microphone Hijack Fix

#### A. Audio Focus Management
**File: `lib/features/calls/services/audio_manager_service.dart`** (NEW)

```dart
class AudioManagerService {
  static final AudioManagerService _instance = AudioManagerService._internal();
  factory AudioManagerService() => _instance;
  AudioManagerService._internal();
  
  bool _audioFocusAcquired = false;
  
  /// Request audio focus (Android)
  /// This prevents hijacking mic from other apps
  Future<bool> requestAudioFocus() async {
    if (_audioFocusAcquired) return true;
    
    try {
      // Use audio_session package
      final session = await AudioSession.instance;
      await session.configure(AudioSessionConfiguration(
        avAudioSessionCategory: AVAudioSessionCategory.playAndRecord,
        avAudioSessionMode: AVAudioSessionMode.voiceChat,
        androidAudioAttributes: AndroidAudioAttributes(
          contentType: AndroidAudioContentType.speech,
          flags: AndroidAudioFlags.none,
          usage: AndroidAudioUsage.voiceCommunication,
        ),
        androidAudioFocusGainType: AndroidAudioFocusGainType.gain,
        androidWillPauseWhenDucked: true,
      ));
      
      await session.setActive(true);
      _audioFocusAcquired = true;
      appLogger.i('✅ Audio focus acquired');
      return true;
    } catch (e) {
      appLogger.e('Failed to acquire audio focus', error: e);
      return false;
    }
  }
  
  /// Release audio focus
  /// CRITICAL: Must call this when call ends
  Future<void> releaseAudioFocus() async {
    if (!_audioFocusAcquired) return;
    
    try {
      final session = await AudioSession.instance;
      await session.setActive(false);
      _audioFocusAcquired = false;
      appLogger.i('✅ Audio focus released');
    } catch (e) {
      appLogger.e('Failed to release audio focus', error: e);
    }
  }
}
```

#### B. Update LiveKit Service
**File: `lib/features/calls/services/livekit_service.dart`**

Add audio focus management:
```dart
class LiveKitService {
  final _audioManager = AudioManagerService();
  
  Future<void> joinCall(String roomName, String token) async {
    // Request audio focus BEFORE joining
    final audioFocusGranted = await _audioManager.requestAudioFocus();
    if (!audioFocusGranted) {
      throw Exception('Could not acquire audio focus');
    }
    
    try {
      await _room.connect(url, token);
      // ... rest of join logic
    } catch (e) {
      // Release audio focus if join fails
      await _audioManager.releaseAudioFocus();
      rethrow;
    }
  }
  
  Future<void> disconnect() async {
    await _room.disconnect();
    
    // CRITICAL: Release audio focus
    await _audioManager.releaseAudioFocus();
  }
}
```

### 4. Server-Side: Send FCM for Calls

#### Backend Function (Cloud Functions / Your Backend)
**File: `functions/src/sendCallNotification.ts`**

```typescript
export const sendCallNotification = functions.firestore
  .document('calls/{callId}')
  .onCreate(async (snap, context) => {
    const call = snap.data();
    
    if (call.status !== 'ringing') return;
    
    // Get receiver's FCM token
    const receiverDoc = await admin.firestore()
      .collection('users')
      .doc(call.receiver_id)
      .get();
    
    const fcmToken = receiverDoc.data()?.fcm_token;
    if (!fcmToken) return;
    
    // Send high-priority FCM message
    await admin.messaging().send({
      token: fcmToken,
      android: {
        priority: 'high',
        notification: {
          channelId: 'incoming_calls',
          sound: 'ringtone',
          priority: 'max',
          visibility: 'public',
        },
        data: {
          type: 'incoming_call',
          callId: context.params.callId,
          callerId: call.caller_id,
          callerName: call.caller_name,
          callerAvatar: call.caller_avatar || '',
          callType: call.type, // 'voice' or 'video'
          click_action: 'FLUTTER_NOTIFICATION_CLICK',
        },
      },
      apns: {
        headers: {
          'apns-priority': '10',
        },
        payload: {
          aps: {
            alert: {
              title: call.caller_name,
              body: `Incoming ${call.type} call`,
            },
            sound: 'ringtone.caf',
            category: 'INCOMING_CALL',
          },
        },
      },
      data: {
        type: 'incoming_call',
        callId: context.params.callId,
        callerId: call.caller_id,
        callerName: call.caller_name,
        callerAvatar: call.caller_avatar || '',
        callType: call.type,
      },
    });
  });
```

### 5. Dependencies to Add

**File: `pubspec.yaml`**

```yaml
dependencies:
  # ... existing dependencies
  
  # Audio session management (prevents mic hijack)
  audio_session: ^0.1.21
  
  # Better background task handling
  workmanager: ^0.5.2
  
  # Android-specific native code bridge
  flutter_android_intent: ^2.0.0
```

### 6. Implementation Checklist

- [ ] Update FCM service with call notification channel
- [ ] Add background message handler in main.dart
- [ ] Create IncomingCallActivity.kt (Android native)
- [ ] Update AndroidManifest.xml with permissions
- [ ] Create IncomingCallScreen.dart (Flutter UI)
- [ ] Create AudioManagerService (audio focus)
- [ ] Update LiveKitService with audio management
- [ ] Test call when app is:
  - [ ] Foreground
  - [ ] Background
  - [ ] Killed/terminated
- [ ] Test mic hijack prevention (call during WhatsApp call)
- [ ] Setup backend FCM trigger
- [ ] Test on real device (emulator won't work for calls)

### 7. Testing Scenarios

#### Test 1: App Foreground
- User A calls User B
- User B app is open
- ✅ Should show incoming call overlay
- ✅ Should ring
- ✅ Accept/Decline works

#### Test 2: App Background
- User A calls User B
- User B app is minimized
- ✅ Should show full-screen incoming call
- ✅ Should wake screen
- ✅ Should ring

#### Test 3: App Killed
- User A calls User B
- User B app is force-closed
- ✅ FCM wakes app
- ✅ Shows full-screen call UI
- ✅ Can accept and enter call

#### Test 4: During Another Call
- User B is on WhatsApp call
- User A calls User B on ZealChat
- ✅ Should NOT hijack mic
- ✅ Should show notification (not full-screen)
- ✅ WhatsApp call continues

## Priority Order

1. **HIGHEST**: FCM + Background handler (makes calls work when app closed)
2. **HIGH**: IncomingCallActivity (native Android full-screen)
3. **HIGH**: Audio focus management (prevents mic hijack)
4. **MEDIUM**: Server-side FCM trigger
5. **LOW**: Polish and edge cases

## Notes

- iOS implementation is similar but uses CallKit framework
- Must test on REAL device (emulator doesn't support calls)
- Requires backend to send FCM on call creation
- Audio focus is CRITICAL to prevent mic hijacking

