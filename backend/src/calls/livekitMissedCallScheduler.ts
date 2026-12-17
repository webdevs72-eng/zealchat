/**
 * LiveKit Missed Call Scheduler
 * 
 * Periodically checks for ringing calls that have timed out
 * and marks them as missed
 */

import * as functions from '../firebase-functions-mock';
import * as admin from 'firebase-admin';

const db = admin.firestore();

/**
 * Check for missed calls every minute
 * 
 * Marks ringing calls as missed if:
 * - Call has been ringing for more than 60 seconds
 */
export const checkLiveKitMissedCalls = functions
  // .region() removed for Express compatibility
  .pubsub
  .schedule('every 1 minutes')
  .onRun(async () => {
    try {
      console.log('⏰ [MissedCallScheduler] Checking for missed calls...');

      const now = Date.now();
      const missedThreshold = 60 * 1000; // 60 seconds

      // Find all ringing calls
      const ringingCalls = await db
        .collection('calls')
        .where('status', '==', 'ringing')
        .get();

      if (ringingCalls.empty) {
        console.log('✅ [MissedCallScheduler] No ringing calls found');
        return null;
      }

      console.log(`📞 [MissedCallScheduler] Found ${ringingCalls.size} ringing call(s)`);
      let missedCount = 0;

      for (const callDoc of ringingCalls.docs) {
        const callData = callDoc.data();
        const createdAt = callData.createdAt?.toMillis() || now;
        const age = now - createdAt;

        // Skip if call is not old enough
        if (age < missedThreshold) {
          continue;
        }

        console.log(`⏰ [MissedCallScheduler] Call ${callDoc.id} has been ringing for ${Math.floor(age / 1000)}s - marking as missed`);

        const updates: any = {
          status: 'ended',
          endedAt: admin.firestore.FieldValue.serverTimestamp(),
        };

        // Mark all ringing participants as missed
        const participants = callData.participants || {};
        for (const [userId, participant] of Object.entries(participants)) {
          const p = participant as any;
          if (p.status === 'ringing') {
            updates[`participants.${userId}.status`] = 'missed';
            missedCount++;

            // Send missed call notification
            await sendMissedCallNotification(userId, callData, callDoc.id);
          }
        }

        // Update the call document
        await callDoc.ref.update(updates);
      }

      console.log(`✅ [MissedCallScheduler] Marked ${missedCount} participant(s) as missed`);
      return null;
    } catch (error: any) {
      console.error(`❌ [MissedCallScheduler] Error checking missed calls: ${error.message}`);
      return null;
    }
  });

/**
 * Send missed call notification to user
 */
async function sendMissedCallNotification(
  userId: string,
  callData: any,
  callId: string
) {
  try {
    // Get user's FCM token
    const userDoc = await db.collection('users').doc(userId).get();
    if (!userDoc.exists) {
      console.error(`❌ [MissedCallScheduler] User ${userId} not found`);
      return;
    }

    const userData = userDoc.data()!;
    const fcmToken = userData.fcmToken;

    if (!fcmToken) {
      console.log(`⚠️ [MissedCallScheduler] No FCM token for user ${userId}`);
      return;
    }

    // Get caller info
    const callerId = callData.initiatorId || callData.callerId;
    const callerName = callData.initiatorName || callData.callerName || 'Unknown';
    const callType = callData.callType || 'audio';

    // Send missed call notification
    const message = {
      token: fcmToken,
      notification: {
        title: 'Missed Call',
        body: `Missed ${callType} call from ${callerName}`,
      },
      data: {
        type: 'missed_call',
        callId,
        callerId,
        callerName,
        callType,
      },
      android: {
        priority: 'high' as const,
      },
    };

    await admin.messaging().send(message);
    console.log(`✅ [MissedCallScheduler] Missed call notification sent to ${userId} for call ${callId}`);
  } catch (error: any) {
    console.error(`❌ [MissedCallScheduler] Error sending missed call notification to ${userId}:`, error.message);
  }
}

