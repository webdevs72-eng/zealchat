# Firebase Setup Instructions

## Prerequisites
- Firebase project created (flutterpay-b3e07)
- Firestore database initialized
- Firebase Authentication enabled
- Firebase Realtime Database initialized

## Step 1: Update Firebase Options

The file `lib/core/config/firebase_options.dart` contains placeholder API keys for all platforms. You need to:

1. Go to Firebase Console: https://console.firebase.google.com/
2. Select project: `flutterpay-b3e07`
3. For each platform (Android, iOS, Web, macOS, Windows):
   - Go to Project Settings → Your Apps
   - Download the config file:
     - **Android**: `google-services.json`
     - **iOS**: `GoogleService-Info.plist`
     - **Web**: Copy config from Firebase Console
   - Extract the API keys and update `firebase_options.dart`

### Android Setup

1. Copy `google-services.json` to `android/app/`
2. Update `android/build.gradle`:
   ```gradle
   dependencies {
     classpath 'com.google.gms:google-services:4.3.15'
   }
   ```
3. Update `android/app/build.gradle`:
   ```gradle
   plugins {
     id 'com.google.gms.google-services'
   }
   ```

### iOS Setup

1. Download `GoogleService-Info.plist` from Firebase Console
2. Open `ios/Runner.xcworkspace` in Xcode
3. Drag `GoogleService-Info.plist` into Xcode under Runner
4. Ensure it's added to Runner target

### Web Setup

Update `web/index.html` with Firebase initialization:

```html
<script src="https://www.gstatic.com/firebasejs/10.7.0/firebase-app.js"></script>
<script src="https://www.gstatic.com/firebasejs/10.7.0/firebase-auth.js"></script>
<script src="https://www.gstatic.com/firebasejs/10.7.0/firebase-firestore.js"></script>
<script src="https://www.gstatic.com/firebasejs/10.7.0/firebase-database.js"></script>
<script src="https://www.gstatic.com/firebasejs/10.7.0/firebase-storage.js"></script>

<script>
  const firebaseConfig = {
    apiKey: "YOUR_WEB_API_KEY",
    authDomain: "flutterpay-b3e07.firebaseapp.com",
    projectId: "flutterpay-b3e07",
    storageBucket: "flutterpay-b3e07.appspot.com",
    messagingSenderId: "432926245490",
    appId: "1:432926245490:web:YOUR_WEB_APP_ID",
    measurementId: "YOUR_MEASUREMENT_ID"
  };

  firebase.initializeApp(firebaseConfig);
</script>
```

## Step 2: Deploy Firestore Security Rules

1. In Firebase Console, navigate to Firestore Database
2. Go to Rules tab
3. Copy the contents of `firestore.rules` file
4. Paste into the Rules editor
5. Click "Publish"

## Step 3: Create Firestore Collections

The collections will be created automatically when you insert the first document. Optionally, you can pre-create them:

1. Go to Firestore Database console
2. Click "Start collection"
3. Create these collections (in order):
   - `users`
   - `profiles`
   - `merchants`
   - `products`
   - `categories`
   - `orders`
   - `conversations`
   - `call_history`
   - `reviews`
   - `wallet`
   - `coupons`
   - `admin_settings`

## Step 4: Initialize Admin Settings

1. Go to Firestore Database
2. In `admin_settings` collection, create a document with ID: `global`
3. Add these fields:
   ```json
   {
     "platform_fee_percentage": 2.5,
     "dyte_api_key": "your_dyte_api_key",
     "agora_app_id": "your_agora_app_id",
     "maintenance_mode": false,
     "announcements": []
   }
   ```

## Step 5: Enable Firebase Authentication Methods

In Firebase Console → Authentication:

1. Enable "Email/Password" provider
2. (Optional) Enable "Google", "Apple", "Facebook" for social login
3. Configure email templates for password reset, email verification

## Step 6: Test Firebase Connection

Run the app:
```bash
flutter pub get
flutter run
```

Check logs for:
- ✅ "Firebase Core initialized"
- ✅ "Firestore configured with persistence enabled"
- ✅ "Firebase Auth persistence configured"
- ✅ "Firebase initialization completed successfully"

## Step 7: Data Migration (When Ready)

Run migration scripts to transfer data from Supabase to Firebase:
```bash
# Migration tools will be created in subsequent steps
dart run lib/core/services/migration/migrate_data.dart
```

## Environment Variables (Optional)

Create `.env` file for sensitive data:
```
FIREBASE_API_KEY=your_api_key
FIREBASE_AUTH_DOMAIN=your_auth_domain
FIREBASE_PROJECT_ID=flutterpay-b3e07
FIREBASE_STORAGE_BUCKET=flutterpay-b3e07.appspot.com
FIREBASE_MESSAGING_SENDER_ID=432926245490
```

## Firestore Index Creation

If you need composite indexes for complex queries, they'll be automatically created by Firestore when you run queries. You can also manually create them in Firebase Console if needed.

## Backup & Recovery

Enable Firestore backups in Firebase Console:
1. Navigate to Firestore Database
2. Go to Backups tab
3. Create a daily backup schedule
4. Store backups in Google Cloud Storage

## Troubleshooting

### "Permission denied" errors
- Ensure Firestore Security Rules are deployed correctly
- Check that user is authenticated
- Verify user's role in the database

### "Document not found" errors
- Ensure collections and documents are created
- Check document IDs match exactly (case-sensitive)
- Verify security rules allow read access

### "Quota exceeded" errors
- Check Firebase usage in Console
- Consider upgrading pricing plan if needed
- Implement caching and batching to reduce operations

### Connection timeout errors
- Check internet connectivity
- Verify Firebase project credentials are correct
- Ensure all API keys are valid

