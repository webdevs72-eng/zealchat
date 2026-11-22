# 100ms JWT Token Fix Applied ✅

## Issue Found
The 100ms API was rejecting JWT tokens with error:
```
code: 401,
message: 'Token validation error',
details: [ 'null jti' ]
```

## Root Cause
The JWT tokens generated for 100ms were missing the `jti` (JWT ID) field, which is **required** by the 100ms API.

## Fix Applied

### 1. Management Token (for creating rooms)
Added `jti` field to management token:
```typescript
const managementToken = jwt.sign(
  {
    access_key: appAccessKey,
    type: "management",
    version: 2,
    jti: `${appAccessKey}-${now}`, // ✅ Added JWT ID
    iat: now,
    nbf: now,
    exp: now + 86400, // 24 hours expiry
  },
  appSecret,
  { algorithm: "HS256" }
);
```

### 2. User Auth Token (for joining rooms)
Added `jti` field to user auth token:
```typescript
const payload = {
  access_key: appAccessKey,
  room_id: roomId,
  user_id: userId,
  role: role,
  type: "app",
  version: 2,
  jti: `${userId}-${roomId}-${now}`, // ✅ Added JWT ID
  iat: now,
  nbf: now,
  exp: now + 86400, // 24 hours expiry
};
```

## JWT Token Format
Both tokens now include all required fields per 100ms documentation:

**Management Token Fields:**
- `access_key` - Your 100ms app access key
- `type` - "management" (for API operations)
- `version` - 2 (API version)
- `jti` - Unique JWT ID (format: `{appAccessKey}-{timestamp}`)
- `iat` - Issued at timestamp
- `nbf` - Not before timestamp
- `exp` - Expiration timestamp (24 hours)

**User Auth Token Fields:**
- `access_key` - Your 100ms app access key
- `room_id` - Room to join
- `user_id` - User identifier
- `role` - User role ("host" or "guest")
- `type` - "app" (for client SDK)
- `version` - 2 (API version)
- `jti` - Unique JWT ID (format: `{userId}-{roomId}-{timestamp}`)
- `iat` - Issued at timestamp
- `nbf` - Not before timestamp
- `exp` - Expiration timestamp (24 hours)

## Deployment Status
✅ **Deployed successfully** to Firebase

**Functions Updated:**
- `createHMSMeeting` - Creates rooms and generates tokens
- `generateHMSAuthToken` - On-demand token generation

## Testing
**Next Step:** Make a call and verify:
1. Room creation succeeds
2. Auth tokens are accepted by 100ms
3. Participants can join the call

## Reference
- 100ms JWT Documentation: https://www.100ms.live/docs/server-side/v2/foundation/authentication-and-tokens
