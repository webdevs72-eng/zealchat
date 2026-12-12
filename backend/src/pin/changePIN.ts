/**
 * Change User PIN
 * 
 * Allows users to change their existing PIN
 */

import * as admin from 'firebase-admin';
import { ChangePINRequest, ChangePINResponse } from '../types/pin.types';
import {
  hashPIN,
  isValidPINFormat,
  verifyPIN,
  getUserPINData,
  isPINLocked,
  getLockRemainingMinutes,
} from '../helpers/pinHelper';
import { CallableContext, HttpsError } from '../types/callable.types';

export const changePIN = async (
  data: ChangePINRequest,
  context: CallableContext
): Promise<ChangePINResponse> => {
  // Check authentication
  if (!context.auth) {
    throw new HttpsError(
      'unauthenticated',
      'User must be authenticated to change PIN'
    );
  }

  const userId = context.auth.uid;
  const { old_pin, new_pin, confirm_new_pin } = data;

  try {
    const db = admin.firestore();

    // Get current PIN data
    const pinData = await getUserPINData(db, userId);
    if (!pinData) {
      throw new HttpsError(
        'failed-precondition',
        'No PIN set. Use setPIN first.'
      );
    }

    // Check if PIN is locked
    if (isPINLocked(pinData)) {
      const remainingMinutes = getLockRemainingMinutes(pinData);
      throw new HttpsError(
        'failed-precondition',
        `PIN is locked due to too many failed attempts. Try again in ${remainingMinutes} minutes.`
      );
    }

    // Verify old PIN
    const isOldPINValid = await verifyPIN(old_pin, pinData.pin_hash);
    if (!isOldPINValid) {
      throw new HttpsError(
        'permission-denied',
        'Incorrect current PIN'
      );
    }

    // Validate new PIN format
    if (!isValidPINFormat(new_pin)) {
      throw new HttpsError(
        'invalid-argument',
        'New PIN must be exactly 4 digits'
      );
    }

    // Check confirmation if provided
    if (confirm_new_pin && new_pin !== confirm_new_pin) {
      throw new HttpsError(
        'invalid-argument',
        'New PIN and confirmation do not match'
      );
    }

    // Don't allow same PIN
    if (old_pin === new_pin) {
      throw new HttpsError(
        'invalid-argument',
        'New PIN must be different from current PIN'
      );
    }

    // Hash the new PIN
    const newPinHash = await hashPIN(new_pin);

    // Update PIN in user document
    await db.collection('users').doc(userId).update({
      pin_hash: newPinHash,
      pin_last_changed: admin.firestore.Timestamp.now(),
      pin_failed_attempts: 0,
      pin_locked_until: null,
    });

    console.info(`✅ User ${userId} changed PIN successfully`);

    return {
      success: true,
      message: 'PIN changed successfully',
    };
  } catch (error: any) {
    console.error(`❌ Error changing PIN for user ${userId}:`, error);

    if (error instanceof HttpsError) {
      throw error;
    }

    throw new HttpsError(
      'internal',
      'Failed to change PIN. Please try again.'
    );
  }
};
