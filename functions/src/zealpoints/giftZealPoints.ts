/**
 * Gift ZealPoints (Admin Only)
 * 
 * Allows admins to gift points to users
 */

import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import {
  GiftZealPointsRequest,
  GiftZealPointsResponse,
} from '../types/zealpoints.types';
import { giftPoints, updateDailyStats } from '../helpers/zealpointHelper';
import { isAdmin } from '../helpers/adminHelper';

export const giftZealPoints = functions.https.onCall(
  async (data: GiftZealPointsRequest, context): Promise<GiftZealPointsResponse> => {
    // Check authentication
    if (!context.auth) {
      throw new functions.https.HttpsError(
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
        throw new functions.https.HttpsError(
          'permission-denied',
          'Only admins can gift ZealPoints'
        );
      }

      // Validate amount
      if (amount <= 0) {
        throw new functions.https.HttpsError(
          'invalid-argument',
          'Amount must be greater than 0'
        );
      }

      // Check if target user exists
      const userDoc = await db.collection('users').doc(user_id).get();
      if (!userDoc.exists) {
        throw new functions.https.HttpsError('not-found', 'User not found');
      }

      // Gift points
      const result = await giftPoints(db, user_id, amount, adminId, note);

      // Update daily statistics
      await updateDailyStats(db, 'gifted', amount);

      functions.logger.info(
        `✅ Admin ${adminId} gifted ${amount} points to user ${user_id}`
      );

      // Queue FCM notification
      await db.collection('fcm_notifications').add({
        user_id: user_id,
        title: '🎁 ZealPoints Gift',
        body: note || `You received ${amount} ZealPoints as a gift!`,
        data: {
          type: 'zealpoint_gifted',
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
      functions.logger.error(
        `❌ Error gifting ZealPoints to user ${user_id}:`,
        error
      );

      if (error instanceof functions.https.HttpsError) {
        throw error;
      }

      throw new functions.https.HttpsError(
        'internal',
        'Failed to gift ZealPoints'
      );
    }
  }
);
