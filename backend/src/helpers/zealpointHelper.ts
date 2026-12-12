/**
 * ZealPoint Helper Functions
 * 
 * Core business logic for ZealPoint operations
 */

import * as admin from 'firebase-admin';
import { Firestore, Timestamp, Transaction } from 'firebase-admin/firestore';
import {
  ZealPointBalance,
  ZealPointTransaction,
  ZealPointTransactionType,
  ZealPointSettings,
  BillTypeZealPointConfig,
  ZealPointEarnMode,
} from '../types/zealpoints.types';

/**
 * Get ZealPoint settings from admin_settings
 */
export async function getZealPointSettings(
  db: Firestore
): Promise<ZealPointSettings> {
  const settingsDoc = await db
    .collection('admin_settings')
    .doc('zealpoint_settings')
    .get();

  if (!settingsDoc.exists) {
    // Return default settings if not configured
    return getDefaultZealPointSettings();
  }

  const data = settingsDoc.data()!;
  
  // Convert Firestore Timestamp to Date for proper JSON serialization
  const settings: any = { ...data };
  if (settings.last_updated?.toDate) {
    settings.last_updated = settings.last_updated.toDate();
  }
  if (settings.created_at?.toDate) {
    settings.created_at = settings.created_at.toDate();
  }
  
  return settings as ZealPointSettings;
}

/**
 * Get default ZealPoint settings
 */
function getDefaultZealPointSettings(): ZealPointSettings {
  const defaultBillConfig: BillTypeZealPointConfig = {
    enabled: true,
    earn_mode: ZealPointEarnMode.PERCENTAGE,
    earn_value: 2.0, // 2% of bill amount
  };

  return {
    system_enabled: true,
    allow_redemption: true,
    redemption_rate: 10, // 10 points = ₦1
    min_redemption_points: 100,
    max_redemption_percentage: 50, // Can pay up to 50% of bill with points
    airtime: defaultBillConfig,
    data: defaultBillConfig,
    electricity: defaultBillConfig,
    cable_tv: defaultBillConfig,
    total_points_in_circulation: 0,
    total_points_earned_all_time: 0,
    total_points_spent_all_time: 0,
    total_points_gifted_all_time: 0,
    last_updated: Timestamp.now(),
  };
}

/**
 * Calculate points earned for a bill payment
 */
export function calculatePointsEarned(
  billAmount: number,
  config: BillTypeZealPointConfig
): number {
  if (!config.enabled) {
    return 0;
  }

  let points = 0;

  if (config.earn_mode === ZealPointEarnMode.PERCENTAGE) {
    points = (billAmount * config.earn_value) / 100;
  } else {
    points = config.earn_value;
  }

  // Apply min/max constraints
  if (config.min_points_earned && points < config.min_points_earned) {
    points = config.min_points_earned;
  }
  if (config.max_points_earned && points > config.max_points_earned) {
    points = config.max_points_earned;
  }

  return Math.floor(points); // Always round down
}

/**
 * Calculate discount from points
 */
export function calculatePointDiscount(
  billAmount: number,
  pointsToUse: number,
  settings: ZealPointSettings
): {
  discount_amount: number;
  points_to_deduct: number;
  final_bill_amount: number;
  max_points_usable: number;
} {
  // Calculate maximum discount allowed (percentage of bill)
  const maxDiscountAmount =
    (billAmount * settings.max_redemption_percentage) / 100;

  // Calculate discount value of the points
  const pointValue = pointsToUse / settings.redemption_rate;

  // Actual discount is the lesser of point value and max allowed
  const discountAmount = Math.min(pointValue, maxDiscountAmount);

  // Calculate actual points to deduct based on discount
  const pointsToDeduct = Math.floor(discountAmount * settings.redemption_rate);

  // Calculate final bill amount
  const finalBillAmount = Math.max(0, billAmount - discountAmount);

  // Calculate max points that can be used
  const maxPointsUsable = Math.floor(
    maxDiscountAmount * settings.redemption_rate
  );

  return {
    discount_amount: discountAmount,
    points_to_deduct: pointsToDeduct,
    final_bill_amount: finalBillAmount,
    max_points_usable: maxPointsUsable,
  };
}

/**
 * Get user's ZealPoint balance
 */
export async function getUserBalance(
  db: Firestore,
  userId: string
): Promise<ZealPointBalance | null> {
  const balanceDoc = await db
    .collection('zealpoint_balances')
    .doc(userId)
    .get();

  if (!balanceDoc.exists) {
    return null;
  }

  return balanceDoc.data() as ZealPointBalance;
}

/**
 * Initialize user's ZealPoint balance
 */
export async function initializeUserBalance(
  db: Firestore,
  userId: string
): Promise<ZealPointBalance> {
  const now = Timestamp.now();
  const balance: ZealPointBalance = {
    user_id: userId,
    balance: 0,
    total_earned: 0,
    total_spent: 0,
    total_gifted: 0,
    total_revoked: 0,
    last_updated: now,
    created_at: now,
  };

  await db.collection('zealpoint_balances').doc(userId).set(balance);

  return balance;
}

/**
 * Award points to user (transactional)
 */
export async function awardPoints(
  db: Firestore,
  userId: string,
  amount: number,
  billType: 'airtime' | 'data' | 'electricity' | 'cable_tv',
  billTransactionId: string,
  billAmount: number
): Promise<{ balance: ZealPointBalance; transaction: ZealPointTransaction }> {
  return db.runTransaction(async (transaction: Transaction) => {
    const balanceRef = db.collection('zealpoint_balances').doc(userId);
    const balanceDoc = await transaction.get(balanceRef);

    let balance: ZealPointBalance;
    if (!balanceDoc.exists) {
      balance = await initializeUserBalance(db, userId);
    } else {
      balance = balanceDoc.data() as ZealPointBalance;
    }

    const newBalance = balance.balance + amount;
    const newTotalEarned = balance.total_earned + amount;

    // Update balance
    transaction.update(balanceRef, {
      balance: newBalance,
      total_earned: newTotalEarned,
      last_updated: Timestamp.now(),
    });

    // Create transaction record
    const transactionRef = db.collection('zealpoint_transactions').doc();
    const zealpointTransaction: ZealPointTransaction = {
      user_id: userId,
      type: ZealPointTransactionType.EARNED,
      amount: amount,
      balance_before: balance.balance,
      balance_after: newBalance,
      bill_type: billType,
      bill_transaction_id: billTransactionId,
      bill_amount: billAmount,
      description: `Earned ${amount} points from ${billType} purchase`,
      created_at: Timestamp.now(),
    };
    transaction.set(transactionRef, zealpointTransaction);

    // Update global statistics
    const settingsRef = db
      .collection('admin_settings')
      .doc('zealpoint_settings');
    transaction.update(settingsRef, {
      total_points_in_circulation: admin.firestore.FieldValue.increment(amount),
      total_points_earned_all_time: admin.firestore.FieldValue.increment(amount),
      last_updated: Timestamp.now(),
    });

    return {
      balance: { ...balance, balance: newBalance, total_earned: newTotalEarned },
      transaction: { ...zealpointTransaction, id: transactionRef.id },
    };
  });
}

/**
 * Deduct points from user (transactional)
 */
export async function deductPoints(
  db: Firestore,
  userId: string,
  amount: number,
  billType: 'airtime' | 'data' | 'electricity' | 'cable_tv',
  billTransactionId: string,
  billAmount: number
): Promise<{ balance: ZealPointBalance; transaction: ZealPointTransaction }> {
  return db.runTransaction(async (transaction: Transaction) => {
    const balanceRef = db.collection('zealpoint_balances').doc(userId);
    const balanceDoc = await transaction.get(balanceRef);

    if (!balanceDoc.exists) {
      throw new Error('User has no ZealPoint balance');
    }

    const balance = balanceDoc.data() as ZealPointBalance;

    if (balance.balance < amount) {
      throw new Error(
        `Insufficient points. Available: ${balance.balance}, Required: ${amount}`
      );
    }

    const newBalance = balance.balance - amount;
    const newTotalSpent = balance.total_spent + amount;

    // Update balance
    transaction.update(balanceRef, {
      balance: newBalance,
      total_spent: newTotalSpent,
      last_updated: Timestamp.now(),
    });

    // Create transaction record
    const transactionRef = db.collection('zealpoint_transactions').doc();
    const zealpointTransaction: ZealPointTransaction = {
      user_id: userId,
      type: ZealPointTransactionType.SPENT,
      amount: -amount, // Negative for spent
      balance_before: balance.balance,
      balance_after: newBalance,
      bill_type: billType,
      bill_transaction_id: billTransactionId,
      bill_amount: billAmount,
      description: `Spent ${amount} points on ${billType} purchase`,
      created_at: Timestamp.now(),
    };
    transaction.set(transactionRef, zealpointTransaction);

    // Update global statistics
    const settingsRef = db
      .collection('admin_settings')
      .doc('zealpoint_settings');
    transaction.update(settingsRef, {
      total_points_in_circulation: admin.firestore.FieldValue.increment(-amount),
      total_points_spent_all_time: admin.firestore.FieldValue.increment(amount),
      last_updated: Timestamp.now(),
    });

    return {
      balance: { ...balance, balance: newBalance, total_spent: newTotalSpent },
      transaction: { ...zealpointTransaction, id: transactionRef.id },
    };
  });
}

/**
 * Gift points to user (admin action)
 */
export async function giftPoints(
  db: Firestore,
  userId: string,
  amount: number,
  adminId: string,
  note?: string
): Promise<{ balance: ZealPointBalance; transaction: ZealPointTransaction }> {
  return db.runTransaction(async (transaction: Transaction) => {
    const balanceRef = db.collection('zealpoint_balances').doc(userId);
    const balanceDoc = await transaction.get(balanceRef);

    let balance: ZealPointBalance;
    if (!balanceDoc.exists) {
      balance = await initializeUserBalance(db, userId);
    } else {
      balance = balanceDoc.data() as ZealPointBalance;
    }

    const newBalance = balance.balance + amount;
    const newTotalGifted = balance.total_gifted + amount;

    // Update balance
    transaction.update(balanceRef, {
      balance: newBalance,
      total_gifted: newTotalGifted,
      last_updated: Timestamp.now(),
    });

    // Create transaction record
    const transactionRef = db.collection('zealpoint_transactions').doc();
    const zealpointTransaction: ZealPointTransaction = {
      user_id: userId,
      type: ZealPointTransactionType.GIFTED,
      amount: amount,
      balance_before: balance.balance,
      balance_after: newBalance,
      admin_id: adminId,
      admin_note: note,
      description: note || `Received ${amount} points as gift from admin`,
      created_at: Timestamp.now(),
    };
    transaction.set(transactionRef, zealpointTransaction);

    // Update global statistics
    const settingsRef = db
      .collection('admin_settings')
      .doc('zealpoint_settings');
    transaction.update(settingsRef, {
      total_points_in_circulation: admin.firestore.FieldValue.increment(amount),
      total_points_gifted_all_time: admin.firestore.FieldValue.increment(amount),
      last_updated: Timestamp.now(),
    });

    return {
      balance: { ...balance, balance: newBalance, total_gifted: newTotalGifted },
      transaction: { ...zealpointTransaction, id: transactionRef.id },
    };
  });
}

/**
 * Revoke points from user (admin action)
 */
export async function revokePoints(
  db: Firestore,
  userId: string,
  amount: number,
  adminId: string,
  note?: string
): Promise<{ balance: ZealPointBalance; transaction: ZealPointTransaction }> {
  return db.runTransaction(async (transaction: Transaction) => {
    const balanceRef = db.collection('zealpoint_balances').doc(userId);
    const balanceDoc = await transaction.get(balanceRef);

    if (!balanceDoc.exists) {
      throw new Error('User has no ZealPoint balance');
    }

    const balance = balanceDoc.data() as ZealPointBalance;

    // Allow revoking even if balance goes negative (admin action)
    const newBalance = balance.balance - amount;
    const newTotalRevoked = balance.total_revoked + amount;

    // Update balance
    transaction.update(balanceRef, {
      balance: newBalance,
      total_revoked: newTotalRevoked,
      last_updated: Timestamp.now(),
    });

    // Create transaction record
    const transactionRef = db.collection('zealpoint_transactions').doc();
    const zealpointTransaction: ZealPointTransaction = {
      user_id: userId,
      type: ZealPointTransactionType.REVOKED,
      amount: -amount, // Negative for revoked
      balance_before: balance.balance,
      balance_after: newBalance,
      admin_id: adminId,
      admin_note: note,
      description: note || `${amount} points revoked by admin`,
      created_at: Timestamp.now(),
    };
    transaction.set(transactionRef, zealpointTransaction);

    // Update global statistics
    const settingsRef = db
      .collection('admin_settings')
      .doc('zealpoint_settings');
    transaction.update(settingsRef, {
      total_points_in_circulation: admin.firestore.FieldValue.increment(-amount),
      last_updated: Timestamp.now(),
    });

    return {
      balance: { ...balance, balance: newBalance, total_revoked: newTotalRevoked },
      transaction: { ...zealpointTransaction, id: transactionRef.id },
    };
  });
}

/**
 * Update daily statistics
 */
export async function updateDailyStats(
  db: Firestore,
  type: 'earned' | 'spent' | 'gifted' | 'revoked',
  amount: number
): Promise<void> {
  const today = new Date().toISOString().split('T')[0]; // YYYY-MM-DD
  const statsRef = db.collection('zealpoint_daily_stats').doc(today);

  const updateData: any = {
    date: today,
    transactions_count: admin.firestore.FieldValue.increment(1),
    updated_at: Timestamp.now(),
  };

  switch (type) {
    case 'earned':
      updateData.points_earned = admin.firestore.FieldValue.increment(amount);
      updateData.users_earned_count = admin.firestore.FieldValue.increment(1);
      break;
    case 'spent':
      updateData.points_spent = admin.firestore.FieldValue.increment(amount);
      updateData.users_spent_count = admin.firestore.FieldValue.increment(1);
      break;
    case 'gifted':
      updateData.points_gifted = admin.firestore.FieldValue.increment(amount);
      break;
    case 'revoked':
      updateData.points_revoked = admin.firestore.FieldValue.increment(amount);
      break;
  }

  await statsRef.set(updateData, { merge: true });
}
