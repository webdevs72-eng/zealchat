/**
 * Send Bill Payment Notifications to Admins
 * 
 * Firestore trigger that sends FCM notifications to admins
 * based on their individual notification preferences
 */

import * as functions from '../firebase-functions-mock';
import * as admin from 'firebase-admin';
import { BillPaymentTransaction, TransactionStatus } from '../types/stroWallet.types';

const db = admin.firestore();

/**
 * Trigger on bill payment transaction completion
 */
export const onBillPaymentComplete = functions.firestore
  .document('bill_payment_transactions/{transactionId}')
  .onUpdate(async (change: any, context: any) => {
    const before = change.before.data() as BillPaymentTransaction;
    const after = change.after.data() as BillPaymentTransaction;
    const transactionId = context.params.transactionId;

    // Only trigger on newly completed transactions
    if (
      before.status !== TransactionStatus.COMPLETED &&
      after.status === TransactionStatus.COMPLETED
    ) {
      try {
        functions.logger.info(
          `💳 Bill payment completed: ${transactionId}`
        );

        // Get user details
        const userDoc = await db.collection('users').doc(after.user_id).get();
        const userData = userDoc.exists ? userDoc.data() : null;
        const userName = userData?.full_name || userData?.displayName || 'Unknown User';

        // Calculate total profit (platform + API discount)
        const totalProfit = after.profit || 0;
        const zealPointsUsed = after.metadata?.zealpoints_used || 0;
        const zealPointDiscount = after.metadata?.zealpoint_discount || 0;

        // Format currency
        const formatCurrency = (value: number) => {
          return `₦${value.toLocaleString('en-NG', { minimumFractionDigits: 2, maximumFractionDigits: 2 })}`;
        };

        // Get all admin users
        const adminsSnapshot = await db
          .collection('users')
          .where('is_admin', '==', true)
          .get();

        const notificationPromises: Promise<any>[] = [];

        // Send notification to each admin with bill payment notifications enabled
        for (const adminDoc of adminsSnapshot.docs) {
          const adminId = adminDoc.id;
          const adminData = adminDoc.data();
          const notificationPrefs = adminData?.notification_preferences as Record<string, any> | undefined;

          // Check if this admin has bill payment notifications enabled
          const billPaymentEnabled = notificationPrefs?.bill_payment_notifications_enabled === true;

          if (billPaymentEnabled) {
            // Create notification payload
            const title = getBillPaymentTitle(after.category);
            const body = `${userName} purchased ${after.category} for ${formatCurrency(after.amount)}. Profit: ${formatCurrency(totalProfit)}`;

            functions.logger.info(`📨 Sending bill payment notification to admin ${adminId}`);

            // Get admin's FCM token from users collection
            let adminFCMToken = adminData?.fcm_token || adminData?.fcmToken;

            // Note: Removed profiles collection fallback as we now only use users collection
            if (!adminFCMToken) {
              try {
                const profileDoc = await db.collection('users').doc(adminId).get();
                
                if (profileDoc.exists) {
                  const profileData = profileDoc.data();
                  adminFCMToken = profileData?.fcm_token || profileData?.fcmToken;
                }
              } catch (error) {
                functions.logger.error(`Error fetching profile for admin ${adminId}:`, error);
              }
            }

            if (adminFCMToken) {
              // Queue notification for this admin
              const promise = db.collection('fcm_notifications').add({
                user_id: adminId,
                fcm_token: adminFCMToken,
                title: title,
                body: body,
                type: 'bill_payment_completed',
                data: {
                  type: 'bill_payment_completed',
                  transaction_id: transactionId,
                  user_id: after.user_id,
                  user_name: userName,
                  category: after.category,
                  provider: after.provider,
                  amount: after.amount.toString(),
                  total_charged: after.total_charged.toString(),
                  profit: totalProfit.toString(),
                  zealpoints_used: zealPointsUsed.toString(),
                  zealpoint_discount: zealPointDiscount.toString(),
                  click_action: 'FLUTTER_NOTIFICATION_CLICK',
                  route: '/admin/transactions',
                },
                created_at: admin.firestore.FieldValue.serverTimestamp(),
              });

              notificationPromises.push(promise);
            } else {
              functions.logger.info(`⚠️ Admin ${adminId} has no FCM token registered`);
            }
          }
        }

        // Wait for all notifications to be queued
        await Promise.all(notificationPromises);

        if (notificationPromises.length > 0) {
          functions.logger.info(
            `✅ ${notificationPromises.length} bill payment notification(s) sent`
          );
        } else {
          functions.logger.info(
            '⏭️ No admins have bill payment notifications enabled'
          );
        }
      } catch (error) {
        functions.logger.error('❌ Error sending bill payment notification:', error);
        // Don't throw - notification failure shouldn't affect transaction
      }
    }
  });

/**
 * Get notification title based on bill category
 */
function getBillPaymentTitle(category: string): string {
  switch (category.toLowerCase()) {
    case 'airtime':
      return '💳 Airtime Purchase';
    case 'data':
      return '📶 Data Purchase';
    case 'electricity':
      return '⚡ Electricity Payment';
    case 'cable_tv':
      return '📺 Cable TV Subscription';
    default:
      return '💰 Bill Payment';
  }
}

