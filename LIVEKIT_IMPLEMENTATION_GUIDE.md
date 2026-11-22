# LiveKit Implementation Guide - Complete Self-Hosted Solution

## 📋 Research Summary

Based on official LiveKit documentation and production deployments, here's the complete implementation plan for a **free, unlimited, self-hosted** WhatsApp-style calling system.

---

## 🎯 System Architecture

```
┌─────────────────┐
│  Flutter App    │
│  (Android/iOS)  │
└────────┬────────┘
         │ WSS + Token
         ▼
┌─────────────────┐      ┌──────────────────┐
│   Caddy/nginx   │─────▶│  LiveKit Server  │
│   (TLS Proxy)   │      │   (Port 7880)    │
└─────────────────┘      └────────┬─────────┘
                                  │
                         ┌────────┴────────┐
                         │  UDP Media Ports │
                         │  50000 - 60000   │
                         └──────────────────┘
         ▲
         │ Token Request
         │
┌────────┴────────┐
│ Cloud Functions │
│  (Token Gen)    │
└─────────────────┘
```

---

## 🔧 Part 1: VPS Configuration (Your Server)

### **Server: call.zealmessenger.chat (185.174.252.82)**

### Step 1: Install LiveKit Server

```bash
# SSH into your VPS
ssh root@call.zealmessenger.chat

# Stop and remove old Jitsi (optional - or keep on different ports)
cd /opt/zealchat/docker-jitsi-meet-stable-11248-2
docker compose down

# Create LiveKit directory
mkdir -p /opt/livekit
cd /opt/livekit

# Generate API keys
docker run --rm livekit/livekit-server generate-keys

# Save output - you'll get something like:
# API Key: zealchat-xxxxxxx
# API Secret: yyyyyyyyyyyyyyyyyyy
```

### Step 2: Create LiveKit Configuration

**File: `/opt/livekit/livekit.yaml`**

```yaml
# LiveKit Server Configuration for ZealChat
port: 7880
bind_addresses:
  - "0.0.0.0"

# RTC Configuration (WebRTC media)
rtc:
  # UDP ports for media traffic - CRITICAL!
  port_range_start: 50000
  port_range_end: 60000
  
  # Use external IP (your VPS public IP)
  use_external_ip: true
  
  # TCP fallback port (for users behind restrictive firewalls)
  tcp_port: 7881
  
  # Main UDP port for STUN/TURN
  udp_port: 7882
  
  # STUN servers (for NAT traversal)
  stun_servers:
    - stun.l.google.com:19302
  
  # Enable ICE-TCP as fallback
  use_ice_tcp: true

# API Keys (from generate-keys command)
keys:
  # Replace with YOUR generated keys
  zealchat-XXXXXX: YOUR_SECRET_HERE_FROM_GENERATE_KEYS

# Logging
log_level: info
log_file: /livekit/logs/livekit.log

# Limits (adjust based on your VPS resources)
limit:
  # Max participants per room (group calls)
  num_tracks: 500
  
  # Max bytes/sec per participant
  bytes_per_sec: 1000000

# TURN server (optional, for restrictive NATs)
# turn:
#   enabled: true
#   domain: turn.zealmessenger.chat
#   tls_port: 5349
#   udp_port: 3478
#   external_tls: true

# Room settings
room:
  # Auto-create rooms
  auto_create: true
  
  # Empty room timeout (10 minutes)
  empty_timeout: 600s
  
  # Participant timeout (30 seconds)
  departure_timeout: 30s

# Enable WebSocket compression
websocket:
  use_compression: true

# Developer mode (disable in production)
dev_mode: false
```

### Step 3: Create Docker Compose

**File: `/opt/livekit/docker-compose.yaml`**

```yaml
version: '3.8'

services:
  # LiveKit Server
  livekit:
    image: livekit/livekit-server:latest
    container_name: livekit-server
    restart: unless-stopped
    network_mode: host  # CRITICAL: Required for UDP port range
    volumes:
      - ./livekit.yaml:/livekit.yaml
      - ./logs:/livekit/logs
    command: --config /livekit.yaml
    environment:
      - TZ=Africa/Lagos  # Your timezone
    logging:
      driver: "json-file"
      options:
        max-size: "10m"
        max-file: "3"

  # Caddy reverse proxy (for HTTPS/WSS)
  caddy:
    image: caddy:latest
    container_name: livekit-caddy
    restart: unless-stopped
    ports:
      - "80:80"
      - "443:443"
    volumes:
      - ./Caddyfile:/etc/caddy/Caddyfile
      - caddy_data:/data
      - caddy_config:/config
    logging:
      driver: "json-file"
      options:
        max-size: "10m"
        max-file: "3"

volumes:
  caddy_data:
  caddy_config:
```

### Step 4: Create Caddy Configuration

**File: `/opt/livekit/Caddyfile`**

```
call.zealmessenger.chat {
  # Automatic HTTPS with Let's Encrypt
  
  # WebSocket upgrade for LiveKit signaling
  reverse_proxy localhost:7880 {
    header_up X-Real-IP {remote_host}
    header_up X-Forwarded-For {remote_host}
    header_up X-Forwarded-Proto {scheme}
  }
  
  # Enable CORS for web clients (if needed)
  header Access-Control-Allow-Origin *
  header Access-Control-Allow-Methods "GET, POST, OPTIONS"
  header Access-Control-Allow-Headers *
  
  # Logging
  log {
    output file /var/log/caddy/access.log
    format json
  }
}
```

### Step 5: Configure Firewall

```bash
# Allow LiveKit ports
ufw allow 7880/tcp    # Signaling (internal, proxied by Caddy)
ufw allow 7881/tcp    # TCP fallback
ufw allow 7882/udp    # UDP signaling
ufw allow 50000:60000/udp  # Media ports (CRITICAL!)
ufw allow 80/tcp      # HTTP (Caddy)
ufw allow 443/tcp     # HTTPS (Caddy)

# Reload firewall
ufw reload
ufw status
```

### Step 6: Start LiveKit

```bash
cd /opt/livekit

# Create logs directory
mkdir -p logs

# Start services
docker compose up -d

# Check logs
docker logs livekit-server -f
docker logs livekit-caddy -f

# Verify LiveKit is running
curl http://localhost:7880
# Should return LiveKit server info

# Verify external access
curl https://call.zealmessenger.chat
# Should return LiveKit info over HTTPS
```

---

## 📱 Part 2: Flutter App Integration

### Step 1: Add Dependencies

**File: `pubspec.yaml`**

```yaml
dependencies:
  # Replace jitsi_meet_flutter_sdk
  livekit_client: ^2.2.0  # Latest stable version
  
  # Permissions
  permission_handler: ^11.3.1
  
  # Keep existing
  cloud_firestore: ^5.7.0
  cloud_functions: ^5.2.0
  firebase_auth: ^5.3.4
```

```bash
flutter pub get
```

### Step 2: Platform Permissions

**Android: `android/app/src/main/AndroidManifest.xml`**

```xml
<manifest>
  <uses-permission android:name="android.permission.INTERNET" />
  <uses-permission android:name="android.permission.CAMERA" />
  <uses-permission android:name="android.permission.RECORD_AUDIO" />
  <uses-permission android:name="android.permission.MODIFY_AUDIO_SETTINGS" />
  <uses-permission android:name="android.permission.BLUETOOTH" android:maxSdkVersion="30" />
  <uses-permission android:name="android.permission.BLUETOOTH_CONNECT" />
  
  <application>
    <!-- Existing config -->
  </application>
</manifest>
```

**iOS: `ios/Runner/Info.plist`**

```xml
<key>NSCameraUsageDescription</key>
<string>ZealChat needs camera access for video calls</string>
<key>NSMicrophoneUsageDescription</key>
<string>ZealChat needs microphone access for voice and video calls</string>
<key>UIBackgroundModes</key>
<array>
  <string>audio</string>
  <string>voip</string>
</array>
```

### Step 3: Create LiveKit Service

**File: `lib/features/calls/services/livekit_call_service.dart`**

```dart
import 'package:livekit_client/livekit_client.dart';
import 'package:logger/logger.dart';

class LiveKitCallService {
  static final LiveKitCallService _instance = LiveKitCallService._internal();
  factory LiveKitCallService() => _instance;
  LiveKitCallService._internal();

  final Logger _logger = Logger();
  final Room _room = Room();
  
  bool _isConnected = false;
  String? _currentRoomName;

  /// Connect to a LiveKit room
  Future<void> connect({
    required String url,           // wss://call.zealmessenger.chat
    required String token,         // JWT from cloud function
    required String roomName,
    required bool enableVideo,
    required bool enableAudio,
  }) async {
    try {
      _logger.i('🔗 Connecting to LiveKit room: $roomName');
      _logger.i('   URL: $url');
      _logger.i('   Video: $enableVideo, Audio: $enableAudio');

      // Connect to room - ONE LINE!
      await _room.connect(url, token);
      
      _isConnected = true;
      _currentRoomName = roomName;

      // Enable local tracks
      await _room.localParticipant?.setMicrophoneEnabled(enableAudio);
      await _room.localParticipant?.setCameraEnabled(enableVideo);

      // Set up event listeners
      _setupEventListeners();

      _logger.i('✅ Connected to LiveKit room successfully');
    } catch (e, stack) {
      _logger.e('❌ Failed to connect to LiveKit', error: e, stackTrace: stack);
      rethrow;
    }
  }

  /// Setup event listeners
  void _setupEventListeners() {
    // Participant joined
    _room.addListener(() {
      _logger.i('📊 Room state changed');
      _logger.i('   Participants: ${_room.remoteParticipants.length + 1}');
    });
  }

  /// Toggle microphone
  Future<void> setMicrophoneEnabled(bool enabled) async {
    await _room.localParticipant?.setMicrophoneEnabled(enabled);
    _logger.i('🎤 Microphone ${enabled ? "enabled" : "disabled"}');
  }

  /// Toggle camera
  Future<void> setCameraEnabled(bool enabled) async {
    await _room.localParticipant?.setCameraEnabled(enabled);
    _logger.i('📹 Camera ${enabled ? "enabled" : "disabled"}');
  }

  /// Switch camera (front/back)
  Future<void> switchCamera() async {
    final localParticipant = _room.localParticipant;
    if (localParticipant == null) return;

    final videoTrack = localParticipant.videoTrackPublications.firstOrNull?.track;
    if (videoTrack is LocalVideoTrack) {
      await videoTrack.setCameraPosition(
        videoTrack.currentPosition == CameraPosition.front
            ? CameraPosition.back
            : CameraPosition.front,
      );
      _logger.i('📷 Camera switched');
    }
  }

  /// Disconnect from room
  Future<void> disconnect() async {
    try {
      _logger.i('👋 Disconnecting from LiveKit room');
      await _room.disconnect();
      _isConnected = false;
      _currentRoomName = null;
      _logger.i('✅ Disconnected successfully');
    } catch (e) {
      _logger.e('❌ Error disconnecting', error: e);
    }
  }

  /// Get local video track widget
  Widget? getLocalVideoWidget() {
    final localParticipant = _room.localParticipant;
    if (localParticipant == null) return null;

    final videoTrack = localParticipant.videoTrackPublications.firstOrNull?.track;
    if (videoTrack == null) return null;

    return VideoTrackRenderer(
      videoTrack as VideoTrack,
      fit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
    );
  }

  /// Get remote video tracks
  List<Widget> getRemoteVideoWidgets() {
    return _room.remoteParticipants.values
        .expand((participant) => participant.videoTrackPublications)
        .where((pub) => pub.track != null)
        .map((pub) => VideoTrackRenderer(
              pub.track as VideoTrack,
              fit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
            ))
        .toList();
  }

  // Getters
  bool get isConnected => _isConnected;
  String? get currentRoomName => _currentRoomName;
  Room get room => _room;
}
```

---

## ☁️ Part 3: Cloud Functions (Token Generation)

### File: `functions/src/calls/livekitCallFunctions.ts`

```typescript
import { onCall, HttpsError } from "firebase-functions/v2/https";
import { defineSecret } from "firebase-functions/params";
import * as admin from "firebase-admin";
import { AccessToken } from "livekit-server-sdk";

const db = admin.firestore();

// LiveKit Configuration
const LIVEKIT_URL = "wss://call.zealmessenger.chat";
const LIVEKIT_API_KEY = defineSecret("LIVEKIT_API_KEY");
const LIVEKIT_API_SECRET = defineSecret("LIVEKIT_API_SECRET");

/**
 * Create a new call and generate LiveKit token
 */
export const createLiveKitCall = onCall(
  {
    secrets: [LIVEKIT_API_KEY, LIVEKIT_API_SECRET],
    enforceAppCheck: true,
  },
  async (request) => {
    const callerId = request.auth?.uid;
    if (!callerId) {
      throw new HttpsError("unauthenticated", "User must be authenticated");
    }

    const { receiverId, callType } = request.data; // 'audio' or 'video'

    console.log(`📞 Creating LiveKit call: ${callerId} → ${receiverId} (${callType})`);

    // Generate unique room name
    const roomName = `zc_${Date.now()}_${callerId.substring(0, 8)}`;

    // Get user names
    const [callerSnap, receiverSnap] = await Promise.all([
      db.collection("users").doc(callerId).get(),
      db.collection("users").doc(receiverId).get(),
    ]);

    const callerName = callerSnap.data()?.displayName || "User";
    const receiverName = receiverSnap.data()?.displayName || "User";

    // Generate token for caller
    const callerToken = new AccessToken(
      LIVEKIT_API_KEY.value(),
      LIVEKIT_API_SECRET.value(),
      {
        identity: callerId,
        name: callerName,
      }
    );
    callerToken.addGrant({
      roomJoin: true,
      room: roomName,
      canPublish: true,
      canSubscribe: true,
      canPublishData: true,
    });

    const callerJwt = await callerToken.toJwt();

    // Create call document
    const callRef = await db.collection("calls").add({
      roomName,
      callerId,
      receiverId,
      callType,
      status: "ringing",
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      sdkType: "livekit",
      participants: {
        [callerId]: {
          status: "ringing",
          role: "caller",
        },
        [receiverId]: {
          status: "ringing",
          role: "receiver",
        },
      },
    });

    console.log(`✅ Call created: ${callRef.id}`);

    return {
      callId: callRef.id,
      roomName,
      token: callerJwt,
      url: LIVEKIT_URL,
    };
  }
);

/**
 * Get LiveKit token for joining a call
 */
export const getLiveKitToken = onCall(
  {
    secrets: [LIVEKIT_API_KEY, LIVEKIT_API_SECRET],
    enforceAppCheck: true,
  },
  async (request) => {
    const uid = request.auth?.uid;
    if (!uid) {
      throw new HttpsError("unauthenticated", "User must be authenticated");
    }

    const { callId } = request.data;

    console.log(`🎫 Generating LiveKit token for user ${uid}, call ${callId}`);

    // Get call document
    const callSnap = await db.collection("calls").doc(callId).get();
    if (!callSnap.exists) {
      throw new HttpsError("not-found", "Call not found");
    }

    const call = callSnap.data()!;

    // Verify user is participant
    if (![call.callerId, call.receiverId].includes(uid)) {
      throw new HttpsError("permission-denied", "Not a participant");
    }

    // Get user name
    const userSnap = await db.collection("users").doc(uid).get();
    const userName = userSnap.data()?.displayName || "User";

    // Generate token
    const token = new AccessToken(
      LIVEKIT_API_KEY.value(),
      LIVEKIT_API_SECRET.value(),
      {
        identity: uid,
        name: userName,
      }
    );
    token.addGrant({
      roomJoin: true,
      room: call.roomName,
      canPublish: true,
      canSubscribe: true,
      canPublishData: true,
    });

    const jwt = await token.toJwt();

    console.log(`✅ Token generated for ${uid}`);

    return {
      token: jwt,
      roomName: call.roomName,
      url: LIVEKIT_URL,
    };
  }
);
```

### Install Dependencies

```bash
cd functions
npm install livekit-server-sdk
```

### Set Secrets

```bash
firebase functions:secrets:set LIVEKIT_API_KEY
# Paste your API key from generate-keys

firebase functions:secrets:set LIVEKIT_API_SECRET
# Paste your API secret from generate-keys
```

### Deploy

```bash
firebase deploy --only functions:createLiveKitCall,functions:getLiveKitToken
```

---

## 🚀 Part 4: Testing

```bash
# 1. Test VPS connectivity
curl https://call.zealmessenger.chat

# 2. Test token generation (from app)
# Call createLiveKitCall cloud function

# 3. Test call flow
# - User A initiates call
# - Token generated
# - User A connects to LiveKit
# - User B accepts
# - Token generated for B
# - Both users connected!
```

---

## 📊 Resource Requirements

| Component | Minimum | Recommended |
|-----------|---------|-------------|
| CPU | 2 cores | 4 cores |
| RAM | 2 GB | 4 GB |
| Bandwidth | 100 Mbps | 1 Gbps |
| Storage | 10 GB | 20 GB |

**Your VPS should handle 20-50 concurrent calls easily.**

---

## 💰 Cost Analysis

| Item | Monthly Cost |
|------|--------------|
| VPS | $0 (you have it) |
| LiveKit Server | $0 (open source) |
| Bandwidth (~1TB) | ~$10-20 |
| **Total** | **$10-20/month** |

Compare to Agora: $99-499/month for same usage!

---

## ✅ Advantages Over Jitsi

1. ✅ **No prejoin screens** - connects instantly
2. ✅ **Better Flutter SDK** - actively maintained
3. ✅ **Simpler configuration** - one YAML file
4. ✅ **Modern architecture** - written in Go, not Java
5. ✅ **Lower resource usage** - more efficient
6. ✅ **Better documentation** - clear and comprehensive
7. ✅ **Mobile-first design** - built for apps, not web

---

## 📚 References

- [LiveKit Official Docs](https://docs.livekit.io/)
- [Flutter SDK](https://docs.livekit.io/reference/client-sdk-flutter/)
- [Server SDK (Node.js)](https://docs.livekit.io/reference/server-sdk-js/)
- [Self-Hosting Guide](https://docs.livekit.io/transport/self-hosting/)

---

**Ready to implement? Let me know and I'll start with the VPS setup!**
