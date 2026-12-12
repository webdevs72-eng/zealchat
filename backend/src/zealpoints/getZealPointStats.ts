/**
 * Get ZealPoint Statistics (Admin Only)
 * 
 * Returns ZealPoint system statistics and analytics
 */

import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import {
  GetZealPointStatsRequest,
  GetZealPointStatsResponse,
  ZealPointDailyStats,
} from '../types/zealpoints.types';
import { getZealPointSettings } from '../helpers/zealpointHelper';
import { isAdmin } from '../helpers/adminHelper';

export const getZealPointStats = functions.https.onCall(
  async (
    data: GetZealPointStatsRequest,
    context
  ): Promise<GetZealPointStatsResponse> => {
    // Check authentication
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'User must be authenticated'
      );
    }

    const adminId = context.auth.uid;

    try {
      const db = admin.firestore();

      // Verify admin privileges
      const adminUser = await isAdmin(adminId);
      if (!adminUser) {
        throw new functions.https.HttpsError(
          'permission-denied',
          'Only admins can view ZealPoint statistics'
        );
      }

      // Get settings for global totals
      const settings = await getZealPointSettings(db);

      // Get today's stats
      const today = data.date || new Date().toISOString().split('T')[0];
      const todayStatsDoc = await db
        .collection('zealpoint_daily_stats')
        .doc(today)
        .get();

      const todayStats = todayStatsDoc.exists
        ? todayStatsDoc.data()!
        : {
            points_earned: 0,
            points_spent: 0,
            points_gifted: 0,
            transactions_count: 0,
          };

      const response: GetZealPointStatsResponse = {
        today: {
          points_earned: todayStats.points_earned || 0,
          points_spent: todayStats.points_spent || 0,
          points_gifted: todayStats.points_gifted || 0,
          transactions_count: todayStats.transactions_count || 0,
        },
        total: {
          points_in_circulation: settings.total_points_in_circulation,
          points_earned_all_time: settings.total_points_earned_all_time,
          points_spent_all_time: settings.total_points_spent_all_time,
          points_gifted_all_time: settings.total_points_gifted_all_time,
        },
      };

      // Get date range stats if requested
      if (data.start_date && data.end_date) {
        const statsQuery = await db
          .collection('zealpoint_daily_stats')
          .where('date', '>=', data.start_date)
          .where('date', '<=', data.end_date)
          .orderBy('date', 'desc')
          .get();

        const dailyStats: ZealPointDailyStats[] = [];
        statsQuery.forEach((doc) => {
          dailyStats.push(doc.data() as ZealPointDailyStats);
        });

        response.daily_stats = dailyStats;
      }

      return response;
    } catch (error: any) {
      functions.logger.error(
        `❌ Error getting ZealPoint statistics:`,
        error
      );

      if (error instanceof functions.https.HttpsError) {
        throw error;
      }

      throw new functions.https.HttpsError(
        'internal',
        'Failed to get ZealPoint statistics'
      );
    }
  }
);
