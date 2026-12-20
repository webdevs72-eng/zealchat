/**
 * LiveKit Call Handlers for Express
 * Extracted handlers from livekitCallFunctions for Express routing
 */

import * as admin from 'firebase-admin';
import { AccessToken } from 'livekit-server-sdk';
import { CallableContext, HttpsError } from '../types/callable.types';

const db = admin.firestore();

// Environment variables
const LIVEKIT_API_KEY = process.env.LIVEKIT_API_KEY || '';
const LIVEKIT_API_SECRET = process.env.LIVEKIT_API_SECRET || '';
const LIVEKIT_URL = process.env.LIVEKIT_URL || '';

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

interface EndCallRequest {
  callId: string;
}

interface RejectCallRequest {
  callId: string;
}

/**
 * Create a new call
 */
export const createCall = async (
  data: CreateCallRequest,
  context: CallableContext
) => {
  if (!context.auth) {
    throw new HttpsError('unauthenticated', 'User must be authenticated');
  }

  const { calleeId, callType, isGroupCall, groupId, groupName } = data;
  const callerId = context.auth.uid;

  if (!calleeId && !isGroupCall) {
    throw new HttpsError(
      'invalid-argument',
      'calleeId is required for P2P calls'
    );
  }

  if (isGroupCall && !groupId) {
    throw new HttpsError(
      'invalid-argument',
      'groupId is required for group calls'
    );
  }

  // Get caller info
  const callerDoc = await db.collection('users').doc(callerId).get();
  const callerData = callerDoc.data();

  if (!callerData) {
    throw new HttpsError('not-found', 'Caller not found');
  }

  // Generate room name
  const roomName = isGroupCall
    ? `group_${groupId}_${Date.now()}`
    : `call_${callerId}_${calleeId}_${Date.now()}`;

  // Create call document
  const callRef = db.collection('calls').doc();
  const callDoc: any = {
    id: callRef.id,
    roomName,
    callType,
    callerId,
    callerName: callerData.name || callerData.displayName || callerData.phoneNumber || 'Unknown',
    callerAvatar: callerData.photoUrl || callerData.avatar || '',
    status: 'ringing',
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
    isGroupCall: isGroupCall || false,
  };

  if (isGroupCall) {
    callDoc.groupId = groupId;
    callDoc.groupName = groupName || 'Group Call';
    callDoc.participants = [callerId];
  } else {
    callDoc.calleeId = calleeId;
  }

  await callRef.set(callDoc);

  // Generate token for caller
  const token = new AccessToken(LIVEKIT_API_KEY, LIVEKIT_API_SECRET, {
    identity: callerId,
    name: callDoc.callerName,
  });

  token.addGrant({
    room: roomName,
    roomJoin: true,
    canPublish: true,
    canSubscribe: true,
    canPublishData: true,
  });

  const jwt = await token.toJwt();

  return {
    success: true,
    callId: callRef.id,
    roomName,
    token: jwt,
    serverUrl: LIVEKIT_URL,
  };
};

/**
 * Join an existing call
 */
export const joinCall = async (
  data: JoinCallRequest,
  context: CallableContext
) => {
  if (!context.auth) {
    throw new HttpsError('unauthenticated', 'User must be authenticated');
  }

  const { callId } = data;
  const userId = context.auth.uid;

  if (!callId) {
    throw new HttpsError('invalid-argument', 'callId is required');
  }

  // Get call document
  const callRef = db.collection('calls').doc(callId);
  const callDoc = await callRef.get();

  if (!callDoc.exists) {
    throw new HttpsError('not-found', 'Call not found');
  }

  const callData = callDoc.data()!;

  // Update call status
  await callRef.update({
    status: 'active',
    joinedAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  // Get user info
  const userDoc = await db.collection('users').doc(userId).get();
  const userData = userDoc.data() || {};

  // Generate token for participant
  const token = new AccessToken(LIVEKIT_API_KEY, LIVEKIT_API_SECRET, {
    identity: userId,
    name: userData.name || userData.displayName || userData.phoneNumber || 'Unknown',
  });

  token.addGrant({
    room: callData.roomName,
    roomJoin: true,
    canPublish: true,
    canSubscribe: true,
    canPublishData: true,
  });

  const jwt = await token.toJwt();

  return {
    success: true,
    token: jwt,
    serverUrl: LIVEKIT_URL,
    roomName: callData.roomName,
  };
};

/**
 * End an active call
 */
export const endCall = async (
  data: EndCallRequest,
  context: CallableContext
) => {
  if (!context.auth) {
    throw new HttpsError('unauthenticated', 'User must be authenticated');
  }

  const { callId } = data;

  if (!callId) {
    throw new HttpsError('invalid-argument', 'callId is required');
  }

  // Update call status
  const callRef = db.collection('calls').doc(callId);
  await callRef.update({
    status: 'ended',
    endedAt: admin.firestore.FieldValue.serverTimestamp(),
    endedBy: context.auth.uid,
  });

  return {
    success: true,
    message: 'Call ended successfully',
  };
};

/**
 * Reject an incoming call
 */
export const rejectCall = async (
  data: RejectCallRequest,
  context: CallableContext
) => {
  if (!context.auth) {
    throw new HttpsError('unauthenticated', 'User must be authenticated');
  }

  const { callId } = data;

  if (!callId) {
    throw new HttpsError('invalid-argument', 'callId is required');
  }

  // Update call status
  const callRef = db.collection('calls').doc(callId);
  await callRef.update({
    status: 'rejected',
    rejectedAt: admin.firestore.FieldValue.serverTimestamp(),
    rejectedBy: context.auth.uid,
  });

  return {
    success: true,
    message: 'Call rejected',
  };
};
