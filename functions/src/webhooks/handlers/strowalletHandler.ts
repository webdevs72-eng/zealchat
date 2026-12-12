/**
 * ============================================================================
 * STROWALLET WEBHOOK HANDLER
 * ============================================================================
 * 
 * Handles virtual account funding webhooks from StroWallet.
 * This handler is called by the master webhook router.
 * 
 * EVENTS HANDLED:
 * - Virtual account credit (bank transfer received)
 * 
 * PAYLOAD STRUCTURE:
 * {
 *   "account_number": "1234567890",
 *   "amount": 5000,
 *   "reference": "STW_12345",
 *   "customer_name": "Sender Name",
 *   "transaction_date": "2024-01-01T12:00:00Z",
 *   "status": "success",
 *   "bank_name": "GTBank",
 *   "narration": "Payment description"
 * }
 * 
 * ============================================================================
 */

import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';

const db = admin.firestore();

// ============================================================================
// TYPES
// ============================================================================

interface StroWalletWebhookPayload {
  account_number: string;
  amount: number;
  reference: string;
  customer_name?: string;
  transaction_date?: string;
  status: string;
  bank_name?: string;
  narration?: string;
}

// ============================================================================
// HELPERS: USER LOOKUP
// ============================================================================

/**
 * Find user by virtual account number
 * Checks multiple possible fields where account might be stored
 */
async function findUserByAccountNumber(
  accountNumber: string
): Promise<string | null> {
  try {
    // Method 1: Check virtual_accounts collection (old system)
    const virtualAccountsQuery = await db
      .collection('virtual_accounts')
      .where('accountNumber', '==', accountNumber)
      .limit(1)
      .get();

    if (!virtualAccountsQuery.empty) {
      const userId = virtualAccountsQuery.docs[0].id;
      console.log(`✅ Found user in virtual_accounts: ${userId}`);
      return userId;
    }

    // Method 2: Check users collection (payscribe_virtual_account field)
    const usersQuery = await db
      .collection('users')
      .where('payscribe_virtual_account', '==', accountNumber)
      .limit(1)
      .get();

    if (!usersQuery.empty) {
      const userId = usersQuery.docs[0].id;
      console.log(`✅ Found user in users collection: ${userId}`);
      return userId;
    }

    console.error(`❌ No user found for account: ${accountNumber}`);
    return null;
  } catch (error) {
    console.error('❌ Error finding user:', error);
    return null;
  }
}

// ============================================================================
// HELPERS: DUPLICATE CHECK
// ============================================================================

/**
 * Check if transaction already processed
 */
async function isDuplicateTransaction(reference: string): Promise<boolean> {
  try {
    const existing = await db
      .collection('wallet_transactions')
      .where('reference', '==', reference)
      .limit(1)
      .get();

    if (!existing.empty) {
      console.warn(`⚠️ Duplicate transaction: ${reference}`);
      return true;
    }

    return false;
  } catch (error) {
    console.error('❌ Error checking duplicate:', error);
    return false; // Fail open
  }
}

// ============================================================================
// HELPERS: WALLET CREDIT
// ============================================================================

/**
 * Credit user's wallet
 */
async function creditWallet(
  userId: string,
  amount: number,
  reference: string,
  metadata: any
): Promise<void> {
  try {
    await db.runTransaction(async (transaction) => {
      const balanceRef = db.collection('wallet_balances').doc(userId);
      const balanceDoc = await transaction.get(balanceRef);

      let currentBalance = 0;
      if (balanceDoc.exists) {
        currentBalance = balanceDoc.data()?.balance || 0;
      }

      const newBalance = currentBalance + amount;

      // Update balance
      transaction.set(
        balanceRef,
        {
          balance: newBalance,
          updated_at: admin.firestore.FieldValue.serverTimestamp(),
        },
        { merge: true }
      );

      // Record transaction
      const transactionRef = db.collection('wallet_transactions').doc();
      transaction.set(transactionRef, {
        id: transactionRef.id,
        user_id: userId,
        type: 'credit',
        amount: amount,
        balance_before: currentBalance,
        balance_after: newBalance,
        reference: reference,
        source: 'virtual_account',
        status: 'completed',
        description: `Wallet funded via bank transfer${metadata.customer_name ? ` from ${metadata.customer_name}` : ''}`,
        metadata,
        created_at: admin.firestore.FieldValue.serverTimestamp(),
      });

      console.log(`✅ Credited ₦${amount} to user ${userId}. New balance: ₦${newBalance}`);
    });
  } catch (error) {
    console.error('❌ Error crediting wallet:', error);
    throw error;
  }
}

// ============================================================================
// HELPERS: NOTIFICATIONS
// ============================================================================

/**
 * Send push notification to user
 */
async function sendCreditNotification(
  userId: string,
  amount: number,
  reference: string
): Promise<void> {
  try {
    const userDoc = await db.collection('users').doc(userId).get();
    
    if (!userDoc.exists) {
      console.log(`⚠️ User not found: ${userId}`);
      return;
    }

    const fcmToken = userDoc.data()?.fcm_token || userDoc.data()?.fcmToken;

    if (!fcmToken) {
      console.log(`⚠️ No FCM token for user: ${userId}`);
      return;
    }

    await admin.messaging().send({
      token: fcmToken,
      notification: {
        title: '💰 Wallet Funded',
        body: `Your wallet has been credited with ₦${amount.toFixed(2)}`,
      },
      data: {
        type: 'wallet_credit',
        amount: amount.toString(),
        reference,
      },
      android: {
        priority: 'high',
        notification: {
          sound: 'default',
          channelId: 'wallet',
        },
      },
      apns: {
        payload: {
          aps: {
            sound: 'default',
            badge: 1,
          },
        },
      },
    });

    console.log(`✅ Notification sent to user: ${userId}`);
  } catch (error) {
    console.error('❌ Error sending notification:', error);
    // Don't fail webhook if notification fails
  }
}

// ============================================================================
// LOGGING
// ============================================================================

/**
 * Log webhook for debugging
 */
async function logWebhook(
  payload: StroWalletWebhookPayload,
  userId: string | null,
  success: boolean,
  error?: string
): Promise<void> {
  try {
    await db.collection('webhook_logs').add({
      provider: 'strowallet',
      account_number: payload.account_number,
      amount: payload.amount,
      reference: payload.reference,
      status: payload.status,
      user_id: userId,
      success,
      error,
      payload,
      created_at: admin.firestore.FieldValue.serverTimestamp(),
    });
  } catch (err) {
    console.error('❌ Error logging webhook:', err);
  }
}

// ============================================================================
// MAIN HANDLER
// ============================================================================

/**
 * StroWallet webhook handler (called by master webhook)
 * This is NOT a standalone endpoint - it's called by masterWebhook.ts
 */
export async function strowalletWebhookHandler(
  req: functions.https.Request,
  res: functions.Response
): Promise<void> {
  console.log('═══════════════════════════════════════════════════════════');
  console.log('📥 STROWALLET WEBHOOK HANDLER');
  console.log('═══════════════════════════════════════════════════════════');
  console.log('Body:', JSON.stringify(req.body, null, 2));
  console.log('═══════════════════════════════════════════════════════════');

  try {
    // ========================================================================
    // STEP 1: Parse payload
    // ========================================================================
    const payload: StroWalletWebhookPayload = req.body;

    // Validate required fields
    if (!payload.account_number || !payload.amount || !payload.reference) {
      console.error('❌ Missing required fields');
      await logWebhook(payload, null, false, 'Missing required fields');
      res.status(400).json({ error: 'Missing required fields' });
      return;
    }

    console.log(`📝 Account: ${payload.account_number}`);
    console.log(`📝 Amount: ₦${payload.amount}`);
    console.log(`📝 Reference: ${payload.reference}`);
    console.log(`📝 Status: ${payload.status}`);

    // ========================================================================
    // STEP 2: Check status
    // ========================================================================
    if (payload.status !== 'success' && payload.status !== 'successful') {
      console.warn(`⚠️ Non-success status: ${payload.status}`);
      await logWebhook(payload, null, false, 'Non-success status');
      res.status(200).json({ message: 'Non-success status acknowledged' });
      return;
    }

    // ========================================================================
    // STEP 3: Check for duplicates
    // ========================================================================
    const isDuplicate = await isDuplicateTransaction(payload.reference);
    
    if (isDuplicate) {
      console.warn('⚠️ Duplicate transaction detected');
      await logWebhook(payload, null, false, 'Duplicate');
      res.status(200).json({ message: 'Already processed' });
      return;
    }

    // ========================================================================
    // STEP 4: Find user
    // ========================================================================
    const userId = await findUserByAccountNumber(payload.account_number);
    
    if (!userId) {
      console.error('❌ User not found');
      await logWebhook(payload, null, false, 'User not found');
      res.status(404).json({ error: 'User not found' });
      return;
    }

    // ========================================================================
    // STEP 5: Credit wallet
    // ========================================================================
    const metadata = {
      account_number: payload.account_number,
      customer_name: payload.customer_name || 'Unknown',
      bank_name: payload.bank_name || 'Unknown',
      narration: payload.narration || '',
      transaction_date: payload.transaction_date || new Date().toISOString(),
    };

    await creditWallet(userId, payload.amount, payload.reference, metadata);

    // ========================================================================
    // STEP 6: Send notification
    // ========================================================================
    await sendCreditNotification(userId, payload.amount, payload.reference);

    // ========================================================================
    // STEP 7: Log success
    // ========================================================================
    await logWebhook(payload, userId, true);

    // ========================================================================
    // STEP 8: Respond
    // ========================================================================
    console.log('═══════════════════════════════════════════════════════════');
    console.log('✅ STROWALLET WEBHOOK PROCESSED');
    console.log('═══════════════════════════════════════════════════════════');

    res.status(200).json({
      success: true,
      message: 'Payment processed successfully',
      userId,
      amount: payload.amount,
    });

  } catch (error: any) {
    console.error('═══════════════════════════════════════════════════════════');
    console.error('❌ STROWALLET WEBHOOK ERROR');
    console.error('═══════════════════════════════════════════════════════════');
    console.error(error);
    console.error('═══════════════════════════════════════════════════════════');

    await logWebhook(req.body, null, false, error.message);

    res.status(500).json({
      error: 'Internal server error',
      message: error.message,
    });
  }
}

// ============================================================================
// EXPORTS
// ============================================================================

// Export handler function (for master webhook)
// Note: Function is declared above as strowalletWebhookHandler

// Legacy standalone endpoint (deprecated - use master webhook)
export const strowalletWebhook = functions.https.onRequest(strowalletWebhookHandler);

export default {
  strowalletWebhookHandler,
  strowalletWebhook, // Legacy
};
