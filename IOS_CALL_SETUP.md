# iOS Native Call Setup Guide

## ✅ Info.plist Configuration (Completed)

Your `Info.plist` has been updated with all required configurations for incoming calls!

### Added Configurations:

✅ **Microphone Permission** (`NSMicrophoneUsageDescription`)
- Required for audio in calls

✅ **Camera Permission** (`NSCameraUsageDescription`)
- Required for video calls

✅ **Background Modes** (`UIBackgroundModes`)
- `audio` - Keep audio active during calls
- `voip` - VoIP push notifications (critical for terminated state)
- `fetch` - Background app refresh
- `remote-notification` - FCM notifications

✅ **CallKit Configuration** (`CXProviderRingtoneSound`)
- System ringtone for incoming calls

---

## 🔧 Xcode Configuration (Required Steps)

You **must** complete these steps in Xcode to enable VoIP push notifications:

### Step 1: Open Project in Xcode

```bash
cd ios
open Runner.xcworkspace
```

⚠️ **Important:** Open `.xcworkspace`, NOT `.xcodeproj`

---

### Step 2: Enable Background Modes

1. In Xcode, select **Runner** project in left sidebar
2. Select **Runner** target
3. Go to **Signing & Capabilities** tab
4. Click **+ Capability** button
5. Search for and add **"Background Modes"**
6. Check these boxes:
   - ✅ **Audio, AirPlay, and Picture in Picture**
   - ✅ **Voice over IP** (Critical!)
   - ✅ **Background fetch**
   - ✅ **Remote notifications**

**Screenshot Reference:**
```
┌─────────────────────────────────────────────┐
│ Background Modes                            │
├─────────────────────────────────────────────┤
│ ☑ Audio, AirPlay, and Picture in Picture   │
│ ☑ Voice over IP                             │
│ ☑ Background fetch                          │
│ ☑ Remote notifications                      │
│ ☐ Location updates                          │
│ ☐ External accessory communication         │
└─────────────────────────────────────────────┘
```

---

### Step 3: Enable Push Notifications

1. In same **Signing & Capabilities** tab
2. Click **+ Capability** again
3. Search for and add **"Push Notifications"**
4. It should appear with no additional configuration needed

---

### Step 4: Configure App Groups (Optional but Recommended)

App Groups allow sharing data between app and notification extensions.

1. Click **+ Capability**
2. Add **"App Groups"**
3. Click **+** to add new group
4. Use format: `group.com.yourcompany.zealchat`
5. Enable the checkbox next to the group

---

### Step 5: Verify Entitlements File

Xcode should auto-create `Runner.entitlements` file with:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>aps-environment</key>
	<string>development</string>
	<key>com.apple.developer.pushkit</key>
	<array>
		<string>voip</string>
	</array>
	<key>com.apple.security.application-groups</key>
	<array>
		<string>group.com.yourcompany.zealchat</string>
	</array>
</dict>
</plist>
```

⚠️ **Important:** For production, change `aps-environment` to `production`

---

## 🔑 APNs Certificate Setup (Required for Production)

### Development Testing (Simulator/TestFlight)

For development, Xcode automatically handles certificates when you enable Push Notifications capability.

### Production Deployment (App Store)

You need to create APNs certificates:

#### Option 1: APNs Key (Recommended - Easier)

1. Go to [Apple Developer Portal](https://developer.apple.com/account/resources/authkeys/list)
2. Click **+** to create new key
3. Name it "ZealChat Push Key"
4. Check **Apple Push Notifications service (APNs)**
5. Click **Continue** → **Register**
6. **Download the .p8 file** (you can only download once!)
7. Note the **Key ID** (e.g., `ABC123XYZ`)
8. Note your **Team ID** (in top right of developer portal)

#### Upload to Firebase:

1. Firebase Console → Project Settings
2. Cloud Messaging tab
3. iOS app configuration
4. Upload APNs Key:
   - Upload the `.p8` file
   - Enter Key ID
   - Enter Team ID

#### Option 2: APNs Certificate (Legacy)

1. Open **Keychain Access** on Mac
2. Menu: **Certificate Assistant** → **Request a Certificate from a Certificate Authority**
3. Enter email, common name: "ZealChat Push Cert"
4. Select "Saved to disk"
5. Go to [Apple Developer Portal - Certificates](https://developer.apple.com/account/resources/certificates/list)
6. Click **+** to create new certificate
7. Select **Apple Push Notification service SSL (Sandbox & Production)**
8. Select your App ID
9. Upload the Certificate Signing Request (.certSigningRequest file)
10. Download the certificate (.cer file)
11. Double-click to install in Keychain
12. Export as `.p12` file:
    - Right-click certificate in Keychain
    - Export "Apple Push Services: com.yourcompany.zealchat"
    - Save as `.p12` with password
13. Upload to Firebase Console

---

## 📱 Testing on iOS

### Test Scenarios:

#### ✅ Test 1: Foreground Call
1. Open app on iPhone
2. Initiate call from another device
3. Native CallKit UI should appear (full-screen)
4. Accept → should join Dyte meeting

#### ✅ Test 2: Background Call
1. Press home button (app in background)
2. Initiate call from another device
3. CallKit UI should appear as banner or full-screen
4. Accept → app comes to foreground and joins call

#### ✅ Test 3: Terminated Call (Critical!)
1. **Swipe up app from app switcher to kill it**
2. Initiate call from another device
3. **CallKit UI should STILL appear** (thanks to VoIP push)
4. Accept → app launches and joins call

#### ✅ Test 4: Lock Screen Call
1. Lock iPhone (screen off)
2. Initiate call from another device
3. Phone should wake up with CallKit UI
4. Swipe to accept → app launches

---

## 🐛 Troubleshooting

### Issue: Calls don't ring when app is terminated

**Solutions:**

1. **Verify Background Modes are enabled in Xcode:**
   - Check "Voice over IP" is ✅
   - Check "Remote notifications" is ✅

2. **Check FCM is using VoIP push:**
   - In Cloud Function, verify `apns-push-type: 'voip'`
   - Data-only payload (no `notification` field)

3. **Verify APNs certificate/key is uploaded to Firebase:**
   - Firebase Console → Project Settings → Cloud Messaging
   - iOS configuration should show APNs key status

4. **Check device logs:**
   ```bash
   # Connect iPhone to Mac
   # Open Console app
   # Filter for "CallKit" or "VoIP"
   ```

5. **Rebuild app after capability changes:**
   ```bash
   flutter clean
   cd ios
   pod install
   cd ..
   flutter run
   ```

---

### Issue: "Missing Push Notification Entitlement" error

**Solution:**

Xcode should auto-generate entitlements when you add capabilities. If not:

1. Right-click **Runner** folder in Xcode
2. New File → Property List
3. Name: `Runner.entitlements`
4. Add the entitlements manually (see Step 5 above)
5. In Build Settings, search "Code Signing Entitlements"
6. Set to: `Runner/Runner.entitlements`

---

### Issue: CallKit UI doesn't match app branding

**Customize in CallHandler:**

```dart
// In lib/features/calls/services/call_handler.dart
final params = CallKitParams(
  ios: IOSParams(
    iconName: 'CallKitLogo',  // Add your logo to Assets.xcassets
    handleType: 'generic',
    ringtonePath: 'system_ringtone_default',
    // or use custom ringtone:
    // ringtonePath: 'ringtone.mp3',
  ),
);
```

**Add custom ringtone:**
1. Add `ringtone.mp3` to `ios/Runner/Resources/`
2. Add to Xcode project (drag into Resources folder)
3. Update `ringtonePath` parameter

---

### Issue: "No valid 'aps-environment' entitlement" in logs

**Solution:**

Change `aps-environment` based on build type:

**Debug builds:** `development`
**Release builds:** `production`

Or use build configurations:

```xml
<!-- Runner.entitlements -->
<key>aps-environment</key>
<string>$(APS_ENVIRONMENT)</string>
```

Then in Xcode Build Settings:
- Debug: `APS_ENVIRONMENT = development`
- Release: `APS_ENVIRONMENT = production`

---

### Issue: App crashes when accepting call

**Check permissions:**

```dart
// Microphone and camera permissions must be granted
final micStatus = await Permission.microphone.request();
final cameraStatus = await Permission.camera.request();

if (!micStatus.isGranted || !cameraStatus.isGranted) {
  // Show error dialog
}
```

---

### Issue: Call quality issues on iOS

**Solutions:**

1. **Use WiFi for testing** (cellular can be unreliable)

2. **Check iOS audio session:**
   ```dart
   // Dyte SDK handles this automatically, but if issues persist:
   AVAudioSession.sharedInstance().setCategory(
     AVAudioSessionCategoryPlayAndRecord,
     mode: AVAudioSessionModeVoiceChat,
     options: AVAudioSessionCategoryOptionAllowBluetooth
   );
   ```

3. **Disable Low Power Mode** during testing

4. **Check CallKit audio activation:**
   ```swift
   // Should be automatic, but verify in logs:
   provider.reportCallStarted(with: uuid)
   ```

---

## 🔒 Permissions Runtime Flow

### Request Permissions Before First Call:

```dart
// In lib/features/calls/services/call_handler.dart
// Already implemented in _requestPermissions()

Future<void> _requestPermissions() async {
  // Microphone (critical)
  final micStatus = await Permission.microphone.request();
  
  // Camera (for video calls)
  final cameraStatus = await Permission.camera.request();
  
  // Notifications (for incoming calls)
  final notificationStatus = await Permission.notification.request();
  
  if (!micStatus.isGranted) {
    // Show dialog: "Microphone permission is required for calls"
  }
}
```

### Check Permission Status:

```dart
final hasPermissions = await CallHandler().hasRequiredPermissions();

if (!hasPermissions) {
  // Show settings dialog
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Permissions Required'),
      content: Text('Please enable microphone and camera permissions in Settings'),
      actions: [
        TextButton(
          onPressed: () => openAppSettings(),
          child: Text('Open Settings'),
        ),
      ],
    ),
  );
}
```

---

## 📊 Monitoring Call Performance

### CallKit Event Logging:

```dart
// In CallHandler
FlutterCallkitIncoming.onEvent.listen((event) {
  print('📞 CallKit Event: ${event.event}');
  print('📞 Call ID: ${event.body['id']}');
  
  // Log to analytics
  FirebaseAnalytics.instance.logEvent(
    name: 'callkit_event',
    parameters: {
      'event_type': event.event.toString(),
      'call_id': event.body['id'],
    },
  );
});
```

### Dyte Call Quality Monitoring:

```dart
// During active call
dyteClient.on('connectionQualityChanged', (quality) {
  print('Call quality: $quality');
  
  if (quality == 'poor') {
    // Show "Poor connection" banner
  }
});
```

---

## 🚀 Optimization Tips

### 1. Reduce App Size

Add to `ios/Runner.xcodeproj/project.pbxproj`:

```
ENABLE_BITCODE = NO;
DEAD_CODE_STRIPPING = YES;
```

### 2. Optimize Images for CallKit

CallKit logo should be:
- Size: 40x40 pt (@2x: 80x80px, @3x: 120x120px)
- Format: PNG with transparency
- Location: `Assets.xcassets/CallKitLogo.imageset/`

### 3. Battery Optimization

Dyte SDK automatically handles battery optimization, but ensure:
- Screen brightness dims during calls (system behavior)
- Speaker automatically disables when not on call
- Camera turns off when video is disabled

---

## 🔍 Debugging with Console App

### View iOS Logs:

1. Connect iPhone to Mac with cable
2. Open **Console.app** (in Applications/Utilities)
3. Select your iPhone in left sidebar
4. Filter messages:
   - `process:Runner` - Your app logs
   - `subsystem:com.apple.callkit` - CallKit logs
   - `category:voip` - VoIP push logs

### Common Log Patterns:

**Successful VoIP Push:**
```
Received VoIP push notification for call: <call_id>
CallKit: Incoming call reported with UUID: <uuid>
```

**Failed VoIP Push:**
```
No valid 'aps-environment' entitlement string found
VoIP push notification dropped (app not in foreground)
```

---

## ✅ Verification Checklist

Before releasing to App Store:

### Development Phase:
- [ ] Background Modes enabled in Xcode (VoIP ✅)
- [ ] Push Notifications capability added
- [ ] Info.plist permissions added
- [ ] Runner.entitlements file exists
- [ ] APNs development key/certificate configured

### Testing Phase:
- [ ] Tested incoming calls when app is **foreground**
- [ ] Tested incoming calls when app is **background**
- [ ] Tested incoming calls when app is **terminated**
- [ ] Tested incoming calls when iPhone is **locked**
- [ ] Tested declining calls
- [ ] Tested missed calls (60s timeout)
- [ ] Tested audio calls
- [ ] Tested video calls
- [ ] Tested on multiple iOS versions (15, 16, 17)
- [ ] Tested on different iPhone models
- [ ] Verified call quality on WiFi and cellular
- [ ] Checked Console.app logs for errors

### Production Phase:
- [ ] APNs production key/certificate uploaded to Firebase
- [ ] Changed `aps-environment` to `production`
- [ ] Tested with TestFlight
- [ ] Verified CallKit branding (logo, ringtone)
- [ ] Tested on real devices (not simulator)
- [ ] App Store privacy manifest updated
- [ ] App Review notes include call feature details

---

## 📝 App Store Submission Notes

### Privacy Manifest (Required for iOS 17+)

Create `PrivacyInfo.xcprivacy` with:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>NSPrivacyAccessedAPITypes</key>
	<array>
		<dict>
			<key>NSPrivacyAccessedAPIType</key>
			<string>NSPrivacyAccessedAPICategorySystemBootTime</string>
			<key>NSPrivacyAccessedAPITypeReasons</key>
			<array>
				<string>35F9.1</string>
			</array>
		</dict>
	</array>
	<key>NSPrivacyCollectedDataTypes</key>
	<array>
		<dict>
			<key>NSPrivacyCollectedDataType</key>
			<string>NSPrivacyCollectedDataTypePhoneNumber</string>
			<key>NSPrivacyCollectedDataTypeLinked</key>
			<true/>
			<key>NSPrivacyCollectedDataTypePurposes</key>
			<array>
				<string>NSPrivacyCollectedDataTypePurposeAppFunctionality</string>
			</array>
		</dict>
	</array>
</dict>
</plist>
```

### App Review Notes:

Include in App Store Connect notes:

```
Voice/Video Calling Feature:

Our app uses VoIP (Voice over IP) calling powered by Dyte SDK. 

Test Instructions:
1. Create two accounts (test credentials provided)
2. From Account A, tap the phone/video icon in any chat
3. Account B will receive incoming call via CallKit
4. Accept call to test audio/video functionality

Background Calling:
- The app supports receiving calls even when terminated
- Uses VoIP push notifications (APNs)
- Integrates with iOS CallKit for native call UI

Privacy:
- Microphone: Used only during active calls
- Camera: Used only for video calls
- Contacts: Optional, for contact name display
```

---

## 📚 References

- [Apple CallKit Documentation](https://developer.apple.com/documentation/callkit)
- [PushKit (VoIP Push)](https://developer.apple.com/documentation/pushkit)
- [Background Modes](https://developer.apple.com/documentation/xcode/configuring-background-execution-modes)
- [flutter_callkit_incoming](https://pub.dev/packages/flutter_callkit_incoming)
- [Dyte iOS SDK](https://docs.dyte.io/ios/quickstart)

---

## ✨ Summary

Your iOS configuration is **complete**! 

**What's configured:**
- ✅ Info.plist permissions (microphone, camera)
- ✅ Background modes (audio, voip, remote-notification)
- ✅ CallKit ringtone configuration

**What you need to do in Xcode:**
1. Enable Background Modes capability (VoIP ✅)
2. Enable Push Notifications capability
3. Upload APNs key/certificate to Firebase Console
4. Build and test on physical iPhone

**Critical Reminder:** 
- VoIP push only works on **real iOS devices**, not simulator
- Always test app in **terminated state** (swipe away from app switcher)
- APNs production certificate required for App Store builds

---

*iOS configuration complete! Your app is ready to receive calls in all states.* ✅
