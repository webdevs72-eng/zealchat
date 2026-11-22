# Voice Call System - Step-by-Step Installation Guide

## ✅ Already Completed (Flutter Code)

The following Flutter files have been created/updated:
- ✅ `lib/core/services/audio_manager_service.dart` - NEW
- ✅ `lib/features/calls/screens/incoming_call_screen.dart` - UPDATED
- ✅ `lib/features/calls/services/call_ringtone_service.dart` - NEW
- ✅ `lib/features/calls/services/livekit_service.dart` - UPDATED
- ✅ `lib/core/services/fcm_service.dart` - ALREADY GOOD
- ✅ `lib/app/router.dart` - UPDATED
- ✅ `pubspec.yaml` - UPDATED (added audio_session, workmanager)

## 🔴 TODO: Install Dependencies

### Step 1: Install Flutter Dependencies

```bash
cd zealchat_flutter
flutter pub get
```

This will install:
- `audio_session: ^0.1.21` (audio focus management)
- `workmanager: ^0.5.2` (background tasks)

## 🔴 TODO: Android Native Implementation

### Step 2: Add Ringtone File

1. Create folder: `android/app/src/main/res/raw/`
   ```bash
   mkdir -p android/app/src/main/res/raw
   ```

2. Add your ringtone file:
   - File name: `ringtone.mp3` or `ringtone.ogg`
   - Must be lowercase, no spaces
   - Duration: 3-5 seconds (will loop automatically)
   - Location: `android/app/src/main/res/raw/ringtone.mp3`

**Where to get ringtone:**
- Use any MP3/OGG file
- Or download free ringtones from: https://www.zedge.net/ringtones
- Keep file size small (<500KB)

### Step 3: Update AndroidManifest.xml

**Location:** `android/app/src/main/AndroidManifest.xml`

**Instructions:**
1. **BACKUP first:** Copy your current AndroidManifest.xml
2. Open the file
3. **Add permissions** (from `ANDROID_MANIFEST_ADDITIONS.xml`) BEFORE `<application>` tag
4. **Add activities** (from `ANDROID_MANIFEST_ADDITIONS.xml`) INSIDE `<application>` tag

**Result should look like:**
```xml
<manifest>
    <!-- Existing permissions -->
    <uses-permission android:name="android.permission.INTERNET" />
    
    <!-- NEW: Call permissions -->
    <uses-permission android:name="android.permission.RECORD_AUDIO" />
    <uses-permission android:name="android.permission.CAMERA" />
    <!-- ... all other call permissions ... -->
    
    <application>
        <!-- Existing activities -->
        <activity android:name=".MainActivity">
            <!-- ... -->
        </activity>
        
        <!-- NEW: Incoming call activity -->
        <activity
            android:name=".IncomingCallActivity"
            android:exported="true"
            android:launchMode="singleTop"
            android:showWhenLocked="true"
            android:turnScreenOn="true"
            android:theme="@style/IncomingCallTheme" />
    </application>
</manifest>
```

### Step 4: Create IncomingCallActivity.kt

**Location:** `android/app/src/main/kotlin/com/zealchat/zealchat_flutter/IncomingCallActivity.kt`

**Instructions:**
1. Find your package name in AndroidManifest.xml (e.g., `com.zealchat.zealchat_flutter`)
2. Navigate to: `android/app/src/main/kotlin/com/zealchat/zealchat_flutter/`
3. This should be the SAME folder as `MainActivity.kt`
4. Create new file: `IncomingCallActivity.kt`
5. Copy content from `ANDROID_INCOMING_CALL_ACTIVITY.kt`
6. Replace package name if different

**To find your package folder:**
```bash
cd android/app/src/main/kotlin
ls -R
# Look for folder with MainActivity.kt
```

### Step 5: Update MainActivity.kt

**Location:** `android/app/src/main/kotlin/com/zealchat/zealchat_flutter/MainActivity.kt`

**Instructions:**
1. **BACKUP first:** Copy your current MainActivity.kt
2. Open MainActivity.kt
3. Add the `configureFlutterEngine` method from `ANDROID_MAINACTIVITY_UPDATE.kt`
4. Don't replace the entire file, just add/update the method

**If you already have `configureFlutterEngine`:**
- Add the MethodChannel code inside it
- Don't duplicate the method

**Result should look like:**
```kotlin
class MainActivity: FlutterActivity() {
    private val CHANNEL = "com.zealchat/incoming_call"
    
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        // Your existing MethodChannels (if any)
        
        // NEW: Incoming call channel
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                // ... handle incoming call
            }
    }
}
```

### Step 6: Create or Update styles.xml

**Location:** `android/app/src/main/res/values/styles.xml`

**Instructions:**
1. Check if file exists: `android/app/src/main/res/values/styles.xml`
2. If doesn't exist: Create it
3. Add `IncomingCallTheme` from `ANDROID_STYLES.xml`
4. Keep your existing styles (LaunchTheme, etc.)

**Result should look like:**
```xml
<resources>
    <!-- Existing styles -->
    <style name="LaunchTheme" parent="...">
        <!-- ... -->
    </style>
    
    <!-- NEW: Incoming call theme -->
    <style name="IncomingCallTheme" parent="@android:style/Theme.Black.NoTitleBar.Fullscreen">
        <item name="android:windowShowWhenLocked">true</item>
        <item name="android:windowTurnScreenOn">true</item>
    </style>
</resources>
```

### Step 7: Add Ringtone to Assets

**Location:** `assets/sounds/ringtone.mp3`

**Instructions:**
1. Create folder: `assets/sounds/`
2. Add ringtone file: `ringtone.mp3`
3. Update `pubspec.yaml` assets section (should already have it):
   ```yaml
   flutter:
     assets:
       - assets/sounds/
   ```

## 🔴 TODO: Server-Side Implementation

### Step 8: Create Cloud Function for FCM

**Backend:** Firebase Cloud Functions or your custom backend

**Trigger:** When a call document is created in Firestore

**File:** `functions/src/sendCallNotification.ts` (or equivalent)

```typescript
import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';

export const sendCallNotification = functions.firestore
  .document('calls/{callId}')
  .onCreate(async (snap, context) => {
    const call = snap.data();
    
    // Only send notification for ringing calls
    if (call.status !== 'ringing') return;
    
    try {
      // Get receiver's FCM token
      const receiverDoc = await admin.firestore()
        .collection('profiles')
        .doc(call.receiver_id)
        .get();
      
      const fcmToken = receiverDoc.data()?.fcm_token;
      
      if (!fcmToken) {
        console.log('No FCM token for receiver:', call.receiver_id);
        return;
      }
      
      // Send high-priority FCM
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
            call_id: context.params.callId,
            caller_id: call.caller_id,
            caller_name: call.caller_name || 'Unknown',
            caller_avatar: call.caller_avatar || '',
            call_type: call.type || 'voice',
          },
        },
        apns: {
          headers: {
            'apns-priority': '10',
          },
          payload: {
            aps: {
              alert: {
                title: call.caller_name || 'Incoming Call',
                body: `Incoming ${call.type || 'voice'} call`,
              },
              sound: 'ringtone.caf',
              category: 'INCOMING_CALL',
            },
          },
        },
        data: {
          type: 'incoming_call',
          call_id: context.params.callId,
          caller_id: call.caller_id,
          caller_name: call.caller_name || 'Unknown',
          caller_avatar: call.caller_avatar || '',
          call_type: call.type || 'voice',
        },
      });
      
      console.log('✅ Call notification sent to:', call.receiver_id);
    } catch (error) {
      console.error('❌ Failed to send call notification:', error);
    }
  });
```

**Deploy:**
```bash
firebase deploy --only functions:sendCallNotification
```

## ✅ Testing

### Test 1: Flutter Build (Verify No Errors)

```bash
cd zealchat_flutter
flutter clean
flutter pub get
flutter build apk --debug
```

**Expected:** No build errors

### Test 2: App Foreground Call

1. Install app on Device A and Device B
2. Both apps open
3. User A calls User B
4. **Expected:**
   - User B sees IncomingCallScreen
   - Ringtone plays
   - Accept/Decline buttons work

### Test 3: App Background Call

1. User B minimizes app (press home button)
2. User A calls User B
3. **Expected:**
   - User B sees full-screen notification
   - Tap notification → Opens IncomingCallScreen
   - Accept/Decline works

### Test 4: App Killed Call

1. User B force-closes app (swipe away from recent apps)
2. User A calls User B
3. **Expected:**
   - User B device wakes up
   - Full-screen IncomingCallActivity appears
   - Accept/Decline works

### Test 5: Lock Screen Call

1. User B locks device
2. User A calls User B
3. **Expected:**
   - Screen wakes up
   - IncomingCallScreen shows over lock screen
   - Can answer without unlocking

### Test 6: Mic Hijack Prevention

1. User B starts WhatsApp call
2. User A calls User B on ZealChat
3. **Expected:**
   - ZealChat shows error: "Another app is using microphone"
   - WhatsApp call continues normally
   - ZealChat doesn't steal mic

## 🔧 Troubleshooting

### Issue: Build fails with "IncomingCallActivity not found"
**Solution:** 
- Check file is in correct folder (same as MainActivity.kt)
- Check package name matches AndroidManifest.xml
- Run: `flutter clean && flutter pub get`

### Issue: Full-screen notification doesn't show
**Solution:**
- Android 10+: Settings → Apps → ZealChat → Display over other apps → Enable
- Check `USE_FULL_SCREEN_INTENT` permission in manifest

### Issue: Screen doesn't wake up
**Solution:**
- Check `WAKE_LOCK` permission in manifest
- Check `windowShowWhenLocked` in IncomingCallTheme
- Disable battery optimization: Settings → Apps → ZealChat → Battery → Unrestricted

### Issue: Ringtone doesn't play
**Solution:**
- Check `ringtone.mp3` exists in both locations:
  - `android/app/src/main/res/raw/ringtone.mp3`
  - `assets/sounds/ringtone.mp3`
- Check file name is lowercase
- Check `pubspec.yaml` has `assets/sounds/` listed

### Issue: Notification channel error
**Solution:**
- Uninstall app completely
- Reinstall (notification channels are created on first install)

### Issue: FCM not waking app when killed
**Solution:**
- Check Cloud Function is deployed and triggering
- Check FCM token is saved in Firestore
- Check logcat: `adb logcat | grep FCM`
- Check server logs for FCM send errors

## 📋 Checklist

### Flutter Setup
- [ ] Run `flutter pub get`
- [ ] No build errors
- [ ] IncomingCallScreen compiles
- [ ] Router handles `/incoming-call` route

### Android Setup
- [ ] Ringtone added to `res/raw/ringtone.mp3`
- [ ] Ringtone added to `assets/sounds/ringtone.mp3`
- [ ] AndroidManifest.xml updated (permissions + activity)
- [ ] IncomingCallActivity.kt created
- [ ] MainActivity.kt updated (MethodChannel)
- [ ] styles.xml has IncomingCallTheme
- [ ] App builds successfully

### Server Setup
- [ ] Cloud Function created
- [ ] Cloud Function deployed
- [ ] Cloud Function triggers on call creation
- [ ] FCM sends with correct data structure

### Testing
- [ ] Test foreground call
- [ ] Test background call
- [ ] Test killed app call
- [ ] Test lock screen call
- [ ] Test mic hijack prevention
- [ ] Test accept/decline
- [ ] Test call quality

## 🎯 Success Criteria

When everything works, you should see:

1. **App Foreground:**
   - ✅ IncomingCallScreen appears instantly
   - ✅ Ringtone plays
   - ✅ Caller info shows correctly

2. **App Background:**
   - ✅ Full-screen notification appears
   - ✅ Tapping opens IncomingCallScreen
   - ✅ Ringtone plays

3. **App Killed:**
   - ✅ Device wakes up
   - ✅ IncomingCallActivity launches
   - ✅ IncomingCallScreen shows
   - ✅ Can accept call

4. **Lock Screen:**
   - ✅ Shows over lock screen
   - ✅ Can answer without unlocking

5. **Audio Focus:**
   - ✅ Doesn't steal mic from WhatsApp
   - ✅ Shows error if mic unavailable
   - ✅ Releases audio after call ends

## 📞 Support

If you encounter issues:
1. Check logcat: `adb logcat | grep -E "FCM|LiveKit|IncomingCall"`
2. Check Flutter logs: Look for 🔔, 📞, 🎤 emojis
3. Verify permissions granted: Settings → Apps → ZealChat → Permissions
4. Test on real device (emulators don't support calls properly)

Good luck! 🚀
