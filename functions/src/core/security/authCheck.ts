/**
 * Authentication Check Module
 * 
 * Validates Firebase Auth token and verifies user exists
 */

import * as admin from 'firebase-admin';
import { COLLECTIONS } from '../../constants/collections';

export interface AuthCheckResult {
  success: boolean;
  userId: string | null;
  error: string | null;
}

/**
 * Verify Firebase Auth token and check user exists
 * 
 * @param authToken - Firebase ID token from client
 * @returns AuthCheckResult with userId if valid
 */
export async function verifyAuth(authToken: string): Promise<AuthCheckResult> {
  try {
    // Verify ID token
    const decodedToken = await admin.auth().verifyIdToken(authToken);
    const userId = decodedToken.uid;
    
    // Check if user document exists
    const userDoc = await admin
      .firestore()
      .collection(COLLECTIONS.USERS)
      .doc(userId)
      .get();
    
    if (!userDoc.exists) {
      return {
        success: false,
        userId: null,
        error: 'User account not found',
      };
    }
    
    return {
      success: true,
      userId,
      error: null,
    };
  } catch (error: any) {
    console.error('Auth verification failed:', error);
    
    // Handle specific Firebase Auth errors
    if (error.code === 'auth/id-token-expired') {
      return {
        success: false,
        userId: null,
        error: 'Session expired. Please login again.',
      };
    }
    
    if (error.code === 'auth/id-token-revoked') {
      return {
        success: false,
        userId: null,
        error: 'Session revoked. Please login again.',
      };
    }
    
    if (error.code === 'auth/argument-error') {
      return {
        success: false,
        userId: null,
        error: 'Invalid authentication token',
      };
    }
    
    return {
      success: false,
      userId: null,
      error: 'Authentication failed',
    };
  }
}

/**
 * Check if user account is active and not banned
 * 
 * @param userId - User ID to check
 * @returns true if user can perform transactions
 */
export async function isUserActive(userId: string): Promise<{ active: boolean; reason?: string }> {
  try {
    const userDoc = await admin
      .firestore()
      .collection(COLLECTIONS.USERS)
      .doc(userId)
      .get();
    
    if (!userDoc.exists) {
      return { active: false, reason: 'User account not found' };
    }
    
    const userData = userDoc.data();
    
    // Check if account is banned
    if (userData?.banned === true) {
      return { active: false, reason: 'Account suspended' };
    }
    
    // Check if account is deleted
    if (userData?.deleted === true) {
      return { active: false, reason: 'Account deleted' };
    }
    
    // Check if email is verified (optional, based on requirements)
    // if (userData?.emailVerified === false) {
    //   return { active: false, reason: 'Email not verified' };
    // }
    
    return { active: true };
  } catch (error) {
    console.error('User active check failed:', error);
    return { active: false, reason: 'Failed to verify account status' };
  }
}

/**
 * Combined auth and active check
 * 
 * @param authToken - Firebase ID token
 * @returns Combined result
 */
export async function validateUserAccess(authToken: string): Promise<AuthCheckResult & { active?: boolean }> {
  // First verify auth
  const authResult = await verifyAuth(authToken);
  
  if (!authResult.success || !authResult.userId) {
    return authResult;
  }
  
  // Then check if user is active
  const activeCheck = await isUserActive(authResult.userId);
  
  if (!activeCheck.active) {
    return {
      success: false,
      userId: authResult.userId,
      error: activeCheck.reason || 'Account inactive',
      active: false,
    };
  }
  
  return {
    success: true,
    userId: authResult.userId,
    error: null,
    active: true,
  };
}
