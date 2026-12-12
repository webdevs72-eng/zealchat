/**
 * Set User PIN
 * 
 * Allows users to set their 4-digit transaction PIN
 */

import * as admin from 'firebase-admin';
import { SetPINRequest, SetPINResponse } from '../types/pin.types';
import { hashPIN, isValidPINFormat, hasPINSet } from '../helpers/pinHelper';
import { CallableContext, HttpsError } from '../types/callable.types';

export const setPIN = async (
  data: SetPINRequest,
  context: CallableContext
): Promise<SetPINResponse> => {
  // Check authentication
  if (!context.auth) {
    throw new HttpsError(
      'unauthenticated',
      'User must be authenticated to set PIN'
    );
  }

  const userId = context.auth.uid;
  const { pin, confirm_pin } = data;

  try {
    // Validate PIN format
    if (!isValidPINFormat(pin)) {
      throw new HttpsError(
        'invalid-argument',
        'PIN must be exactly 4 digits'
      );
    }

    // Check confirmation if provided
    if (confirm_pin && pin !== confirm_pin) {
      throw new HttpsError(
        'invalid-argument',
        'PIN and confirmation do not match'
      );
    }

    const db = admin.firestore();

    // Check if user already has a PIN set
    const alreadySet = await hasPINSet(db, userId);
    if (alreadySet) {
      throw new HttpsError(
        'failed-precondition',
        'PIN already set. Use changePIN to update it.'
      );
    }

    // Hash the PIN
    const pinHash = await hashPIN(pin);

    // Store hashed PIN in user document
    await db.collection('users').doc(userId).update({
      pin_hash: pinHash,
      pin_set_at: admin.firestore.Timestamp.now(),
      pin_failed_attempts: 0,
      pin_locked_until: null,
    });

    console.info(`✅ User ${userId} set PIN successfully`);

    return {
      success: true,
      message: 'PIN set successfully',
    };
  } catch (error: any) {
    console.error(`❌ Error setting PIN for user ${userId}:`, error);

    if (error instanceof HttpsError) {
      throw error;
    }

    throw new HttpsError(
      'internal',
      'Failed to set PIN. Please try again.'
    );
  }
};
