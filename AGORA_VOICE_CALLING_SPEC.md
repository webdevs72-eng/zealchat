# Agora Voice Calling Feature Specification

**Project:** ZealChat Flutter  
**Feature:** Voice Calling (Audio Only)  
**Version:** 1.0.0  
**Status:** Requirements & Design Phase  
**Last Updated:** January 2025

---

## Table of Contents

1. [Executive Summary](#1-executive-summary)
2. [Requirements Document](#2-requirements-document)
3. [Design Document](#3-design-document)
4. [Implementation Tasks](#4-implementation-tasks)
5. [Testing Strategy](#5-testing-strategy)
6. [Deployment & Rollout](#6-deployment--rollout)

---

## 1. Executive Summary

### 1.1 Overview
This specification defines the implementation of voice calling functionality in ZealChat using Agora RTC Engine. The feature enables one-on-one voice calls between users, fully integrated with the existing chat system.

### 1.2 Key Objectives
- Enable voice-only calling (video deferred to future)
- Support Web and Android platforms (built APK)
- Provide admin control over Agora API credentials
- Integrate seamlessly with existing Firebase Firestore architecture
- Deliver production-grade call quality and reliability

### 1.3 Success Criteria
- Users can initiate calls from chat interface
- Incoming calls display with ring notification
- Call quality meets user expectations (< 300ms latency)
- 95% call success rate (connection establishment)
- Graceful handling of network failures and edge cases
- Admin can configure Agora credentials without code changes

### 1.4 Technical Approach
- **SDK:** `agora_rtc_engine` v6.0.0+
- **Signaling:** Firebase Firestore (existing infrastructure)
- **Credentials Storage:** Firestore `admin_settings` collection
- **State Management:** Riverpod (existing architecture)
- **Navigation:** GoRouter integration for call screens


---

## 2. Requirements Document

### 2.1 User Stories

#### US-001: Admin Configures Agora Credentials
**As an** administrator  
**I want to** configure Agora App ID and App Certificate from the admin panel  
**So that** I can enable voice calling without modifying code

**Acceptance Criteria:**
- Admin settings screen has Agora configuration section
- Fields: App ID (required), App Certificate (required, masked)
- Validation: Both fields required, App ID format validated
- Save triggers credential test (optional validation call)
- Credentials encrypted in Firestore
- Changes take effect immediately for new calls

#### US-002: User Initiates Voice Call
**As a** ZealChat user  
**I want to** initiate a voice call from any chat conversation  
**So that** I can speak with the other person in real-time

**Acceptance Criteria:**
- Call button visible in chat header (phone icon)
- Tapping call button checks: internet connectivity, microphone permission, Agora credentials
- If checks pass, call initiation screen appears immediately
- Call connects within 3 seconds
- If checks fail, error message displays with actionable guidance
- Call cannot be initiated if other user is offline (optional check)

#### US-003: User Receives Incoming Call
**As a** ZealChat user  
**I want to** receive notification when someone calls me  
**So that** I can answer or reject the call

**Acceptance Criteria:**
- Incoming call screen displays full-screen overlay
- Shows caller name, avatar, "Incoming Call" label
- Audio ringtone plays (customizable sound)
- Two action buttons: Answer (green), Reject (red)
- Call rings for 30 seconds before auto-reject
- If app is in background (Android), notification shown
- Tapping answer connects call within 2 seconds

#### US-004: Active Call Management
**As a** user in an active call  
**I want to** see call duration and end the call when finished  
**So that** I have full control over the call experience

**Acceptance Criteria:**
- Active call screen shows: caller name, avatar, call duration timer
- Timer starts counting from 00:00 when call connects
- Hangup button prominently displayed (red, center)
- Mute/unmute toggle button available
- Speaker/earpiece toggle (Android only)
- Network quality indicator displayed
- Call ends immediately when hangup pressed
- Call ends if other party hangs up (within 1 second)

#### US-005: Call History Tracking
**As a** ZealChat user  
**I want to** see my call history  
**So that** I can track when I called someone or missed a call

**Acceptance Criteria:**
- Call history accessible from chat conversation details
- Each entry shows: call type (incoming/outgoing/missed), duration, timestamp
- Missed calls highlighted in red
- History persists across app restarts
- Quick redial from history item (tap to call)
- History sorted by most recent first

#### US-006: Permission Handling
**As a** ZealChat user  
**I want** the app to request microphone permission only when needed  
**So that** I understand why the permission is required

**Acceptance Criteria:**
- Permission requested on first call attempt (not on app launch)
- Permission dialog explains: "Required for voice calling"
- If denied, user sees actionable message with "Open Settings" button
- Permission status checked before every call
- Platform-specific: Android (runtime), Web (browser prompt)

#### US-007: Error Handling & Network Resilience
**As a** ZealChat user  
**I want** the app to handle call failures gracefully  
**So that** I understand what went wrong and can retry

**Acceptance Criteria:**
- Error scenarios covered: No internet, Agora credentials invalid, User busy, User rejected call, Network timeout
- Each error shows user-friendly message
- Network quality monitoring during call
- Auto-reconnect attempt on temporary disconnection (up to 3 attempts)
- Call quality warning if network poor (< 50% quality)
- Call history marks failed calls appropriately

### 2.2 Functional Requirements

#### FR-001: Agora Configuration Management
- Admin panel MUST provide Agora settings section
- Settings MUST include: App ID (text), App Certificate (password field)
- Credentials MUST be stored encrypted in Firestore
- System MUST validate credential format before saving
- Credentials MUST be retrievable by calling service on demand

#### FR-002: Call Initiation Flow
- Call button MUST be visible in chat screen header
- System MUST verify: Agora credentials exist, Microphone permission granted, Internet connectivity available
- System MUST generate unique channel name per call
- System MUST generate Agora RTC token server-side (if App Certificate configured)
- Caller MUST create Firestore call document with status "ringing"
- Callee MUST receive realtime notification via Firestore listener

#### FR-003: Call Signaling Protocol
- Call states: `ringing`, `accepted`, `rejected`, `ended`, `missed`, `failed`
- Firestore document structure:
  ```
  calls/{callId}:
    - channelName: string (unique)
    - callerId: string (user ID)
    - calleeId: string (user ID)
    - status: string (enum)
    - initiatedAt: timestamp
    - answeredAt: timestamp | null
    - endedAt: timestamp | null
    - duration: number (seconds) | null
    - endReason: string | null (hangup, rejected, timeout, network_error)
  ```
- Both parties MUST listen to call document changes
- Call document MUST be created by caller
- Callee MUST update status to "accepted" or "rejected"
- Either party can update status to "ended"

#### FR-004: Audio Streaming
- System MUST use Agora RTC Engine for audio transmission
- Audio codec: OPUS (default)
- Audio profile: Speech Standard (optimize for voice)
- System MUST handle local/remote audio streams
- System MUST support mute/unmute functionality
- System MUST monitor network quality in realtime

#### FR-005: Call Termination
- Any party can end the call at any time
- System MUST release Agora engine resources
- System MUST update call document status to "ended"
- System MUST calculate and store call duration
- System MUST stop ringtone/call UI
- System MUST navigate back to previous screen


#### FR-006: Call History Persistence
- System MUST store completed calls in Firestore
- History collection: `call_history/{userId}/calls/{callId}`
- Each entry contains: callId, otherUserId, type (incoming/outgoing), status, duration, timestamp
- System MUST support pagination (20 calls per page)
- System MUST support filtering by conversation

#### FR-007: Notification System
- Incoming calls MUST trigger local notification if app in background (Android)
- Notification MUST include: caller name, "Answer"/"Reject" actions
- Notification sound MUST play (system ringtone)
- Notification MUST open app to incoming call screen when tapped
- Missed calls MUST create notification entry
- System MUST clear notification when call answered/rejected

#### FR-008: Permission Management
- System MUST request microphone permission on first call
- System MUST check permission status before every call
- System MUST provide "Open Settings" option if permission denied
- Web: MUST request browser microphone permission
- Android: MUST request RECORD_AUDIO permission
- System MUST handle permission denial gracefully

### 2.3 Non-Functional Requirements

#### NFR-001: Performance
- Call connection latency: < 3 seconds (caller → callee)
- Audio latency: < 300ms (one-way)
- App startup time: No impact (lazy load Agora SDK)
- Memory footprint: < 50MB during active call
- Battery impact: Minimal (optimize audio encoding)

#### NFR-002: Reliability
- Call success rate: ≥ 95% (under normal network conditions)
- Audio quality: Clear, no distortion under stable network
- Network resilience: Auto-reconnect up to 3 attempts (5s interval)
- Crash-free rate: 99.9% (calls should not crash app)

#### NFR-003: Scalability
- Support concurrent calls: 1 call per user at a time
- Agora free tier: 10,000 minutes/month (monitored, not enforced by app)
- Firestore reads: Optimized with single-document listeners
- Call history: Support up to 1,000 calls per user

#### NFR-004: Security
- Agora credentials: Encrypted at rest in Firestore
- RTC tokens: Generated server-side (if using App Certificate)
- Call signaling: Protected by Firestore security rules
- User verification: Only participants can access call document
- Audio streams: Encrypted by Agora SDK (default)


#### NFR-005: Usability
- Call UI: Intuitive, minimal learning curve
- Error messages: User-friendly, actionable
- Loading states: Clear visual feedback during connection
- Call controls: Large touch targets (min 48x48dp)
- Accessibility: Screen reader support for call states

#### NFR-006: Platform Compatibility
- Android: Min SDK 21 (Android 5.0+), Target SDK 34
- Web: Chrome 90+, Firefox 88+, Safari 14+ (WebRTC support)
- Agora SDK: Web SDK for web, Native SDK for Android
- Network: WiFi, 4G, 5G (minimum 100 kbps for voice)

### 2.4 Constraints & Assumptions

#### Constraints
- Voice only (no video in v1.0)
- One-on-one calls only (no group calls)
- Agora free tier: 10,000 minutes/month
- Firebase Firestore usage: Must stay within free tier quotas
- Android APK only (no iOS in scope)

#### Assumptions
- Admin configures Agora credentials before users can call
- Users have granted microphone permission
- Users have stable internet (minimum 100 kbps)
- Firebase Realtime Database or Firestore already set up
- Existing user authentication system in place
- Users are identified by unique Firebase Auth UIDs

### 2.5 Out of Scope (Future Enhancements)
- Video calling
- Group calls (3+ participants)
- Call recording
- Screen sharing
- Call transfer
- Voicemail
- Call waiting (multiple incoming calls)
- International calling (PSTN)
- Call analytics dashboard
- Custom ringtones
- Call encryption beyond Agora default

---


## 3. Design Document

### 3.1 System Architecture

#### 3.1.1 High-Level Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                      ZealChat Flutter App                    │
├─────────────────────────────────────────────────────────────┤
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐      │
│  │ Chat Screen  │  │ Incoming     │  │ Active Call  │      │
│  │ (Call Button)│→ │ Call Screen  │→ │ Screen       │      │
│  └──────────────┘  └──────────────┘  └──────────────┘      │
│         ↓                  ↓                  ↓              │
│  ┌─────────────────────────────────────────────────┐        │
│  │          Call Provider (Riverpod)                │        │
│  │  - Call state management                         │        │
│  │  - Call lifecycle orchestration                  │        │
│  └─────────────────────────────────────────────────┘        │
│         ↓                                                    │
│  ┌─────────────────────────────────────────────────┐        │
│  │          Call Repository                         │        │
│  │  - Call CRUD operations                          │        │
│  │  - Call history management                       │        │
│  └─────────────────────────────────────────────────┘        │
│         ↓                   ↓                                │
│  ┌─────────────┐     ┌─────────────────┐                   │
│  │   Agora     │     │   Firestore     │                    │
│  │   Service   │     │   Service       │                    │
│  │  (Audio)    │     │  (Signaling)    │                    │
│  └─────────────┘     └─────────────────┘                   │
└─────────────────────────────────────────────────────────────┘
         ↓                       ↓
┌─────────────────┐     ┌─────────────────┐
│  Agora Cloud    │     │  Firebase       │
│  (RTC Server)   │     │  Firestore      │
└─────────────────┘     └─────────────────┘
```

#### 3.1.2 Component Responsibilities

**Call Provider (Riverpod AsyncNotifier)**
- Manages current call state
- Orchestrates call initiation, answering, rejection, ending
- Listens to Firestore call document changes
- Coordinates Agora and Firestore services
- Exposes call state to UI components

**Call Repository**
- Creates/reads/updates call documents in Firestore
- Manages call history persistence
- Handles call document listeners
- Provides call history with pagination
- Abstracts Firestore implementation details

**Agora Service**
- Initializes Agora RTC Engine
- Retrieves Agora credentials from admin settings
- Generates RTC tokens (if App Certificate configured)
- Manages audio stream (join/leave channel, mute/unmute)
- Monitors network quality
- Handles Agora SDK callbacks

**Firestore Service (Call Signaling)**
- Creates call documents with initial state
- Updates call status (ringing → accepted/rejected → ended)
- Provides realtime listeners for call state changes
- Manages call history subcollection


### 3.2 Data Models

#### 3.2.1 Call Model
```dart
class Call {
  final String id;
  final String channelName;
  final String callerId;
  final String calleeId;
  final CallStatus status;
  final DateTime initiatedAt;
  final DateTime? answeredAt;
  final DateTime? endedAt;
  final int? duration; // seconds
  final String? endReason;
  final String? callerName;
  final String? callerAvatar;
  final String? calleeName;
  final String? calleeAvatar;

  Call({
    required this.id,
    required this.channelName,
    required this.callerId,
    required this.calleeId,
    required this.status,
    required this.initiatedAt,
    this.answeredAt,
    this.endedAt,
    this.duration,
    this.endReason,
    this.callerName,
    this.callerAvatar,
    this.calleeName,
    this.calleeAvatar,
  });

  factory Call.fromJson(Map<String, dynamic> json);
  Map<String, dynamic> toJson();
  Call copyWith({...});
}

enum CallStatus {
  ringing,
  accepted,
  rejected,
  ended,
  missed,
  failed,
}

enum CallEndReason {
  hangup,
  rejected,
  timeout,
  networkError,
  busy,
  noAnswer,
}
```

#### 3.2.2 Call History Entry Model
```dart
class CallHistoryEntry {
  final String id;
  final String callId;
  final String userId; // current user
  final String otherUserId;
  final String otherUserName;
  final String? otherUserAvatar;
  final CallType type; // incoming, outgoing
  final CallStatus status;
  final int? duration;
  final DateTime timestamp;

  CallHistoryEntry({
    required this.id,
    required this.callId,
    required this.userId,
    required this.otherUserId,
    required this.otherUserName,
    this.otherUserAvatar,
    required this.type,
    required this.status,
    this.duration,
    required this.timestamp,
  });

  factory CallHistoryEntry.fromJson(Map<String, dynamic> json);
  Map<String, dynamic> toJson();
}

enum CallType {
  incoming,
  outgoing,
}
```


#### 3.2.3 Agora Settings Model
```dart
class AgoraSettings {
  final String appId;
  final String appCertificate;
  final bool enabled;

  AgoraSettings({
    required this.appId,
    required this.appCertificate,
    this.enabled = true,
  });

  factory AgoraSettings.fromJson(Map<String, dynamic> json);
  Map<String, dynamic> toJson();
}
```

### 3.3 Firestore Data Structure

#### 3.3.1 Collections Schema

**Admin Settings Collection**
```
admin_settings (collection)
└── agora_config (document)
    ├── app_id: string
    ├── app_certificate: string (encrypted)
    ├── enabled: boolean
    └── updated_at: timestamp
```

**Calls Collection**
```
calls (collection)
└── {callId} (document)
    ├── channel_name: string (UUID)
    ├── caller_id: string (user UID)
    ├── callee_id: string (user UID)
    ├── status: string (ringing|accepted|rejected|ended|missed|failed)
    ├── initiated_at: timestamp
    ├── answered_at: timestamp | null
    ├── ended_at: timestamp | null
    ├── duration: number (seconds) | null
    └── end_reason: string | null
```

**Call History Subcollection**
```
users (collection)
└── {userId} (document)
    └── call_history (subcollection)
        └── {callId} (document)
            ├── call_id: string (reference to calls/{callId})
            ├── other_user_id: string
            ├── type: string (incoming|outgoing)
            ├── status: string
            ├── duration: number | null
            └── timestamp: timestamp
```

#### 3.3.2 Firestore Security Rules

```javascript
// Admin settings - Admin only
match /admin_settings/agora_config {
  allow read: if request.auth != null;
  allow write: if request.auth.token.admin == true;
}

// Calls - Participants only
match /calls/{callId} {
  allow read: if request.auth != null && 
    (resource.data.caller_id == request.auth.uid || 
     resource.data.callee_id == request.auth.uid);
  allow create: if request.auth != null && 
    request.resource.data.caller_id == request.auth.uid;
  allow update: if request.auth != null && 
    (resource.data.caller_id == request.auth.uid || 
     resource.data.callee_id == request.auth.uid);
}

// Call history - Owner only
match /users/{userId}/call_history/{callId} {
  allow read, write: if request.auth != null && 
    request.auth.uid == userId;
}
```


### 3.4 Call Signaling Flow

#### 3.4.1 Outgoing Call Flow (Caller Side)

```
1. User taps call button in chat screen
   ↓
2. CallProvider.initiateCall(calleeId)
   ↓
3. Check prerequisites:
   - Internet connectivity
   - Agora credentials exist
   - Microphone permission granted
   ↓
4. If checks fail → Show error dialog → END
   ↓
5. Generate unique channel name (UUID)
   ↓
6. Create call document in Firestore:
   {
     id: callId,
     channel_name: channelName,
     caller_id: currentUserId,
     callee_id: calleeId,
     status: 'ringing',
     initiated_at: now
   }
   ↓
7. Navigate to OutgoingCallScreen
   ↓
8. Start listening to call document changes
   ↓
9. Initialize Agora engine
   ↓
10. Join Agora channel (audio only)
    ↓
11. Wait for callee response (max 30 seconds)
    ↓
12. If status changes to 'accepted':
    - Navigate to ActiveCallScreen
    - Start call timer
    ↓
13. If status changes to 'rejected' or timeout:
    - Update call to 'missed' or 'rejected'
    - Leave Agora channel
    - Navigate back
    ↓
14. User hangs up:
    - Update call status to 'ended'
    - Calculate duration
    - Leave Agora channel
    - Save to call history
    - Navigate back
```


#### 3.4.2 Incoming Call Flow (Callee Side)

```
1. Firestore listener detects new call document where callee_id == currentUserId
   ↓
2. CallProvider receives call update
   ↓
3. If app in foreground:
   - Navigate to IncomingCallScreen (full overlay)
   - Play ringtone sound
   ↓
4. If app in background (Android):
   - Show notification with Answer/Reject actions
   - Play system ringtone
   ↓
5. User taps Answer:
   - Check microphone permission
   - If denied → Request permission → If denied again → Reject call
   ↓
6. Update call document:
   {
     status: 'accepted',
     answered_at: now
   }
   ↓
7. Initialize Agora engine
   ↓
8. Join Agora channel using channelName from call document
   ↓
9. Navigate to ActiveCallScreen
   ↓
10. Start call timer
    ↓
11. Listen for call status changes
    ↓
12. User hangs up OR caller hangs up:
    - Update call status to 'ended'
    - Calculate duration
    - Leave Agora channel
    - Save to call history
    - Navigate back
    ↓
13. User taps Reject:
    - Update call document: status = 'rejected'
    - Stop ringtone
    - Save to call history (rejected)
    - Navigate back
```

#### 3.4.3 Call Timeout Handling

```
1. Caller creates call at time T
   ↓
2. If status still 'ringing' after 30 seconds:
   ↓
3. Auto-update call document:
   {
     status: 'missed',
     end_reason: 'no_answer',
     ended_at: now
   }
   ↓
4. Caller: Leave channel, navigate back
   ↓
5. Callee: Stop ringing, save as missed call
```


### 3.5 UI/UX Design Specifications

#### 3.5.1 Chat Screen - Call Button

**Location:** Chat screen app bar (top right)  
**Icon:** Phone icon (outlined)  
**Behavior:**
- Tapping triggers call initiation flow
- Disabled state if: No internet, No Agora credentials, Other user offline (optional)
- Shows tooltip: "Voice call" on long press

**Visual States:**
- Default: Phone icon (gray)
- Hover (Web): Phone icon (primary color)
- Disabled: Phone icon (light gray, 50% opacity)

#### 3.5.2 Outgoing Call Screen

**Layout:**
```
┌───────────────────────────────────┐
│        [Back Button]              │ → Optional cancel
│                                   │
│                                   │
│      [Callee Avatar - Large]      │ → 120x120dp circle
│                                   │
│        Callee Name                │ → 24sp, bold
│                                   │
│         "Calling..."              │ → 16sp, gray
│                                   │
│                                   │
│                                   │
│                                   │
│      [Hangup Button - Red]        │ → 64x64dp circle, red
│         (Phone icon)              │
│                                   │
└───────────────────────────────────┘
```

**Animations:**
- Avatar pulses gently during ringing
- "Calling..." text with animated ellipsis

**Audio:** Outgoing call tone (beep-beep sound, repeating)


#### 3.5.3 Incoming Call Screen

**Layout:**
```
┌───────────────────────────────────┐
│                                   │
│                                   │
│      [Caller Avatar - Large]      │ → 120x120dp circle
│                                   │
│        Caller Name                │ → 24sp, bold
│                                   │
│     "Incoming Voice Call"         │ → 16sp, gray
│                                   │
│                                   │
│                                   │
│   ┌─────────┐    ┌─────────┐     │
│   │ Reject  │    │ Answer  │     │ → 56dp height, rounded
│   │  (Red)  │    │ (Green) │     │
│   └─────────┘    └─────────┘     │
│                                   │
└───────────────────────────────────┘
```

**Behavior:**
- Full-screen overlay (covers entire app)
- Ringtone plays continuously
- Auto-dismiss after 30 seconds (missed call)
- Swipe down to dismiss (optional gesture)

**Audio:** Ringtone sound (looping until answered/rejected)

**Notification (Android Background):**
- Large notification with actions
- Shows caller name and avatar
- "Answer" button (opens app to call screen)
- "Reject" button (dismisses, updates Firestore)

#### 3.5.4 Active Call Screen

**Layout:**
```
┌───────────────────────────────────┐
│                                   │
│                                   │
│      [Other User Avatar]          │ → 100x100dp circle
│                                   │
│        Other User Name            │ → 20sp, bold
│                                   │
│          00:45                    │ → Timer, 18sp
│                                   │
│      [Signal Quality Icon]        │ → Green/Yellow/Red bars
│                                   │
│                                   │
│   ┌────────┐  ┌────────┐         │
│   │  Mute  │  │Speaker │         │ → Control buttons
│   │  (Off) │  │  (On)  │         │   48x48dp each
│   └────────┘  └────────┘         │
│                                   │
│      [Hangup Button - Red]        │ → 64x64dp circle, red
│         (Phone icon)              │
│                                   │
└───────────────────────────────────┘
```

**Timer:** 
- Format: MM:SS
- Starts at 00:00 when call connected
- Updates every second

**Controls:**
- **Mute button:** Toggle microphone (icon changes: mic/mic-off)
- **Speaker button (Android):** Toggle speaker/earpiece (icon changes)
- **Hangup button:** End call immediately

**Network Quality Indicator:**
- Green (3 bars): Excellent (>80% quality)
- Yellow (2 bars): Good (50-80% quality)
- Red (1 bar): Poor (<50% quality)


#### 3.5.5 Admin Settings - Agora Configuration

**Location:** Admin panel → Settings → Calling  

**Layout:**
```
Agora Voice Calling Configuration
──────────────────────────────────

Enable Voice Calling
  [x] Toggle switch

App ID *
┌───────────────────────────────────┐
│ Enter Agora App ID                │
└───────────────────────────────────┘
Required. Get from Agora Console.

App Certificate *
┌───────────────────────────────────┐
│ ••••••••••••••••••••••••          │ → Password field
└───────────────────────────────────┘
Required. Keep secure.

                     [Save Settings]
```

**Validation:**
- App ID: Required, min 32 characters (UUID format)
- App Certificate: Required, min 32 characters
- Both fields must be filled to enable calling

**Success Message:** "Agora settings saved successfully. Voice calling is now enabled."  
**Error Message:** "Failed to save settings. Please check your input and try again."

#### 3.5.6 Call History Screen

**Location:** Chat conversation details → Call History

**Layout:**
```
Call History
────────────

Today
  ↓ Incoming call          12:34 PM
    Duration: 2m 15s
  
  ↑ Outgoing call          10:22 AM
    Duration: 5m 48s

Yesterday
  ✗ Missed call             4:15 PM
    [Tap to call back]
  
  ↑ Outgoing call           2:08 PM
    Duration: 1m 03s
```

**Legend:**
- ↓ = Incoming call (green icon)
- ↑ = Outgoing call (blue icon)
- ✗ = Missed call (red icon)

**Interaction:**
- Tap any item to see details
- Swipe left to delete (confirmation required)
- Tap "Call back" to initiate new call


### 3.6 Error Handling & Edge Cases

#### 3.6.1 Error Scenarios

| Error | User Message | Action |
|-------|-------------|--------|
| No internet | "No internet connection. Please check your network and try again." | Show error dialog, dismiss |
| No Agora credentials | "Voice calling is not configured. Please contact support." | Show error dialog, dismiss |
| Permission denied | "Microphone permission required for calling. Tap to open settings." | Show dialog with "Open Settings" button |
| Agora SDK error | "Unable to connect call. Please try again." | Show error dialog, log error |
| User busy | "[Name] is currently on another call." | Show toast, dismiss |
| Network poor quality | "Poor network quality detected. Call may disconnect." | Show warning banner in active call |
| Call timeout | "No answer. [Name] didn't pick up." | Show toast, mark as missed |
| Firestore error | "Unable to place call. Please try again." | Show error dialog, log error |
| Token generation failed | "Authentication error. Please restart the app." | Show error dialog |

#### 3.6.2 Edge Cases

**Scenario 1: Caller cancels before callee answers**
- Caller hangs up while status is "ringing"
- Update call status to "ended" with reason "caller_cancelled"
- Callee sees "Missed call from [Name]" notification
- Call saved in both histories

**Scenario 2: App killed during active call**
- Android: Call continues in background (if supported by Agora SDK)
- On app restart: Check for active call in Firestore
- If found, attempt to rejoin or mark as ended

**Scenario 3: Network disconnection during call**
- Agora SDK triggers connection state change callback
- Attempt reconnection (3 retries, 5s interval)
- If reconnection fails: End call with reason "network_error"
- Show user message: "Call ended due to network issues"

**Scenario 4: Both users hang up simultaneously**
- First update wins (Firestore transaction)
- Second update is ignored (status already "ended")
- Both clients see call ended immediately

**Scenario 5: Callee rejects call**
- Callee updates status to "rejected"
- Caller receives update via listener
- Caller leaves channel, shows "Call rejected by [Name]"
- Saved in history as rejected

**Scenario 6: Invalid Agora credentials**
- Agora SDK initialization fails
- Show error to caller: "Configuration error. Contact support."
- Log error for admin debugging
- Do not create call document


### 3.7 Permission Handling

#### 3.7.1 Android Permissions

**Manifest Permissions (AndroidManifest.xml):**
```xml
<uses-permission android:name="android.permission.INTERNET" />
<uses-permission android:name="android.permission.RECORD_AUDIO" />
<uses-permission android:name="android.permission.MODIFY_AUDIO_SETTINGS" />
<uses-permission android:name="android.permission.ACCESS_NETWORK_STATE" />
<uses-permission android:name="android.permission.BLUETOOTH" android:maxSdkVersion="30" />
<uses-permission android:name="android.permission.BLUETOOTH_CONNECT" android:minSdkVersion="31" />
```

**Runtime Permission Flow:**
1. User taps call button
2. Check permission status: `permission_handler` package
3. If denied: Request permission with rationale
4. If permanently denied: Show "Open Settings" dialog
5. If granted: Proceed with call

**Permission Rationale:**
"ZealChat needs access to your microphone to make voice calls. This allows you to speak with other users."

#### 3.7.2 Web Permissions

**Browser Permission:**
- Automatically requested by Agora SDK on first call
- Browser shows native prompt: "Allow [site] to use your microphone?"
- No additional handling required

**Handling Denial:**
- If user clicks "Block": Show error message
- Guide user to browser settings to re-enable

### 3.8 Notification Handling

#### 3.8.1 Incoming Call Notification (Android)

**Notification Details:**
- Title: "Incoming call from [Caller Name]"
- Body: "ZealChat voice call"
- Large icon: Caller avatar
- Actions: "Answer", "Reject"
- Priority: HIGH (heads-up notification)
- Sound: System ringtone
- Vibration: Pattern (500ms on, 1000ms off, repeating)
- Full-screen intent: Opens app to incoming call screen

**Implementation:**
- Use `flutter_local_notifications` package
- Channel ID: `zealchat_calls`
- Channel name: "Voice Calls"
- Importance: MAX

**Notification Actions:**
- **Answer:** Opens app, navigates to incoming call screen, auto-answers
- **Reject:** Updates Firestore call status to "rejected", dismisses notification


#### 3.8.2 Missed Call Notification

**Notification Details:**
- Title: "Missed call from [Caller Name]"
- Body: "Tap to call back"
- Large icon: Caller avatar
- Action: "Call Back"
- Priority: DEFAULT
- No sound (silent notification)

**Implementation:**
- Created when call times out or user is unavailable
- Tapping notification opens chat with callee
- Action button initiates new call

### 3.9 Background Call Handling (Android)

#### 3.9.1 Foreground Service (Optional)

For production-grade background calling, implement Android foreground service:

**Service Responsibilities:**
- Keep app alive during active call
- Maintain Agora connection
- Handle notification actions
- Monitor call state changes

**Notification (During Call):**
- Title: "Ongoing call with [Name]"
- Body: "Tap to return to call"
- Actions: "Hangup"
- Cannot be dismissed by user

**Implementation Notes:**
- Start service when call accepted
- Stop service when call ended
- Requires `FOREGROUND_SERVICE` permission

### 3.10 Token Generation (Optional)

If using App Certificate (recommended for production):

#### 3.10.1 Server-Side Token Generation

**Approach:** Firebase Cloud Function

**Function Signature:**
```javascript
exports.generateAgoraToken = functions.https.onCall(async (data, context) => {
  // Verify user authenticated
  if (!context.auth) {
    throw new functions.https.HttpsError('unauthenticated', 'User not authenticated');
  }

  const { channelName, uid } = data;
  
  // Retrieve Agora credentials from Firestore
  const agoraConfig = await admin.firestore()
    .collection('admin_settings')
    .doc('agora_config')
    .get();
  
  const { app_id, app_certificate } = agoraConfig.data();
  
  // Generate token using Agora AccessToken library
  const token = generateToken(app_id, app_certificate, channelName, uid);
  
  return { token };
});
```

**Client-Side Usage:**
```dart
final result = await functions.httpsCallable('generateAgoraToken').call({
  'channelName': channelName,
  'uid': userId,
});
final token = result.data['token'];
```

**Fallback:** If App Certificate not configured, use App ID only (simpler, less secure)


### 3.11 State Management Architecture

#### 3.11.1 Call Provider (Riverpod)

```dart
@riverpod
class CallNotifier extends _$CallNotifier {
  @override
  AsyncValue<Call?> build() {
    // Listen to active call
    _listenToActiveCall();
    return const AsyncValue.data(null);
  }

  Future<void> initiateCall(String calleeId) async {
    // 1. Check prerequisites
    // 2. Create call document
    // 3. Join Agora channel
    // 4. Navigate to outgoing screen
  }

  Future<void> answerCall(String callId) async {
    // 1. Check microphone permission
    // 2. Update call status to accepted
    // 3. Join Agora channel
    // 4. Navigate to active call screen
  }

  Future<void> rejectCall(String callId) async {
    // 1. Update call status to rejected
    // 2. Stop ringtone
    // 3. Save to history
  }

  Future<void> endCall(String callId) async {
    // 1. Calculate duration
    // 2. Update call status to ended
    // 3. Leave Agora channel
    // 4. Save to history
    // 5. Navigate back
  }

  void _listenToActiveCall() {
    // Listen to Firestore for incoming/active calls
  }
}
```

#### 3.11.2 Agora Service Provider

```dart
@riverpod
class AgoraService {
  late RtcEngine _engine;
  bool _initialized = false;

  Future<void> initialize() async {
    final settings = await _getAgoraSettings();
    _engine = createAgoraRtcEngine();
    await _engine.initialize(RtcEngineContext(appId: settings.appId));
    _initialized = true;
  }

  Future<void> joinChannel(String channelName, String token, int uid) async {
    await _engine.joinChannel(
      token: token,
      channelId: channelName,
      uid: uid,
      options: const ChannelMediaOptions(
        channelProfile: ChannelProfileType.channelProfileCommunication,
        clientRoleType: ClientRoleType.clientRoleBroadcaster,
        autoSubscribeAudio: true,
        publishMicrophoneTrack: true,
      ),
    );
  }

  Future<void> leaveChannel() async {
    await _engine.leaveChannel();
  }

  Future<void> muteLocalAudio(bool mute) async {
    await _engine.muteLocalAudioStream(mute);
  }

  void dispose() {
    _engine.release();
  }
}
```


---

## 4. Implementation Tasks

### 4.1 Phase 1: Foundation & Configuration (Days 1-2)

#### Task 1.1: Add Dependencies
**File:** `pubspec.yaml`  
**Actions:**
```yaml
dependencies:
  agora_rtc_engine: ^6.3.2
  permission_handler: ^11.0.1
  flutter_local_notifications: ^17.0.0
```
- Run `flutter pub get`
- Verify package installation

**Acceptance:** Dependencies resolve without conflicts

#### Task 1.2: Update Android Permissions
**File:** `android/app/src/main/AndroidManifest.xml`  
**Actions:**
- Add microphone, audio, network permissions
- Add Bluetooth permissions (API 31+)
- Configure notification channel

**Acceptance:** Manifest validates without errors

#### Task 1.3: Configure Agora for Web
**File:** `web/index.html`  
**Actions:**
- Add Agora Web SDK script tag (if required by package)
- Configure CORS settings

**Acceptance:** Web app loads without console errors

#### Task 1.4: Create Feature Structure
**Actions:**
```
lib/features/calls/
├── models/
│   ├── call.dart
│   ├── call_history_entry.dart
│   └── agora_settings.dart
├── providers/
│   ├── call_provider.dart
│   └── agora_service_provider.dart
├── repositories/
│   └── call_repository.dart
├── services/
│   ├── agora_service.dart
│   └── call_signaling_service.dart
├── screens/
│   ├── incoming_call_screen.dart
│   ├── outgoing_call_screen.dart
│   ├── active_call_screen.dart
│   └── call_history_screen.dart
└── widgets/
    ├── call_button.dart
    ├── call_timer.dart
    └── network_quality_indicator.dart
```

**Acceptance:** All files created with basic structure


### 4.2 Phase 2: Data Models & Firestore Setup (Days 2-3)

#### Task 2.1: Create Call Model
**File:** `lib/features/calls/models/call.dart`  
**Actions:**
- Define Call class with all required fields
- Add json_serializable annotations
- Implement fromJson, toJson, copyWith methods
- Create CallStatus enum

**Acceptance:** Model compiles, json serialization works

#### Task 2.2: Create Call History Model
**File:** `lib/features/calls/models/call_history_entry.dart`  
**Actions:**
- Define CallHistoryEntry class
- Add CallType enum (incoming/outgoing)
- Implement serialization methods

**Acceptance:** Model compiles, serialization works

#### Task 2.3: Create Agora Settings Model
**File:** `lib/features/calls/models/agora_settings.dart`  
**Actions:**
- Define AgoraSettings class (appId, appCertificate, enabled)
- Implement serialization

**Acceptance:** Model compiles

#### Task 2.4: Configure Firestore Collections
**File:** Firebase Console  
**Actions:**
- Create `calls` collection (if not exists)
- Create `admin_settings/agora_config` document
- Add test document to verify structure

**Acceptance:** Collections visible in Firestore console

#### Task 2.5: Update Firestore Security Rules
**File:** `firestore.rules`  
**Actions:**
- Add rules for calls collection (participant access only)
- Add rules for call_history subcollection (owner only)
- Add rules for admin_settings/agora_config (admin write, user read)

**Acceptance:** Rules deploy successfully, pass security tests

#### Task 2.6: Run Code Generation
**Command:** `flutter pub run build_runner build --delete-conflicting-outputs`  
**Acceptance:** .g.dart files generated without errors


### 4.3 Phase 3: Agora Service Implementation (Days 3-4)

#### Task 3.1: Implement Agora Service
**File:** `lib/features/calls/services/agora_service.dart`  
**Actions:**
- Create AgoraService class
- Implement initialize() method (retrieve credentials, create engine)
- Implement joinChannel() method
- Implement leaveChannel() method
- Implement muteLocalAudio() method
- Implement setEnableSpeakerphone() method (Android)
- Add event handlers (onJoinChannelSuccess, onUserJoined, onUserOffline, onNetworkQuality)
- Add error handling for all Agora SDK operations

**Acceptance:**
- Service initializes without errors
- Can join/leave channels
- Event handlers fire correctly

#### Task 3.2: Implement Agora Service Provider
**File:** `lib/features/calls/providers/agora_service_provider.dart`  
**Actions:**
- Create Riverpod provider for AgoraService
- Implement lazy initialization
- Add dispose logic

**Acceptance:** Provider accessible from UI, disposes correctly

#### Task 3.3: Implement Credentials Retrieval
**File:** `lib/features/calls/services/agora_service.dart`  
**Actions:**
- Add method to fetch Agora settings from Firestore admin_settings
- Cache credentials in memory
- Handle missing/invalid credentials gracefully

**Acceptance:** Credentials fetched successfully, errors logged

#### Task 3.4: Test Agora Integration (Isolated)
**Test:** Create standalone test screen  
**Actions:**
- Create simple test screen with "Join Channel" button
- Verify Agora SDK initializes
- Verify channel join/leave works
- Test on both Web and Android

**Acceptance:** Audio streams work on both platforms


### 4.4 Phase 4: Call Signaling Service (Days 4-5)

#### Task 4.1: Implement Call Repository
**File:** `lib/features/calls/repositories/call_repository.dart`  
**Actions:**
- Implement createCall(callerId, calleeId) → returns Call
- Implement updateCallStatus(callId, status)
- Implement getCall(callId) → returns Call
- Implement listenToCall(callId) → returns Stream<Call>
- Implement saveCallHistory(userId, call)
- Implement getCallHistory(userId) → returns List<CallHistoryEntry>
- Add error handling for all Firestore operations

**Acceptance:** All methods work, Firestore documents created correctly

#### Task 4.2: Implement Call Signaling Service
**File:** `lib/features/calls/services/call_signaling_service.dart`  
**Actions:**
- Create wrapper around CallRepository for call-specific logic
- Implement startCall(calleeId) → creates call, returns callId
- Implement answerCall(callId) → updates status to accepted
- Implement rejectCall(callId) → updates status to rejected
- Implement endCall(callId, duration) → updates status to ended, saves history
- Add call timeout logic (30 seconds)

**Acceptance:** Call documents update correctly, timeout works

#### Task 4.3: Create Call Provider
**File:** `lib/features/calls/providers/call_provider.dart`  
**Actions:**
- Create CallNotifier extending AsyncNotifier
- Implement initiateCall(calleeId) method
- Implement answerCall(callId) method
- Implement rejectCall(callId) method
- Implement endCall(callId) method
- Add listener for incoming calls (Firestore stream)
- Coordinate between AgoraService and CallSignalingService
- Handle permission checks
- Handle error states

**Acceptance:** Provider orchestrates call flow end-to-end

#### Task 4.4: Test Call Signaling (Without UI)
**Test:** Unit tests  
**Actions:**
- Test call creation
- Test status updates
- Test call timeout
- Test history saving

**Acceptance:** All tests pass


### 4.5 Phase 5: UI Implementation - Call Screens (Days 5-7)

#### Task 5.1: Create Outgoing Call Screen
**File:** `lib/features/calls/screens/outgoing_call_screen.dart`  
**Actions:**
- Create full-screen layout with callee avatar, name
- Add "Calling..." animated text
- Add hangup button (triggers endCall)
- Listen to call status changes
- Navigate to ActiveCallScreen when status = accepted
- Navigate back when status = rejected/ended
- Play outgoing call tone
- Handle back button (cancel call)

**Acceptance:** Screen displays correctly, navigation works

#### Task 5.2: Create Incoming Call Screen
**File:** `lib/features/calls/screens/incoming_call_screen.dart`  
**Actions:**
- Create full-screen overlay with caller avatar, name
- Add "Incoming Voice Call" label
- Add Answer (green) and Reject (red) buttons
- Play ringtone (loop until answered/rejected)
- Handle answer tap (check permission, call provider.answerCall)
- Handle reject tap (call provider.rejectCall)
- Auto-dismiss after 30 seconds (timeout)

**Acceptance:** Screen displays, ringtone plays, buttons work

#### Task 5.3: Create Active Call Screen
**File:** `lib/features/calls/screens/active_call_screen.dart`  
**Actions:**
- Create layout with other user avatar, name
- Add call timer widget (counts up from 00:00)
- Add mute/unmute button (toggles microphone)
- Add speaker button (Android only, toggles speakerphone)
- Add network quality indicator
- Add hangup button (large, red, center)
- Listen to call status changes (navigate back if ended)
- Handle back button (confirm before hanging up)

**Acceptance:** Screen displays, timer works, controls functional

#### Task 5.4: Create Call Button Widget
**File:** `lib/features/calls/widgets/call_button.dart`  
**Actions:**
- Create phone icon button
- Add to chat screen app bar
- Handle tap (call provider.initiateCall)
- Show loading state during call setup
- Handle errors (show snackbar/dialog)

**Acceptance:** Button visible in chat, triggers call flow

#### Task 5.5: Create Call Timer Widget
**File:** `lib/features/calls/widgets/call_timer.dart`  
**Actions:**
- Create stateful widget with timer
- Format as MM:SS
- Start from 00:00, increment every second
- Pause/stop when call ends

**Acceptance:** Timer displays correctly, counts accurately


#### Task 5.6: Create Network Quality Indicator Widget
**File:** `lib/features/calls/widgets/network_quality_indicator.dart`  
**Actions:**
- Create widget showing signal bars (1-3 bars)
- Listen to Agora network quality events
- Update color based on quality (green/yellow/red)
- Add tooltip explaining quality levels

**Acceptance:** Indicator updates based on network quality

#### Task 5.7: Create Call History Screen
**File:** `lib/features/calls/screens/call_history_screen.dart`  
**Actions:**
- Create list view of call history entries
- Group by date (Today, Yesterday, Earlier)
- Display call type icon (incoming/outgoing/missed)
- Display duration (if call completed)
- Add tap handler (show call details or initiate new call)
- Add pagination (load more on scroll)
- Add empty state ("No call history")

**Acceptance:** History displays correctly, pagination works

#### Task 5.8: Integrate Call History in Chat Details
**File:** `lib/features/chats/screens/conversation_details_screen.dart`  
**Actions:**
- Add "Call History" option in chat details menu
- Navigate to CallHistoryScreen filtered by conversation

**Acceptance:** Navigation works, history filtered correctly

### 4.6 Phase 6: Permission & Notification Handling (Days 7-8)

#### Task 6.1: Implement Permission Handler
**File:** `lib/features/calls/services/permission_service.dart`  
**Actions:**
- Create PermissionService class
- Implement checkMicrophonePermission() → returns PermissionStatus
- Implement requestMicrophonePermission() → requests permission
- Implement openAppSettings() → opens system settings
- Handle platform differences (Android/Web)

**Acceptance:** Permissions requested correctly on both platforms

#### Task 6.2: Add Permission Checks to Call Flow
**File:** `lib/features/calls/providers/call_provider.dart`  
**Actions:**
- Check permission before initiating call
- Check permission when answering call
- Show permission dialog if denied
- Show "Open Settings" dialog if permanently denied

**Acceptance:** Permission flow works end-to-end


#### Task 6.3: Implement Notification Service
**File:** `lib/features/calls/services/call_notification_service.dart`  
**Actions:**
- Create NotificationService class
- Implement showIncomingCallNotification(call) (Android only)
- Implement showMissedCallNotification(call)
- Implement cancelNotification(callId)
- Configure notification channel ("Voice Calls", high priority)
- Add notification actions (Answer, Reject)
- Handle notification tap (open app to incoming call screen)

**Acceptance:** Notifications display on Android, actions work

#### Task 6.4: Integrate Notifications with Call Flow
**File:** `lib/features/calls/providers/call_provider.dart`  
**Actions:**
- Show notification when incoming call detected and app in background
- Cancel notification when call answered/rejected
- Show missed call notification when call times out

**Acceptance:** Notifications show at correct times

#### Task 6.5: Add Ringtone Assets
**File:** `assets/sounds/`  
**Actions:**
- Add outgoing_call.mp3 (beep-beep tone)
- Add incoming_call.mp3 (ringtone)
- Update pubspec.yaml assets section

**Acceptance:** Sounds play correctly

#### Task 6.6: Implement Audio Playback
**File:** `lib/features/calls/services/audio_service.dart`  
**Actions:**
- Use `just_audio` package (already in dependencies)
- Implement playRingtone() (loop incoming_call.mp3)
- Implement playOutgoingTone() (loop outgoing_call.mp3)
- Implement stopRingtone()
- Handle audio focus (pause other audio)

**Acceptance:** Ringtones play/stop correctly

### 4.7 Phase 7: Admin Settings Integration (Days 8-9)

#### Task 7.1: Create Agora Settings Screen
**File:** `lib/features/admin/screens/agora_settings_screen.dart`  
**Actions:**
- Create form with: Enable toggle, App ID field, App Certificate field (password)
- Add validation (required, min length)
- Implement save functionality (write to Firestore admin_settings/agora_config)
- Show success/error messages
- Add credential test button (optional: try initializing Agora)

**Acceptance:** Settings save to Firestore, validation works


#### Task 7.2: Add Settings Navigation
**File:** `lib/features/admin/screens/admin_settings_screen.dart`  
**Actions:**
- Add "Voice Calling" menu option
- Navigate to AgoraSettingsScreen on tap

**Acceptance:** Navigation works

#### Task 7.3: Create Agora Settings Provider
**File:** `lib/features/admin/providers/agora_settings_provider.dart`  
**Actions:**
- Create provider to fetch/update Agora settings
- Cache settings after first load
- Invalidate cache on update

**Acceptance:** Provider fetches settings correctly

#### Task 7.4: Update Agora Service to Use Settings
**File:** `lib/features/calls/services/agora_service.dart`  
**Actions:**
- Fetch settings from provider instead of hardcoding
- Handle missing settings gracefully (show error)

**Acceptance:** Service uses dynamic settings

### 4.8 Phase 8: Error Handling & Edge Cases (Days 9-10)

#### Task 8.1: Add Network Connectivity Check
**File:** `lib/core/services/connectivity_service.dart` (if not exists)  
**Actions:**
- Use `connectivity_plus` package or existing implementation
- Check connectivity before initiating call
- Monitor connectivity during call
- Show warning if network quality poor

**Acceptance:** Connectivity checks work

#### Task 8.2: Implement Call Timeout Logic
**File:** `lib/features/calls/providers/call_provider.dart`  
**Actions:**
- Start 30-second timer when call initiated
- If status still "ringing" after timeout, update to "missed"
- Cancel timer if call answered/rejected

**Acceptance:** Timeout works, missed calls recorded

#### Task 8.3: Handle Simultaneous Hangup
**File:** `lib/features/calls/repositories/call_repository.dart`  
**Actions:**
- Use Firestore transactions for status updates
- First update wins, second update ignored
- Test both users hanging up at same time

**Acceptance:** No errors, call ends correctly


#### Task 8.4: Handle App Kill During Call
**File:** `lib/app/app.dart`  
**Actions:**
- On app startup, check for active calls in Firestore
- If found where status = "accepted" and user is participant, attempt to rejoin OR end call
- Implement resumeActiveCall() in CallProvider

**Acceptance:** App recovers gracefully after kill

#### Task 8.5: Add Comprehensive Error Messages
**File:** `lib/features/calls/providers/call_provider.dart`  
**Actions:**
- Define error message constants for all scenarios
- Show user-friendly error dialogs with actionable guidance
- Log technical errors for debugging

**Acceptance:** All error scenarios show appropriate messages

#### Task 8.6: Implement Network Quality Warning
**File:** `lib/features/calls/screens/active_call_screen.dart`  
**Actions:**
- Listen to Agora network quality events
- Show warning banner when quality < 50%
- Message: "Poor network quality. Call may drop."

**Acceptance:** Warning shows when network poor

### 4.9 Phase 9: Testing & Bug Fixes (Days 10-11)

#### Task 9.1: End-to-End Testing - Happy Path
**Test Scenarios:**
1. User A calls User B → B answers → 1 minute call → A hangs up
2. User A calls User B → B answers → 1 minute call → B hangs up
3. User A calls User B → B rejects immediately
4. User A calls User B → Call times out (30s, B doesn't answer)

**Acceptance:** All scenarios work perfectly

#### Task 9.2: Permission Testing
**Test Scenarios:**
1. Microphone permission denied initially → Request → Grant → Call succeeds
2. Microphone permission permanently denied → Show "Open Settings" → User grants → Call succeeds
3. Web browser blocks microphone → Show error message

**Acceptance:** Permission flows work on all platforms

#### Task 9.3: Network Scenarios Testing
**Test Scenarios:**
1. No internet when initiating call → Error message shown
2. Network drops during call → Auto-reconnect attempt → Success
3. Network drops during call → Auto-reconnect fails → Call ends with error
4. Poor network quality → Warning banner shows

**Acceptance:** Network handling robust


#### Task 9.4: Notification Testing (Android)
**Test Scenarios:**
1. Incoming call while app in background → Notification shows → Tap Answer → Call connects
2. Incoming call while app in background → Notification shows → Tap Reject → Call rejected
3. Missed call → Notification shows → Tap → Opens chat with caller

**Acceptance:** All notification scenarios work

#### Task 9.5: Admin Settings Testing
**Test Scenarios:**
1. Admin saves valid credentials → Credentials saved → Users can call
2. Admin saves invalid credentials → Calls fail with error
3. Admin disables calling → Call button hidden/disabled

**Acceptance:** Admin controls work as expected

#### Task 9.6: Platform-Specific Testing
**Android:**
- Test on multiple devices (different OS versions)
- Test speaker/earpiece toggle
- Test background call handling
- Test foreground service (if implemented)

**Web:**
- Test on Chrome, Firefox, Safari
- Test browser permission flow
- Test audio quality

**Acceptance:** Feature works on both platforms

#### Task 9.7: Bug Fixes
**Actions:**
- Fix any issues discovered during testing
- Optimize performance (memory, CPU, battery)
- Verify Firestore read/write counts are within acceptable limits

**Acceptance:** All critical bugs fixed

### 4.10 Phase 10: Documentation & Deployment (Days 11-12)

#### Task 10.1: Update Project Documentation
**Files:**
- README.md: Add voice calling feature description
- CHANGELOG.md: Add v1.1.0 entry with voice calling feature

**Acceptance:** Documentation complete

#### Task 10.2: Create Admin Setup Guide
**File:** `VOICE_CALLING_SETUP.md`  
**Content:**
- How to create Agora account
- How to get App ID and App Certificate
- How to configure in admin panel
- Troubleshooting common issues

**Acceptance:** Guide clear and comprehensive


#### Task 10.3: Security Review
**Actions:**
- Review Firestore security rules
- Verify App Certificate is encrypted
- Check for exposed secrets in code
- Verify token generation (if implemented) is secure

**Acceptance:** Security review complete, no vulnerabilities

#### Task 10.4: Performance Optimization
**Actions:**
- Profile app during active call (CPU, memory, battery)
- Optimize Agora SDK settings for audio quality vs bandwidth
- Reduce Firestore reads (use cached data where possible)
- Test with poor network conditions

**Acceptance:** Performance metrics meet requirements

#### Task 10.5: Build Production APK
**Actions:**
- Update version in pubspec.yaml (1.1.0)
- Build signed APK: `flutter build apk --release`
- Test APK on physical devices
- Verify ProGuard rules (if used) don't break Agora SDK

**Acceptance:** APK installs and runs correctly

#### Task 10.6: Deploy Web Version
**Actions:**
- Build web: `flutter build web --release`
- Test on staging environment
- Deploy to production (Firebase Hosting or other)
- Verify CORS and Agora Web SDK work

**Acceptance:** Web version deployed and functional

---

## 5. Testing Strategy

### 5.1 Unit Testing

**Test Coverage Goals:** 80%+ for business logic

#### Models
- Test JSON serialization/deserialization
- Test copyWith methods
- Test enum conversions

#### Repository
- Mock Firestore and test all CRUD operations
- Test error handling (network failures, document not found)
- Test call history pagination

#### Services
- Mock Agora SDK and test all operations
- Test permission checking
- Test notification creation


### 5.2 Integration Testing

**Test Scenarios:**

#### Scenario 1: Complete Call Flow
```dart
testWidgets('User can make and receive calls', (tester) async {
  // Setup: Two users logged in (different devices/emulators)
  // 1. User A taps call button
  // 2. User B receives incoming call notification
  // 3. User B taps answer
  // 4. Call connects, timer starts
  // 5. User A hangs up
  // 6. Call ends for both users
  // 7. Call history saved for both users
});
```

#### Scenario 2: Call Rejection
```dart
testWidgets('User can reject incoming call', (tester) async {
  // 1. User A calls User B
  // 2. User B sees incoming call screen
  // 3. User B taps reject
  // 4. User A sees "Call rejected" message
  // 5. Call history shows rejected call
});
```

#### Scenario 3: Permission Denial
```dart
testWidgets('App handles permission denial gracefully', (tester) async {
  // 1. User denies microphone permission
  // 2. User tries to call
  // 3. App shows permission rationale dialog
  // 4. User grants permission
  // 5. Call proceeds successfully
});
```

### 5.3 Manual Testing Checklist

#### Pre-Deployment Checklist

**Configuration:**
- [ ] Agora credentials configurable from admin panel
- [ ] Credentials encrypted in Firestore
- [ ] Invalid credentials show appropriate error

**Call Initiation:**
- [ ] Call button visible in chat screen
- [ ] Tapping call button checks prerequisites
- [ ] Error messages clear and actionable
- [ ] Outgoing call screen displays correctly

**Call Reception:**
- [ ] Incoming call screen displays (foreground)
- [ ] Notification shows (background - Android)
- [ ] Ringtone plays
- [ ] Answer button works
- [ ] Reject button works
- [ ] Call times out after 30 seconds

**Active Call:**
- [ ] Timer counts correctly
- [ ] Mute/unmute works
- [ ] Speaker toggle works (Android)
- [ ] Network quality indicator updates
- [ ] Hangup button ends call
- [ ] Remote hangup detected immediately

**Call History:**
- [ ] History screen shows all calls
- [ ] Calls grouped by date
- [ ] Icons correct (incoming/outgoing/missed)
- [ ] Durations displayed correctly
- [ ] Tap to call back works


**Permissions:**
- [ ] Permission requested on first call
- [ ] Permission dialog shows rationale
- [ ] "Open Settings" works if denied
- [ ] Web browser permission works

**Notifications:**
- [ ] Incoming call notification shows (Android)
- [ ] Notification actions work (Answer/Reject)
- [ ] Missed call notification shows
- [ ] Notifications dismissed appropriately

**Error Handling:**
- [ ] No internet: Error message shown
- [ ] No Agora credentials: Error message shown
- [ ] Network drops during call: Reconnect attempted
- [ ] Poor network quality: Warning shown
- [ ] Agora SDK errors: Handled gracefully

**Platform Specific:**
- [ ] Android: Speaker/earpiece toggle works
- [ ] Android: Background calls work
- [ ] Android: Foreground service (if implemented)
- [ ] Web: Browser compatibility (Chrome/Firefox/Safari)
- [ ] Web: Audio quality acceptable

**Performance:**
- [ ] Call connects within 3 seconds
- [ ] Audio latency < 300ms
- [ ] Memory usage acceptable during call
- [ ] Battery drain acceptable
- [ ] No memory leaks (use DevTools)

### 5.4 Load Testing

**Scenarios:**
- Test 10+ concurrent calls (different user pairs)
- Monitor Firestore read/write quotas
- Monitor Agora usage (minutes consumed)
- Verify free tier limits not exceeded prematurely

**Tools:**
- Firebase Console (Firestore usage dashboard)
- Agora Console (usage analytics)
- Android Profiler (memory/CPU)

### 5.5 Security Testing

**Tests:**
- Verify only call participants can read call documents
- Verify only admins can write Agora credentials
- Test with tampered call documents (should be rejected by rules)
- Verify App Certificate is not exposed in client code
- Test token generation security (if implemented)

---


## 6. Deployment & Rollout

### 6.1 Pre-Deployment Checklist

**Code Quality:**
- [ ] Run `flutter analyze` - zero issues
- [ ] Run `flutter test` - all tests pass
- [ ] Code reviewed by team member
- [ ] No hardcoded credentials in code
- [ ] ProGuard rules configured (Android)

**Configuration:**
- [ ] Firestore security rules deployed
- [ ] Agora credentials configured in admin panel
- [ ] Test accounts verified working

**Documentation:**
- [ ] README updated
- [ ] CHANGELOG updated
- [ ] Admin setup guide created
- [ ] API documentation updated (if applicable)

**Testing:**
- [ ] All manual tests passed
- [ ] Integration tests passed
- [ ] Platform-specific tests passed (Android/Web)
- [ ] Performance benchmarks met

### 6.2 Deployment Steps

#### Step 1: Staging Deployment
1. Deploy to staging environment (test Firebase project)
2. Run full test suite on staging
3. Invite beta testers to test calling feature
4. Collect feedback and fix critical issues

#### Step 2: Production Deployment
1. Update version to 1.1.0 in pubspec.yaml
2. Build release APK: `flutter build apk --release --split-per-abi`
3. Build web: `flutter build web --release`
4. Deploy Firestore security rules to production
5. Upload APK to distribution channel (Play Store, Firebase App Distribution)
6. Deploy web to production hosting
7. Update admin panel with Agora credentials

#### Step 3: Rollout Strategy
- **Phased rollout:** 10% → 25% → 50% → 100% over 1 week
- **Monitor:** Firebase Crashlytics, Agora Console, Firestore usage
- **Rollback plan:** Disable feature via admin panel if critical issues


### 6.3 Monitoring & Metrics

**Key Metrics to Track:**
- Total calls initiated (daily/weekly)
- Call success rate (% of calls that connect)
- Average call duration
- Missed call rate
- Call failure reasons (network, rejection, timeout)
- Agora usage (minutes consumed vs free tier)
- Firestore read/write counts for calls collection
- App crash rate during calls
- User feedback/complaints about call quality

**Monitoring Tools:**
- Firebase Analytics (custom events: call_initiated, call_answered, call_ended)
- Firebase Crashlytics (crash tracking)
- Agora Console (usage analytics, quality metrics)
- Firestore Console (read/write usage)

**Alerts:**
- Alert if call success rate drops below 90%
- Alert if Agora usage exceeds 80% of free tier
- Alert if crash rate during calls exceeds 1%

### 6.4 Post-Deployment Support

**Week 1:**
- Monitor metrics daily
- Respond to user feedback within 24 hours
- Fix critical bugs immediately (hotfix release)
- Optimize based on performance data

**Week 2-4:**
- Collect user satisfaction feedback
- Identify top feature requests (e.g., video, group calls)
- Plan next iteration

**Ongoing:**
- Monthly review of Agora usage and costs
- Quarterly review of call quality metrics
- Continuous improvement based on user feedback

### 6.5 Rollback Plan

**If critical issues arise:**
1. Disable calling feature via admin panel (set `enabled: false` in agora_config)
2. Hide call button in chat screen (check enabled flag)
3. Show maintenance message: "Voice calling temporarily unavailable"
4. Investigate and fix issue in staging
5. Re-enable once fixed and verified

**Rollback Triggers:**
- Call success rate < 70%
- Widespread crashes (> 5% crash rate)
- Agora service outage
- Security vulnerability discovered

---


## Appendix A: Agora SDK Reference

### Initialization
```dart
RtcEngine engine = createAgoraRtcEngine();
await engine.initialize(RtcEngineContext(
  appId: appId,
  channelProfile: ChannelProfileType.channelProfileCommunication,
));
```

### Join Channel
```dart
await engine.joinChannel(
  token: token, // or empty string if not using token
  channelId: channelName,
  uid: 0, // 0 = auto-assign UID
  options: ChannelMediaOptions(
    clientRoleType: ClientRoleType.clientRoleBroadcaster,
    channelProfile: ChannelProfileType.channelProfileCommunication,
  ),
);
```

### Event Handlers
```dart
engine.registerEventHandler(RtcEngineEventHandler(
  onJoinChannelSuccess: (RtcConnection connection, int elapsed) {
    // Call connected
  },
  onUserJoined: (RtcConnection connection, int remoteUid, int elapsed) {
    // Remote user joined
  },
  onUserOffline: (RtcConnection connection, int remoteUid, UserOfflineReasonType reason) {
    // Remote user left
  },
  onNetworkQuality: (RtcConnection connection, int remoteUid, 
                     QualityType txQuality, QualityType rxQuality) {
    // Network quality changed
  },
));
```

### Leave Channel
```dart
await engine.leaveChannel();
await engine.release();
```

---

## Appendix B: Firestore Query Examples

### Listen for Incoming Calls
```dart
FirebaseFirestore.instance
  .collection('calls')
  .where('callee_id', isEqualTo: currentUserId)
  .where('status', isEqualTo: 'ringing')
  .snapshots()
  .listen((snapshot) {
    for (var doc in snapshot.docChanges) {
      if (doc.type == DocumentChangeType.added) {
        // New incoming call
        Call call = Call.fromJson(doc.doc.data()!);
        _handleIncomingCall(call);
      }
    }
  });
```

### Update Call Status
```dart
await FirebaseFirestore.instance
  .collection('calls')
  .doc(callId)
  .update({
    'status': 'accepted',
    'answered_at': FieldValue.serverTimestamp(),
  });
```

### Save Call History
```dart
await FirebaseFirestore.instance
  .collection('users')
  .doc(userId)
  .collection('call_history')
  .doc(callId)
  .set({
    'call_id': callId,
    'other_user_id': otherUserId,
    'type': 'outgoing',
    'status': 'ended',
    'duration': duration,
    'timestamp': FieldValue.serverTimestamp(),
  });
```

---


## Appendix C: Common Issues & Troubleshooting

### Issue 1: "No internet connection" error even when connected
**Cause:** Connectivity check false positive  
**Solution:** Use `connectivity_plus` package properly, check actual HTTP connectivity

### Issue 2: Call connects but no audio
**Cause:** Microphone permission not granted or Agora SDK not initialized  
**Solution:** 
- Verify permission status before joining channel
- Check Agora SDK initialization logs
- Ensure `publishMicrophoneTrack: true` in ChannelMediaOptions

### Issue 3: High latency (> 500ms)
**Cause:** Poor network or incorrect Agora settings  
**Solution:**
- Use Agora's low-latency mode
- Set audio profile to Speech Standard
- Check user's network quality

### Issue 4: Calls not showing in history
**Cause:** History save logic not triggered  
**Solution:**
- Ensure endCall() method calls saveCallHistory()
- Check Firestore security rules allow write

### Issue 5: App crashes on call end (Android)
**Cause:** Agora SDK not released properly  
**Solution:**
- Always call `engine.leaveChannel()` before `engine.release()`
- Use try-catch around Agora operations

### Issue 6: Web browser blocks microphone
**Cause:** Site not served over HTTPS or user denied permission  
**Solution:**
- Ensure web app served over HTTPS
- Provide clear instructions to user on re-enabling permission

### Issue 7: Firestore security rules deny call creation
**Cause:** Rules too restrictive  
**Solution:**
- Verify caller_id matches authenticated user UID
- Check rules syntax and test in Firebase Console

### Issue 8: Agora SDK initialization fails
**Cause:** Invalid App ID or network issue  
**Solution:**
- Verify App ID format (32-character string)
- Check Agora Console for project status
- Test with Agora's sample app to isolate issue

---


## Appendix D: Future Enhancements Roadmap

### Version 1.1 (Current Release)
- [x] Voice calling (one-on-one)
- [x] Admin settings for Agora configuration
- [x] Call history
- [x] Notifications (Android)
- [x] Permission handling
- [x] Error handling

### Version 1.2 (Planned - Q2 2025)
- [ ] Video calling (toggle during call)
- [ ] Call recording (with user consent)
- [ ] Enhanced call quality metrics dashboard
- [ ] Call waiting (handle multiple incoming calls)
- [ ] Do Not Disturb mode

### Version 1.3 (Planned - Q3 2025)
- [ ] Group voice calls (3-10 participants)
- [ ] Screen sharing (web only)
- [ ] Call transfer
- [ ] Voicemail system
- [ ] Custom ringtones

### Version 2.0 (Planned - Q4 2025)
- [ ] AI-powered noise cancellation
- [ ] Real-time transcription
- [ ] Multi-language translation during calls
- [ ] Call analytics for businesses
- [ ] Integration with external PSTN (phone numbers)

---

## Appendix E: Cost Analysis

### Agora Free Tier
- **Included:** 10,000 minutes/month
- **Cost:** $0
- **Supports:** ~166 hours of calling per month
- **User Capacity:** 50-100 active users (assuming 2-3 hours/user/month)

### Agora Paid Tier (Beyond Free)
- **Voice calling:** $0.99 per 1,000 minutes (~$0.001/minute)
- **Example:** 50,000 minutes/month = $40/month
- **ROI:** Calculate based on user engagement and monetization strategy

### Firebase Costs (Firestore)
- **Calls collection:** ~1 document per call (small cost)
- **Realtime listeners:** 1 per active user (included in free tier for small apps)
- **Call history:** 2 documents per call (one for each user)
- **Estimated:** < $5/month for 1,000 calls

### Total Monthly Cost Estimate (1,000 active users)
- Agora: $0 (within free tier) to $100 (if heavy usage)
- Firebase: $5-$20
- **Total:** $5-$120/month

---


## Appendix F: Reference Links

### Official Documentation
- **Agora Flutter SDK:** https://docs.agora.io/en/voice-calling/get-started/get-started-sdk?platform=flutter
- **Agora API Reference:** https://api-ref.agora.io/en/voice-sdk/flutter/6.x/API/rtc_api_overview.html
- **Firebase Firestore:** https://firebase.google.com/docs/firestore
- **Flutter Riverpod:** https://riverpod.dev/docs/introduction/getting_started

### Packages
- **agora_rtc_engine:** https://pub.dev/packages/agora_rtc_engine
- **permission_handler:** https://pub.dev/packages/permission_handler
- **flutter_local_notifications:** https://pub.dev/packages/flutter_local_notifications
- **just_audio:** https://pub.dev/packages/just_audio
- **connectivity_plus:** https://pub.dev/packages/connectivity_plus

### Tutorials & Examples
- **Agora Flutter Quickstart:** https://github.com/AgoraIO/Flutter-SDK
- **Firebase Security Rules Guide:** https://firebase.google.com/docs/firestore/security/get-started
- **Riverpod Best Practices:** https://riverpod.dev/docs/concepts/reading

### Support
- **Agora Developer Community:** https://www.agora.io/en/community/
- **Firebase Support:** https://firebase.google.com/support
- **Flutter Discord:** https://discord.gg/flutter

---

## Appendix G: Glossary

**Agora:** Real-time communication platform providing voice/video SDKs  
**App Certificate:** Secret key for generating RTC tokens (secure authentication)  
**App ID:** Unique identifier for Agora project  
**Channel:** Virtual room where users communicate (identified by channel name)  
**Firestore:** NoSQL cloud database (Firebase service)  
**RTC:** Real-Time Communication  
**UID:** User ID in Agora channel (numeric)  
**Token:** Authentication token for joining Agora channel (optional but recommended)  
**Signaling:** Communication protocol for call setup/teardown (managed via Firestore)  
**Riverpod:** State management library for Flutter  
**Permission Handler:** Flutter package for requesting runtime permissions  
**Foreground Service:** Android service that keeps app alive in background  

---

## Document Revision History

| Version | Date | Author | Changes |
|---------|------|--------|---------|
| 1.0.0 | Jan 2025 | AI Assistant | Initial specification created |

---

**END OF SPECIFICATION**

This specification is production-ready and provides a complete blueprint for implementing Agora voice calling in ZealChat. All requirements, design decisions, implementation tasks, and testing strategies are defined. Development can begin immediately following this spec.
