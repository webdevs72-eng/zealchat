/**
 * Calculate ZealPoint Discount
 * 
 * Calculates how much discount a user can get using their points
 */

import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import {
  CalculateZealPointDiscountRequest,
  CalculateZealPointDiscountResponse,
} from '../types/zealpoints.types';
import {
  getZealPointSettings,
  calculatePointDiscount,
  getUserBalance,
} from '../helpers/zealpointHelper';

export const calculateZealPointDiscount = functions.https.onCall(
  async (
    data: CalculateZealPointDiscountRequest,
    context
  ): Promise<CalculateZealPointDiscountResponse> => {
    // Check authentication
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'User must be authenticated'
      );
    }

    const userId = context.auth.uid;
    const { bill_amount, points_to_use } = data;

    try {
      const db = admin.firestore();

      // Get settings
      const settings = await getZealPointSettings(db);

      if (!settings.system_enabled || !settings.allow_redemption) {
        throw new functions.https.HttpsError(
          'failed-precondition',
          'ZealPoint redemption is currently disabled'
        );
      }

      // Get user balance
      const balance = await getUserBalance(db, userId);
      if (!balance || balance.balance < points_to_use) {
        throw new functions.https.HttpsError(
          'failed-precondition',
          `Insufficient points. Available: ${balance?.balance || 0}, Requested: ${points_to_use}`
        );
      }

      // Validate minimum redemption
      if (points_to_use < settings.min_redemption_points) {
        throw new functions.https.HttpsError(
          'invalid-argument',
          `Minimum ${settings.min_redemption_points} points required for redemption`
        );
      }

      // Calculate discount
      const calculation = calculatePointDiscount(
        bill_amount,
        points_to_use,
        settings
      );

      return calculation;
    } catch (error: any) {
      functions.logger.error(
        `❌ Error calculating ZealPoint discount:`,
        error
      );

      if (error instanceof functions.https.HttpsError) {
        throw error;
      }

      throw new functions.https.HttpsError(
        'internal',
        'Failed to calculate ZealPoint discount'
      );
    }
  }
);
