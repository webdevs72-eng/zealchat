# Firebase Authentication Diagnosis Report
## HarbourPlay (✅ Working) vs ZealChat (❌ Blocked)

**Date:** September 10, 2026  
**Analysis:** Detailed side-by-side comparison of Firebase configurations  
**Root Cause Focus:** Why ZealChat gets "Requests from this Android client application com.zealchat.com are blocked"

---

## EXECUTIVE SUMMARY

The error **"Requests from this Android client application com.zealchat.com are blocked"** comes from Firebase backend, not the Dart application code. Both apps have identical authentication implementations, but **critical configuration differences exist that cause blocking at the Firebase level**.

### Key Findings:
- ✅ **HarbourPlay:** Working with Firebase project `habourplay` (428277499802)
- ❌ **ZealChat:** Blocked with Firebase project `flutterpay-b3e07` (432926245490)
- 🔴 **Critical Issue:** ZealChat has **old/duplicate package names** in google-services.json
- 🔴 **Critical Issue:** Package name in Kotlin directory is `com/zealchat/com/` but androidManifest has no taskAffinity settings like HarbourPlay

---

## 1. FIREBASE PROJECT CONFIGURATION

### HarbourPlay (Working)
```
Project ID:           habourplay
Project Number:       428277499802
Storage Bucket:       habourplay.firebasestorage.app
Database URL:         (not configured)
API Key:              AIzaSyCfBV3lWH7MUqUocJVBnTg671QPRcGGgCQ
```

### ZealChat (Blocked)
```
Project ID:           flutterpay-b3e07
Project Number:       432926245490
Storage Bucket:       flutterpay-b3e07.appspot.com
Database URL:         https://flutterpay-b3e07-default-rtdb.firebaseio.com
API Key:              AIzaSyB4rA9Q7MYG7v5h-epKk10jUvNzYdLpPSI
```

**Difference:** Different Firebase projects entirely. This is normal if intentional.

---

## 2. ANDROID BUILD CONFIGURATION - CRITICAL DIFFERENCES

### HarbourPlay Build Configuration
```gradle
namespace = "com.example.harbour_play"
applicationId = "com.example.harbour_play"
compileSdk = 36
targetSdk = 36
minSdk = flutter.minSdkVersion (typically 21)
NDK Version: flutter.ndkVersion
Kotlin JVM Target: JVM_11

Signing: Uses debug signing (release uses debug key)
Minify: Enabled (isMinifyEnabled = true)
ShrinkResources: Enabled (isShrinkResources = true)
Firebase BoM: 32.8.0
```

### ZealChat Build Configuration
```gradle
namespace = "com.zealchat.com"
applicationId = "com.zealchat.com"
compileSdk = 34
targetSdk = 34
minSdk = flutter.minSdkVersion (typically 21)
NDK Version: flutter.ndkVersion
Kotlin JVM Target: JVM_17

Signing: Uses release key (com.zealchat.com) with custom keystore
Minify: Enabled (isMinifyEnabled = true)
ShrinkResources: Enabled (isShrinkResources = true)
Firebase BoM: (NOT specified - uses transitive dependencies)
```

### 🔴 CRITICAL DIFFERENCES:

| Aspect | HarbourPlay | ZealChat | Issue |
|--------|------------|----------|-------|
| **compileSdk** | 36 | 34 | ⚠️ ZealChat is 2 versions behind; may have compat issues |
| **Kotlin JVM** | 11 | 17 | ⚠️ ZealChat uses newer JVM target |
| **Release Signing** | Debug key | Custom key (`zealchat.jks`) | ✅ ZealChat properly configured |
| **Firebase BoM** | Pinned (32.8.0) | Implicit | ⚠️ Version mismatch risk |
| **Keystore Location** | N/A | `C:\Users\PC\AppData\Local\Android\zealchat.jks` | ⚠️ Hardcoded path (CI/CD issues) |

---

## 3. PACKAGE NAME CONFIGURATION - 🔴 CRITICAL ISSUE #1

### HarbourPlay
```
Build Config Package:   com.example.harbour_play
Google-services.json:   com.example.harbour_play
Kotlin Directory:       com/example/harbour_play/MainActivity.kt
AndroidManifest:        ✅ No explicit taskAffinity (uses default)
Firebase Register:      Matches build config
```

### ZealChat - 🔴 PROBLEM HERE
```
Build Config Package:   com.zealchat.com
Google-services.json:   com.zealchat.com (AND com.flutterpay.com)
Kotlin Directory:       com/zealchat/com/MainActivity.kt
AndroidManifest:        ❌ NO taskAffinity attribute (unlike HarbourPlay)
Firebase Register:      ONLY com.zealchat.com
```

### 🔴 CRITICAL ISSUE: Duplicate Package in google-services.json

**ZealChat's google-services.json contains TWO client entries:**

```json
{
  "client": [
    {
      "client_info": {
        "mobilesdk_app_id": "1:432926245490:android:0cc0c2431bd80b0628b8eb",
        "android_client_info": {
          "package_name": "com.flutterpay.com"
        }
      },
      // ... OLD client configuration
    },
    {
      "client_info": {
        "mobilesdk_app_id": "1:432926245490:android:fba84983052eac8928b8eb",
        "android_client_info": {
          "package_name": "com.zealchat.com"
        }
      },
      // ... NEW client configuration
    }
  ]
}
```

### Why This Causes Problems:

1. **Firebase SDK reads first client entry by default** in some configurations
2. **Gradle merge conflicts** can cause unpredictable package resolution
3. **SHA-1 verification fails** if wrong package is matched against registered keys
4. **Old package name** (`com.flutterpay.com`) in google-services.json may be matched by Firebase

### 🟢 SOLUTION:
**Remove the old `com.flutterpay.com` entry from google-services.json. Keep ONLY the `com.zealchat.com` entry.**

---

## 4. SHA-1 FINGERPRINT VERIFICATION

### HarbourPlay
```
Package Name:   com.example.harbour_play
Signing Key:    Debug key (from ~/.android/debug.keystore)
SHA-1 Register: ✅ (Assumed correct; build works)
```

### ZealChat - VERIFY THIS
```
Package Name:   com.zealchat.com
Signing Key:    Custom key (zealchat.jks)
SHA-1 Register: ❌ VERIFY IN FIREBASE CONSOLE
```

### How to Check and Fix:

```bash
# Get the SHA-1 for your release keystore
cd c:\Projects\zeal\zeal\ZealChat-main\zealchat_flutter\android
./gradlew signingReport

# Or manually
keytool -list -v -keystore "C:\Users\PC\AppData\Local\Android\zealchat.jks"
```

**Compare the output with Firebase Console:**
- Firebase Console → Project Settings → Your Apps → ZealChat App → SHA certificate fingerprints
- The SHA-1 must match EXACTLY

---

## 5. ANDROID MANIFEST CONFIGURATION

### HarbourPlay
```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <application
        android:label="Harbour Play"
        android:name="${applicationName}"
        android:icon="@mipmap/ic_launcher">
        <activity
            android:name=".MainActivity"
            android:exported="true"
            android:launchMode="singleTop"
            android:taskAffinity=""
            android:theme="@style/LaunchTheme"
            ...
        />
    </application>
</manifest>
```

### ZealChat
```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <application
        android:label="ZealChat"
        android:name="${applicationName}"
        android:icon="@mipmap/ic_launcher">
        <activity
            android:name=".MainActivity"
            android:exported="true"
            android:launchMode="singleTop"
            android:theme="@style/LaunchTheme"
            ...
        />
    </application>
</manifest>
```

### ⚠️ DIFFERENCE: taskAffinity

HarbourPlay explicitly sets `android:taskAffinity=""` (empty) which ensures the app doesn't conflict with other versions. ZealChat is missing this.

**This could cause issues if multiple versions/packages of the same app are installed.**

---

## 6. google-services.json STRUCTURE - 🔴 CRITICAL ISSUE #2

### HarbourPlay (Clean)
```json
{
  "project_info": {
    "project_number": "428277499802",
    "project_id": "habourplay",
    "storage_bucket": "habourplay.appspot.com"
  },
  "client": [
    {
      "client_info": {
        "mobilesdk_app_id": "1:428277499802:android:a4481d96e869a302cd9c23",
        "android_client_info": {
          "package_name": "com.example.harbour_play"
        }
      },
      "oauth_client": [],
      "api_key": [
        {
          "current_key": "AIzaSyCfBV3lWH7MUqUocJVBnTg671QPRcGGgCQ"
        }
      ],
      "services": {
        "appinvite_service": {
          "other_platform_oauth_client": []
        }
      }
    }
  ],
  "configuration_version": "1"
}
```
**✅ CLEAN:** Only one client entry, matches package name in build.gradle

### ZealChat (Contaminated)
```json
{
  "project_info": {
    "project_number": "432926245490",
    "firebase_url": "https://flutterpay-b3e07-default-rtdb.firebaseio.com",
    "project_id": "flutterpay-b3e07",
    "storage_bucket": "flutterpay-b3e07.appspot.com"
  },
  "client": [
    {
      "client_info": {
        "mobilesdk_app_id": "1:432926245490:android:0cc0c2431bd80b0628b8eb",
        "android_client_info": {
          "package_name": "com.flutterpay.com"  ← OLD PACKAGE
        }
      },
      // ...
    },
    {
      "client_info": {
        "mobilesdk_app_id": "1:432926245490:android:fba84983052eac8928b8eb",
        "android_client_info": {
          "package_name": "com.zealchat.com"  ← NEW PACKAGE
        }
      },
      // ...
    }
  ],
  "configuration_version": "1"
}
```
**❌ CONTAMINATED:** Two client entries; old package name still present

---

## 7. FIREBASE INITIALIZATION CODE

### HarbourPlay
```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // ... orientation setup ...
  
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Load dynamic level configuration from Firestore
  await LevelTable.loadFromFirestore();

  // ... error handler setup ...
  
  runApp(
    ProviderScope(
      observers: [FirestoreErrorObserver()],
      child: const HarbourPlayApp(),
    ),
  );
}
```

### ZealChat
```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  try {
    // Initialize App Check BEFORE Firebase (required for authentication)
    try {
      await FirebaseAppCheck.instance.activate(
        androidProvider: AndroidProvider.playIntegrity,
      );
      appLogger.i('Firebase App Check initialized with Play Integrity provider');
    } catch (e) {
      appLogger.w('Firebase App Check initialization warning: $e');
    }
    
    // Initialize Firebase with platform-specific options
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      appLogger.i('Firebase initialized successfully');
    } on FirebaseException catch (e) {
      if (e.code == 'duplicate-app') {
        appLogger.i('Firebase already initialized, using existing instance');
      } else {
        appLogger.e('Firebase initialization error: ${e.message}');
        rethrow;
      }
    }
    
    // ... call ringtone service ...
    
    appLogger.i('Starting ZealChat...');
  } catch (e) {
    appLogger.e('Error during main initialization: $e');
  }
  
  runApp(const ProviderScope(child: ZealChatApp()));
}
```

### 🔴 CRITICAL DIFFERENCE: App Check vs No App Check

| Feature | HarbourPlay | ZealChat |
|---------|------------|----------|
| **App Check Initialized** | ❌ No | ✅ Yes (Play Integrity) |
| **App Check Provider** | None | AndroidProvider.playIntegrity |
| **Error Handling** | Simple | Comprehensive with try-catch |

### ⚠️ PROBLEM WITH ZEALCHAT'S APP CHECK:

App Check adds **strict verification** to every request:

1. **ZealChat activates App Check with Play Integrity provider**
2. **HarbourPlay does NOT use App Check**
3. **If ZealChat's App Check token generation fails, ALL requests are blocked**
4. **If the package name + SHA-1 doesn't match App Check registration, requests are blocked**

**The error "Requests from this Android client application com.zealchat.com are blocked" suggests App Check is rejecting tokens because:**
- The package name in app code (com.zealchat.com) doesn't match what's registered in Play Integrity
- The APK's signature (SHA-1) doesn't match App Check registration
- The App Check enforcement policy is set to "enforce" instead of "monitor"

---

## 8. FIREBASE LIBRARY VERSIONS

### HarbourPlay
```yaml
firebase_core: ^3.1.0      (3.1.x series)
firebase_auth: ^5.1.0      (5.1.x series)
cloud_firestore: ^5.0.0    (5.0.x series)
firebase_storage: ^12.0.0  (12.0.x series)
firebase_app_check: NOT USED

# Build-time
firebase BoM: 32.8.0
```

### ZealChat
```yaml
firebase_core: ^3.3.0      (3.3.x series - NEWER)
firebase_auth: ^5.1.4      (5.1.4 - IDENTICAL)
cloud_firestore: ^5.2.1    (5.2.1 - NEWER)
firebase_database: ^11.0.4
firebase_storage: ^12.1.3  (12.1.3 - NEWER)
firebase_app_check: ^0.3.2+10

# Build-time
firebase BoM: NOT SPECIFIED (relies on transitive)
```

### 🟡 VERSION MISMATCH RISK:

ZealChat uses **newer Firebase libraries** but doesn't pin the BoM (Bill of Materials). This can cause:
- Transitive dependency version conflicts
- Different Firebase SDK versions at runtime on different machines
- App Check version incompatibility with the native Play Integrity API

---

## 9. AUTHENTICATION SERVICE IMPLEMENTATION - IDENTICAL

**Finding:** Both apps use identical authentication patterns:

### HarbourPlay Flow
```dart
signInWithEmailAndPassword(email, password)
  → FirebaseAuth.instance.signInWithEmailAndPassword()
  → Update last login in Firestore
  → Load admin session if applicable
  → Emit authenticated state
```

### ZealChat Flow
```dart
signInWithEmailAndPassword(email, password)
  → FirebaseAuth.instance.signInWithEmailAndPassword()
  → Create Firestore profile documents
  → Send verification email
  → Emit authenticated state
```

**Conclusion:** The Dart code is NOT the problem. The issue is Firebase backend configuration.

---

## ROOT CAUSE ANALYSIS

### 🔴 Primary Cause: OLD PACKAGE NAME IN google-services.json

The most likely root cause is that **ZealChat's google-services.json contains two package names**, and Firebase is potentially:
1. Matching the incoming request to the OLD `com.flutterpay.com` entry
2. Finding no valid SHA-1 for that package
3. Blocking the request

### 🔴 Secondary Cause: App Check Misconfiguration

If App Check is enabled in Firebase Console but:
- The package name in App Check config doesn't match `com.zealchat.com`
- The SHA-1 in App Check config doesn't match your signing key
- The enforcement policy is set to "enforce" instead of "monitor"

Then ALL authentication requests will be blocked with this exact error message.

### 🟡 Tertiary Cause: API Key Restrictions

If your API key in Firebase Console has restrictions set to:
- Specific Android packages (and com.zealchat.com is not included)
- Specific SHA-1 fingerprints (and your key's SHA-1 is not included)

Then requests will be blocked.

---

## STEP-BY-STEP FIX CHECKLIST

### ✅ IMMEDIATE FIXES (Do These First)

**1. Clean google-services.json**
```
File: c:\Projects\zeal\zeal\ZealChat-main\zealchat_flutter\android\app\google-services.json

Action: DELETE the first "client" entry with "package_name": "com.flutterpay.com"
Keep ONLY the second entry with "package_name": "com.zealchat.com"

Reason: Remove old package contamination
```

**2. Verify SHA-1 Fingerprint**
```bash
cd c:\Projects\zeal\zeal\ZealChat-main\zealchat_flutter\android
./gradlew signingReport

# Copy the SHA-1 for "release" key
# Go to Firebase Console → Your App → SHA certificate fingerprints
# Verify the SHA-1 from signingReport matches Firebase Console

# If not:
keytool -import -alias release -file <path-to-cert> -keystore zealchat.jks
```

**3. Check Firebase Console Settings**
```
Go to: Firebase Console → Project Settings → General

1. Find "reCAPTCHA Enterprise" - Note if enabled/disabled
2. Go to: Firebase Console → Project Settings → API Keys
3. Find your Android API Key (AIzaSyB4rA9Q7MYG7v5h-epKk10jUvNzYdLpPSI)
4. Click on it → Check "API restrictions"
   - Should say: "Android apps" 
   - Should have com.zealchat.com with correct SHA-1

5. Go to: Firebase Console → App Check
   - Check if App Check is configured
   - If yes: Verify provider is "Play Integrity"
   - If yes: Verify "Enforcement" is NOT set to "Enforce"
```

**4. Rebuild and Test**
```bash
# Clean build
cd c:\Projects\zeal\zeal\ZealChat-main\zealchat_flutter
flutter clean
flutter pub get

# Release build with verbose logging
flutter build apk --release --verbose

# Test on device
flutter install
flutter run --release --verbose
```

### ⚠️ IF STILL FAILING: Advanced Checks

**5. Add Explicit API Key Restrictions**
```
Firebase Console → Project Settings → API Keys → Select your key

Under "Application restrictions":
  ☑ Android apps
  
Then click "Add package and fingerprint":
  Package name: com.zealchat.com
  SHA-1: (from gradlew signingReport)
  
Save
```

**6. Disable App Check Temporarily to Test**
```dart
// In main.dart, comment out:
/*
try {
  await FirebaseAppCheck.instance.activate(
    androidProvider: AndroidProvider.playIntegrity,
  );
} catch (e) {
  appLogger.w('Firebase App Check initialization warning: $e');
}
*/
```

Then rebuild and test. If authentication works WITHOUT App Check, then App Check is the issue.

**7. If Using Play Integrity API**
```
Google Play Console → App signing verification
  - Verify app is signed with zealchat.jks
  - Verify SHA-1 matches what's in Firebase
  - Verify app is released to internal testing or production
  
Note: Play Integrity API requires app to be distributed through Play Store
```

---

## COMPARISON SUMMARY TABLE

| Aspect | HarbourPlay ✅ | ZealChat ❌ | Issue |
|--------|--|--|--|
| **Firebase Project** | habourplay | flutterpay-b3e07 | Different projects (OK) |
| **Package Name** | com.example.harbour_play | com.zealchat.com | ✅ Matches build config |
| **google-services.json** | 1 client entry | 2 client entries | 🔴 Old package present |
| **Kotlin Directory** | com/example/harbour_play | com/zealchat/com | ✅ Matches package |
| **AndroidManifest** | Has taskAffinity="" | No taskAffinity | ⚠️ Minor (not critical) |
| **compileSdk** | 36 | 34 | ⚠️ ZealChat outdated |
| **Firebase BoM** | Pinned (32.8.0) | Implicit | ⚠️ Version risk |
| **App Check** | ❌ Not used | ✅ Play Integrity | 🔴 May be blocking |
| **Auth Implementation** | Standard | Standard | ✅ Both identical |
| **SHA-1 Registration** | ✅ (assumed working) | ❌ VERIFY | 🔴 Critical check needed |

---

## NEXT STEPS

1. **Immediately:** Remove old `com.flutterpay.com` from google-services.json
2. **Verify:** Run `gradlew signingReport` and compare SHA-1 with Firebase Console
3. **Check Firebase:** Verify API key restrictions include com.zealchat.com with correct SHA-1
4. **Test Build:** Rebuild APK and test login
5. **If Still Failing:** Check App Check enforcement status in Firebase Console
6. **Last Resort:** Disable App Check temporarily to isolate if it's the blocker

---

## Questions This Raises

1. **Did you migrate this project from a previous "flutterpay" project?**
   - The presence of both package names suggests yes
   - This explains the duplicate entries in google-services.json

2. **Is your app released through Google Play?**
   - Required for Play Integrity API to work properly
   - If not, this could explain App Check token generation failures

3. **Did you manually download google-services.json from Firebase Console?**
   - Should be regenerated after changing package names

---

Generated by Firebase Diagnosis Agent  
Timestamp: September 10, 2026
