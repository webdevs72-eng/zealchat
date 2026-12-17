import * as functions from '../firebase-functions-mock';
import * as admin from 'firebase-admin';

/**
 * Cloud Function to send admin notifications for successful deposits
 * Triggered when a checkout_transaction is created or updated to 'completed' status
 */
export const onDepositSuccess = functions
  .firestore
  .document('checkout_transactions/{transactionId}')
  .onWrite(async (change: any, context: any) => {
    const after = change.after.exists ? change.after.data() : null;
    const before = change.before.exists ? change.before.data() : null;

    // Only proceed if transaction just became completed or success
    const isNewlyCompleted = 
      (after?.status === 'completed' || after?.status === 'success') && 
      (before?.status !== 'completed' && before?.status !== 'success');

    if (!isNewlyCompleted) {
      console.log('⏭️ Not a newly completed/success deposit, skipping notification');
      return;
    }

    try {
      // Get all admin users
      const adminsSnapshot = await admin.firestore()
        .collection('users')
        .where('is_admin', '==', true)
        .get();

      if (adminsSnapshot.empty) {
        console.log('⚠️ No admin users found');
        return;
      }

      // Extract transaction details
      const amount = after.amount || 0;
      const adminDepositFee = after.admin_deposit_fee || 0;
      const strowalletFee = after.strowallet_fee || 0;
      const profit = adminDepositFee - strowalletFee;
      const userId = after.user_id || 'Unknown';
      const transactionId = context.params.transactionId;

      // Get user details
      let userName = 'Unknown User';
      try {
        const userDoc = await admin.firestore()
          .collection('users')
          .doc(userId)
          .get();
        
        if (userDoc.exists) {
          const userData = userDoc.data();
          userName = userData?.full_name || userData?.displayName || userData?.display_name || userData?.username || userName;
        } else {
          console.warn(`⚠️ User document not found for userId: ${userId}`);
        }
      } catch (error) {
        console.warn('⚠️ Could not fetch user details:', error);
      }

      // Format currency
      const formatCurrency = (value: number) => {
        return `₦${value.toLocaleString('en-NG', { minimumFractionDigits: 2, maximumFractionDigits: 2 })}`;
      };

      // Create notification payload
      const title = '💰 New Deposit';
      const body = `${userName} deposited ${formatCurrency(amount)}. Profit: ${formatCurrency(profit)}`;

      const notificationPromises: Promise<any>[] = [];

      // Send notification to each admin with deposit notifications enabled
      for (const adminDoc of adminsSnapshot.docs) {
        const adminId = adminDoc.id;
        const adminData = adminDoc.data();
        const notificationPrefs = adminData?.notification_preferences as Record<string, any> | undefined;

        // Check if this admin has deposit notifications enabled
        const depositEnabled = notificationPrefs?.deposit_notifications_enabled === true;

        if (depositEnabled) {
          console.log(`📨 Sending deposit notification to admin ${adminId}`);

          // Get admin's FCM token - check both users and profiles collections
          let adminFCMToken = adminData?.fcm_token || adminData?.fcmToken;

          // Note: Removed profiles collection fallback as we now only use users collection
          
          if (adminFCMToken) {
            // Queue notification for this admin
            const promise = admin.firestore()
              .collection('fcm_notifications')
              .add({
                user_id: adminId,
                fcm_token: adminFCMToken,
                title: title,
                body: body,
                type: 'deposit_success',
                data: {
                  type: 'deposit_success',
                  transaction_id: transactionId,
                  amount: String(amount),
                  profit: String(profit),
                  user_id: userId,
                  user_name: userName,
                  click_action: 'FLUTTER_NOTIFICATION_CLICK',
                  route: '/admin/transactions',
                },
                created_at: admin.firestore.FieldValue.serverTimestamp(),
              });

            notificationPromises.push(promise);
          } else {
            console.log(`⚠️ Admin ${adminId} has no FCM token registered`);
          }
        }
      }

      // Wait for all notifications
      await Promise.all(notificationPromises);

      if (notificationPromises.length > 0) {
        console.log(`✅ ${notificationPromises.length} deposit notification(s) sent`);
      } else {
        console.log('⏭️ No admins have deposit notifications enabled');
      }
    } catch (error) {
      console.error('❌ Error sending deposit notification:', error);
    }
  });

/**
 * Cloud Function to send admin notifications for failed deposits
 * Triggered when a checkout_transaction is updated to 'failed' status
 */
export const onDepositFailure = functions
  .firestore
  .document('checkout_transactions/{transactionId}')
  .onWrite(async (change: any, context: any) => {
    const after = change.after.exists ? change.after.data() : null;
    const before = change.before.exists ? change.before.data() : null;

    // Only proceed if transaction just failed
    const isNewlyFailed = 
      after?.status === 'failed' && 
      before?.status !== 'failed';

    if (!isNewlyFailed) {
      console.log('⏭️ Not a newly failed deposit, skipping notification');
      return;
    }

    try {
      // Get all admin users
      const adminsSnapshot = await admin.firestore()
        .collection('users')
        .where('is_admin', '==', true)
        .get();

      if (adminsSnapshot.empty) {
        console.log('⚠️ No admin users found');
        return;
      }

      // Extract transaction details
      const amount = after.amount || 0;
      const userId = after.user_id || 'Unknown';
      const transactionId = context.params.transactionId;
      const errorMessage = after.error_message || after.strowallet_message || 'Unknown error';

      // Get user details
      let userName = 'Unknown User';
      try {
        const userDoc = await admin.firestore()
          .collection('users')
          .doc(userId)
          .get();
        
        if (userDoc.exists) {
          const userData = userDoc.data();
          userName = userData?.full_name || userData?.displayName || userData?.display_name || userData?.username || userName;
        } else {
          console.warn(`⚠️ User document not found for userId: ${userId}`);
        }
      } catch (error) {
        console.warn('⚠️ Could not fetch user details:', error);
      }

      // Format currency
      const formatCurrency = (value: number) => {
        return `₦${value.toLocaleString('en-NG', { minimumFractionDigits: 2, maximumFractionDigits: 2 })}`;
      };

      // Create notification payload
      const title = '❌ Deposit Failed';
      const body = `${userName}'s deposit of ${formatCurrency(amount)} failed: ${errorMessage}`;

      const notificationPromises: Promise<any>[] = [];

      // Send notification to each admin with failed deposit notifications enabled
      for (const adminDoc of adminsSnapshot.docs) {
        const adminId = adminDoc.id;
        const adminData = adminDoc.data();
        const notificationPrefs = adminData?.notification_preferences as Record<string, any> | undefined;

        // Check if this admin has failed deposit notifications enabled
        const failedDepositEnabled = notificationPrefs?.failed_deposit_notifications_enabled === true;

        if (failedDepositEnabled) {
          console.log(`📨 Sending failed deposit notification to admin ${adminId}`);

          // Get admin's FCM token - check both users and profiles collections
          let adminFCMToken = adminData?.fcm_token || adminData?.fcmToken;

          // Note: Removed profiles collection fallback as we now only use users collection
          
          if (adminFCMToken) {
            // Queue notification for this admin
            const promise = admin.firestore()
              .collection('fcm_notifications')
              .add({
                user_id: adminId,
                fcm_token: adminFCMToken,
                title: title,
                body: body,
                type: 'deposit_failure',
                data: {
                  type: 'deposit_failure',
                  transaction_id: transactionId,
                  amount: String(amount),
                  user_id: userId,
                  user_name: userName,
                  error_message: errorMessage,
                  click_action: 'FLUTTER_NOTIFICATION_CLICK',
                  route: '/admin/transactions',
                },
                created_at: admin.firestore.FieldValue.serverTimestamp(),
              });

            notificationPromises.push(promise);
          } else {
            console.log(`⚠️ Admin ${adminId} has no FCM token registered`);
          }
        }
      }

      // Wait for all notifications
      await Promise.all(notificationPromises);

      if (notificationPromises.length > 0) {
        console.log(`✅ ${notificationPromises.length} failed deposit notification(s) sent`);
      } else {
        console.log('⏭️ No admins have failed deposit notifications enabled');
      }

    } catch (error) {
      console.error('❌ Error sending failed deposit notification:', error);
    }
  });

