/**
 * 100ms (HMS) Call System - Cloud Functions
 * 
 * Handles:
 * - Generating JWT auth tokens for 100ms rooms
 * - Creating rooms dynamically
 * - Sending high-priority FCM notifications for incoming calls
 * - Managing call events via RTDB triggers
 * - Handling missed call timeouts
 * 
 * API Documentation: https://www.100ms.live/docs/server-side/v2/introduction/basics
 */

import * as functions from '../firebase-functions-mock';
import * as admin from "firebase-admin";
import jwt from "jsonwebtoken";
import axios from "axios";

const db = admin.firestore();

// ============================================================================
// HELPER: Generate 100ms Auth Token
// ============================================================================

/**
 * Generates a JWT auth token for 100ms
 * @param appAccessKey - 100ms app access key
 * @param appSecret - 100ms app secret
 * @param roomId - Room ID to join
 * @param userId - User ID
 * @param role - User role (available roles: speaker, listener, moderator)
 * @returns JWT token string
 */
function generateHMSToken(
  appAccessKey: string,
  appSecret: string,
  roomId: string,
  userId: string,
  role: string = "speaker" // Default to speaker for call participants
): string {
  const now = Math.floor(Date.now() / 1000);
  
  const payload = {
    access_key: appAccessKey,
    room_id: roomId,
    user_id: userId,
    role: role,
    type: "app",
    version: 2,
    jti: `${userId}-${roomId}-${now}`, // JWT ID (required by 100ms)
    iat: now,
    nbf: now,
    exp: now + 86400, // 24 hours expiry
  };

  const token = jwt.sign(payload, appSecret, {
    algorithm: "HS256",
  });

  return token;
}

// ============================================================================
// HELPER: Create 100ms Room
// ============================================================================

/**
 * Creates a new room in 100ms
 * @param appAccessKey - 100ms app access key
 * @param appSecret - 100ms app secret (for management token)
 * @param roomName - Name of the room
 * @returns Room ID
 */
async function createHMSRoom(
  appAccessKey: string,
  appSecret: string,
  roomName: string
): Promise<string> {
  try {
    const now = Math.floor(Date.now() / 1000);
    
    // Generate management token with all required fields
    const managementToken = jwt.sign(
      {
        access_key: appAccessKey,
        type: "management",
        version: 2,
        jti: `${appAccessKey}-${now}`, // JWT ID (required by 100ms)
        iat: now,
        nbf: now,
        exp: now + 86400, // 24 hours expiry
      },
      appSecret,
      { algorithm: "HS256" }
    );

    // Create room via 100ms API
    const response = await axios.post(
      "https://api.100ms.live/v2/rooms",
      {
        name: roomName,
        description: `ZealChat call room - ${roomName}`,
        recording_info: {
          enabled: false,
        },
      },
      {
        headers: {
          Authorization: `Bearer ${managementToken}`,
          "Content-Type": "application/json",
        },
      }
    );

    const roomId = response.data?.id;

    if (!roomId) {
      throw new Error("No room ID returned from 100ms API");
    }

    console.log(`✅ 100ms room created: ${roomId}`);
    return roomId;
  } catch (error: any) {
    console.error("❌ Error creating 100ms room:", error.response?.data || error.message);
    throw error;
  }
}

// ============================================================================
// 1. CREATE HMS MEETING (Firestore onCreate trigger)
// ============================================================================

/**
 * Triggered when a new call document is created in Firestore
 * Creates a 100ms room and generates auth tokens for all participants
 */
export const createHMSMeeting = functions.firestore
  .document("calls/{callId}")
  .onCreate(async (snap: any, context: any) => {
    const callData = snap.data();
    const callId = context.params.callId;

    // Only process if status is 'initiating'
    if (callData.status !== "initiating") {
      console.log(`⏭️ Skipping call ${callId} - status is ${callData.status}`);
      return null;
    }

    try {
      console.log(`🎬 Creating 100ms room for call: ${callId}`);

      // Get 100ms credentials from app settings
      console.log("🔍 Reading Firestore: app_settings/hms");
      const settingsDoc = await db.collection("app_settings").doc("hms").get();

      if (!settingsDoc.exists) {
        console.error("❌ HMS config document does NOT exist!");
        await snap.ref.update({
          status: "failed",
          error: "HMS configuration not found",
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        });
        return null;
      }

      const settings = settingsDoc.data();
      console.log("📋 HMS config keys found:", settings ? Object.keys(settings).join(", ") : "null");

      if (!settings?.app_access_key || !settings?.app_secret) {
        console.error("❌ Missing 100ms credentials!");
        console.error("app_access_key:", settings?.app_access_key ? "exists" : "MISSING");
        console.error("app_secret:", settings?.app_secret ? "exists" : "MISSING");
        await snap.ref.update({
          status: "failed",
          error: "100ms credentials not configured",
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        });
        return null;
      }

      const appAccessKey = settings.app_access_key;
      const appSecret = settings.app_secret;
      const defaultRoomId = settings.default_room_id;

      console.log(`✅ Using 100ms app access key: ${appAccessKey.substring(0, 12)}...`);

      let roomId: string;

      // Use default room if configured, otherwise create a new one
      if (defaultRoomId) {
        console.log(`📌 Using default room: ${defaultRoomId}`);
        roomId = defaultRoomId;
      } else {
        console.log("🆕 Creating new room...");
        const roomName = `call_${callId}_${Date.now()}`;
        roomId = await createHMSRoom(appAccessKey, appSecret, roomName);
      }

      // Generate auth tokens for all participants
      const participants = callData.participants || {};
      const participantIds = Object.keys(participants);
      const updates: any = { participants: {} };

      console.log(`👥 Generating auth tokens for ${participantIds.length} participants...`);

      for (const userId of participantIds) {
        try {
          // Get user details
          const userDoc = await db.collection("users").doc(userId).get();
          const userData = userDoc.data();
          const userName = userData?.full_name || userData?.fullName || "User";

          // Determine role based on your 100ms template roles: speaker, listener, moderator
          // For voice/video calls: initiator = moderator, participants = speaker
          const role = userId === callData.initiatorId ? "moderator" : "speaker";

          console.log(`➕ Generating token for ${userId} (${userName}) - role: ${role}`);

          // Generate JWT auth token
          const authToken = generateHMSToken(
            appAccessKey,
            appSecret,
            roomId,
            userId,
            role
          );

          console.log(`✅ Token generated for ${userId}`);

          // Store token in Firestore
          updates.participants[userId] = {
            ...participants[userId],
            authToken: authToken,
            roomId: roomId,
            role: role,
          };
        } catch (error: any) {
          console.error(`❌ Error generating token for ${userId}:`, error.message);
          // Continue with other participants
        }
      }

      // Update call document with roomId and tokens
      updates.meetingId = roomId; // Using meetingId for compatibility
      updates.roomId = roomId;
      updates.status = "ringing";
      updates.updatedAt = admin.firestore.FieldValue.serverTimestamp();

      await snap.ref.update(updates);

      console.log(`✅ Call ${callId} updated with roomId: ${roomId}`);

      // Send call notifications
      await sendCallNotifications(callId, { ...callData, ...updates });

      return null;
    } catch (error: any) {
      console.error(`❌ Error creating 100ms room for call ${callId}:`, error.message);
      console.error("Error details:", error.response?.data || error.stack);

      await snap.ref.update({
        status: "failed",
        error: error.message,
        errorDetails: error.response?.data || null,
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      });

      return null;
    }
  });

// ============================================================================
// 2. GENERATE AUTH TOKEN (Callable function)
// ============================================================================

/**
 * Callable function to generate a 100ms auth token on-demand
 * Used when a user needs to rejoin or when token expires
 */
export const generateHMSAuthToken = functions.https.onCall(async (data: any, context: any) => {
  try {
    // Verify user is authenticated
    if (!context.auth) {
      throw new functions.https.HttpsError(
        "unauthenticated",
        "User must be authenticated to generate auth token"
      );
    }

    const userId = context.auth.uid;
    const { roomId, role = "guest" } = data;

    if (!roomId) {
      throw new functions.https.HttpsError(
        "invalid-argument",
        "roomId is required"
      );
    }

    console.log(`🔑 Generating auth token for user ${userId}, room ${roomId}`);

    // Get 100ms credentials
    const settingsDoc = await db.collection("app_settings").doc("hms").get();

    if (!settingsDoc.exists) {
      throw new functions.https.HttpsError(
        "not-found",
        "100ms configuration not found"
      );
    }

    const settings = settingsDoc.data();

    if (!settings?.app_access_key || !settings?.app_secret) {
      throw new functions.https.HttpsError(
        "failed-precondition",
        "100ms credentials not configured"
      );
    }

    // Generate token
    const authToken = generateHMSToken(
      settings.app_access_key,
      settings.app_secret,
      roomId,
      userId,
      role
    );

    console.log(`✅ Auth token generated for user ${userId}`);

    return {
      success: true,
      authToken: authToken,
      roomId: roomId,
    };
  } catch (error: any) {
    console.error("❌ Error generating auth token:", error);
    
    if (error instanceof functions.https.HttpsError) {
      throw error;
    }
    
    throw new functions.https.HttpsError(
      "internal",
      "Failed to generate auth token",
      error.message
    );
  }
});

// ============================================================================
// 3. SEND CALL NOTIFICATIONS
// ============================================================================

/**
 * Sends high-priority FCM notifications to all recipients
 * Uses data-only payload to wake app even when terminated
 */
async function sendCallNotifications(callId: string, callData: any) {
  try {
    const initiatorId = callData.initiatorId;
    const participants = callData.participants || {};
    const participantIds = Object.keys(participants).filter((id) => id !== initiatorId);

    console.log(`📲 Sending call notifications to ${participantIds.length} recipient(s)`);

    for (const recipientId of participantIds) {
      try {
        // Get recipient's FCM token
        const userDoc = await db.collection("users").doc(recipientId).get();
        const userData = userDoc.data();
        const fcmToken = userData?.fcm_token || userData?.fcmToken;

        if (!fcmToken) {
          console.warn(`⚠️ No FCM token for user ${recipientId}`);
          continue;
        }

        const authToken = participants[recipientId]?.authToken;
        const roomId = participants[recipientId]?.roomId || callData.roomId;

        if (!authToken) {
          console.warn(`⚠️ No auth token for user ${recipientId}, skipping notification`);
          continue;
        }

        // Send high-priority data-only notification
        const message: admin.messaging.Message = {
          token: fcmToken,
          data: {
            type: "call",
            callId: callId,
            callType: callData.type || "audio", // 'audio' or 'video'
            callerName: callData.initiatorName || "Unknown",
            callerPhone: callData.initiatorPhone || "", // Caller's phone for contact lookup
            callerId: initiatorId,
            callerAvatar: callData.initiatorAvatar || "",
            roomId: roomId,
            authToken: authToken,
            // Legacy fields for compatibility
            meetingId: roomId,
          },
          android: {
            priority: "high",
            ttl: 60000, // 60 seconds
          },
          apns: {
            headers: {
              "apns-priority": "10",
              "apns-push-type": "voip", // Important for iOS CallKit
            },
            payload: {
              aps: {
                "content-available": 1,
              },
            },
          },
        };

        await admin.messaging().send(message);
        console.log(`✅ Call notification sent to ${recipientId}`);
      } catch (error: any) {
        console.error(`❌ Error sending notification to ${recipientId}:`, error.message);
        // Continue with other recipients
      }
    }

    console.log(`✅ Call notifications sent for call ${callId}`);
  } catch (error: any) {
    console.error(`❌ Error in sendCallNotifications:`, error.message);
  }
}

// ============================================================================
// 4. HANDLE CALL EVENTS (RTDB onWrite trigger)
// ============================================================================

/**
 * Listens to call events in RTDB and updates Firestore accordingly
 * Events: accepted, declined, ended
 */
export const handleHMSCallEvents = functions.database
  .ref("/call_events/{callId}/{eventId}")
  .onWrite(async (change: any, context: any) => {
    if (!change.after.exists()) {
      return null;
    }

    const event = change.after.val();
    const callId = context.params.callId;

    try {
      const callRef = db.collection("calls").doc(callId);
      const callDoc = await callRef.get();

      if (!callDoc.exists) {
        console.warn(`⚠️ Call ${callId} not found in Firestore`);
        return null;
      }

      const callData = callDoc.data()!;

      console.log(`📞 Handling call event: ${event.event} for call ${callId} by user ${event.userId}`);

      switch (event.event) {
        case "accepted":
          // Update participant status to accepted
          await callRef.update({
            [`participants.${event.userId}.status`]: "accepted",
            [`participants.${event.userId}.joinedAt`]: admin.firestore.FieldValue.serverTimestamp(),
            status: "active",
            startedAt: callData.startedAt || admin.firestore.FieldValue.serverTimestamp(),
          });
          console.log(`✅ Call ${callId} accepted by ${event.userId}`);
          break;

        case "declined":
          // Update participant status to declined
          await callRef.update({
            [`participants.${event.userId}.status`]: "declined",
          });

          // Check if all participants declined
          const participants = callData.participants || {};
          const recipientIds = Object.keys(participants).filter((id) => id !== callData.initiatorId);

          const allDeclined = recipientIds.every((id) => {
            return participants[id]?.status === "declined";
          });

          if (allDeclined) {
            await callRef.update({ status: "rejected" });
            console.log(`✅ All recipients declined call ${callId}`);
          }
          break;

        case "ended":
          // Update participant left time
          await callRef.update({
            [`participants.${event.userId}.leftAt`]: admin.firestore.FieldValue.serverTimestamp(),
          });

          // Check if all participants left
          const updatedDoc = await callRef.get();
          const updatedData = updatedDoc.data()!;
          const updatedParticipants = updatedData.participants || {};

          const allLeft = Object.values(updatedParticipants).every((p: any) => p.leftAt !== null && p.leftAt !== undefined);

          if (allLeft && updatedData.startedAt) {
            // Calculate duration
            const startTime = updatedData.startedAt.toMillis();
            const endTime = Date.now();
            const duration = Math.floor((endTime - startTime) / 1000); // in seconds

            await callRef.update({
              status: "ended",
              endedAt: admin.firestore.FieldValue.serverTimestamp(),
              duration: duration,
            });

            console.log(`✅ Call ${callId} ended - duration: ${duration}s`);
          }
          break;

        default:
          console.log(`ℹ️ Unhandled event type: ${event.event}`);
      }

      return null;
    } catch (error: any) {
      console.error(`❌ Error handling call event for ${callId}:`, error.message);
      console.error("Stack:", error.stack);
      return null;
    }
  });

// ============================================================================
// 5. CHECK FOR MISSED CALLS (Scheduled function)
// ============================================================================

/**
 * Runs every minute to check for calls that have been ringing for >60 seconds
 * Marks them as missed
 */
export const checkHMSMissedCalls = functions.pubsub
  .schedule("every 1 minutes")
  .onRun(async () => {
    try {
      console.log("⏰ Checking for missed calls...");

      const now = Date.now();
      const timeout = 60000; // 60 seconds

      // Find calls that are ringing for more than 60 seconds
      const ringingCalls = await db
        .collection("calls")
        .where("status", "==", "ringing")
        .get();

      let missedCount = 0;

      for (const doc of ringingCalls.docs) {
        const callData = doc.data();
        const createdAt = callData.createdAt?.toMillis() || 0;

        // Check if call has been ringing for more than 60 seconds
        if (now - createdAt > timeout) {
          const participants = callData.participants || {};

          // Update participants who haven't responded
          const updates: any = {};
          for (const [userId, participant] of Object.entries(participants)) {
            const p = participant as any;
            if (p.status === "ringing") {
              updates[`participants.${userId}.status`] = "missed";

              // Send missed call notification
              await sendMissedCallNotification(userId, callData);
            }
          }

          updates.status = "missed";
          updates.endedAt = admin.firestore.FieldValue.serverTimestamp();

          await doc.ref.update(updates);
          missedCount++;

          console.log(`✅ Marked call ${doc.id} as missed`);
        }
      }

      console.log(`✅ Checked missed calls - marked ${missedCount} as missed`);
      return null;
    } catch (error: any) {
      console.error("❌ Error checking missed calls:", error.message);
      return null;
    }
  });

/**
 * Send missed call notification to user
 */
async function sendMissedCallNotification(userId: string, callData: any) {
  try {
    const userDoc = await db.collection("users").doc(userId).get();
    const userData = userDoc.data();
    const fcmToken = userData?.fcm_token || userData?.fcmToken;

    if (!fcmToken) {
      return;
    }

    const message: admin.messaging.Message = {
      token: fcmToken,
      notification: {
        title: "Missed Call",
        body: `Missed ${callData.type} call from ${callData.initiatorName}`,
      },
      data: {
        type: "missed_call",
        callId: callData.callId || "",
        callerId: callData.initiatorId,
      },
    };

    await admin.messaging().send(message);
    console.log(`✅ Missed call notification sent to ${userId}`);
  } catch (error: any) {
    console.error(`❌ Error sending missed call notification to ${userId}:`, error.message);
  }
}

