/**
 * PIN Security Helper Functions
 * 
 * Handles PIN hashing, verification, and security checks
 */

import * as bcrypt from 'bcryptjs';
import { Firestore, Timestamp } from 'firebase-admin/firestore';
import { PIN_VALIDATION, UserPIN } from '../types/pin.types';

const SALT_ROUNDS = 10;

/**
 * Validate PIN format
 */
export function isValidPINFormat(pin: string): boolean {
  return PIN_VALIDATION.REGEX.test(pin);
}

/**
 * Hash a PIN
 */
export async function hashPIN(pin: string): Promise<string> {
  if (!isValidPINFormat(pin)) {
    throw new Error('Invalid PIN format. Must be exactly 4 digits.');
  }
  return bcrypt.hash(pin, SALT_ROUNDS);
}

/**
 * Verify PIN against hash
 */
export async function verifyPIN(pin: string, hash: string): Promise<boolean> {
  if (!isValidPINFormat(pin)) {
    return false;
  }
  return bcrypt.compare(pin, hash);
}

/**
 * Check if user's PIN is locked due to too many failed attempts
 */
export function isPINLocked(pinData: UserPIN): boolean {
  if (!pinData.pin_locked_until) {
    return false;
  }
  
  const now = Timestamp.now();
  const lockedUntil = pinData.pin_locked_until;
  
  return lockedUntil.toMillis() > now.toMillis();
}

/**
 * Get remaining lock time in minutes
 */
export function getLockRemainingMinutes(pinData: UserPIN): number {
  if (!pinData.pin_locked_until) {
    return 0;
  }
  
  const now = Timestamp.now();
  const lockedUntil = pinData.pin_locked_until;
  const remainingMs = lockedUntil.toMillis() - now.toMillis();
  
  return Math.max(0, Math.ceil(remainingMs / 1000 / 60));
}

/**
 * Increment failed PIN attempts
 * Locks the PIN if max attempts exceeded
 */
export async function incrementFailedAttempts(
  db: Firestore,
  userId: string,
  currentAttempts: number = 0
): Promise<{ locked: boolean; attemptsRemaining: number; lockedUntil?: Date }> {
  const newAttempts = currentAttempts + 1;
  const attemptsRemaining = Math.max(0, PIN_VALIDATION.MAX_ATTEMPTS - newAttempts);
  
  const updateData: Partial<UserPIN> = {
    pin_failed_attempts: newAttempts,
  };
  
  // Lock PIN if max attempts exceeded
  if (newAttempts >= PIN_VALIDATION.MAX_ATTEMPTS) {
    const lockUntil = Timestamp.fromMillis(
      Date.now() + PIN_VALIDATION.LOCK_DURATION_MINUTES * 60 * 1000
    );
    updateData.pin_locked_until = lockUntil;
    
    await db.collection('users').doc(userId).update(updateData);
    
    return {
      locked: true,
      attemptsRemaining: 0,
      lockedUntil: lockUntil.toDate(),
    };
  }
  
  await db.collection('users').doc(userId).update(updateData);
  
  return {
    locked: false,
    attemptsRemaining,
  };
}

/**
 * Reset failed attempts after successful verification
 */
export async function resetFailedAttempts(
  db: Firestore,
  userId: string
): Promise<void> {
  await db.collection('users').doc(userId).update({
    pin_failed_attempts: 0,
    pin_locked_until: null,
  });
}

/**
 * Unlock a locked PIN (admin action)
 */
export async function unlockPIN(
  db: Firestore,
  userId: string
): Promise<void> {
  await db.collection('users').doc(userId).update({
    pin_failed_attempts: 0,
    pin_locked_until: null,
  });
}

/**
 * Get user's PIN data
 */
export async function getUserPINData(
  db: Firestore,
  userId: string
): Promise<UserPIN | null> {
  const userDoc = await db.collection('users').doc(userId).get();
  
  if (!userDoc.exists) {
    return null;
  }
  
  const data = userDoc.data();
  if (!data || !data.pin_hash) {
    return null;
  }
  
  return {
    pin_hash: data.pin_hash,
    pin_set_at: data.pin_set_at,
    pin_last_changed: data.pin_last_changed,
    pin_failed_attempts: data.pin_failed_attempts || 0,
    pin_locked_until: data.pin_locked_until,
  };
}

/**
 * Check if user has set up PIN
 */
export async function hasPINSet(
  db: Firestore,
  userId: string
): Promise<boolean> {
  const pinData = await getUserPINData(db, userId);
  return pinData !== null;
}
