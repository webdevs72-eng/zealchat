/**
 * ZealPoints Service Module
 * 
 * Manages ZealPoints earning and redemption
 */

import * as admin from 'firebase-admin';
import { COLLECTIONS, ADMIN_SETTINGS_DOCS } from '../../constants/collections';
import { BillType } from '../../constants/billTypes';
import { logZealPointsTransaction } from './zealPointsLedger';

export interface ZealPointsSettings {
  enabled: boolean;
  earnRate: number;            // Points earned per ₦1 spent
  redeemRate: number;          // ₦1 value per point redeemed
  minRedemption: number;       // Minimum points required to redeem
  maxRedemptionPercent: number; // Max % of bill that can be paid with points
  expiryDays: number | null;   // Points expiry (null = never expire)
}

const DEFAULT_ZEALPOINTS_SETTINGS: ZealPointsSettings = {
  enabled: true,
  earnRate: 0.05,              // 5 points per ₦100 spent (0.05 points per ₦1)
  redeemRate: 0.10,            // 1 point = ₦0.10
  minRedemption: 100,          // Need at least 100 points to redeem
  maxRedemptionPercent: 50,    // Can pay max 50% of bill with points
  expiryDays: 365,             // Points expire after 1 year
};

/**
 * Get ZealPoints settings from Firestore
 * 
 * @returns ZealPoints settings
 */
async function getZealPointsSettings(): Promise<ZealPointsSettings> {
  try {
    const settingsDoc = await admin
      .firestore()
      .collection(COLLECTIONS.ADMIN_SETTINGS)
      .doc(ADMIN_SETTINGS_DOCS.ZEALPOINTS)
      .get();
    
    if (settingsDoc.exists) {
      const settings = settingsDoc.data() as ZealPointsSettings;
      return { ...DEFAULT_ZEALPOINTS_SETTINGS, ...settings };
    }
    
    return DEFAULT_ZEALPOINTS_SETTINGS;
  } catch (error) {
    console.error('Get ZealPoints settings error:', error);
    return DEFAULT_ZEALPOINTS_SETTINGS;
  }
}

/**
 * Get user's ZealPoints balance
 * 
 * @param userId - User ID
 * @returns Current points balance
 */
export async function getZealPointsBalance(userId: string): Promise<number> {
  try {
    const balanceDoc = await admin
      .firestore()
      .collection(COLLECTIONS.ZEALPOINTS_BALANCES)
      .doc(userId)
      .get();
    
    if (!balanceDoc.exists) {
      return 0;
    }
    
    return balanceDoc.data()!.balance || 0;
  } catch (error) {
    console.error('Get ZealPoints balance error:', error);
    return 0;
  }
}

/**
 * Calculate points earned for a purchase
 * 
 * @param amount - Amount spent (in Naira)
 * @returns Points to award
 */
export async function calculatePointsEarned(amount: number): Promise<number> {
  const settings = await getZealPointsSettings();
  
  if (!settings.enabled) {
    return 0;
  }
  
  const points = amount * settings.earnRate;
  
  // Round to nearest integer
  return Math.floor(points);
}

/**
 * Calculate discount amount from points redemption
 * 
 * @param pointsToRedeem - Number of points to redeem
 * @returns Discount amount in Naira
 */
export async function calculateDiscountFromPoints(pointsToRedeem: number): Promise<number> {
  const settings = await getZealPointsSettings();
  
  if (!settings.enabled) {
    return 0;
  }
  
  const discount = pointsToRedeem * settings.redeemRate;
  
  // Round to 2 decimal places
  return Math.round(discount * 100) / 100;
}

/**
 * Validate points redemption request
 * 
 * @param userId - User ID
 * @param pointsToRedeem - Points user wants to redeem
 * @param billAmount - Total bill amount
 * @returns Validation result
 */
export async function validateRedemption(
  userId: string,
  pointsToRedeem: number,
  billAmount: number
): Promise<{ valid: boolean; error?: string; maxAllowed?: number }> {
  const settings = await getZealPointsSettings();
  
  if (!settings.enabled) {
    return { valid: false, error: 'ZealPoints is currently disabled' };
  }
  
  if (pointsToRedeem < settings.minRedemption) {
    return {
      valid: false,
      error: `Minimum ${settings.minRedemption} points required to redeem`,
    };
  }
  
  const balance = await getZealPointsBalance(userId);
  
  if (pointsToRedeem > balance) {
    return {
      valid: false,
      error: `Insufficient points. Available: ${balance}, Requested: ${pointsToRedeem}`,
    };
  }
  
  const discount = await calculateDiscountFromPoints(pointsToRedeem);
  const maxDiscount = (billAmount * settings.maxRedemptionPercent) / 100;
  
  if (discount > maxDiscount) {
    const maxPoints = Math.floor(maxDiscount / settings.redeemRate);
    return {
      valid: false,
      error: `You can redeem maximum ${settings.maxRedemptionPercent}% of bill value`,
      maxAllowed: maxPoints,
    };
  }
  
  return { valid: true };
}

/**
 * Award points to user
 * 
 * @param userId - User ID
 * @param points - Points to award
 * @param transactionId - Associated transaction ID
 * @param description - Ledger description
 * @returns Operation result
 */
export async function awardPoints(
  userId: string,
  points: number,
  transactionId: string,
  description: string
): Promise<{ success: boolean; newBalance: number; error?: string }> {
  const db = admin.firestore();
  const balanceRef = db.collection(COLLECTIONS.ZEALPOINTS_BALANCES).doc(userId);
  
  try {
    const newBalance = await db.runTransaction(async (transaction) => {
      const balanceDoc = await transaction.get(balanceRef);
      
      let currentBalance = 0;
      
      if (balanceDoc.exists) {
        currentBalance = balanceDoc.data()!.balance || 0;
      }
      
      const updatedBalance = currentBalance + points;
      
      if (balanceDoc.exists) {
        transaction.update(balanceRef, {
          balance: updatedBalance,
          lastUpdated: admin.firestore.FieldValue.serverTimestamp(),
        });
      } else {
        transaction.set(balanceRef, {
          userId,
          balance: updatedBalance,
          createdAt: admin.firestore.FieldValue.serverTimestamp(),
          lastUpdated: admin.firestore.FieldValue.serverTimestamp(),
        });
      }
      
      return updatedBalance;
    });
    
    // Log to ledger
    await logZealPointsTransaction({
      userId,
      transactionId,
      action: 'earn',
      points: points,
      balanceBefore: newBalance - points,
      balanceAfter: newBalance,
      description,
    });
    
    return {
      success: true,
      newBalance,
    };
  } catch (error: any) {
    console.error('Award points error:', error);
    return {
      success: false,
      newBalance: 0,
      error: error.message || 'Failed to award points',
    };
  }
}

/**
 * Redeem points from user
 * 
 * @param userId - User ID
 * @param points - Points to redeem
 * @param transactionId - Associated transaction ID
 * @param description - Ledger description
 * @returns Operation result
 */
export async function redeemPoints(
  userId: string,
  points: number,
  transactionId: string,
  description: string
): Promise<{ success: boolean; newBalance: number; discountAmount: number; error?: string }> {
  const db = admin.firestore();
  const balanceRef = db.collection(COLLECTIONS.ZEALPOINTS_BALANCES).doc(userId);
  
  try {
    const result = await db.runTransaction(async (transaction) => {
      const balanceDoc = await transaction.get(balanceRef);
      
      if (!balanceDoc.exists) {
        throw new Error('No ZealPoints balance found');
      }
      
      const currentBalance = balanceDoc.data()!.balance || 0;
      
      if (currentBalance < points) {
        throw new Error(`Insufficient points. Available: ${currentBalance}, Requested: ${points}`);
      }
      
      const newBalance = currentBalance - points;
      
      transaction.update(balanceRef, {
        balance: newBalance,
        lastUpdated: admin.firestore.FieldValue.serverTimestamp(),
      });
      
      return { currentBalance, newBalance };
    });
    
    const discountAmount = await calculateDiscountFromPoints(points);
    
    // Log to ledger
    await logZealPointsTransaction({
      userId,
      transactionId,
      action: 'redeem',
      points: -points, // Negative for redemption
      balanceBefore: result.currentBalance,
      balanceAfter: result.newBalance,
      description,
      metadata: { discountAmount },
    });
    
    return {
      success: true,
      newBalance: result.newBalance,
      discountAmount,
    };
  } catch (error: any) {
    console.error('Redeem points error:', error);
    return {
      success: false,
      newBalance: 0,
      discountAmount: 0,
      error: error.message || 'Failed to redeem points',
    };
  }
}

/**
 * Refund redeemed points (if transaction failed)
 * 
 * @param userId - User ID
 * @param points - Points to refund
 * @param originalTransactionId - Original transaction ID
 * @returns Operation result
 */
export async function refundPoints(
  userId: string,
  points: number,
  originalTransactionId: string
): Promise<{ success: boolean; newBalance: number; error?: string }> {
  return awardPoints(
    userId,
    points,
    `REFUND_${originalTransactionId}`,
    `Refund for failed transaction ${originalTransactionId}`
  );
}
