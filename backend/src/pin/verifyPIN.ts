/**
 * Verify User PIN
 * 
 * Verifies if provided PIN is correct
 * Used before sensitive operations like bill payments
 */

import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import { VerifyPINRequest, VerifyPINResponse } from '../types/pin.types';
import {
  verifyPIN as verifyPINHash,
  getUserPINData,
  isPINLocked,
  incrementFailedAttempts,
  resetFailedAttempts,
} from '../helpers/pinHelper';

export const verifyPIN = functions.https.onCall(
  async (data: VerifyPINRequest, context): Promise<VerifyPINResponse> => {
    // Check authentication
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'User must be authenticated to verify PIN'
      );
    }

    const userId = context.auth.uid;
    const { pin } = data;

    try {
      const db = admin.firestore();

      // Get PIN data
      const pinData = await getUserPINData(db, userId);
      if (!pinData) {
        throw new functions.https.HttpsError(
          'failed-precondition',
          'No PIN set. Please set up your PIN first.'
        );
      }

      // Check if PIN is locked
      if (isPINLocked(pinData)) {
        return {
          valid: false,
          locked: true,
          locked_until: pinData.pin_locked_until?.toDate().toISOString(),
        };
      }

      // Verify PIN
      const isValid = await verifyPINHash(pin, pinData.pin_hash);

      if (isValid) {
        // Reset failed attempts on success
        await resetFailedAttempts(db, userId);

        functions.logger.info(`✅ PIN verified successfully for user ${userId}`);

        return {
          valid: true,
          locked: false,
        };
      } else {
        // Increment failed attempts
        const result = await incrementFailedAttempts(
          db,
          userId,
          pinData.pin_failed_attempts
        );

        functions.logger.warn(
          `⚠️ Failed PIN attempt for user ${userId}. Attempts remaining: ${result.attemptsRemaining}`
        );

        return {
          valid: false,
          locked: result.locked,
          locked_until: result.lockedUntil?.toISOString(),
          attempts_remaining: result.attemptsRemaining,
        };
      }
    } catch (error: any) {
      functions.logger.error(`❌ Error verifying PIN for user ${userId}:`, error);

      if (error instanceof functions.https.HttpsError) {
        throw error;
      }

      throw new functions.https.HttpsError(
        'internal',
        'Failed to verify PIN. Please try again.'
      );
    }
  }
);
