import * as functions from "firebase-functions";
import * as admin from "firebase-admin";
import axios from "axios";

/**
 * Creates a Dyte meeting and adds the caller as host participant.
 * Reads orgId/apiKey dynamically from Firestore app_settings/dyte.
 * Callable: createDyteMeeting({ conversationId, callType })
 */
export const createDyteMeeting = functions.https.onCall(async (data, context) => {
  if (!context.auth) {
    throw new functions.https.HttpsError("unauthenticated", "Auth required");
  }
  const { conversationId, callType } = data || {};
  if (!conversationId) {
    throw new functions.https.HttpsError("invalid-argument", "conversationId required");
  }

  const settingsDoc = await admin.firestore().collection("app_settings").doc("dyte").get();
  const settings = settingsDoc.data() || {};
  const orgId = settings.org_id;
  const apiKey = settings.api_key;
  if (!orgId || !apiKey) {
    throw new functions.https.HttpsError("failed-precondition", "Dyte not configured");
  }

  const authHeader = "Basic " + Buffer.from(`${orgId}:${apiKey}`).toString("base64");
  const baseUrl = "https://api.dyte.io/v2";

  // Create meeting
  const meetingRes = await axios.post(
    `${baseUrl}/meetings`,
    { title: `ZealChat ${callType || "voice"} call`, preferred_region: "ap-south-1" },
    { headers: { Authorization: authHeader, "Content-Type": "application/json" } }
  );
  const meeting = meetingRes.data?.data;
  const meetingId = meeting?.id;

  // Add host participant (caller)
  const callerId = context.auth.uid;
  const callerDoc = await admin.firestore().collection("users").doc(callerId).get();
  const callerName = callerDoc.data()?.full_name || "User";
  const partRes = await axios.post(
    `${baseUrl}/meetings/${meetingId}/participants`,
    { name: callerName, preset_name: callType === "video" ? "group_call_host" : "audio_only", custom_participant_id: callerId },
    { headers: { Authorization: authHeader, "Content-Type": "application/json" } }
  );
  const participant = partRes.data?.data;
  const authToken = participant?.token;

  // Persist call doc
  const callRef = await admin.firestore().collection("calls").add({
    conversation_id: conversationId,
    meeting_id: meetingId,
    call_type: callType || "voice",
    status: "ringing",
    created_by: callerId,
    participants: [callerId],
    dyte_auth_token: authToken,
    created_at: admin.firestore.FieldValue.serverTimestamp(),
  });

  return { callId: callRef.id, meetingId, authToken };
});

export const addDyteParticipant = functions.https.onCall(async (data, context) => {
  if (!context.auth) throw new functions.https.HttpsError("unauthenticated", "Auth required");
  const { callId } = data || {};
  const callDoc = await admin.firestore().collection("calls").doc(callId).get();
  if (!callDoc.exists) throw new functions.https.HttpsError("not-found", "Call not found");
  const call = callDoc.data() as any;

  const settingsDoc = await admin.firestore().collection("app_settings").doc("dyte").get();
  const settings = settingsDoc.data() || {};
  const authHeader = "Basic " + Buffer.from(`${settings.org_id}:${settings.api_key}`).toString("base64");

  const userDoc = await admin.firestore().collection("users").doc(context.auth.uid).get();
  const name = userDoc.data()?.full_name || "User";
  const partRes = await axios.post(
    `https://api.dyte.io/v2/meetings/${call.meeting_id}/participants`,
    { name, preset_name: call.call_type === "video" ? "group_call_participant" : "audio_only", custom_participant_id: context.auth.uid },
    { headers: { Authorization: authHeader, "Content-Type": "application/json" } }
  );
  const token = partRes.data?.data?.token;
  await callDoc.ref.update({ participants: admin.firestore.FieldValue.arrayUnion(context.auth.uid) });
  return { authToken: token, meetingId: call.meeting_id };
});

/**
 * Sends FCM incoming-call push to callee (with data payload so it works when app closed/background).
 * Callable: sendIncomingCallNotification({ callId, calleeId })
 */
export const sendIncomingCallNotification = functions.https.onCall(async (data, context) => {
  if (!context.auth) throw new functions.https.HttpsError("unauthenticated", "Auth required");
  const { callId, calleeId } = data || {};
  if (!callId || !calleeId) throw new functions.https.HttpsError("invalid-argument", "callId & calleeId required");

  const callDoc = await admin.firestore().collection("calls").doc(callId).get();
  if (!callDoc.exists) throw new functions.https.HttpsError("not-found", "Call not found");
  const call = callDoc.data() as any;

  const callerDoc = await admin.firestore().collection("users").doc(call.created_by).get();
  const callerName = callerDoc.data()?.full_name || "Someone";

  const calleeDoc = await admin.firestore().collection("users").doc(calleeId).get();
  const calleeData = calleeDoc.data() as any;
  const fcmToken = calleeData?.fcm_token || calleeData?.fcmToken;
  if (!fcmToken) throw new functions.https.HttpsError("not-found", "No FCM token for callee");

  const message: admin.messaging.Message = {
    token: fcmToken,
    notification: {
      title: "Incoming ${call.call_type} call",
      body: callerName,
    },
    data: {
      type: "incoming_call",
      call_id: callId,
      meeting_id: call.meeting_id,
      call_type: call.call_type,
      caller_id: call.created_by,
      caller_name: callerName,
      click_action: "FLUTTER_NOTIFICATION_CLICK",
    },
    android: {
      priority: "high",
      notification: { channelId: "incoming_calls", priority: "high", sound: "default" },
    },
    apns: {
      payload: { aps: { sound: "default", badge: 1, "content-available": 1 } },
    },
  };

  await admin.messaging().send(message);
  return { success: true };
});
