# Firebase RTDB → Railway Migration Guide

## 🎯 **Problem Statement**

**Current Issue**: Firebase Realtime Database (RTDB) is NOT included in Spark (free) plan
- Online/presence status showing everyone as online (broken)
- RTDB quota exhausting quickly
- Need to migrate all RTDB features to self-hosted Railway solution

---

## 📊 **Current RTDB Usage**

### **1. Online/Presence Status** ❌ BROKEN
```
users/{userId}/presence
  - status: 'online' | 'offline'
  - lastSeen: timestamp
```

### **2. Unread Message Counts** ⚠️ USES RTDB
```
read_receipts/{convId}/unread_counts/{userId}: number
```

### **3. Wallet Balance Updates** ⚠️ USES RTDB
```
wallet_balance_updates/{userId}
  - balance: number
  - last_updated: timestamp
```

### **4. Deposit Notifications** ⚠️ USES RTDB
```
deposit_notifications/{userId}/{sessionId}
  - amount: number
  - status: string
```

### **5. Transaction Status** ⚠️ USES RTDB
```
bill_transaction_status/{transactionId}
  - status: string
  - progress_percentage: number
```

### **6. Bill Payment Processing** ⚠️ USES RTDB
```
bill_payment_processing/{transactionId}/progress
  - step: string
  - message: string
```

---

## ✅ **New Solution: Self-Hosted on Railway**

### **Architecture**

**Replace RTDB with:**
1. **Firestore** (for persistence & cross-instance sync)
2. **In-Memory Cache** (for speed within single Railway instance)
3. **REST API** (for Flutter to call directly)

**Benefits:**
- ✅ No RTDB costs
- ✅ Works on Firestore Spark plan
- ✅ Faster (direct Railway API calls)
- ✅ More reliable (no Firebase RTDB dependencies)
- ✅ Easier to scale

---

## 🔧 **Implementation**

### **Created Files:**

1. **`backend/src/realtime/presenceManager.ts`**
   - Online/offline status
   - Last seen timestamps
   - Typing indicators
   - Automatic offline detection (30s heartbeat timeout)

2. **`backend/src/realtime/unreadManager.ts`**
   - Per-conversation unread counts
   - Total unread count
   - Batch updates
   - Firestore-backed with in-memory cache

3. **`backend/src/routes/presence.ts`**
   - REST API endpoints for Flutter

---

## 📡 **New API Endpoints**

### **1. Heartbeat (Online Status)**
```http
POST /api/v1/presence/heartbeat
Authorization: Bearer {firebaseToken}

Body:
{
  "status": "online",
  "deviceId": "device123",
  "platform": "android"
}

Response:
{
  "success": true,
  "message": "Presence updated"
}
```

**Flutter Implementation:**
```dart
// Send heartbeat every 20 seconds while app is active
Timer.periodic(Duration(seconds: 20), (timer) {
  _httpClient.post(
    '$railwayUrl/api/v1/presence/heartbeat',
    headers: {'Authorization': 'Bearer $firebaseToken'},
    body: {
      'status': 'online',
      'deviceId': _deviceId,
      'platform': Platform.isAndroid ? 'android' : 'ios',
    },
  );
});

// Set offline when app goes to background
@override
void didChangeAppLifecycleState(AppLifecycleState state) {
  if (state == AppLifecycleState.paused) {
    _httpClient.post(
      '$railwayUrl/api/v1/presence/heartbeat',
      body: {'status': 'offline'},
    );
  }
}
```

---

### **2. Get User Presence**
```http
GET /api/v1/presence/{userId}
Authorization: Bearer {firebaseToken}

Response:
{
  "success": true,
  "presence": {
    "status": "online",
    "lastSeen": 1706789123456,
    "platform": "android"
  }
}
```

**Flutter Implementation:**
```dart
Future<UserPresence> getUserPresence(String userId) async {
  final response = await _httpClient.get(
    '$railwayUrl/api/v1/presence/$userId',
    headers: {'Authorization': 'Bearer $firebaseToken'},
  );
  
  final data = jsonDecode(response.body);
  return UserPresence.fromJson(data['presence']);
}
```

---

### **3. Get Multiple Users' Presence (Batch)**
```http
POST /api/v1/presence/batch
Authorization: Bearer {firebaseToken}

Body:
{
  "userIds": ["user1", "user2", "user3"]
}

Response:
{
  "success": true,
  "presence": {
    "user1": {"status": "online", "lastSeen": 1706789123456},
    "user2": {"status": "offline", "lastSeen": 1706789023456},
    "user3": {"status": "away", "lastSeen": 1706789223456}
  }
}
```

**Flutter Implementation:**
```dart
// In conversation list, get presence for all participants
Future<Map<String, UserPresence>> getBatchPresence(List<String> userIds) async {
  final response = await _httpClient.post(
    '$railwayUrl/api/v1/presence/batch',
    headers: {'Authorization': 'Bearer $firebaseToken'},
    body: {'userIds': userIds},
  );
  
  final data = jsonDecode(response.body);
  return (data['presence'] as Map).map(
    (key, value) => MapEntry(key, UserPresence.fromJson(value))
  );
}
```

---

### **4. Typing Indicators**
```http
POST /api/v1/presence/typing
Authorization: Bearer {firebaseToken}

Body:
{
  "conversationId": "conv123",
  "isTyping": true
}
```

**Flutter Implementation:**
```dart
// When user starts typing
TextField(
  onChanged: (text) {
    if (text.isNotEmpty && !_isTyping) {
      _isTyping = true;
      _httpClient.post(
        '$railwayUrl/api/v1/presence/typing',
        body: {
          'conversationId': _conversationId,
          'isTyping': true,
        },
      );
    }
  },
);

// Stop typing after 3 seconds of inactivity
_typingTimer?.cancel();
_typingTimer = Timer(Duration(seconds: 3), () {
  if (_isTyping) {
    _isTyping = false;
    _httpClient.post(
      '$railwayUrl/api/v1/presence/typing',
      body: {
        'conversationId': _conversationId,
        'isTyping': false,
      },
    );
  }
});
```

---

### **5. Get Unread Counts**
```http
GET /api/v1/presence/unread
Authorization: Bearer {firebaseToken}

Response:
{
  "success": true,
  "unread": {
    "conv1": 5,
    "conv2": 2,
    "conv3": 10
  },
  "total": 17
}
```

**Flutter Implementation:**
```dart
// Fetch unread counts on app startup
Future<UnreadData> getUnreadCounts() async {
  final response = await _httpClient.get(
    '$railwayUrl/api/v1/presence/unread',
    headers: {'Authorization': 'Bearer $firebaseToken'},
  );
  
  final data = jsonDecode(response.body);
  return UnreadData(
    conversationUnreads: Map<String, int>.from(data['unread']),
    total: data['total'],
  );
}
```

---

### **6. Mark as Read**
```http
POST /api/v1/presence/unread/reset
Authorization: Bearer {firebaseToken}

Body:
{
  "conversationId": "conv123"
}
```

**Flutter Implementation:**
```dart
// When user opens a conversation
Future<void> markConversationAsRead(String conversationId) async {
  await _httpClient.post(
    '$railwayUrl/api/v1/presence/unread/reset',
    headers: {'Authorization': 'Bearer $firebaseToken'},
    body: {'conversationId': conversationId},
  );
}
```

---

## 🔄 **Migration Steps**

### **Backend (Completed ✅)**
- [x] Create presenceManager.ts
- [x] Create unreadManager.ts
- [x] Create presence routes
- [x] Register routes in app.ts
- [ ] Deploy to Railway

### **Flutter (TODO)**
- [ ] Remove Firebase RTDB dependencies
- [ ] Implement heartbeat timer (20s interval)
- [ ] Call `/api/v1/presence/heartbeat` on app lifecycle changes
- [ ] Replace RTDB presence listeners with Railway API calls
- [ ] Update UI to show online/offline status from Railway API
- [ ] Implement typing indicators via Railway API
- [ ] Update unread count management to use Railway API

---

## 📱 **Flutter Code Changes Required**

### **1. Remove RTDB Dependencies**
```dart
// OLD (Firebase RTDB)
import 'package:firebase_database/firebase_database.dart';

// Remove all DatabaseReference usage
final presenceRef = FirebaseDatabase.instance.ref('users/$userId/presence');

// REMOVE THIS ❌
```

### **2. Add Railway API Service**
```dart
// NEW (Railway API)
class RailwayPresenceService {
  final String baseUrl;
  final String firebaseToken;
  
  RailwayPresenceService({
    required this.baseUrl,
    required this.firebaseToken,
  });
  
  Future<void> sendHeartbeat(String status) async {
    await http.post(
      Uri.parse('$baseUrl/api/v1/presence/heartbeat'),
      headers: {
        'Authorization': 'Bearer $firebaseToken',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'status': status,
        'deviceId': await _deviceId,
        'platform': Platform.isAndroid ? 'android' : 'ios',
      }),
    );
  }
  
  Future<UserPresence> getPresence(String userId) async {
    final response = await http.get(
      Uri.parse('$baseUrl/api/v1/presence/$userId'),
      headers: {'Authorization': 'Bearer $firebaseToken'},
    );
    return UserPresence.fromJson(jsonDecode(response.body)['presence']);
  }
  
  Future<Map<String, UserPresence>> getBatchPresence(List<String> userIds) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/v1/presence/batch'),
      headers: {
        'Authorization': 'Bearer $firebaseToken',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'userIds': userIds}),
    );
    
    final data = jsonDecode(response.body)['presence'] as Map;
    return data.map((k, v) => MapEntry(k, UserPresence.fromJson(v)));
  }
}
```

### **3. Add Heartbeat Timer**
```dart
class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  Timer? _heartbeatTimer;
  final _presenceService = RailwayPresenceService(
    baseUrl: 'https://your-railway-url.railway.app',
    firebaseToken: '', // Get from Firebase Auth
  );
  
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startHeartbeat();
  }
  
  void _startHeartbeat() {
    // Send heartbeat every 20 seconds
    _heartbeatTimer = Timer.periodic(Duration(seconds: 20), (timer) {
      _presenceService.sendHeartbeat('online');
    });
    
    // Initial heartbeat
    _presenceService.sendHeartbeat('online');
  }
  
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _presenceService.sendHeartbeat('online');
      _startHeartbeat();
    } else if (state == AppLifecycleState.paused) {
      _heartbeatTimer?.cancel();
      _presenceService.sendHeartbeat('offline');
    }
  }
  
  @override
  void dispose() {
    _heartbeatTimer?.cancel();
    _presenceService.sendHeartbeat('offline');
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
```

### **4. Update Conversation List**
```dart
// OLD (RTDB listener) ❌
StreamBuilder(
  stream: FirebaseDatabase.instance
    .ref('users/$userId/presence')
    .onValue,
  builder: (context, snapshot) {
    final isOnline = snapshot.data?.snapshot.value['status'] == 'online';
    return OnlineDot(isOnline: isOnline);
  },
)

// NEW (Railway API) ✅
FutureBuilder<UserPresence>(
  future: _presenceService.getPresence(userId),
  builder: (context, snapshot) {
    final isOnline = snapshot.data?.status == 'online';
    return OnlineDot(isOnline: isOnline);
  },
)

// OR use batch for efficiency
FutureBuilder<Map<String, UserPresence>>(
  future: _presenceService.getBatchPresence(allUserIds),
  builder: (context, snapshot) {
    final presenceMap = snapshot.data ?? {};
    return ListView.builder(
      itemBuilder: (context, index) {
        final userId = allUserIds[index];
        final isOnline = presenceMap[userId]?.status == 'online';
        return ConversationTile(
          isOnline: isOnline,
          lastSeen: presenceMap[userId]?.lastSeen,
        );
      },
    );
  },
)
```

---

## ⚡ **Performance Optimizations**

### **1. Batch Presence Queries**
Instead of fetching presence for each user individually:
```dart
// BAD ❌ (N queries)
for (final userId in userIds) {
  final presence = await getPresence(userId);
}

// GOOD ✅ (1 query)
final allPresence = await getBatchPresence(userIds);
```

### **2. Cache Presence Data**
```dart
class PresenceCache {
  final Map<String, CachedPresence> _cache = {};
  final Duration cacheDuration = Duration(seconds: 30);
  
  Future<UserPresence> getPresence(String userId) async {
    final cached = _cache[userId];
    if (cached != null && !cached.isExpired) {
      return cached.presence;
    }
    
    final presence = await _presenceService.getPresence(userId);
    _cache[userId] = CachedPresence(presence, DateTime.now());
    return presence;
  }
}
```

### **3. Debounce Heartbeats**
```dart
// Don't send heartbeat if one was sent < 15 seconds ago
DateTime? _lastHeartbeat;

Future<void> sendHeartbeat() async {
  final now = DateTime.now();
  if (_lastHeartbeat != null && 
      now.difference(_lastHeartbeat!) < Duration(seconds: 15)) {
    return; // Skip
  }
  
  _lastHeartbeat = now;
  await _presenceService.sendHeartbeat('online');
}
```

---

## 📊 **Firestore Quota Impact**

**Before (RTDB):**
- RTDB reads: Unlimited on paid plan, NOT available on Spark

**After (Firestore + Railway):**
- Firestore reads: ~5K/day (presence persistence only)
- Railway API calls: Unlimited (direct HTTP)
- **Total cost: $0** (within Spark limits)

**Breakdown:**
- Heartbeat writes: 1 write per 20s × users online = ~4,320 writes/user/day
- Presence queries: Cached for 30s, ~100 reads/user/day
- Unread updates: 1 write per message received
- **All within Firestore Spark limits** ✅

---

## 🚀 **Deployment**

1. **Backend deployment:**
   ```bash
   cd backend
   git add -A
   git commit -m "Add self-hosted presence and unread management"
   git push
   ```

2. **Wait for Railway to deploy** (~2-3 minutes)

3. **Test API endpoints:**
   ```bash
   curl -X POST https://your-railway-url.railway.app/api/v1/presence/heartbeat \
     -H "Authorization: Bearer YOUR_FIREBASE_TOKEN" \
     -H "Content-Type: application/json" \
     -d '{"status": "online"}'
   ```

4. **Update Flutter app** with new Railway API calls

5. **Remove Firebase RTDB dependency** from `pubspec.yaml`

---

## ✅ **Benefits Summary**

1. **No RTDB costs** - Works on Firestore Spark (free) plan
2. **More reliable** - Direct Railway API (no Firebase RTDB outages)
3. **Faster** - In-memory cache + Firestore persistence
4. **Easier debugging** - REST API with clear request/response
5. **Scalable** - Add Redis later for multi-instance support
6. **Better control** - Full control over presence logic

---

**Status**: Backend ✅ Ready | Flutter ⏳ Pending Changes
**Estimated Flutter Work**: 4-6 hours for experienced developer
**Breaking Changes**: Yes (requires Flutter code updates)
