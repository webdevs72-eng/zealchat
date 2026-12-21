/**
 * Calls Routes
 * Voice/video call operations - Dyte, HMS, Livekit integration
 * Updated: 2026-12-21
 */

import { Router } from 'express';
import { convertCallableToExpress } from '../utils/convertCallable';

// Import call functions
import { createDyteMeeting } from '../calls/createDyteMeeting';
import { createCall, joinCall, endCall, rejectCall } from '../calls/livekitHandlers';

const router = Router();

/**
 * POST /api/v1/calls/dyte/create
 * Create a Dyte meeting
 */
router.post('/dyte/create', convertCallableToExpress(createDyteMeeting));

/**
 * POST /api/v1/calls/create
 * Create a LiveKit call (Flutter legacy route)
 */
router.post('/create', convertCallableToExpress(createCall));

/**
 * POST /api/v1/calls/join
 * Join a LiveKit call (Flutter legacy route)
 */
router.post('/join', convertCallableToExpress(joinCall));

/**
 * POST /api/v1/calls/end
 * End a LiveKit call (Flutter legacy route)
 */
router.post('/end', convertCallableToExpress(endCall));

/**
 * POST /api/v1/calls/reject
 * Reject a LiveKit call (Flutter legacy route)
 */
router.post('/reject', convertCallableToExpress(rejectCall));

// Note: dyteCallFunctions, hmsCallFunctions, livekitCallFunctions contain
// Firestore triggers (onWrite, onCreate) - these need webhook conversion
// and will be handled separately

export default router;
