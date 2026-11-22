/**
 * Payscribe Virtual Account Webhook Handler
 * 
 * HTTP function that processes webhook notifications from Payscribe
 * when users transfer money to their virtual accounts
 */

import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import {
  getCustomerDetails,
} from '../helpers/payscribeClient';
import { creditWalletFromCheckout } from '../helpers/checkoutHelpers';
import { refundWallet } from '../helpers/transactionHelpers';
import { awardPoints, updateDailyStats } from '../helpers/zealpointHelper';
import { TransactionStatus } from '../types/stroWallet.types';
import { logAPIActivity } from '../helpers/apiLogger';
import { getPayscribeSDK } from '../helpers/payscribeSDK';

/**
 * Handle bills.created webhook event
 * This fires when a bill payment is created and contains immediate status
 */
async function handleBillCreatedEvent(
  req: functions.https.Request,
  res: functions.Response
): Promise<void> {
  try {
    console.log('💳 Processing bills.created event');
    console.log('📦 Full request body:', JSON.stringify(req.body, null, 2));
    
    // Import response logger
    const { logUnsupportedWebhookResponse } = await import('../helpers/unsupportedResponseLogger');
    
    // Extract fields from bills.created payload
    // Handle field variations: transaction_id OR trans_id, transaction_status OR status
    const transactionStatus = req.body.transaction_status || req.body.status; // "success" | "failed" | ""
    const ourReference = req.body.ref; // Our transaction ID
    const payscribeTransId = req.body.transaction_id || req.body.trans_id;
    const processed = req.body.processed || [];
    const response = processed.length > 0 ? processed[0].response : '';

    console.log(`📝 Bill created: ref=${ourReference}, trans_id=${payscribeTransId}, status=${transactionStatus}`);

    const db = admin.firestore();

    // Find transaction by our reference
    if (!ourReference) {
      console.error(`❌ No ref field in bills.created webhook`);
      
      // Log unsupported webhook
      await logUnsupportedWebhookResponse({
        webhook_type: 'payscribe_bills_created',
        event_type: 'bills.created',
        reason: 'missing_ref_field',
        payload: req.body,
        headers: {
          'x-payscribe-event': req.headers['x-payscribe-event'],
          'x-payscribe-event-id': req.headers['x-payscribe-event-id'],
          'x-payscribe-signature': req.headers['x-payscribe-signature'],
          'x-payscribe-timestamp': req.headers['x-payscribe-timestamp'],
        },
      });
      
      res.status(400).send('Missing ref field');
      return;
    }

    const transactionDoc = await db.collection('bill_payment_transactions').doc(ourReference).get();

    if (!transactionDoc.exists) {
      console.error(`❌ Transaction not found: ${ourReference}`);
      
      // Log unsupported webhook
      await logUnsupportedWebhookResponse({
        webhook_type: 'payscribe_bills_created',
        event_type: 'bills.created',
        reason: 'transaction_not_found',
        our_reference: ourReference,
        payscribe_transaction_id: payscribeTransId,
        payload: req.body,
        headers: {
          'x-payscribe-event': req.headers['x-payscribe-event'],
          'x-payscribe-event-id': req.headers['x-payscribe-event-id'],
          'x-payscribe-signature': req.headers['x-payscribe-signature'],
          'x-payscribe-timestamp': req.headers['x-payscribe-timestamp'],
        },
      });
      
      res.status(404).send('Transaction not found');
      return;
    }

    const transaction = transactionDoc.data()!;
    const transactionId = transactionDoc.id;

    console.log(`✅ Found transaction: ${transactionId}, current status: ${transaction.status}`);
    console.log(`📋 Transaction category: ${transaction.category}`); // Dynamic category logging

    // Only update if transaction is still PENDING or PROCESSING
    if (transaction.status === TransactionStatus.COMPLETED || transaction.status === TransactionStatus.FAILED) {
      console.log(`⚠️ Transaction already finalized: ${transaction.status}`);
      res.status(200).send('Transaction already finalized');
      return;
    }

    // Normalize transaction status
    const normalizedStatus = (transactionStatus || '').toString().toLowerCase();
    
    let newStatus: TransactionStatus | null = null;
    let shouldRefund = false;
    let shouldNotify = false;

    // Map transaction status
    if (normalizedStatus === 'success' || normalizedStatus === 'successful' || normalizedStatus === 'completed') {
      newStatus = TransactionStatus.COMPLETED;
      shouldNotify = true;
      console.log(`✅ bills.created confirms SUCCESS`);
    } else if (normalizedStatus === 'failed' || normalizedStatus === 'failure' || normalizedStatus === 'error') {
      newStatus = TransactionStatus.FAILED;
      shouldRefund = true;
      shouldNotify = true;
      console.log(`❌ bills.created confirms FAILURE`);
    } else if (normalizedStatus === '' || !transactionStatus) {
      // Empty status - keep as PROCESSING, will be verified by scheduled function
      console.log(`⏳ bills.created has empty status - keeping as PROCESSING`);
      
      // Just update the payscribe_reference for verification later
      await db.collection('bill_payment_transactions').doc(transactionId).update({
        payscribe_reference: payscribeTransId,
        payscribe_message: response || 'Bill payment initiated',
        webhook_received_at: admin.firestore.Timestamp.now(),
      });
      
      res.status(200).send('Transaction pending verification');
      return;
    } else {
      console.log(`⚠️ Unknown status: ${transactionStatus}`);
      res.status(200).send('Status uncertain');
      return;
    }

    // Update transaction
    await db.collection('bill_payment_transactions').doc(transactionId).update({
      status: newStatus,
      payscribe_status: transactionStatus,
      payscribe_reference: payscribeTransId,
      payscribe_message: response || 'Bill payment completed',
      webhook_received_at: admin.firestore.Timestamp.now(),
      requires_review: false,
      completed_at: newStatus === TransactionStatus.COMPLETED 
        ? admin.firestore.Timestamp.now() 
        : null,
    });

    console.log(`✅ Transaction ${transactionId} updated to ${newStatus}`);

    // Handle refund if failed
    if (shouldRefund) {
      console.log(`💸 Refunding failed transaction: ${transactionId}`);
      
      const totalCharged = transaction.total_charged || transaction.amount;
      const userId = transaction.user_id;

      await refundWallet(
        userId,
        totalCharged,
        transactionId,
        `Bill payment failed: ${response || 'Service provider error'}`
      );

      const zealPointsUsed = transaction.zealpoints_used || 0;
      if (zealPointsUsed > 0) {
        await awardPoints(
          db,
          userId,
          zealPointsUsed,
          transaction.category.toLowerCase(),
          transactionId,
          transaction.amount
        );
        await updateDailyStats(db, 'earned', zealPointsUsed);
        console.log(`Refunded ${zealPointsUsed} ZealPoints to user ${userId}`);
      }
    }

    // Send notification
    if (shouldNotify) {
      try {
        const userDoc = await db.collection('users').doc(transaction.user_id).get();
        const fcmToken = userDoc.data()?.fcmToken || userDoc.data()?.fcm_token;

        if (fcmToken) {
          const title = newStatus === TransactionStatus.COMPLETED
            ? `${transaction.category} Completed`
            : `${transaction.category} Failed`;
          
          const body = newStatus === TransactionStatus.COMPLETED
            ? `₦${transaction.amount} ${transaction.category.toLowerCase()} to ${transaction.recipient} confirmed!`
            : `₦${transaction.amount} ${transaction.category.toLowerCase()} to ${transaction.recipient} failed. Refund processed.`;

          await admin.messaging().send({
            token: fcmToken,
            notification: { title, body },
            data: {
              type: 'bill_payment_update',
              status: newStatus,
              transaction_id: transactionId,
            },
          });
          console.log('📱 User notification sent');
        }
      } catch (notifError) {
        console.warn('⚠️ Failed to send notification:', notifError);
      }
    }

    res.status(200).json({
      success: true,
      transaction_id: transactionId,
      status: newStatus,
    });
    return;

  } catch (error: any) {
    console.error('❌ Error handling bills.created event:', error);
    res.status(500).send('Internal server error');
    return;
  }
}

/**
 * Handle bills.status webhook event
 * This fires when a bill payment status changes (success/failed/pending)
 */
async function handleBillStatusEvent(
  req: functions.https.Request,
  res: functions.Response
): Promise<void> {
  try {
    console.log('💳 Processing bills.status event');
    console.log('📦 Full request body:', JSON.stringify(req.body, null, 2));
    
    // Import response logger
    const { logUnsupportedWebhookResponse } = await import('../helpers/unsupportedResponseLogger');
    
    // Extract fields - Handle field variations: transaction_id OR trans_id, transaction_status OR status
    const payscribeTransId = req.body.transaction_id || req.body.trans_id;
    const webhookStatus = req.body.transaction_status || req.body.status;
    const remark = req.body.remark || req.body.reason;
    
    // Note: Payscribe doesn't send "ref" field, we'll need to find transaction by their transaction_id

    console.log(`📝 Bill status update: payscribe_trans_id=${payscribeTransId}, status=${webhookStatus}`);

    const db = admin.firestore();

    // Find transaction by payscribe transaction_id
    const query = await db.collection('bill_payment_transactions')
      .where('payscribe_reference', '==', payscribeTransId)
      .limit(1)
      .get();

    if (query.empty) {
      console.error(`❌ Transaction not found with payscribe_reference=${payscribeTransId}`);
      
      // Log unsupported webhook
      await logUnsupportedWebhookResponse({
        webhook_type: 'payscribe_bills_status',
        event_type: 'bills.status',
        reason: 'transaction_not_found',
        payscribe_transaction_id: payscribeTransId,
        payload: req.body,
        headers: {
          'x-payscribe-event': req.headers['x-payscribe-event'],
          'x-payscribe-event-id': req.headers['x-payscribe-event-id'],
          'x-payscribe-signature': req.headers['x-payscribe-signature'],
          'x-payscribe-timestamp': req.headers['x-payscribe-timestamp'],
        },
      });
      
      res.status(404).send('Transaction not found');
      return;
    }

    const transactionDoc = query.docs[0];

    const transaction = transactionDoc.data()!;
    const transactionId = transactionDoc.id;

    console.log(`✅ Found transaction: ${transactionId}, current status: ${transaction.status}`);
    console.log(`📋 Transaction category: ${transaction.category}`); // Dynamic category logging

    // Only update if transaction is still PENDING or PROCESSING
    if (transaction.status === TransactionStatus.COMPLETED || transaction.status === TransactionStatus.FAILED) {
      console.log(`⚠️ Transaction already finalized: ${transaction.status}`);
      res.status(200).send('Transaction already finalized');
      return;
    }

    // Normalize webhook status
    const normalizedStatus = webhookStatus.toString().toLowerCase();
    
    let newStatus: TransactionStatus;
    let shouldRefund = false;
    let shouldNotify = false;

    // Map webhook status
    if (normalizedStatus === 'success' || normalizedStatus === 'successful' || normalizedStatus === 'completed') {
      newStatus = TransactionStatus.COMPLETED;
      shouldNotify = true;
      console.log(`✅ Webhook confirms SUCCESS`);
    } else if (normalizedStatus === 'failed' || normalizedStatus === 'failure' || normalizedStatus === 'error') {
      newStatus = TransactionStatus.FAILED;
      shouldRefund = true;
      shouldNotify = true;
      console.log(`❌ Webhook confirms FAILURE`);
    } else {
      console.log(`⚠️ Webhook status still uncertain: ${webhookStatus}`);
      res.status(200).send('Status still pending');
      return;
    }

    // Update transaction
    await db.collection('bill_payment_transactions').doc(transactionId).update({
      status: newStatus,
      payscribe_status: webhookStatus,
      payscribe_message: remark || 'Updated via webhook',
      webhook_received_at: admin.firestore.Timestamp.now(),
      requires_review: false,
      completed_at: newStatus === TransactionStatus.COMPLETED 
        ? admin.firestore.Timestamp.now() 
        : null,
    });

    console.log(`✅ Transaction ${transactionId} updated to ${newStatus}`);

    // Handle refund if failed
    if (shouldRefund) {
      console.log(`💸 Refunding failed transaction: ${transactionId}`);
      
      const totalCharged = transaction.total_charged || transaction.amount;
      const userId = transaction.user_id;

      await refundWallet(
        userId,
        totalCharged,
        transactionId,
        `Bill payment failed: ${remark || 'Service provider error'}`
      );

      const zealPointsUsed = transaction.zealpoints_used || 0;
      if (zealPointsUsed > 0) {
        await awardPoints(
          db,
          userId,
          zealPointsUsed,
          transaction.category.toLowerCase(),
          transactionId,
          transaction.amount
        );
        await updateDailyStats(db, 'earned', zealPointsUsed);
        console.log(`Refunded ${zealPointsUsed} ZealPoints to user ${userId}`);
      }
    }

    // Send notification
    if (shouldNotify) {
      try {
        const userDoc = await db.collection('users').doc(transaction.user_id).get();
        const fcmToken = userDoc.data()?.fcmToken || userDoc.data()?.fcm_token;

        if (fcmToken) {
          const title = newStatus === TransactionStatus.COMPLETED
            ? `${transaction.category} Completed`
            : `${transaction.category} Failed`;
          
          const body = newStatus === TransactionStatus.COMPLETED
            ? `₦${transaction.amount} ${transaction.category.toLowerCase()} to ${transaction.recipient} confirmed!`
            : `₦${transaction.amount} ${transaction.category.toLowerCase()} to ${transaction.recipient} failed. Refund processed.`;

          await admin.messaging().send({
            token: fcmToken,
            notification: { title, body },
            data: {
              type: 'bill_payment_update',
              status: newStatus,
              transaction_id: transactionId,
            },
          });
          console.log('📱 User notification sent');
        }
      } catch (notifError) {
        console.warn('⚠️ Failed to send notification:', notifError);
      }
    }

    res.status(200).json({
      success: true,
      transaction_id: transactionId,
      status: newStatus,
    });
    return;

  } catch (error: any) {
    console.error('❌ Error handling bills.status event:', error);
    res.status(500).send('Internal server error');
    return;
  }
}

/**
 * Handle customer.update webhook event
 * This fires when a customer's tier is upgraded and virtual account is created
 */
async function handleCustomerUpdateEvent(
  req: functions.https.Request,
  res: functions.Response
): Promise<void> {
  try {
    console.log('👤 Processing customer.update event');
    
    const { customer_id, email, event_type } = req.body;

    if (!customer_id) {
      console.error('❌ Missing customer_id in webhook payload');
      res.status(400).send({ success: false, message: 'Missing customer_id' });
      return;
    }

    console.log(`📋 Customer ID: ${customer_id}`);
    console.log(`📧 Email: ${email}`);
    console.log(`🎯 Event: ${event_type}`);

    // ========================================================================
    // Find user in Firestore by payscribe_customer_id
    // ========================================================================
    const db = admin.firestore();
    const usersSnapshot = await db
      .collection('users')
      .where('payscribe_customer_id', '==', customer_id)
      .limit(1)
      .get();

    if (usersSnapshot.empty) {
      console.warn(`⚠️ No user found for customer_id: ${customer_id}`);
      res.status(404).send({ success: false, message: 'User not found' });
      return;
    }

    const userId = usersSnapshot.docs[0].id;
    console.log(`✅ Found user: ${userId}`);

    // ========================================================================
    // Fetch latest customer details from Payscribe (includes virtual accounts)
    // ========================================================================
    console.log('🔍 Fetching customer details from Payscribe...');
    const customerDetails = await getCustomerDetails(customer_id);

    console.log(`📦 Customer has ${customerDetails.accounts.length} account(s)`);

    // Extract virtual account details
    if (customerDetails.accounts.length > 0) {
      const virtualAccount = customerDetails.accounts[0]; // Take first account
      
      console.log(`🏦 Virtual Account Found:`);
      console.log(`   Account Number: ${virtualAccount.account}`);
      console.log(`   Bank: ${virtualAccount.bank}`);
      console.log(`   Status: ${virtualAccount.status}`);

      // ========================================================================
      // Save virtual account details to Firestore
      // ========================================================================
      await db.collection('users').doc(userId).update({
        payscribe_virtual_account: virtualAccount.account,
        payscribe_virtual_account_bank: virtualAccount.bank,
        payscribe_virtual_account_name: `${customerDetails.first_name} ${customerDetails.last_name}`,
        payscribe_virtual_account_status: virtualAccount.status,
        payscribe_virtual_account_created_at: admin.firestore.Timestamp.now(),
        updated_at: admin.firestore.Timestamp.now(),
      });

      console.log(`✅ Virtual account saved to Firestore for user: ${userId}`);

      // Send push notification
      try {
        const userDoc = await db.collection('users').doc(userId).get();
        const fcmToken = userDoc.data()?.fcmToken;

        if (fcmToken) {
          await admin.messaging().send({
            token: fcmToken,
            notification: {
              title: '🎉 Virtual Account Ready!',
              body: `Your virtual account ${virtualAccount.account} is now active`,
            },
            data: {
              type: 'virtual_account_created',
              account_number: virtualAccount.account,
              bank: virtualAccount.bank,
            },
          });
          console.log('📱 Push notification sent');
        }
      } catch (notificationError) {
        console.warn('⚠️ Failed to send notification:', notificationError);
      }

      res.status(200).send({
        success: true,
        message: 'Customer update processed',
        data: {
          user_id: userId,
          virtual_account: virtualAccount.account,
          bank: virtualAccount.bank,
        },
      });
      return;
    } else {
      console.log('⚠️ No virtual accounts found for this customer');
      res.status(200).send({
        success: true,
        message: 'Customer update processed (no accounts)',
      });
      return;
    }

  } catch (error: any) {
    console.error('❌ Error handling customer.update event:', error);
    res.status(500).send({
      success: false,
      message: 'Internal server error',
      error: error.message,
    });
    return;
  }
}

export const payscribeVirtualAccountWebhook = functions.https.onRequest(
  async (req, res): Promise<void> => {
    const startTime = Date.now();

    try {
      // ========================================================================
      // STEP 1: Validate HTTP Method
      // ========================================================================
      if (req.method !== 'POST') {
        console.warn(`❌ Invalid method: ${req.method}`);
        res.status(405).send({ success: false, message: 'Only POST requests allowed' });
        return;
      }

      console.log('📨 Received Payscribe webhook');
      console.log(`Body:`, JSON.stringify(req.body, null, 2));
      console.log(`Headers:`, JSON.stringify(req.headers, null, 2));

      // ========================================================================
      // STEP 2: Determine Event Type
      // ========================================================================
      const eventType = req.body.event_type || req.body.event;
      console.log(`📋 Event Type: ${eventType}`);

      // Route to appropriate handler based on event type
      if (eventType === 'customers.update' || eventType === 'customer.tier.upgraded') {
        await handleCustomerUpdateEvent(req, res);
        return;
      }

      // Handle bill payment status updates
      if (eventType === 'bills.status') {
        await handleBillStatusEvent(req, res);
        return;
      }

      // Handle bill payment creation (contains immediate status for bills)
      if (eventType === 'bills.created') {
        await handleBillCreatedEvent(req, res);
        return;
      }

      // Otherwise, handle as virtual account payment webhook
      
      // ========================================================================
      // STEP 3: Verify IP Address (Optional Security Layer)
      // ========================================================================
      const clientIP = req.ip || req.headers['x-forwarded-for'] || 'unknown';
      console.log(`📍 Request IP: ${clientIP}`);

      // Optional: Uncomment to enforce IP whitelist
      // if (!isPayscribeServer(clientIP as string)) {
      //   console.warn(`⚠️ Unauthorized IP: ${clientIP}`);
      //   res.status(403).send({ success: false, message: 'Forbidden' });
      //   return;
      // }

      // ========================================================================
      // STEP 4: Extract Webhook Payload
      // ========================================================================
      const payload: any = req.body;

      // Extract account number from either top-level or customer object
      const accountNumber = payload.account_number || payload.customer?.number;
      const amount = payload.amount;
      const transId = payload.trans_id;

      // Validate required fields
      if (!accountNumber || !amount || !transId) {
        console.error('❌ Missing required fields in webhook payload');
        console.error(`   account_number: ${accountNumber}`);
        console.error(`   amount: ${amount}`);
        console.error(`   trans_id: ${transId}`);
        
        // Save unsupported webhook to Firestore for analysis
        try {
          const db = admin.firestore();
          await db.collection('unsupported_webhook_responses').add({
            webhook_type: 'payscribe_virtual_account',
            event_type: eventType,
            reason: 'missing_required_fields',
            missing_fields: {
              account_number: !accountNumber,
              amount: !amount,
              trans_id: !transId,
            },
            payload: req.body,
            headers: {
              'x-payscribe-event': req.headers['x-payscribe-event'],
              'x-payscribe-event-id': req.headers['x-payscribe-event-id'],
              'x-payscribe-signature': req.headers['x-payscribe-signature'],
              'x-payscribe-timestamp': req.headers['x-payscribe-timestamp'],
            },
            received_at: admin.firestore.FieldValue.serverTimestamp(),
            client_ip: clientIP,
          });
          console.log('📝 Saved unrecognized webhook to unsupported_webhook_responses collection');
        } catch (saveError) {
          console.error('⚠️ Failed to save unsupported webhook:', saveError);
        }
        
        res.status(400).send({ success: false, message: 'Missing required fields' });
        return;
      }

      console.log(`💰 Virtual Account Deposit:`);
      console.log(`   Account: ${accountNumber}`);
      console.log(`   Amount: ₦${amount}`);
      console.log(`   Trans ID: ${transId}`);
      console.log(`   Sender: ${payload.transaction?.sender_name || payload.sender_name} (${payload.transaction?.sender_account || payload.sender_account})`);

      // ========================================================================
      // STEP 4: Verify Webhook Signature using SDK
      // ========================================================================
      try {
        const payscribe = await getPayscribeSDK();
        const signature = req.headers['x-payscribe-signature'] as string;
        
        if (!signature) {
          console.warn('⚠️ Missing X-Payscribe-Signature header - continuing anyway');
        } else {
          // Get raw body for signature verification
          const rawBody = JSON.stringify(req.body);
          
          try {
            const isValid = payscribe.webhooks.verifySignature(rawBody, signature);
            
            if (isValid) {
              console.log('✅ Webhook signature verified via SDK');
            } else {
              console.warn('⚠️ Webhook signature verification failed - continuing anyway');
              console.warn(`   Signature: ${signature}`);
              console.warn(`   Raw body length: ${rawBody.length}`);
            }
          } catch (verifyError: any) {
            console.warn('⚠️ Signature verification threw error:', verifyError.message);
          }
        }
      } catch (sdkError: any) {
        console.warn('⚠️ SDK initialization failed:', sdkError.message);
      }

      console.log('→ Proceeding with payment processing');

      // ========================================================================
      // STEP 5: Find User by Virtual Account Number
      // ========================================================================
      const db = admin.firestore();
      
      // Check in users collection (payscribe_virtual_account field)
      const usersSnapshot = await db
        .collection('users')
        .where('payscribe_virtual_account', '==', accountNumber)
        .limit(1)
        .get();

      if (usersSnapshot.empty) {
        console.error(`❌ No user found for virtual account: ${accountNumber}`);
        res.status(404).send({ success: false, message: 'Account not found' });
        return;
      }

      const userId = usersSnapshot.docs[0].id;
      console.log(`✅ Found user: ${userId}`);

      // ========================================================================
      // STEP 6: Check for Duplicate Transaction
      // ========================================================================
      const existingTransaction = await db
        .collection('wallet_transactions')
        .where('reference', '==', transId)
        .limit(1)
        .get();

      if (!existingTransaction.empty) {
        console.warn(`⚠️ Duplicate transaction detected: ${transId}`);
        res.status(200).send({ 
          success: true, 
          message: 'Transaction already processed' 
        });
        return;
      }

      // ========================================================================
      // STEP 7: Skip Payment Confirmation (Already confirmed by Payscribe)
      // ========================================================================
      console.log('⚠️ Skipping payment confirmation (webhook is confirmation)');
      
      const payscribeFee = payload.fee || 0;
      const transactionHash = payload.transaction_hash || '';

      console.log(`Transaction hash: ${transactionHash}`);

      // ========================================================================
      // STEP 8: Calculate Fees and Net Amount
      // ========================================================================
      const grossAmount = amount;
      
      // Get admin deposit fee configuration
      const adminSettingsDoc = await db
        .collection('admin_settings')
        .doc('main')
        .get();
      
      const adminSettings = adminSettingsDoc.exists ? adminSettingsDoc.data()! : {};
      const depositFeeMode = adminSettings.deposit_fee_mode || 'none';
      const depositFeeValue = adminSettings.deposit_fee_value || 0;
      
      let adminDepositFee = 0;
      if (depositFeeMode === 'percentage') {
        adminDepositFee = (grossAmount * depositFeeValue) / 100;
      } else if (depositFeeMode === 'fixed') {
        adminDepositFee = depositFeeValue;
      }
      
      // Payscribe fee (extracted from confirmation if available)
      
      
      // Net amount to credit = gross - admin fee
      const netAmount = grossAmount - adminDepositFee;
      
      console.log(`💰 Fee Breakdown:`);
      console.log(`   Gross Amount: ₦${grossAmount}`);
      console.log(`   Payscribe Fee: ₦${payscribeFee}`);
      console.log(`   Admin Deposit Fee (${depositFeeMode}): ₦${adminDepositFee.toFixed(2)}`);
      console.log(`   Net Amount to Credit: ₦${netAmount.toFixed(2)}`);
      
      if (netAmount <= 0) {
        console.error('❌ Net amount is zero or negative after fees');
        res.status(400).send({ 
          success: false, 
          message: 'Fees exceed deposit amount' 
        });
        return;
      }

      // ========================================================================
      // STEP 9: Credit User Wallet
      // ========================================================================
      console.log(`💰 Crediting wallet: userId=${userId}, amount=₦${netAmount.toFixed(2)}`);

      const senderName = payload.transaction?.sender_name || payload.sender_name || 'Unknown';
      const senderAccount = payload.transaction?.sender_account || payload.sender_account || '';
      const bankName = payload.transaction?.bank_name || payload.bank_name || '';
      const bankCode = payload.transaction?.bank_code || payload.bank_code || '';
      const sessionId = payload.transaction?.session_id || payload.session_id || '';

      const creditResult = await creditWalletFromCheckout(
        userId,
        netAmount,
        transId,
        'virtual_account_transfer',
        {
          session_id: sessionId,
          sender_account: senderAccount,
          sender_name: senderName,
          bank_name: bankName,
          bank_code: bankCode,
          verified_at: new Date().toISOString(),
          gross_amount: grossAmount,
          payscribe_fee: payscribeFee,
          admin_deposit_fee: adminDepositFee,
          transaction_hash: transactionHash,
        }
      );

      if (!creditResult.success) {
        console.error('❌ Failed to credit wallet');
        res.status(500).send({ 
          success: false, 
          message: 'Failed to credit wallet' 
        });
        return;
      }

      console.log(`✅ Wallet credited successfully. New balance: ₦${creditResult.new_balance}`);

      // ========================================================================
      // STEP 10: Send Push Notifications (User + Admins)
      // ========================================================================
      try {
        const userDoc = await db.collection('users').doc(userId).get();
        const userData = userDoc.data();
        const fcmToken = userData?.fcmToken;
        
        // Get user display name - prefer firstName + lastName, then phone, then email without domain
        let userName = `${userData?.firstName || ''} ${userData?.lastName || ''}`.trim();
        if (!userName) {
          // Try phone number
          userName = userData?.phone_number || userData?.phoneNumber || '';
          
          // If still no name and we have email, extract just the username part (remove @domain)
          if (!userName && userData?.email) {
            userName = userData.email.split('@')[0];
          }
          
          // Final fallback
          if (!userName) {
            userName = 'User';
          }
        }

        // Send notification to user
        if (fcmToken) {
          await admin.messaging().send({
            token: fcmToken,
            notification: {
              title: '💰 Wallet Funded',
              body: `Your wallet has been credited with ₦${netAmount.toLocaleString()}`,
            },
            data: {
              type: 'virtual_account_deposit',
              amount: netAmount.toString(),
              trans_id: transId,
              new_balance: creditResult.new_balance.toString(),
              transaction_id: creditResult.transaction_id,
            },
          });
          console.log('📱 User push notification sent');
        }

        // Send notification to admins (if enabled)
        try {
          const { notifyAdmins } = await import('../helpers/adminNotificationHelper');
          
          await notifyAdmins(
            'wallet_deposit_notifications_enabled',
            '💰 Wallet Deposit Received',
            `${userName} deposited ₦${netAmount.toLocaleString()} to their wallet`,
            {
              user_id: userId,
              user_name: userName,
              user_email: userData?.email || '',
              amount: netAmount.toString(),
              gross_amount: grossAmount.toString(),
              fees: adminDepositFee.toString(),
              transaction_id: creditResult.transaction_id,
              trans_id: transId,
              timestamp: new Date().toISOString(),
            }
          );

          console.log('✅ Admin notifications sent');
        } catch (adminNotifError) {
          console.warn('⚠️ Failed to send admin notifications:', adminNotifError);
        }
      } catch (notificationError) {
        console.warn('⚠️ Failed to send notifications:', notificationError);
        // Don't fail the webhook if notification fails
      }

      // ========================================================================
      // STEP 11: Store Webhook Event for Audit
      // ========================================================================
      try {
        await db.collection('webhook_events').add({
          event_type: 'accounts.payment.status',
          event_id: payload.event_id || transId,
          trans_id: transId,
          user_id: userId,
          account_number: accountNumber,
          amount: grossAmount,
          net_amount: netAmount,
          fees: {
            payscribe: payscribeFee,
            admin: adminDepositFee,
          },
          sender: {
            name: senderName,
            account: senderAccount,
            bank: bankName,
          },
          transaction_id: creditResult.transaction_id,
          new_balance: creditResult.new_balance,
          status: 'processed',
          payload: payload,
          headers: {
            signature: req.headers['x-payscribe-signature'],
            event_id: req.headers['x-payscribe-event-id'],
            timestamp: req.headers['x-payscribe-timestamp'],
          },
          processed_at: admin.firestore.FieldValue.serverTimestamp(),
          created_at: admin.firestore.FieldValue.serverTimestamp(),
        });

        console.log('📝 Webhook event stored for audit');
      } catch (storageError) {
        console.warn('⚠️ Failed to store webhook event:', storageError);
        // Don't fail the webhook if storage fails
      }

      // ========================================================================
      // STEP 12: Log Activity
      // ========================================================================
      const duration = Date.now() - startTime;
      
      await logAPIActivity({
        user_id: userId,
        operation: 'virtual_account_deposit',
        category: 'checkout_payment',
        status: 'success',
        metadata: {
          trans_id: transId,
          gross_amount: grossAmount,
          net_amount: netAmount,
          payscribe_fee: payscribeFee,
          admin_deposit_fee: adminDepositFee,
          sender_account: senderAccount,
          sender_name: senderName,
          new_balance: creditResult.new_balance,
          transaction_id: creditResult.transaction_id,
          duration_ms: duration,
          function_name: 'payscribeVirtualAccountWebhook',
        },
      });

      console.log(`✅ Virtual account webhook processed successfully in ${duration}ms`);

      // ========================================================================
      // STEP 13: Return Success Response
      // ========================================================================
      res.status(200).send({
        success: true,
        message: 'Deposit processed successfully',
        data: {
          user_id: userId,
          gross_amount: grossAmount,
          net_amount: netAmount,
          fees: {
            payscribe: payscribeFee,
            admin: adminDepositFee,
            total: payscribeFee + adminDepositFee,
          },
          new_balance: creditResult.new_balance,
          transaction_id: creditResult.transaction_id,
        },
      });
      return;

    } catch (error: any) {
      console.error('❌ Error processing virtual account webhook:', error);

      const duration = Date.now() - startTime;

      // Save unsupported/failed webhook to Firestore for debugging
      try {
        const db = admin.firestore();
        await db.collection('unsupported_webhook_responses').add({
          webhook_type: 'payscribe_virtual_account',
          event_type: req.body.event_type || req.body.event || 'unknown',
          reason: 'processing_error',
          error_message: error.message,
          error_stack: error.stack,
          payload: req.body,
          headers: {
            'x-payscribe-event': req.headers['x-payscribe-event'],
            'x-payscribe-event-id': req.headers['x-payscribe-event-id'],
            'x-payscribe-signature': req.headers['x-payscribe-signature'],
            'x-payscribe-timestamp': req.headers['x-payscribe-timestamp'],
          },
          received_at: admin.firestore.FieldValue.serverTimestamp(),
          client_ip: req.ip || req.headers['x-forwarded-for'] || 'unknown',
        });
        console.log('📝 Saved failed webhook to unsupported_webhook_responses collection');
      } catch (saveError) {
        console.error('⚠️ Failed to save unsupported webhook:', saveError);
      }

      // Log error
      await logAPIActivity({
        user_id: 'unknown',
        operation: 'virtual_account_webhook_error',
        category: 'checkout_payment',
        status: 'error',
        metadata: {
          duration_ms: duration,
          function_name: 'payscribeVirtualAccountWebhook',
        },
        error: {
          message: error.message,
          stack: error.stack,
        },
      });

      res.status(500).send({
        success: false,
        message: 'Internal server error',
      });
      return;
    }
  }
);
