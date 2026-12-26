/**
 * PIN Verification Module
 * 
 * Validates user's transaction PIN for secure operations
 * Uses bcrypt-based PIN system matching the existing app implementation
 */

import * as admin from 'firebase-admin';
import * as bcrypt from 'bcryptjs';
import { COLLECTIONS } from '../../constants/collections';

export interface PinVerificationResult {
  valid: boolean;
  error: string | null;
  attemptsRemaining?: number;
}

const MAX_PIN_ATTEMPTS = 3;
const PIN_LOCKOUT_DURATION_MS = 15 * 60 * 1000; // 15 minutes

/**
 * Verify user's transaction PIN using bcrypt
 * 
 * @param userId - User ID
 * @param pin - PIN to verify
 * @returns Verification result
 */
export async function verifyPin(userId: string, pin: string): Promise<PinVerificationResult> {
  const db = admin.firestore();
  const userRef = db.collection(COLLECTIONS.USERS).doc(userId);
  
  console.log('      🔍 PIN Verification Debug:', {
    collection: COLLECTIONS.USERS,
    userId: userId.substring(0, 10) + '...',
    pinProvided: !!pin,
    pinLength: pin?.length || 0
  });
  
  try {
    const userDoc = await userRef.get();
    
    if (!userDoc.exists) {
      console.log('      ❌ User document not found');
      return {
        valid: false,
        error: 'User not found',
      };
    }
    
    const userData = userDoc.data()!;
    
    // Log what fields exist
    console.log('      📋 User document fields:', {
      hasPinHash: !!userData.pin_hash,
      hasPinSetAt: !!userData.pin_set_at,
      hasFailedAttempts: userData.pin_failed_attempts !== undefined,
      hasLockedUntil: !!userData.pin_locked_until,
    });
    
    // Check if PIN is set (using correct field name: pin_hash)
    if (!userData.pin_hash) {
      console.log('      ❌ PIN not set (pin_hash field missing)');
      return {
        valid: false,
        error: 'Transaction PIN not set. Please set your PIN first.',
      };
    }
    
    // Check if account is locked due to too many failed attempts
    if (userData.pin_locked_until) {
      const lockedUntil = userData.pin_locked_until.toMillis();
      const now = Date.now();
      
      if (now < lockedUntil) {
        const minutesRemaining = Math.ceil((lockedUntil - now) / 60000);
        console.log('      🔒 PIN locked for', minutesRemaining, 'more minutes');
        return {
          valid: false,
          error: `Too many failed attempts. Try again in ${minutesRemaining} minutes.`,
        };
      } else {
        // Lockout expired, reset attempts
        console.log('      🔓 Lockout expired, resetting attempts');
        await userRef.update({
          pin_locked_until: null,
          pin_failed_attempts: 0,
        });
      }
    }
    
    // Verify PIN using bcrypt
    console.log('      🔐 Comparing PIN with bcrypt hash...');
    const isValid = await bcrypt.compare(pin, userData.pin_hash);
    console.log('      📊 Bcrypt comparison result:', isValid);
    
    if (isValid) {
      // Reset failed attempts on successful verification
      if (userData.pin_failed_attempts && userData.pin_failed_attempts > 0) {
        console.log('      ✅ PIN correct, resetting failed attempts');
        await userRef.update({
          pin_failed_attempts: 0,
          pin_locked_until: null,
        });
      } else {
        console.log('      ✅ PIN correct');
      }
      
      return {
        valid: true,
        error: null,
      };
    } else {
      // Increment failed attempts
      const attempts = (userData.pin_failed_attempts || 0) + 1;
      const attemptsRemaining = MAX_PIN_ATTEMPTS - attempts;
      
      console.log('      ❌ PIN incorrect, failed attempts:', attempts);
      
      if (attempts >= MAX_PIN_ATTEMPTS) {
        // Lock account
        const lockedUntil = admin.firestore.Timestamp.fromMillis(
          Date.now() + PIN_LOCKOUT_DURATION_MS
        );
        
        await userRef.update({
          pin_failed_attempts: attempts,
          pin_locked_until: lockedUntil,
        });
        
        console.log('      🔒 Account locked for 15 minutes');
        
        return {
          valid: false,
          error: 'Too many failed attempts. Account locked for 15 minutes.',
          attemptsRemaining: 0,
        };
      } else {
        // Update attempts
        await userRef.update({
          pin_failed_attempts: attempts,
        });
        
        return {
          valid: false,
          error: `Incorrect PIN. ${attemptsRemaining} attempt(s) remaining.`,
          attemptsRemaining,
        };
      }
    }
  } catch (error) {
    console.error('      💥 PIN verification error:', error);
    return {
      valid: false,
      error: 'PIN verification failed',
    };
  }
}

/**
 * Set or update user's transaction PIN
 * 
 * @param userId - User ID
 * @param newPin - New PIN (4-6 digits)
 * @returns Success status
 */
export async function setPin(userId: string, newPin: string): Promise<{ success: boolean; error?: string }> {
  // Validate PIN format
  if (!/^\d{4,6}$/.test(newPin)) {
    return {
      success: false,
      error: 'PIN must be 4-6 digits',
    };
  }
  
  try {
    // Hash PIN using bcrypt
    const hashedPin = await bcrypt.hash(newPin, 10);
    
    await admin
      .firestore()
      .collection(COLLECTIONS.USERS)
      .doc(userId)
      .update({
        pin_hash: hashedPin,
        pin_set_at: admin.firestore.FieldValue.serverTimestamp(),
        pin_failed_attempts: 0,
        pin_locked_until: null,
      });
    
    return { success: true };
  } catch (error) {
    console.error('Set PIN error:', error);
    return {
      success: false,
      error: 'Failed to set PIN',
    };
  }
}

/**
 * Check if user has a PIN set
 * 
 * @param userId - User ID
 * @returns true if PIN is set
 */
export async function hasPinSet(userId: string): Promise<boolean> {
  try {
    const userDoc = await admin
      .firestore()
      .collection(COLLECTIONS.USERS)
      .doc(userId)
      .get();
    
    if (!userDoc.exists) {
      return false;
    }
    
    const userData = userDoc.data()!;
    return !!userData.pin_hash;
  } catch (error) {
    console.error('Check PIN set error:', error);
    return false;
  }
}
