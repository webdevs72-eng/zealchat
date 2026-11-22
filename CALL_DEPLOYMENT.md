# 🚀 Voice Call System - Deployment Guide

## Pre-Deployment Checklist

### ✅ Code Review
- [ ] All console.log/print statements reviewed
- [ ] Error handling implemented for all failure scenarios
- [ ] Memory leaks checked (especially LiveKit connections)
- [ ] No hardcoded credentials or tokens
- [ ] All TODO comments resolved

### ✅ Configuration
- [ ] LiveKit server URL configured in admin panel
- [ ] LiveKit API keys configured (not committed to git)
- [ ] Firebase project configured (google-services.json)
- [ ] Cloud Functions environment variables set

### ✅ Permissions
- [ ] AndroidManifest.xml has all required permissions
- [ ] Info.plist has microphone usage description
- [ ] Runtime permissions requested in app

### ✅ Testing
- [ ] All 15 test cases passed (see CALL_SYSTEM_TESTING.md)
- [ ] Tested on Android 10, 11, 12, 13, 14
- [ ] Tested on iOS 14, 15, 16 (if applicable)
- [ ] Battery usage acceptable (<10%/hour)
- [ ] Memory usage acceptable (<200MB)

---

## Step 1: Deploy Cloud Functions

### Install Dependencies
```bash
cd functions
npm install
```

### Deploy Functions
```bash
# Deploy all call-related functions
firebase deploy --only functions:sendIncomingCallNotification,functions:updateCallNotification,functions:cleanupOldCalls

# Expected output:
✔ functions[sendIncomingCallNotification(us-central1)] Successful update operation.
✔ functions[updateCallNotification(us-central1)] Successful update operation.
✔ functions[cleanupOldCalls(us-central1)] Successful update operation.
```

### Verify Deployment
```bash
# Check function logs
firebase functions:log --only sendIncomingCallNotification

# Test manually
# Make a test call and check logs
```

---

## Step 2: Update Firestore Indexes

### Check Required Indexes

The call system requires these Firestore indexes:

```
Collection: calls
Fields:
  - receiver_id (Ascending)
  - status (Ascending)
  - created_at (Descending)

Collection: calls
Fields:
  - ended_at (Ascending)
```

### Create Indexes

**Option A: Automatic (Recommended)**
1. Make a call in the app
2. Check Firestore console for index creation prompts
3. Click "Create Index"

**Option B: Manual**
```bash
# Create firestore.indexes.json
{
  "indexes": [
    {
      "collectionGroup": "calls",
      "queryScope": "COLLECTION",
      "fields": [
        { "fieldPath": "receiver_id", "order": "ASCENDING" },
        { "fieldPath": "status", "order": "ASCENDING" },
        { "fieldPath": "created_at", "order": "DESCENDING" }
      ]
    },
    {
      "collectionGroup": "calls",
      "queryScope": "COLLECTION",
      "fields": [
        { "fieldPath": "ended_at", "order": "ASCENDING" }
      ]
    }
  ]
}

# Deploy
firebase deploy --only firestore:indexes
```

---

## Step 3: Configure LiveKit

### Option A: Self-Hosted LiveKit

**Install LiveKit Server:**
```bash
docker run --rm \
  -p 7880:7880 \
  -p 7881:7881 \
  -p 7882:7882/udp \
  -e LIVEKIT_KEYS="APIkey: secretkey" \
  livekit/livekit-server:latest
```

**Configure in Admin Panel:**
1. Open app as admin
2. Go to Settings → LiveKit
3. Enter:
   - URL: `wss://your-server.com`
   - API Key: `APIkey`
   - API Secret: `secretkey`

### Option B: LiveKit Cloud

1. Sign up at [livekit.io](https://livekit.io)
2. Create a project
3. Copy:
   - WebSocket URL
   - API Key
   - API Secret
4. Configure in admin panel

---

## Step 4: Build Release APK/IPA

### Android APK

```bash
# Clean build
flutter clean
flutter pub get

# Build release APK
flutter build apk --release

# Output: build/app/outputs/flutter-apk/app-release.apk
```

### Android App Bundle (for Play Store)

```bash
flutter build appbundle --release

# Output: build/app/outputs/bundle/release/app-release.aab
```

### iOS IPA

```bash
flutter build ipa --release

# Follow Xcode instructions for signing
```

---

## Step 5: Test in Production Environment

### Pre-Release Testing

1. **Install release build on test devices**
```bash
# Android
adb install build/app/outputs/flutter-apk/app-release.apk

# iOS
# Use TestFlight
```

2. **Run all test cases**
   - Complete checklist in CALL_SYSTEM_TESTING.md
   - Test with real network conditions
   - Test across different Android versions

3. **Monitor Firebase Console**
   - Check Cloud Function invocations
   - Verify no errors in logs
   - Check Firestore writes

4. **Performance Testing**
   - Test 10-minute call for battery drain
   - Test 1-hour call for stability
   - Monitor memory usage

---

## Step 6: Monitor After Deployment

### Firebase Console Monitoring

**Cloud Functions:**
- Dashboard → Functions → sendIncomingCallNotification
- Check: Invocations, Errors, Execution time

**Firestore:**
- Database → calls collection
- Monitor: Document counts, Query performance

**Firebase Analytics:**
- Events → Track custom events:
  - `call_initiated`
  - `call_answered`
  - `call_declined`
  - `call_ended`

### Error Tracking

**Setup Crashlytics:**
```dart
// main.dart
FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterError;

// Log non-fatal errors
FirebaseCrashlytics.instance.log('Call started');
FirebaseCrashlytics.instance.recordError(error, stackTrace);
```

**Custom Logs:**
```dart
// Log call events
FirebaseAnalytics.instance.logEvent(
  name: 'call_initiated',
  parameters: {
    'call_id': callId,
    'call_type': 'voice',
  },
);
```

---

## Step 7: User Communication

### Release Notes

```markdown
## Version X.X.X - Voice Calls Feature

### New Features
✨ Voice calling - Call any user with crystal-clear audio
📞 Incoming call notifications - Receive calls even when app is closed
🔊 Speaker phone control - Toggle between earpiece and speaker
📱 Background calls - Calls continue when you minimize the app
🔄 Auto-reconnection - Calls resume if your internet drops briefly

### How to Use
1. Open any conversation
2. Tap the phone icon
3. Wait for them to answer
4. Enjoy your call!

### Tips
- Make sure you have a stable internet connection
- Grant microphone permission when prompted
- Calls work over WiFi or mobile data
- Speaker is enabled by default for comfort

### Known Limitations
- Maximum call duration: 4 hours
- Both users must be online to call
- Video calls coming soon!
```

### In-App Tutorial

Consider adding a one-time tutorial:
1. Shows where the call button is
2. Explains how to answer calls
3. Shows how to use speaker and mute
4. Mentions background calling

---

## Step 8: Rollout Strategy

### Phase 1: Beta Testing (1 week)
- Release to 10-20 beta testers
- Collect feedback
- Monitor crash reports
- Fix critical bugs

### Phase 2: Soft Launch (1-2 weeks)
- Release to 10% of users
- Monitor server load
- Check Cloud Function costs
- Verify no major issues

### Phase 3: Full Rollout
- Release to all users
- Announce feature prominently
- Monitor support requests
- Prepare for scaling if needed

---

## Troubleshooting Common Deployment Issues

### Issue: Cloud Function fails to deploy

**Error:** `Deployment error: Function not found`

**Solution:**
```bash
# Check IAM permissions
firebase projects:list

# Ensure you're logged in
firebase login

# Try deploying with verbose logging
firebase deploy --only functions --debug
```

### Issue: Calls work locally but not in production

**Check:**
1. LiveKit server accessible from internet?
2. Firewall rules allow WebRTC ports?
3. SSL certificate valid?
4. API keys correct in production?

**Solution:**
```bash
# Test LiveKit connectivity
curl -I https://your-livekit-server.com

# Should return 200 OK
```

### Issue: High Cloud Function costs

**Analyze:**
```bash
# Check invocation count
firebase functions:log --only sendIncomingCallNotification --limit 1000

# Look for unnecessary invocations
```

**Optimize:**
- Add function-level caching
- Reduce FCM retries
- Clean up old call documents more aggressively

### Issue: Incoming calls delayed

**Check:**
1. FCM token fresh in Firestore?
2. Cloud Function execution time?
3. User's device has good connectivity?

**Debug:**
```javascript
// Add timing logs to Cloud Function
console.log(`[Timing] Start: ${Date.now()}`);
// ... your code
console.log(`[Timing] FCM sent: ${Date.now()}`);
```

---

## Rollback Plan

If critical issues arise:

### Quick Rollback
```bash
# Revert Cloud Functions to previous version
firebase deploy --only functions --force

# Or disable specific function
firebase functions:delete sendIncomingCallNotification
```

### Feature Flag (Future)
```dart
// Use Remote Config to disable calling
final enableCalling = RemoteConfig.instance.getBool('enable_calling');

if (!enableCalling) {
  // Hide call buttons
}
```

---

## Cost Estimation

### Firebase Cloud Functions
- **Free tier:** 2M invocations/month
- **Paid:** $0.40 per million invocations
- **Estimate:** ~$5-20/month for 1000 active users

### LiveKit Cloud
- **Free tier:** 10,000 minutes/month
- **Paid:** $0.015 per participant-minute
- **Estimate:** ~$50-200/month for 1000 active users (avg 3min calls)

### Firebase Hosting (for static assets)
- **Negligible** - mostly bandwidth

### Total Estimated Cost
- **Small scale (100 users):** ~$5-10/month
- **Medium scale (1000 users):** ~$50-100/month
- **Large scale (10,000 users):** ~$500-1000/month

---

## Scaling Considerations

### When to Scale

Signs you need to scale:
- LiveKit server CPU >70%
- Cloud Function errors >1%
- Call quality complaints
- >1000 concurrent calls

### How to Scale

**LiveKit:**
- Use LiveKit Cloud (auto-scales)
- Or add more self-hosted instances with load balancer

**Cloud Functions:**
- Auto-scales by default
- Increase memory allocation if timeouts occur
- Consider moving to Cloud Run for more control

**Firestore:**
- Auto-scales by default
- Monitor quotas in Firebase Console
- Add composite indexes as needed

---

## Security Checklist

- [ ] FCM tokens not exposed in API responses
- [ ] LiveKit tokens expire after 1 hour
- [ ] Call documents have proper security rules
- [ ] No sensitive data in Cloud Function logs
- [ ] HTTPS enforced for all connections
- [ ] User permissions checked before calls
- [ ] Rate limiting on call creation

### Firestore Security Rules

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /calls/{callId} {
      // Only participants can read
      allow read: if request.auth != null && 
        (resource.data.caller_id == request.auth.uid || 
         resource.data.receiver_id == request.auth.uid);
      
      // Only caller can create
      allow create: if request.auth != null && 
        request.resource.data.caller_id == request.auth.uid;
      
      // Only participants can update
      allow update: if request.auth != null && 
        (resource.data.caller_id == request.auth.uid || 
         resource.data.receiver_id == request.auth.uid);
      
      // No one can delete (for audit trail)
      allow delete: if false;
    }
  }
}
```

---

## Success Metrics

### Track These KPIs

| Metric | Target | Formula |
|--------|--------|---------|
| Call Success Rate | >95% | (Successful calls / Total calls) × 100 |
| Connection Time | <3s | Avg time from call initiate to connected |
| Call Duration | >3min | Avg duration of successful calls |
| Reconnection Rate | <5% | (Reconnections / Total calls) × 100 |
| User Satisfaction | >4/5 | From in-app survey |
| Error Rate | <1% | (Failed calls / Total calls) × 100 |

### Firebase Analytics Events

```dart
// Log call events
FirebaseAnalytics.instance.logEvent(
  name: 'call_initiated',
  parameters: {'duration': callDuration},
);

FirebaseAnalytics.instance.logEvent(
  name: 'call_quality',
  parameters: {'rating': userRating},
);
```

---

## Post-Deployment Tasks

### Day 1
- [ ] Monitor Cloud Function logs for errors
- [ ] Check Crashlytics for crashes
- [ ] Respond to user feedback quickly
- [ ] Verify notification delivery rate

### Week 1
- [ ] Analyze call success rate
- [ ] Review battery usage reports
- [ ] Optimize based on metrics
- [ ] Update documentation if needed

### Month 1
- [ ] Clean up old call data (>30 days)
- [ ] Review server costs vs budget
- [ ] Plan optimizations if needed
- [ ] Survey users for feedback

---

## Congratulations! 🎉

Your voice call system is now live. Keep monitoring and improving based on user feedback and metrics.

**Support Resources:**
- LiveKit Docs: https://docs.livekit.io
- Firebase Support: https://firebase.google.com/support
- Flutter Issues: https://github.com/flutter/flutter/issues

**Need Help?**
Check VOICE_CALL_SYSTEM.md for architecture details and troubleshooting.
