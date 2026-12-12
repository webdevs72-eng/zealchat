/**
 * StroWallet Checkout Webhook Handler
 * 
 * HTTP function that processes webhook notifications from StroWallet
 * when users complete checkout payments
 */

import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import {
  getCheckoutTransactionByReference,
  updateCheckoutTransactionStatus,
  isCheckoutTransactionProcessed,
  creditWalletFromCheckout,
} from '../helpers/checkoutHelpers';
import { logAPIActivity } from '../helpers/apiLogger';

export const strowalletCheckoutWebhook = functions.https.onRequest(
  async (req, res): Promise<void> => {
    const startTime = Date.now();

    try {
      // ========================================================================
      // STEP 1: Validate HTTP Method & Extract Parameters
      // ========================================================================
      // StroWallet callback can be GET with query params or POST
      console.log('📨 Received checkout callback from StroWallet');
      console.log(`Method: ${req.method}`);
      console.log(`Query params:`, req.query);
      console.log(`Body:`, req.body);
      console.log(`Headers:`, req.headers);

      // Extract reference and status from query params or body
      let reference: string;
      let status: string;

      if (req.method === 'GET') {
        // GET: ?reference=XXX&status=paid
        reference = req.query.reference as string;
        status = req.query.status as string;
      } else if (req.method === 'POST') {
        // POST: Could be JSON body or form data
        reference = (req.body.reference || req.query.reference) as string;
        status = (req.body.status || req.query.status) as string;
      } else {
        console.warn(`Invalid HTTP method: ${req.method}`);
        res.status(405).send({ success: false, message: 'Only GET/POST requests allowed' });
        return;
      }
      
      console.log(`📋 Extracted - Reference: ${reference}, Status: ${status}`);

      // Validate required fields
      if (!reference || !status) {
        console.error('❌ Missing required fields in callback');
        res.status(400).send({ success: false, message: 'Missing required fields' });
        return;
      }

      // ========================================================================
      // STEP 3: Verify Payment Status with StroWallet API
      // ========================================================================
      console.log('🔍 Verifying payment status with StroWallet API...');
      
      const db = admin.firestore();
      const adminSettingsDoc = await db.collection('admin_settings').doc('default').get();
      
      if (!adminSettingsDoc.exists) {
        throw new Error('StroWallet configuration not found');
      }

      const publicKey = adminSettingsDoc.data()!.strowallet_public_key;
      
      // Call StroWallet status API to verify
      const axios = await import('axios');
      const statusResponse = await axios.default.get(
        `https://strowallet.com/api/checkout/status/?public_key=${publicKey}&reference=${reference}`
      );

      console.log('✅ StroWallet status response:', JSON.stringify(statusResponse.data, null, 2));

      if (!statusResponse.data.status) {
        console.error('❌ Failed to verify payment status');
        res.status(400).send({ success: false, message: 'Failed to verify payment' });
        return;
      }

      const paymentData = statusResponse.data.data;
      const paymentStatus = paymentData.payment_status; // 'paid', 'pending', 'failed'
      const amount = parseFloat(paymentData.amount);

      // ========================================================================
      // STEP 4: Check Payment Status
      // ========================================================================
      // Only process successful payments
      if (paymentStatus !== 'paid') {
        console.warn(`⚠️ Non-successful payment status: ${paymentStatus}`);
        
        // Update transaction as failed
        try {
          await updateCheckoutTransactionStatus(reference, 'failed');
        } catch (error) {
          console.error('Error updating failed transaction:', error);
        }
        
        res.status(200).send({ 
          success: true, 
          message: `Payment status: ${paymentStatus}` 
        });
        return;
      }

      // ========================================================================
      // STEP 5: Check for Duplicate Processing
      // ========================================================================
      // ========================================================================
      // STEP 5: Check for Duplicate Processing
      // ========================================================================
      const alreadyProcessed = await isCheckoutTransactionProcessed(reference);

      if (alreadyProcessed) {
        console.warn(`⚠️ Duplicate callback detected: ${reference}`);
        res.status(200).send({ 
          success: true, 
          message: 'Transaction already processed' 
        });
        return;
      }

      // ========================================================================
      // STEP 6: Get Checkout Transaction
      // ========================================================================
      // ========================================================================
      // STEP 6: Get Checkout Transaction
      // ========================================================================
      // Try to find by StroWallet's reference first
      let checkoutTransaction = await getCheckoutTransactionByReference(reference);

      // If not found, try searching by strowallet_reference field
      if (!checkoutTransaction) {
        console.log(`🔍 Not found by reference, searching by strowallet_reference field...`);
        const db = admin.firestore();
        const snapshot = await db
          .collection('checkout_transactions')
          .where('strowallet_reference', '==', reference)
          .limit(1)
          .get();

        if (!snapshot.empty) {
          const doc = snapshot.docs[0];
          checkoutTransaction = {
            id: doc.id,
            ...doc.data(),
          } as any;
          console.log(`✅ Found transaction by strowallet_reference: ${doc.id}`);
        }
      }

      if (!checkoutTransaction) {
        console.error(`❌ Checkout transaction not found: ${reference}`);
        console.error(`Searched both 'reference' and 'strowallet_reference' fields`);
        res.status(404).send({ 
          success: false, 
          message: 'Transaction not found' 
        });
        return;
      }

      const userId = checkoutTransaction.user_id;
      console.log(`✅ Found checkout transaction for user: ${userId}`);

      // ========================================================================
      // STEP 7: Validate Amount
      // ========================================================================
      // ========================================================================
      // STEP 7: Validate Amount
      // ========================================================================
      if (amount !== checkoutTransaction.amount) {
        console.error(
          `❌ Amount mismatch. Expected: ${checkoutTransaction.amount}, Got: ${amount}`
        );
        res.status(400).send({ 
          success: false, 
          message: 'Amount mismatch' 
        });
        return;
      }

      // ========================================================================
      // STEP 8: Calculate Fees and Net Amount
      // ========================================================================
      // StroWallet charges a fee (amount - verified amount)
      const strowalletFee = Math.max(0, checkoutTransaction.amount - amount);
      
      // Get admin deposit fee configuration
      const adminSettings = adminSettingsDoc.data()!;
      const depositFeeMode = adminSettings.deposit_fee_mode || 'none'; // 'percentage', 'fixed', or 'none'
      const depositFeeValue = adminSettings.deposit_fee_value || 0;
      
      let adminDepositFee = 0;
      if (depositFeeMode === 'percentage') {
        adminDepositFee = (amount * depositFeeValue) / 100;
      } else if (depositFeeMode === 'fixed') {
        adminDepositFee = depositFeeValue;
      }
      
      // Round to 2 decimal places
      adminDepositFee = Math.round(adminDepositFee * 100) / 100;
      
      // Net amount to credit = verified amount - admin fee
      const netAmount = amount - adminDepositFee;
      
      console.log(`💰 Fee Breakdown:`);
      console.log(`   Original Amount: ₦${checkoutTransaction.amount}`);
      console.log(`   StroWallet Fee: ₦${strowalletFee.toFixed(2)}`);
      console.log(`   Verified Amount: ₦${amount}`);
      console.log(`   Admin Deposit Fee (${depositFeeMode}): ₦${adminDepositFee.toFixed(2)}`);
      console.log(`   Net Amount to Credit: ₦${netAmount.toFixed(2)}`);
      
      if (netAmount <= 0) {
        console.error('❌ Net amount is zero or negative after fees');
        res.status(400).send({ 
          success: false, 
          message: 'Fees exceed payment amount' 
        });
        return;
      }

      // ========================================================================
      // STEP 9: Credit User Wallet
      // ========================================================================
      console.log(`💰 Crediting wallet: userId=${userId}, amount=₦${netAmount.toFixed(2)}`);

      const creditResult = await creditWalletFromCheckout(
        userId,
        netAmount,
        reference,
        paymentData.currency || 'checkout',
        {
          payment_status: paymentStatus,
          currency: paymentData.currency,
          verified_at: new Date().toISOString(),
          original_amount: checkoutTransaction.amount,
          strowallet_fee: strowalletFee,
          admin_deposit_fee: adminDepositFee,
          gross_amount: amount,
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
      // STEP 10: Update Transaction Status
      // ========================================================================
      await updateCheckoutTransactionStatus(
        reference, 
        'success', 
        paymentData.currency,
        {
          strowallet_fee: strowalletFee,
          admin_deposit_fee: adminDepositFee,
          gross_amount: amount,
          net_amount: netAmount,
        }
      );

      // ========================================================================
      // STEP 11: Send Push Notification
      // ========================================================================
      try {
        const userDoc = await admin.firestore().collection('users').doc(userId).get();
        const fcmToken = userDoc.data()?.fcmToken;

        if (fcmToken) {
          await admin.messaging().send({
            token: fcmToken,
            notification: {
              title: '💰 Payment Successful',
              body: `Your wallet has been credited with ₦${netAmount.toLocaleString()}`,
            },
            data: {
              type: 'checkout_success',
              amount: netAmount.toString(),
              reference: reference,
              new_balance: creditResult.new_balance.toString(),
              transaction_id: creditResult.transaction_id,
            },
          });
          console.log('📱 Push notification sent');
        }
      } catch (notificationError) {
        console.warn('⚠️ Failed to send notification:', notificationError);
        // Don't fail the callback if notification fails
      }

      // ========================================================================
      // STEP 12: Log Activity
      // ========================================================================
      const duration = Date.now() - startTime;
      
      await logAPIActivity({
        user_id: userId,
        operation: 'checkout_callback_processed',
        category: 'checkout_payment',
        status: 'success',
        metadata: {
          reference,
          original_amount: checkoutTransaction.amount,
          gross_amount: amount,
          net_amount: netAmount,
          strowallet_fee: strowalletFee,
          admin_deposit_fee: adminDepositFee,
          payment_status: paymentStatus,
          new_balance: creditResult.new_balance,
          transaction_id: creditResult.transaction_id,
          duration_ms: duration,
          function_name: 'strowalletCheckoutWebhook',
        },
      });

      console.log(`✅ Checkout callback processed successfully in ${duration}ms`);

      // Log to admin activity logs
      await admin.firestore().collection('admin_activity_logs').add({
        admin_id: 'system',
        admin_email: 'system@zealchat.app',
        action: 'checkout_payment_processed',
        details: {
          user_id: userId,
          reference,
          original_amount: checkoutTransaction.amount,
          gross_amount: amount,
          net_amount: netAmount,
          strowallet_fee: strowalletFee,
          admin_deposit_fee: adminDepositFee,
          payment_status: paymentStatus,
          new_balance: creditResult.new_balance,
          duration_ms: duration,
        },
        timestamp: admin.firestore.Timestamp.now(),
      }).catch(() => {
        // Silently fail if logging fails
      });

      // ========================================================================
      // STEP 13: Return Success Response
      // ========================================================================
      res.status(200).send({
        success: true,
        message: 'Payment processed successfully',
        data: {
          user_id: userId,
          original_amount: checkoutTransaction.amount,
          gross_amount: amount,
          net_amount: netAmount,
          fees: {
            strowallet: strowalletFee,
            admin: adminDepositFee,
            total: strowalletFee + adminDepositFee,
          },
          new_balance: creditResult.new_balance,
          transaction_id: creditResult.transaction_id,
        },
      });
      return;

    } catch (error: any) {
      console.error('❌ Error processing checkout callback:', error);

      const duration = Date.now() - startTime;

      // Log error
      await logAPIActivity({
        user_id: 'unknown',
        operation: 'checkout_callback_error',
        category: 'checkout_payment',
        status: 'error',
        metadata: {
          duration_ms: duration,
          function_name: 'strowalletCheckoutWebhook',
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
