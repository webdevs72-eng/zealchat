/**
 * PIN Verification Module
 * 
 * Validates user's transaction PIN for secure operations
 */

import * as admin from 'firebase-admin';
import * as crypto from 'crypto';
import { COLLECTIONS } from '../../constants/collections';

export interface PinVerificationResult {
  valid: boolean;
  error: string | null;
  attemptsRemaining?: number;
}

const MAX_PIN_ATTEMPTS = 3;
const PIN_LOCKOUT_DURATION_MS = 15 * 60 * 1000; // 15 minutes

/**
 * Hash PIN for secure storage comparison
 * 
 * @param pin - Raw PIN string
 * @param salt - Salt for hashing (from user document)
 * @returns Hashed PIN
 */
function hashPin(pin: string, salt: string): string {
  return crypto
    .pbkdf2Sync(pin, salt, 10000, 64, 'sha512')
    .toString('hex');
}

/**
 * Verify user's transaction PIN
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
      hasTransactionPin: !!userData.transactionPin,
      hasPinSalt: !!userData.pinSalt,
      hasTransactionPinHash: !!userData.transactionPinHash,
      hasPinHash: !!userData.pinHash,
      allPinRelatedFields: Object.keys(userData).filter(k => k.toLowerCase().includes('pin'))
    });
    
    // Check if PIN is set
    if (!userData.transactionPin || !userData.pinSalt) {
      console.log('      ❌ PIN fields missing:', {
        transactionPin: !!userData.transactionPin,
        pinSalt: !!userData.pinSalt
      });
      return {
        valid: false,
        error: 'Transaction PIN not set. Please set your PIN first.',
      };
    }
    
    // Check if account is locked due to too many failed attempts
    if (userData.pinLocked && userData.pinLockedUntil) {
      const lockedUntil = userData.pinLockedUntil.toMillis();
      const now = Date.now();
      
      if (now < lockedUntil) {
        const minutesRemaining = Math.ceil((lockedUntil - now) / 60000);
        return {
          valid: false,
          error: `Too many failed attempts. Try again in ${minutesRemaining} minutes.`,
        };
      } else {
        // Lockout expired, reset attempts
        await userRef.update({
          pinLocked: false,
          pinLockedUntil: null,
          pinAttempts: 0,
        });
      }
    }
    
    // Verify PIN
    const hashedPin = hashPin(pin, userData.pinSalt);
    const isValid = hashedPin === userData.transactionPin;
    
    if (isValid) {
      // Reset failed attempts on successful verification
      if (userData.pinAttempts && userData.pinAttempts > 0) {
        await userRef.update({
          pinAttempts: 0,
          pinLocked: false,
          pinLockedUntil: null,
        });
      }
      
      return {
        valid: true,
        error: null,
      };
    } else {
      // Increment failed attempts
      const attempts = (userData.pinAttempts || 0) + 1;
      const attemptsRemaining = MAX_PIN_ATTEMPTS - attempts;
      
      if (attempts >= MAX_PIN_ATTEMPTS) {
        // Lock account
        const lockedUntil = admin.firestore.Timestamp.fromMillis(
          Date.now() + PIN_LOCKOUT_DURATION_MS
        );
        
        await userRef.update({
          pinAttempts: attempts,
          pinLocked: true,
          pinLockedUntil: lockedUntil,
        });
        
        return {
          valid: false,
          error: 'Too many failed attempts. Account locked for 15 minutes.',
          attemptsRemaining: 0,
        };
      } else {
        // Update attempts
        await userRef.update({
          pinAttempts: attempts,
        });
        
        return {
          valid: false,
          error: `Incorrect PIN. ${attemptsRemaining} attempt(s) remaining.`,
          attemptsRemaining,
        };
      }
    }
  } catch (error) {
    console.error('PIN verification error:', error);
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
    // Generate salt and hash PIN
    const salt = crypto.randomBytes(32).toString('hex');
    const hashedPin = hashPin(newPin, salt);
    
    await admin
      .firestore()
      .collection(COLLECTIONS.USERS)
      .doc(userId)
      .update({
        transactionPin: hashedPin,
        pinSalt: salt,
        pinAttempts: 0,
        pinLocked: false,
        pinLockedUntil: null,
        pinUpdatedAt: admin.firestore.FieldValue.serverTimestamp(),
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
    return !!(userData.transactionPin && userData.pinSalt);
  } catch (error) {
    console.error('Check PIN set error:', error);
    return false;
  }
}
