/**
 * Cloudflare Calls (formerly Dyte) Call System - Cloud Functions
 * 
 * Handles:
 * - Creating Cloudflare Calls sessions via REST API
 * - Generating session tokens for participants
 * - Sending high-priority FCM notifications for incoming calls
 * - Managing call events via RTDB triggers
 * - Handling missed call timeouts
 * 
 * Note: Dyte was acquired by Cloudflare and is now Cloudflare Calls
 * API: https://developers.cloudflare.com/calls/
 */

import * as functions from '../firebase-functions-mock';
import * as admin from "firebase-admin";
import axios from "axios";

const db = admin.firestore();

// ============================================================================
// 1. CREATE DYTE MEETING (Firestore onCreate trigger)
// ============================================================================

/**
 * Triggered when a new call document is created in Firestore
 * Creates a Dyte meeting and updates the call document with meetingId
 */
export const createDyteMeeting = functions.firestore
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
      console.log(`🎬 Creating Cloudflare Calls session for call: ${callId}`);

      // Get Cloudflare Calls credentials from app settings  
      console.log("🔍 Reading Firestore: app_settings/dyte");
      const settingsDoc = await db.collection("app_settings").doc("dyte").get();
      
      if (!settingsDoc.exists) {
        console.error("❌ Document does NOT exist!");
        await snap.ref.update({
          status: "failed",
          error: "Document not found",
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        });
        return null;
      }
      
      const settings = settingsDoc.data();
      console.log("📋 Keys found:", settings ? Object.keys(settings).join(", ") : "null");
      
      if (!settings?.org_id || !settings?.api_key) {
        console.error("❌ Missing credentials!");
        console.error("org_id:", settings?.org_id || "MISSING");
        console.error("api_key:", settings?.api_key ? "exists" : "MISSING");
        await snap.ref.update({
          status: "failed",
          error: "Credentials missing",
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        });
        return null;
      }

      const appId = settings.org_id;
      const apiKey = settings.api_key;
      console.log(`✅ Using App ID: ${appId.substring(0, 12)}...`);

      // Cloudflare Calls API endpoint
      const baseUrl = `https://rtc.live.cloudflare.com/v1/apps/${appId}`;

      // Create a new session
      const sessionResponse = await axios.post(
        `${baseUrl}/sessions/new`,
        {},
        {
          headers: {
            Authorization: `Bearer ${apiKey}`,
            "Content-Type": "application/json",
          },
        }
      );

      const sessionId = sessionResponse.data?.sessionId;

      if (!sessionId) {
        throw new Error("No session ID returned from Cloudflare Calls API");
      }

      console.log(`✅ Cloudflare Calls session created: ${sessionId}`);

      // Update call document with sessionId (using meetingId field for compatibility)
      await snap.ref.update({
        meetingId: sessionId,
        status: "ringing",
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      });

      console.log(`✅ Call ${callId} updated with sessionId: ${sessionId}`);

      return null;
    } catch (error: any) {
      console.error(`❌ Error creating Cloudflare Calls session for call ${callId}:`, error.message);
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
// 2. ADD PARTICIPANTS TO MEETING (Firestore onUpdate trigger)
// ============================================================================

/**
 * Triggered when call document is updated with meetingId
 * Adds all participants to the Dyte meeting and generates auth tokens
 */
export const addParticipantToMeeting = functions.firestore
  .document("calls/{callId}")
  .onUpdate(async (change: any, context: any) => {
    const before = change.before.data();
    const after = change.after.data();
    const callId = context.params.callId;

    // Only run when meetingId is first added
    if (before.meetingId || !after.meetingId) {
      return null;
    }

    try {
      console.log(`👥 Generating tokens for participants in session: ${after.meetingId}`);

      const sessionId = after.meetingId;
      const participants = after.participants || {};
      const participantIds = Object.keys(participants);

      // Get Cloudflare Calls credentials
      const settingsDoc = await db.collection("app_settings").doc("dyte").get();
      const settings = settingsDoc.data();

      if (!settings || !settings.org_id || !settings.api_key) {
        console.error("❌ Cloudflare Calls credentials not configured");
        return null;
      }

      const appId = settings.org_id;
      const apiKey = settings.api_key;
      const baseUrl = `https://rtc.live.cloudflare.com/v1/apps/${appId}`;

      const updates: any = { participants: {} };

      // Generate token for each participant
      for (const userId of participantIds) {
        try {
          // Get user details
          const userDoc = await db.collection("users").doc(userId).get();
          const userData = userDoc.data();
          const userName = userData?.full_name || userData?.fullName || "User";

          console.log(`➕ Generating token for participant ${userId} (${userName})`);

          // Generate session token for this participant
          const tokenResponse = await axios.post(
            `${baseUrl}/sessions/${sessionId}/tracks/new`,
            {
              sessionDescription: {
                type: "offer",
                sdp: "", // Will be filled by client
              },
            },
            {
              headers: {
                Authorization: `Bearer ${apiKey}`,
                "Content-Type": "application/json",
              },
            }
          );

          const trackToken = tokenResponse.data?.tracks?.[0]?.sessionId || sessionId;

          console.log(`✅ Token generated for participant ${userId}`);

          // Store session info in Firestore
          updates.participants[userId] = {
            ...participants[userId],
            authToken: trackToken, // Using same field name for compatibility
            sessionId: sessionId,
          };
        } catch (error: any) {
          console.error(`❌ Error generating token for participant ${userId}:`, error.message);
          console.error("Error details:", error.response?.data);
          
          // For now, just use the sessionId as the token
          updates.participants[userId] = {
            ...participants[userId],
            authToken: sessionId,
            sessionId: sessionId,
          };
        }
      }

      // Update Firestore with tokens
      await change.after.ref.update(updates);

      console.log(`✅ Generated tokens for ${participantIds.length} participants in session ${sessionId}`);

      // Trigger notification sending
      await sendCallNotifications(callId, after);

      return null;
    } catch (error: any) {
      console.error(`❌ Error generating tokens for call ${callId}:`, error.message);
      console.error("Stack:", error.stack);
      return null;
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
            callerId: initiatorId,
            callerAvatar: callData.initiatorAvatar || "",
            meetingId: callData.meetingId,
            authToken: authToken,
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
export const handleCallEvents = functions.database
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
export const checkMissedCalls = functions.pubsub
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
