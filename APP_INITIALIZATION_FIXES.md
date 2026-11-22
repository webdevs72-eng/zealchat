# App Initialization Timeout Fixes

## Problem
App was getting stuck on splash screen on newer Android versions due to:
- Contact permission requests hanging indefinitely
- FCM initialization blocking
- No timeout mechanisms for initialization tasks

## Solution
Added comprehensive timeout handling with graceful fallbacks to all initialization processes.

---

## Changes Made

### 1. Main App Initialization (`lib/main.dart`)

#### FCM Initialization Timeouts
- **Main initialization**: 15-second timeout
- **Topic subscriptions**: 10-second timeout
- Gracefully continues if FCM fails (not critical)
- Logs warnings instead of crashing

```dart
await fcmService.initialize().timeout(
  const Duration(seconds: 15),
  onTimeout: () {
    print('⚠️ [FCM-INIT] FCM initialization timed out');
    throw TimeoutException('FCM initialization timed out');
  },
);
```

#### Contacts Initialization Timeouts
- **Overall initialization**: 10-second timeout
- Gracefully continues if contacts fail (optional feature)
- Logs warnings instead of blocking app

```dart
await ContactsService.instance.initialize().timeout(
  const Duration(seconds: 10),
  onTimeout: () {
    appLogger.w('Contacts initialization timed out');
    return false;
  },
);
```

### 2. Contacts Service (`lib/core/services/contacts_service.dart`)

Added granular timeouts for each operation:

- **Permission status check**: 3-second timeout
- **Permission request**: 10-second timeout
- **Fetch contacts**: 10-second timeout

```dart
var permissionStatus = await Permission.contacts.status.timeout(
  const Duration(seconds: 3),
  onTimeout: () => PermissionStatus.denied,
);

permissionStatus = await Permission.contacts.request().timeout(
  const Duration(seconds: 10),
  onTimeout: () => PermissionStatus.denied,
);

final contacts = await FlutterContacts.getContacts(...).timeout(
  const Duration(seconds: 10),
  onTimeout: () => <Contact>[],
);
```

---

## Timeout Values

| Operation | Timeout | Reason |
|-----------|---------|--------|
| **FCM Initialization** | 15 seconds | Network-dependent, needs generous timeout |
| **FCM Topic Subscriptions** | 10 seconds | Multiple network calls |
| **Contacts Permission Check** | 3 seconds | Local check, should be fast |
| **Contacts Permission Request** | 10 seconds | User interaction, allow time for decision |
| **Contacts Fetch** | 10 seconds | Disk I/O, could be slow with many contacts |
| **Overall Contacts Init** | 10 seconds | Outer timeout for safety |

---

## Behavior on Timeout

### FCM Timeout
- ✅ App continues to main screen
- ⚠️ Warning logged to console
- 🔔 Push notifications may not work until retry
- 📱 Users can still use all core features

### Contacts Timeout
- ✅ App continues to main screen
- ⚠️ Warning logged to console
- 👥 Contact names won't show in user lists
- 📱 Users can still use all features

---

## Testing Scenarios

### ✅ All initialization succeeds
- App loads normally
- FCM and contacts work perfectly

### ✅ FCM fails/times out
- App loads without push notifications
- User can still use messaging, payments, etc.

### ✅ Contacts fail/times out
- App loads without contact name resolution
- User can still use all features

### ✅ Both fail
- App still loads successfully
- Core features work (auth, wallet, messages)
- Non-critical features gracefully disabled

---

## Android Version Compatibility

These changes specifically address issues with:
- ✅ Android 14 (API 34) - Stricter permission handling
- ✅ Android 13 (API 33) - New notification permissions
- ✅ Android 12+ - Background restrictions
- ✅ Devices with aggressive battery optimization

---

## Logs to Monitor

### Success Path
```
✅ [FCM-INIT] FCM Service initialized successfully
✅ [FCM-INIT] Subscribed to all announcement topics
✅ [CONTACTS-INIT] Contacts Service initialized
```

### Timeout Path
```
⚠️ [FCM-INIT] FCM initialization timed out after 15 seconds
⚠️ [CONTACTS-INIT] Contacts initialization timed out after 10 seconds
```

### Error Path
```
❌ [FCM-INIT] Failed to initialize FCM: <error>
❌ [CONTACTS-INIT] Contacts Service initialization failed: <error>
```

---

## Future Improvements

1. **Retry mechanism**: Add exponential backoff retry for failed initializations
2. **User notification**: Show subtle toast when services fail to initialize
3. **Manual retry**: Add settings option to manually retry failed services
4. **Health check**: Periodic background check to retry failed services
5. **Analytics**: Track initialization failure rates to identify patterns

---

## Files Modified

1. `lib/main.dart` - Added timeouts to background initialization
2. `lib/core/services/contacts_service.dart` - Added granular timeouts to each step

## Impact

- **No breaking changes** - All changes are additive
- **Backward compatible** - Works on all Android versions
- **Improved UX** - No more stuck splash screens
- **Better logging** - Clear visibility into initialization issues
