/**
 * Calls Routes
 * Voice/video call operations - Dyte, HMS, Livekit integration
 */

import { Router } from 'express';
import { convertCallableToExpress } from '../utils/convertCallable';

// Import call functions
import { createDyteMeeting } from '../calls/createDyteMeeting';

const router = Router();

/**
 * POST /api/v1/calls/dyte/create
 * Create a Dyte meeting
 */
router.post('/dyte/create', convertCallableToExpress(createDyteMeeting));

// Note: dyteCallFunctions, hmsCallFunctions, livekitCallFunctions contain
// Firestore triggers (onWrite, onCreate) - these need webhook conversion
// and will be handled separately

export default router;
