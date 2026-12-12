/**
 * Wallet Freeze Check Module
 * 
 * Prevents transactions when wallet is frozen (admin action)
 */

import * as admin from 'firebase-admin';
import { COLLECTIONS } from '../../constants/collections';

export interface WalletFreezeResult {
  frozen: boolean;
  reason: string | null;
  frozenAt?: Date;
  frozenBy?: string;
}

/**
 * Check if user's wallet is frozen
 * 
 * @param userId - User ID to check
 * @returns Freeze status
 */
export async function checkWalletFreeze(userId: string): Promise<WalletFreezeResult> {
  try {
    const walletDoc = await admin
      .firestore()
      .collection(COLLECTIONS.WALLETS)
      .doc(userId)
      .get();
    
    if (!walletDoc.exists) {
      // No wallet = cannot transact
      return {
        frozen: true,
        reason: 'Wallet not found. Please contact support.',
      };
    }
    
    const walletData = walletDoc.data()!;
    
    // Check frozen flag
    if (walletData.frozen === true) {
      return {
        frozen: true,
        reason: walletData.freezeReason || 'Wallet frozen by admin. Contact support.',
        frozenAt: walletData.frozenAt?.toDate(),
        frozenBy: walletData.frozenBy,
      };
    }
    
    return {
      frozen: false,
      reason: null,
    };
  } catch (error) {
    console.error('Wallet freeze check error:', error);
    return {
      frozen: true,
      reason: 'Failed to verify wallet status',
    };
  }
}

/**
 * Freeze a user's wallet (admin function)
 * 
 * @param userId - User ID to freeze
 * @param reason - Reason for freezing
 * @param adminId - Admin user ID performing freeze
 * @returns Success status
 */
export async function freezeWallet(
  userId: string,
  reason: string,
  adminId: string
): Promise<{ success: boolean; error?: string }> {
  try {
    await admin
      .firestore()
      .collection(COLLECTIONS.WALLETS)
      .doc(userId)
      .update({
        frozen: true,
        freezeReason: reason,
        frozenAt: admin.firestore.FieldValue.serverTimestamp(),
        frozenBy: adminId,
      });
    
    console.log(`Wallet frozen: userId=${userId}, reason=${reason}, admin=${adminId}`);
    
    return { success: true };
  } catch (error) {
    console.error('Freeze wallet error:', error);
    return {
      success: false,
      error: 'Failed to freeze wallet',
    };
  }
}

/**
 * Unfreeze a user's wallet (admin function)
 * 
 * @param userId - User ID to unfreeze
 * @param adminId - Admin user ID performing unfreeze
 * @returns Success status
 */
export async function unfreezeWallet(
  userId: string,
  adminId: string
): Promise<{ success: boolean; error?: string }> {
  try {
    await admin
      .firestore()
      .collection(COLLECTIONS.WALLETS)
      .doc(userId)
      .update({
        frozen: false,
        freezeReason: null,
        unfrozenAt: admin.firestore.FieldValue.serverTimestamp(),
        unfrozenBy: adminId,
      });
    
    console.log(`Wallet unfrozen: userId=${userId}, admin=${adminId}`);
    
    return { success: true };
  } catch (error) {
    console.error('Unfreeze wallet error:', error);
    return {
      success: false,
      error: 'Failed to unfreeze wallet',
    };
  }
}

/**
 * Get wallet freeze history
 * 
 * @param userId - User ID
 * @returns List of freeze/unfreeze events
 */
export async function getWalletFreezeHistory(userId: string): Promise<any[]> {
  try {
    const ledgerDocs = await admin
      .firestore()
      .collection(COLLECTIONS.WALLET_LEDGER)
      .where('userId', '==', userId)
      .where('action', 'in', ['wallet_frozen', 'wallet_unfrozen'])
      .orderBy('createdAt', 'desc')
      .limit(50)
      .get();
    
    return ledgerDocs.docs.map(doc => doc.data());
  } catch (error) {
    console.error('Get freeze history error:', error);
    return [];
  }
}
