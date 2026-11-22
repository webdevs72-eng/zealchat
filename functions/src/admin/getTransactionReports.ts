// Admin Cloud Function: Get Transaction Reports
// Generate reports with analytics for specified date range

import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';

interface ReportRequest {
  startDate: string; // ISO date string
  endDate: string; // ISO date string
  category?: 'airtime' | 'data' | 'cable' | 'electricity';
}

interface CategoryStats {
  count: number;
  amount: number;
  profit: number;
}

export const getTransactionReports = functions.https.onCall(
  async (data: ReportRequest, context) => {
    // Check authentication
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'User must be authenticated to view reports.'
      );
    }

    const userId = context.auth.uid;

    try {
      // Check if user is admin
      const adminDoc = await admin
        .firestore()
        .collection('admins')
        .doc(userId)
        .get();

      if (!adminDoc.exists) {
        throw new functions.https.HttpsError(
          'permission-denied',
          'User does not have admin privileges.'
        );
      }

      const adminData = adminDoc.data();
      const permissions = adminData?.permissions || [];

      // Check view reports permission
      if (
        !permissions.includes('viewReports') &&
        adminData?.role !== 'super_admin'
      ) {
        throw new functions.https.HttpsError(
          'permission-denied',
          'Insufficient permissions to view reports.'
        );
      }

      // Validate dates
      const startDate = new Date(data.startDate);
      const endDate = new Date(data.endDate);

      if (isNaN(startDate.getTime()) || isNaN(endDate.getTime())) {
        throw new functions.https.HttpsError(
          'invalid-argument',
          'Invalid date format. Use ISO date strings.'
        );
      }

      if (startDate > endDate) {
        throw new functions.https.HttpsError(
          'invalid-argument',
          'Start date must be before end date.'
        );
      }

      // Build query
      let query = admin
        .firestore()
        .collection('bill_payment_transactions')
        .where('created_at', '>=', admin.firestore.Timestamp.fromDate(startDate))
        .where('created_at', '<=', admin.firestore.Timestamp.fromDate(endDate));

      if (data.category) {
        query = query.where('category', '==', data.category);
      }

      const snapshot = await query.get();

      // Initialize counters
      let totalTransactions = 0;
      let totalAmount = 0;
      let totalProfit = 0;
      let successfulTransactions = 0;
      let failedTransactions = 0;
      let pendingTransactions = 0;

      const categoryBreakdown: Record<string, CategoryStats> = {
        airtime: { count: 0, amount: 0, profit: 0 },
        data: { count: 0, amount: 0, profit: 0 },
        cable: { count: 0, amount: 0, profit: 0 },
        electricity: { count: 0, amount: 0, profit: 0 },
      };

      // Process transactions
      snapshot.forEach((doc) => {
        const txn = doc.data();
        totalTransactions++;

        const amount = txn.amount || 0;
        const profit = txn.profit_earned || 0;
        const category = txn.category as string;
        const status = txn.status;

        totalAmount += amount;
        totalProfit += profit;

        // Count by status
        if (status === 'completed') {
          successfulTransactions++;
        } else if (status === 'failed') {
          failedTransactions++;
        } else if (status === 'pending' || status === 'processing') {
          pendingTransactions++;
        }

        // Category breakdown
        if (categoryBreakdown[category]) {
          categoryBreakdown[category].count++;
          categoryBreakdown[category].amount += amount;
          categoryBreakdown[category].profit += profit;
        }
      });

      // Log activity
      await admin
        .firestore()
        .collection('admin_activity_logs')
        .add({
          admin_id: userId,
          admin_email: context.auth.token.email || 'unknown',
          action: 'exportReport',
          details: {
            start_date: data.startDate,
            end_date: data.endDate,
            category: data.category || 'all',
            total_transactions: totalTransactions,
          },
          timestamp: admin.firestore.FieldValue.serverTimestamp(),
          ip_address: context.rawRequest?.ip || null,
        });

      // Return report
      return {
        success: true,
        report: {
          start_date: data.startDate,
          end_date: data.endDate,
          total_transactions: totalTransactions,
          total_amount: totalAmount,
          total_profit: totalProfit,
          successful_transactions: successfulTransactions,
          failed_transactions: failedTransactions,
          pending_transactions: pendingTransactions,
          category_breakdown: categoryBreakdown,
        },
      };
    } catch (error: any) {
      console.error('Error generating transaction report:', error);

      if (error instanceof functions.https.HttpsError) {
        throw error;
      }

      throw new functions.https.HttpsError(
        'internal',
        'Failed to generate report',
        error.message
      );
    }
  }
);
