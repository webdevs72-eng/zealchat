# Online Presence System - Simplified

## Simple Rule
- **App Running (any screen)** = User ONLINE
- **App Closed/Backgrounded** = User OFFLINE

## How It Works

### 1. App Starts
- User logs in
- `PresenceService.initialize(userId)` is called
- Connects to Firebase RTDB `.info/connected`
- When connected, writes `presence/{userId}/online = true`
- Sets up `onDisconnect()` handler for automatic offline on connection loss

### 2. App Running
- User stays ONLINE as long as app is in foreground
- Connection maintained to RTDB
- If connection drops and reconnects, auto-sets online again

### 3. App Goes to Background
- `AppLifecycleState.paused` or `.detached` triggers
- Calls `PresenceService.setOffline()`
- Writes `presence/{userId}/online = false` with timestamp

### 4. App Returns to Foreground
- `AppLifecycleState.resumed` triggers
- Calls `PresenceService.initialize(userId)` again
- User set back to ONLINE

### 5. App Force Closed
- Widget `dispose()` called
- Calls `PresenceService.dispose()`
- Sets offline before cleanup
- If network unavailable, RTDB `onDisconnect()` auto-sets offline

## RTDB Structure
```
presence/
  {userId}/
    online: true/false
    last_seen: 1234567890  // Unix timestamp in milliseconds
```

## Console Logging

All presence operations are logged with clear boundaries:
```
═══════════════════════════════════════════════════════
🟢 [PresenceService] initialize() called
   userId: abc123
   ...
═══════════════════════════════════════════════════════
```

Look for these emoji in logs:
- 🟢 = Initialize
- 🔴 = Set offline
- 🔌 = Connection state change
- 📱 = App lifecycle change
- 🛑 = Dispose
- ✅ = Success
- ❌ = Error
- ⚠️ = Warning
- 👀 = Stream watching

## Files Changed
1. `lib/features/authentication/services/presence_service.dart` - Simplified with extensive logging
2. `lib/app/app.dart` - Simplified lifecycle handling with extensive logging
3. `database.rules.json` - Fixed indexOn fields

## Testing

Run the app and watch the console. You'll see exactly when presence changes:

```bash
flutter run --release
```

When testing, look for the log patterns:
1. **App launch** → `🟢 [PresenceService] initialize()` → `🔌 CONNECTED`
2. **Lock screen** → `📱 APP PAUSED` → `🔴 setOffline()`
3. **Unlock** → `📱 APP RESUMED` → `🟢 initialize()`
4. **Force close** → `🛑 Widget disposing` → `🔴 setOffline()`

## Troubleshooting

If presence not working:
1. Check console logs - every operation is logged
2. Check RTDB rules deployed: `firebase deploy --only database`
3. Check Firebase console → Realtime Database → Data → `presence/{userId}`
4. Verify user is logged in: logs will show `userId: xxx`
5. Check network connection: logs show `🔌 Connection state: true/false`

