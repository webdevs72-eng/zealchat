/**
 * LiveKit Call Management Functions
 * 
 * Handles token generation and call lifecycle for LiveKit-based calls
 */

import * as functions from '../firebase-functions-mock';
import * as admin from 'firebase-admin';
import { AccessToken } from 'livekit-server-sdk';
// import { defineSecret } from 'firebase-functions/params'; // Removed for Express compatibility

// Define secrets from environment variables
const LIVEKIT_API_KEY = { value: () => process.env.LIVEKIT_API_KEY || '' };
const LIVEKIT_API_SECRET = { value: () => process.env.LIVEKIT_API_SECRET || '' };
const LIVEKIT_URL = { value: () => process.env.LIVEKIT_URL || '' };

const db = admin.firestore();

interface CreateTokenRequest {
  roomName: string;
  participantName: string;
  metadata?: string;
}

interface CreateCallRequest {
  calleeId: string;
  callType: 'audio' | 'video';
  isGroupCall?: boolean;
  groupId?: string;
  groupName?: string;
}

interface JoinCallRequest {
  callId: string;
}

/**
 * Generate LiveKit access token for a participant
 */
export const createLiveKitToken = functions
  // .region() removed for Express compatibility
  .runWith({
    secrets: [LIVEKIT_API_KEY, LIVEKIT_API_SECRET, LIVEKIT_URL],
  })
  .https.onCall(async (data: CreateTokenRequest, context) => {
    // Verify authentication
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'User must be authenticated to generate token'
      );
    }

    const { roomName, participantName, metadata } = data;

    if (!roomName || !participantName) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'roomName and participantName are required'
      );
    }

    try {
      const apiKey = LIVEKIT_API_KEY.value().trim();
      const apiSecret = LIVEKIT_API_SECRET.value().trim();
      const serverUrl = LIVEKIT_URL.value().trim();

      // Create access token
      const token = new AccessToken(apiKey, apiSecret, {
        identity: context.auth.uid,
        name: participantName,
        metadata: metadata || JSON.stringify({ userId: context.auth.uid }),
      });

      // Grant permissions
      token.addGrant({
        room: roomName,
        roomJoin: true,
        canPublish: true,
        canSubscribe: true,
        canPublishData: true,
      });

      const jwt = await token.toJwt();

      functions.logger.info('LiveKit token generated', {
        userId: context.auth.uid,
        roomName,
        participantName,
      });

      return {
        token: jwt,
        serverUrl,
        roomName,
      };
    } catch (error) {
      functions.logger.error('Error generating LiveKit token', error);
      throw new functions.https.HttpsError(
        'internal',
        'Failed to generate access token'
      );
    }
  });

/**
 * Create a new call and generate room
 */
export const createCall = functions
  // .region() removed for Express compatibility
  .runWith({
    secrets: [LIVEKIT_API_KEY, LIVEKIT_API_SECRET, LIVEKIT_URL],
  })
  .https.onCall(async (data: CreateCallRequest, context) => {
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'User must be authenticated'
      );
    }

    const { calleeId, callType, isGroupCall, groupId, groupName } = data;
    const callerId = context.auth.uid;

    if (!calleeId && !isGroupCall) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'calleeId is required for P2P calls'
      );
    }

    if (isGroupCall && !groupId) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'groupId is required for group calls'
      );
    }

    try {
      // Get caller info
      const callerDoc = await db.collection('users').doc(callerId).get();
      const callerData = callerDoc.data();

      if (!callerData) {
        throw new functions.https.HttpsError('not-found', 'Caller not found');
      }

      // Extract caller name with phone number fallback
      const getCallerDisplayName = (data: any): string => {
        if (data.name || data.displayName) {
          return data.name || data.displayName;
        }
        // Extract phone from email or username (format: 2348107760478@zealchat.app)
        if (data.email) {
          const phoneMatch = data.email.match(/^(\d+)@/);
          if (phoneMatch) return `+${phoneMatch[1]}`;
        }
        if (data.username) {
          const phoneMatch = data.username.match(/^(\d+)@/);
          if (phoneMatch) return `+${phoneMatch[1]}`;
        }
        return 'Unknown';
      };

      const callerDisplayName = getCallerDisplayName(callerData);

      // Generate unique room name
      const timestamp = Date.now();
      const roomName = isGroupCall
        ? `group_${groupId}_${timestamp}`
        : `call_${callerId}_${calleeId}_${timestamp}`;

      // Create call document
      const callRef = db.collection('calls').doc();
      const callData = {
        callId: callRef.id,
        roomName,
        callType,
        isGroupCall: isGroupCall || false,
        initiatorId: callerId, // Changed from callerId for consistency
        callerName: callerDisplayName,
        callerAvatar: callerData.profileImageUrl || callerData.photoURL || null,
        status: 'ringing',
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
        startedAt: null,
        endedAt: null,
        participants: isGroupCall ? [] : [callerId],
        ...(isGroupCall
          ? {
              groupId,
              groupName: groupName || 'Group Call',
              recipientIds: [], // Will be populated when joining group
            }
          : {
              recipientIds: [calleeId], // Changed to array for consistency
            }),
      };

      await callRef.set(callData);

      // For P2P calls, notify the callee
      if (!isGroupCall) {
        const calleeDoc = await db.collection('users').doc(calleeId).get();
        const calleeData = calleeDoc.data();

        if (calleeData?.fcmToken) {
          // Send FCM notification - DATA ONLY (no notification field to prevent double notification)
          // The CallKit UI will be shown by the background handler
          await admin.messaging().send({
            token: calleeData.fcmToken,
            data: {
              type: 'incoming_call',
              sdkType: 'livekit',
              callId: callRef.id,
              callerId,
              callerName: callerDisplayName,
              callerPhone: callerData.email?.replace('@zealchat.phone', '').replace(/^(\d+)$/, '+$1') || '', // Extract phone from email format
              callType,
              roomName,
            },
            android: {
              priority: 'high',
            },
            apns: {
              payload: {
                aps: {
                  'content-available': 1,
                  sound: 'call_ringtone.caf',
                },
              },
            },
          });
        }
      } else {
        // For group calls, notify all group members
        const groupDoc = await db.collection('groups').doc(groupId!).get();
        const groupData = groupDoc.data();

        if (groupData?.members) {
          const memberIds = groupData.members.filter(
            (id: string) => id !== callerId
          );

          // Get all member tokens
          const memberDocs = await Promise.all(
            memberIds.map((id: string) => db.collection('users').doc(id).get())
          );

          const tokens = memberDocs
            .map((doc: admin.firestore.DocumentSnapshot) => doc.data()?.fcmToken)
            .filter(Boolean) as string[];

          if (tokens.length > 0) {
            await admin.messaging().sendEachForMulticast({
              tokens,
              notification: {
                title: `Group ${callType} call`,
                body: `${callerDisplayName} started a ${callType} call in ${groupName || 'a group'}`,
              },
              data: {
                type: 'incoming_group_call',
                sdkType: 'livekit',
                callId: callRef.id,
                callerId,
                callerName: callerDisplayName,
                callType,
                roomName,
                groupId: groupId || '',
                groupName: groupName || 'Group Call',
              },
              android: {
                priority: 'high',
                notification: {
                  channelId: 'calls',
                  priority: 'max',
                  sound: 'call_ringtone',
                },
              },
            });
          }
        }
      }

      functions.logger.info('Call created', {
        callId: callRef.id,
        roomName,
        callType,
        isGroupCall,
      });

      return {
        callId: callRef.id,
        roomName,
        status: 'ringing',
      };
    } catch (error) {
      functions.logger.error('Error creating call', error);
      throw new functions.https.HttpsError('internal', 'Failed to create call');
    }
  });

/**
 * Join an existing call
 */
export const joinCall = functions
  // .region() removed for Express compatibility
  .runWith({
    secrets: [LIVEKIT_API_KEY, LIVEKIT_API_SECRET, LIVEKIT_URL],
  })
  .https.onCall(async (data: JoinCallRequest, context) => {
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'User must be authenticated'
      );
    }

    const { callId } = data;
    const userId = context.auth.uid;

    if (!callId) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'callId is required'
      );
    }

    try {
      const callRef = db.collection('calls').doc(callId);
      const callDoc = await callRef.get();

      if (!callDoc.exists) {
        throw new functions.https.HttpsError('not-found', 'Call not found');
      }

      const callData = callDoc.data();

      if (!callData) {
        throw new functions.https.HttpsError('not-found', 'Call data not found');
      }

      // Check if call is still active
      if (callData.status === 'ended') {
        throw new functions.https.HttpsError(
          'failed-precondition',
          'Call has already ended'
        );
      }

      // Get user info
      const userDoc = await db.collection('users').doc(userId).get();
      const userData = userDoc.data();

      if (!userData) {
        throw new functions.https.HttpsError('not-found', 'User not found');
      }

      // Update call status to accepted when callee joins
      const updates: any = {};
      if (callData.status === 'ringing') {
        updates.status = 'accepted'; // Mark as accepted when callee joins
        updates.acceptedAt = admin.firestore.FieldValue.serverTimestamp();
      }

      // Add participant
      if (!callData.participants.includes(userId)) {
        updates.participants = admin.firestore.FieldValue.arrayUnion(userId);
      }

      if (Object.keys(updates).length > 0) {
        await callRef.update(updates);
      }

      // Generate LiveKit token
      const apiKey = LIVEKIT_API_KEY.value().trim();
      const apiSecret = LIVEKIT_API_SECRET.value().trim();
      const serverUrl = LIVEKIT_URL.value().trim();

      const token = new AccessToken(apiKey, apiSecret, {
        identity: userId,
        name: userData.name || 'Unknown',
        metadata: JSON.stringify({ userId, callId }),
      });

      token.addGrant({
        room: callData.roomName,
        roomJoin: true,
        canPublish: true,
        canSubscribe: true,
        canPublishData: true,
      });

      const jwt = await token.toJwt();

      functions.logger.info('User joined call', {
        userId,
        callId,
        roomName: callData.roomName,
      });

      return {
        token: jwt,
        serverUrl,
        roomName: callData.roomName,
        callType: callData.callType,
      };
    } catch (error) {
      functions.logger.error('Error joining call', error);
      throw new functions.https.HttpsError('internal', 'Failed to join call');
    }
  });

/**
 * End an active call
 */
export const endCall = functions
  // .region() removed for Express compatibility
  .https.onCall(async (data: { callId: string }, context) => {
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'User must be authenticated'
      );
    }

    const { callId } = data;
    const userId = context.auth.uid;

    if (!callId) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'callId is required'
      );
    }

    try {
      const callRef = db.collection('calls').doc(callId);
      const callDoc = await callRef.get();

      if (!callDoc.exists) {
        throw new functions.https.HttpsError('not-found', 'Call not found');
      }

      const callData = callDoc.data();

      if (!callData) {
        throw new functions.https.HttpsError('not-found', 'Call data not found');
      }

      // Only caller or participants can end the call
      if (
        callData.callerId !== userId &&
        !callData.participants.includes(userId)
      ) {
        throw new functions.https.HttpsError(
          'permission-denied',
          'User is not part of this call'
        );
      }

      // Calculate duration if call was active
      let duration = 0;
      if (callData.startedAt) {
        const startTime = callData.startedAt.toMillis();
        duration = Math.floor((Date.now() - startTime) / 1000); // Duration in seconds
      }

      // Update call status
      await callRef.update({
        status: 'ended',
        endedAt: admin.firestore.FieldValue.serverTimestamp(),
        duration,
        endedBy: userId,
      });

      functions.logger.info('Call ended', {
        callId,
        userId,
        duration,
      });

      return {
        success: true,
        duration,
      };
    } catch (error) {
      functions.logger.error('Error ending call', error);
      throw new functions.https.HttpsError('internal', 'Failed to end call');
    }
  });

/**
 * Reject an incoming call
 */
export const rejectCall = functions
  // .region() removed for Express compatibility
  .https.onCall(async (data: { callId: string }, context) => {
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'User must be authenticated'
      );
    }

    const { callId } = data;
    const userId = context.auth.uid;

    if (!callId) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'callId is required'
      );
    }

    try {
      const callRef = db.collection('calls').doc(callId);
      const callDoc = await callRef.get();

      if (!callDoc.exists) {
        throw new functions.https.HttpsError('not-found', 'Call not found');
      }

      const callData = callDoc.data();

      if (!callData) {
        throw new functions.https.HttpsError('not-found', 'Call data not found');
      }

      // Only callee can reject (check recipientIds array for P2P calls)
      const isCallee = callData.recipientIds && callData.recipientIds.includes(userId);
      if (!isCallee) {
        throw new functions.https.HttpsError(
          'permission-denied',
          'Only the callee can reject this call'
        );
      }

      // Update call status
      await callRef.update({
        status: 'rejected',
        endedAt: admin.firestore.FieldValue.serverTimestamp(),
        rejectedBy: userId,
      });

      // Notify caller
      const callerDoc = await db.collection('users').doc(callData.initiatorId).get();
      const callerData = callerDoc.data();

      if (callerData?.fcmToken) {
        const calleeDoc = await db.collection('users').doc(userId).get();
        const calleeData = calleeDoc.data();

        await admin.messaging().send({
          token: callerData.fcmToken,
          data: {
            type: 'call_rejected',
            callId,
            calleeId: userId,
            calleeName: calleeData?.name || 'User',
          },
        });
      }

      functions.logger.info('Call rejected', {
        callId,
        userId,
      });

      return { success: true };
    } catch (error) {
      functions.logger.error('Error rejecting call', error);
      throw new functions.https.HttpsError('internal', 'Failed to reject call');
    }
  });

/**
 * Scheduled function to clean up stale calls
 * Runs every 5 minutes to end calls that have been ringing for more than 2 minutes
 */
export const cleanupStaleCalls = functions
  // .region() removed for Express compatibility
  .pubsub.schedule('every 5 minutes')
  .onRun(async (context) => {
    const now = admin.firestore.Timestamp.now();
    const twoMinutesAgo = new Date(now.toMillis() - 2 * 60 * 1000);

    try {
      // Find calls that are still "ringing" and were created more than 2 minutes ago
      const staleCalls = await db
        .collection('calls')
        .where('status', '==', 'ringing')
        .where('createdAt', '<', admin.firestore.Timestamp.fromDate(twoMinutesAgo))
        .get();

      if (staleCalls.empty) {
        functions.logger.info('No stale calls found');
        return null;
      }

      functions.logger.info(`Found ${staleCalls.size} stale calls to clean up`);

      const batch = db.batch();
      staleCalls.docs.forEach((doc) => {
        batch.update(doc.ref, {
          status: 'missed',
          endedAt: admin.firestore.FieldValue.serverTimestamp(),
          endedBy: 'system_cleanup',
        });
      });

      await batch.commit();
      functions.logger.info(`Cleaned up ${staleCalls.size} stale calls`);

      return { cleaned: staleCalls.size };
    } catch (error) {
      functions.logger.error('Error cleaning up stale calls', error);
      throw error;
    }
  });

/**
 * Manually clean up stale calls for a specific user
 * This can be called when the app detects stale calls blocking new incoming calls
 */
export const cleanupUserStaleCalls = functions
  // .region() removed for Express compatibility
  .https.onCall(async (data: { userId?: string }, context) => {
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'User must be authenticated'
      );
    }

    const userId = data.userId || context.auth.uid;
    const now = admin.firestore.Timestamp.now();
    const fiveMinutesAgo = new Date(now.toMillis() - 5 * 60 * 1000);

    try {
      // Find all calls involving this user that are still ringing/initiating
      const staleCallsQuery = db
        .collection('calls')
        .where('status', 'in', ['ringing', 'initiating'])
        .where('createdAt', '<', admin.firestore.Timestamp.fromDate(fiveMinutesAgo));

      const staleCalls = await staleCallsQuery.get();

      if (staleCalls.empty) {
        functions.logger.info(`No stale calls found for user ${userId}`);
        return { cleaned: 0 };
      }

      // Filter calls where user is involved (as caller or callee)
      const userStaleCalls = staleCalls.docs.filter((doc) => {
        const data = doc.data();
        return (
          data.initiatorId === userId ||
          (data.recipientIds && data.recipientIds.includes(userId))
        );
      });

      if (userStaleCalls.length === 0) {
        functions.logger.info(`No stale calls involving user ${userId}`);
        return { cleaned: 0 };
      }

      functions.logger.info(
        `Found ${userStaleCalls.length} stale calls for user ${userId}`
      );

      const batch = db.batch();
      userStaleCalls.forEach((doc) => {
        batch.update(doc.ref, {
          status: 'missed',
          endedAt: admin.firestore.FieldValue.serverTimestamp(),
          endedBy: userId,
        });
      });

      await batch.commit();
      functions.logger.info(
        `Cleaned up ${userStaleCalls.length} stale calls for user ${userId}`
      );

      return { cleaned: userStaleCalls.length };
    } catch (error) {
      functions.logger.error(`Error cleaning up stale calls for user ${userId}`, error);
      throw new functions.https.HttpsError(
        'internal',
        'Failed to clean up stale calls'
      );
    }
  });

