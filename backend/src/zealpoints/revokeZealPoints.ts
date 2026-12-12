/**
 * Revoke ZealPoints (Admin Only)
 * 
 * Allows admins to revoke points from users
 */

import * as admin from 'firebase-admin';
import {
  RevokeZealPointsRequest,
  RevokeZealPointsResponse,
} from '../types/zealpoints.types';
import { revokePoints, updateDailyStats } from '../helpers/zealpointHelper';
import { isAdmin } from '../helpers/adminHelper';
import { CallableContext, HttpsError } from '../types/callable.types';

export const revokeZealPoints = async (
  data: RevokeZealPointsRequest,
  context: CallableContext
): Promise<RevokeZealPointsResponse> => {
  // Check authentication
  if (!context.auth) {
    throw new HttpsError(
      'unauthenticated',
      'User must be authenticated'
    );
  }

  const adminId = context.auth.uid;
  const { user_id, amount, note } = data;

  try {
    const db = admin.firestore();

    // Verify admin privileges
    const adminUser = await isAdmin(adminId);
    if (!adminUser) {
      throw new HttpsError(
        'permission-denied',
        'Only admins can revoke ZealPoints'
      );
    }

    // Validate amount
    if (amount <= 0) {
      throw new HttpsError(
        'invalid-argument',
        'Amount must be greater than 0'
      );
    }

    // Check if target user exists
    const userDoc = await db.collection('users').doc(user_id).get();
    if (!userDoc.exists) {
      throw new HttpsError('not-found', 'User not found');
    }

    // Revoke points
    const result = await revokePoints(db, user_id, amount, adminId, note);

    // Update daily statistics
    await updateDailyStats(db, 'revoked', amount);

    console.info(
      `✅ Admin ${adminId} revoked ${amount} points from user ${user_id}`
    );

    // Queue FCM notification
    await db.collection('fcm_notifications').add({
      user_id: user_id,
      title: '⚠️ ZealPoints Revoked',
      body: note || `${amount} ZealPoints were revoked from your account`,
      data: {
        type: 'zealpoint_revoked',
        amount: amount.toString(),
        admin_id: adminId,
        note: note || '',
        timestamp: admin.firestore.Timestamp.now(),
      },
      created_at: admin.firestore.Timestamp.now(),
    });

    return {
      success: true,
      new_balance: result.balance.balance,
      transaction_id: result.transaction.id!,
    };
  } catch (error: any) {
    console.error(
      `❌ Error revoking ZealPoints from user ${user_id}:`,
      error
    );

    if (error instanceof HttpsError) {
      throw error;
    }

    throw new HttpsError(
      'internal',
      'Failed to revoke ZealPoints'
    );
  }
};
