# Comparison Prompt for Working Project Agent

## Context
We have a Flutter Firebase authentication app (ZealChat) that is failing to login despite:
- ✅ Correct SHA keys added to Firebase
- ✅ Email/Password authentication enabled
- ✅ Firebase App Check with Play Integrity configured and registered
- ✅ App package name correctly set to com.zealchat.com
- ✅ google-services.json properly configured
- ✅ Firebase initialization code is standard

Yet it keeps showing: **"Requests from this Android client application com.zealchat.com are blocked"**

Meanwhile, other Flutter Firebase apps built by the same developer work perfectly WITHOUT all this App Check setup.

## Question for Agent on Working Project

**Please analyze your working Firebase authentication project and provide a detailed comparison of the following aspects:**

### 1. Firebase Project Configuration
```
- Project ID
- Which Firebase services are enabled?
- Is reCAPTCHA Enterprise enabled or disabled?
- Are there any API restrictions on the API key?
- Is Email/Password authentication enabled?
- Are there any Firestore security rules that might affect Auth?
- Check Firebase Console > Project Settings > Service Accounts > API Keys
  - Does the Android API key have any restrictions?
  - Can you see what "API restrictions" are set?
```

### 2. Android Build Configuration
```
- What is your app's namespace/package name?
- How many SHA keys are registered in Firebase? (just the release key, or multiple?)
- Do you have OLD template directories in your kotlin source tree?
  - Check: android/app/src/main/kotlin/ - any old com/example/ packages?
- What NDK version are you using?
- Are you using --no-shrink or any special build flags?
```

### 3. Firebase Initialization Code
```
- How do you initialize Firebase in main.dart?
- Do you use any custom FirebaseOptions or just DefaultFirebaseOptions.currentPlatform?
- Are you initializing Firebase Auth before using it anywhere?
- What firebase_auth version are you using?
- What firebase_core version are you using?
- Do you have any custom HTTP interceptors or middleware?
```

### 4. google-services.json Configuration
```
- How many "client" entries do you have in google-services.json?
- Do you have old/duplicate package names there?
- Show the exact structure of your google-services.json
```

### 5. Authentication Service Implementation
```
- How do you call signInWithEmailAndPassword()?
- Do you have any custom error handling?
- What exact parameters are you passing?
- Any custom providers or interceptors?
```

### 6. Firebase Console Settings (Critical)
```
- In Project Settings > General tab:
  - Is "reCAPTCHA Enterprise" visible? Is it enabled/disabled?
  - Are there any API restrictions?
  
- In Authentication > Sign-in method:
  - Is Email/Password showing as ENABLED?
  - Any other sign-in methods that might interfere?
  
- In App Check:
  - Do you have App Check configured?
  - If yes: which provider? (Play Integrity, SafetyNet, reCAPTCHA, etc.)
  - If no: is enforcement disabled?
  
- Check Project Settings > General > API restrictions:
  - Look for your Android API Key
  - What does "API restrictions" say?
  - Is it restricting to specific APIs?
```

### 7. pubspec.yaml Dependencies (Exact Versions)
```
- firebase_core: [version]
- firebase_auth: [version]
- firebase_app_check: [version] (if used)
- Any other Firebase packages?
- Are versions pinned or ranges?
```

### 8. Runtime Behavior
```
- When you login, what EXACTLY happens?
  - Does it work immediately?
  - Any delay?
  - Any error messages shown to user or in logs?
  
- In logcat, what Firebase logs do you see?
  - Look for: "FirebaseAuth", "reCAPTCHA", "AppCheck", "Play Integrity"
  - What is the complete error message if any?
```

### 9. Critical Differences to Identify
```
Please tell me the EXACT differences between:

Your working app:
- Firebase Project ID: ___________
- Is App Check enabled/configured? YES/NO
- API key restrictions: _________
- reCAPTCHA Enterprise: ENABLED/DISABLED
- Number of SHA keys in Firebase: ___
- Any old template files in kotlin directory? YES/NO
- Firebase Library Versions: firebase_core ___, firebase_auth ___

Broken app (ZealChat):
- Firebase Project ID: flutterpay-b3e07
- Is App Check enabled/configured? YES (Play Integrity)
- API key restrictions: [UNKNOWN - needs checking]
- reCAPTCHA Enterprise: DISABLED
- Number of SHA keys in Firebase: 2 (both added correctly)
- Any old template files in kotlin directory? NO (removed)
- Firebase Library Versions: firebase_core ^3.3.0, firebase_auth ^5.1.4
```

### 10. Additional Debug Information
```
- Can you check in your working app's Firebase Console:
  
  Project Settings > Service Accounts > API Keys
  
  Click on the "Android API Key" (or default key):
  
  Screenshot or describe exactly what you see in:
  - Name
  - API Restrictions section
  - Any restrictions applied?
  
  For the broken project, we need to check the same thing.
```

## Key Question

**Is your working project using the exact same Firebase project as ZealChat (flutterpay-b3e07), or a different Firebase project?**

If different: **What is your Firebase project ID?**

This is critical because if both apps use the same Firebase project but one works and one doesn't, the issue is in the app code or build configuration, not Firebase settings.

## What We're Trying to Determine

The fact that your other apps work WITHOUT App Check or Play Integrity setup suggests:

1. **Possibility A:** The broken project has misconfigured API key restrictions that block authentication
2. **Possibility B:** There's a duplicate/old configuration in google-services.json causing conflict
3. **Possibility C:** The Firebase project itself has a policy or rule that blocks this specific app
4. **Possibility D:** There's a Java/Kotlin incompatibility or NDK issue specific to this project
5. **Possibility E:** The authentication service is using different parameters or calling methods differently

Your comparison will help us identify which one is the culprit.

## How to Get This Information

1. Open your working project in IDE
2. Check each section above
3. Share the findings
4. We'll compare line-by-line with ZealChat to find the exact difference

This comparison is more valuable than any amount of online research because we'll see the actual working vs broken configuration side-by-side.
