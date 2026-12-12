/**
 * Reset User PIN (Admin Only)
 * 
 * Allows admins to reset a user's PIN or unlock locked PINs
 */

import * as admin from 'firebase-admin';
import { ResetPINRequest, ResetPINResponse } from '../types/pin.types';
import { hashPIN, isValidPINFormat, unlockPIN } from '../helpers/pinHelper';
import { isAdmin } from '../helpers/adminHelper';
import { CallableContext, HttpsError } from '../types/callable.types';

export const resetPIN = async (
  data: ResetPINRequest,
  context: CallableContext
): Promise<ResetPINResponse> => {
  // Check authentication
  if (!context.auth) {
    throw new HttpsError(
      'unauthenticated',
      'User must be authenticated'
    );
  }

  const adminId = context.auth.uid;
  const { user_id, new_pin } = data;

  try {
    const db = admin.firestore();

    // Verify admin privileges
    const adminUser = await isAdmin(adminId);
    if (!adminUser) {
      throw new HttpsError(
        'permission-denied',
        'Only admins can reset user PINs'
      );
    }

    // Check if user exists
    const userDoc = await db.collection('users').doc(user_id).get();
    if (!userDoc.exists) {
      throw new HttpsError(
        'not-found',
        'User not found'
      );
    }

    const updateData: any = {
      pin_failed_attempts: 0,
      pin_locked_until: null,
    };

    if (new_pin) {
      // Validate and set new PIN
      if (!isValidPINFormat(new_pin)) {
        throw new HttpsError(
          'invalid-argument',
          'New PIN must be exactly 4 digits'
        );
      }

      const pinHash = await hashPIN(new_pin);
      updateData.pin_hash = pinHash;
      updateData.pin_set_at = admin.firestore.Timestamp.now();
      updateData.pin_last_changed = admin.firestore.Timestamp.now();
    } else {
      // Just unlock the PIN
      await unlockPIN(db, user_id);
    }

    // Update user document
    await db.collection('users').doc(user_id).update(updateData);

    console.info(
      `✅ Admin ${adminId} reset PIN for user ${user_id}`
    );

    return {
      success: true,
      message: new_pin
        ? 'PIN reset successfully'
        : 'PIN unlocked successfully',
    };
  } catch (error: any) {
    console.error(
      `❌ Error resetting PIN for user ${user_id}:`,
      error
    );

    if (error instanceof HttpsError) {
      throw error;
    }

    throw new HttpsError(
      'internal',
      'Failed to reset PIN. Please try again.'
    );
  }
};
