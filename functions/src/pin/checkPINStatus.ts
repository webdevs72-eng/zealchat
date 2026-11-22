/**
 * Check PIN Status
 * 
 * Returns whether user has set up PIN and if it's locked
 */

import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import { CheckPINStatusRequest, CheckPINStatusResponse } from '../types/pin.types';
import {
  getUserPINData,
  isPINLocked,
} from '../helpers/pinHelper';

export const checkPINStatus = functions.https.onCall(
  async (
    data: CheckPINStatusRequest,
    context
  ): Promise<CheckPINStatusResponse> => {
    // Check authentication
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'User must be authenticated'
      );
    }

    const userId = context.auth.uid;

    try {
      const db = admin.firestore();

      // Get PIN data
      const pinData = await getUserPINData(db, userId);

      if (!pinData) {
        return {
          has_pin: false,
          pin_set: false,
          pin_locked: false,
        };
      }

      // Check if locked
      const locked = isPINLocked(pinData);

      const response: CheckPINStatusResponse = {
        has_pin: true,
        pin_set: true,
        pin_locked: locked,
      };

      if (locked) {
        response.locked_until = pinData.pin_locked_until?.toDate().toISOString();
      }

      return response;
    } catch (error: any) {
      functions.logger.error(
        `❌ Error checking PIN status for user ${userId}:`,
        error
      );

      throw new functions.https.HttpsError(
        'internal',
        'Failed to check PIN status. Please try again.'
      );
    }
  }
);
