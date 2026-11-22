# Firebase Web Platform Fixes

## Issues Fixed

### 1. Firebase Realtime Database URL Missing (Web)
**Fixed:** Added `databaseURL` to web platform configuration in `lib/firebase_options.dart`

### 2. Firestore Stream Timeouts
**Fixed:** Removed aggressive 30-second timeouts from:
- Conversations stream
- Messages stream

### 3. Profile Fetch Timeouts
**Fixed:** Increased profile fetch timeout from 10s to 30s

---

## Firebase Storage CORS Configuration (Web Platform)

The CORS errors you're seeing are because Firebase Storage needs to be configured to allow requests from your localhost during development.

### Solution: Configure CORS for Firebase Storage

1. **Create a `cors.json` file** with this content:

```json
[
  {
    "origin": ["*"],
    "method": ["GET", "HEAD"],
    "maxAgeSeconds": 3600
  }
]
```

2. **Install Google Cloud SDK** (if not already installed):
   - Download from: https://cloud.google.com/sdk/docs/install
   - Or use: `choco install gcloudsdk` (Windows with Chocolatey)

3. **Authenticate with your Firebase project**:
```bash
gcloud auth login
gcloud config set project flutterpay-b3e07
```

4. **Apply CORS configuration to your Firebase Storage bucket**:
```bash
gsutil cors set cors.json gs://flutterpay-b3e07.appspot.com
```

5. **Verify CORS configuration**:
```bash
gsutil cors get gs://flutterpay-b3e07.appspot.com
```

### Alternative: Production-Ready CORS Configuration

For production, restrict origins to your actual domain:

```json
[
  {
    "origin": [
      "http://localhost:8080",
      "https://yourdomain.com"
    ],
    "method": ["GET", "HEAD", "PUT", "POST", "DELETE"],
    "maxAgeSeconds": 3600,
    "responseHeader": ["Content-Type"]
  }
]
```

---

## Testing

After applying these fixes:

1. **Hot restart** the Flutter web app (not hot reload)
2. Clear browser cache or use incognito mode
3. Check that:
   - Messages load without timeout errors
   - Profile avatars load without CORS errors
   - Chat images display correctly
   - Presence service initializes without database errors

---

## Notes

- The CORS configuration is **only needed for web platform**
- Android and iOS apps are not affected by CORS
- In production, deploy to Firebase Hosting which automatically handles CORS
