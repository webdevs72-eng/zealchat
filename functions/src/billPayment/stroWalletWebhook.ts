/**
 * StroWallet Webhook Handler
 * 
 * HTTP function that processes webhook notifications from StroWallet
 * Handles deposit notifications and credits user wallets
 */

import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import {
  verifyWebhook,
  extractDepositAmount,
  extractFeeAmount,
  sanitizeWebhookPayload,
  createWebhookSuccessResponse,
  createWebhookErrorResponse,
} from '../helpers/webhookVerification';
import {
  creditWallet,
  isWebhookProcessed,
  getVirtualAccountByNumber,
  updateVirtualAccountStats,
  createRTDBDepositNotification,
} from '../helpers/databaseHelpers';
import { StroWalletWebhookPayload } from '../types/stroWallet.types';

// ============================================================================
// STROWALLET WEBHOOK HANDLER
// ============================================================================

/**
 * Handle incoming webhooks from StroWallet
 * Processes deposit notifications and credits user wallets
 */
export const stroWalletWebhook = functions.https.onRequest(
  async (req, res): Promise<void> => {
    const startTime = Date.now();

    try {
      // ========================================================================
      // STEP 1: Validate HTTP Method
      // ========================================================================
      if (req.method !== 'POST') {
        console.warn(`Invalid HTTP method: ${req.method}`);
        const response = createWebhookErrorResponse('Only POST requests are allowed', 405);
        res.status(response.statusCode).send(response.body);
        return;
      }

      console.log('Received webhook from StroWallet');

      // ========================================================================
      // STEP 2: Extract Request Data
      // ========================================================================
      const rawBody = JSON.stringify(req.body);
      const payload = req.body;
      const signatureHeader = req.headers['strowallet-signature'] || req.headers['x-signature'];
      const signature = Array.isArray(signatureHeader) ? signatureHeader[0] : signatureHeader;
      const requestIPHeader = req.ip || req.headers['x-forwarded-for'];
      const requestIP = Array.isArray(requestIPHeader) ? requestIPHeader[0] : requestIPHeader;

      console.log('Webhook payload received:', sanitizeWebhookPayload(payload));

      // ========================================================================
      // STEP 3: Verify Webhook
      // ========================================================================
      const verificationResult = await verifyWebhook(
        rawBody,
        payload,
        signature,
        requestIP
      );

      if (!verificationResult.isValid) {
        console.error('Webhook verification failed:', verificationResult.error);
        const response = createWebhookErrorResponse(verificationResult.error!, 400);
        res.status(response.statusCode).send(response.body);
        return;
      }

      const webhookPayload = verificationResult.payload as StroWalletWebhookPayload;

      // ========================================================================
      // STEP 4: Check for Duplicate Webhook
      // ========================================================================
      const sessionId = webhookPayload.sessionId;
      const isDuplicate = await isWebhookProcessed(sessionId);

      if (isDuplicate) {
        console.warn(`Duplicate webhook detected: sessionId=${sessionId}`);
        // Return success to acknowledge receipt (idempotency)
        const response = createWebhookSuccessResponse();
        res.status(response.statusCode).send(response.body);
        return;
      }

      // ========================================================================
      // STEP 5: Find Virtual Account
      // ========================================================================
      const accountNumber = webhookPayload.accountNumber;
      const virtualAccount = await getVirtualAccountByNumber(accountNumber);

      if (!virtualAccount) {
        console.error(`Virtual account not found: ${accountNumber}`);
        const response = createWebhookErrorResponse('Virtual account not found', 404);
        res.status(response.statusCode).send(response.body);
        return;
      }

      const userId = virtualAccount.user_id;
      console.log(`Found virtual account for user: ${userId}`);

      // ========================================================================
      // STEP 6: Extract Deposit Details
      // ========================================================================
      const depositAmount = extractDepositAmount(webhookPayload);
      const feeAmount = extractFeeAmount(webhookPayload);
      const transactionAmount = webhookPayload.transactionAmount;

      console.log('Deposit details:', {
        userId,
        transactionAmount,
        feeAmount,
        depositAmount,
        sessionId,
      });

      // Validate amount
      if (depositAmount <= 0) {
        console.error('Invalid deposit amount:', depositAmount);
        const response = createWebhookErrorResponse('Invalid deposit amount', 400);
        res.status(response.statusCode).send(response.body);
        return;
      }

      // ========================================================================
      // STEP 6.5: Get Admin Deposit Fee Configuration
      // ========================================================================
      const adminSettingsDoc = await admin
        .firestore()
        .collection('admin_settings')
        .doc('default')
        .get();
      
      const adminSettings = adminSettingsDoc.exists ? adminSettingsDoc.data()! : {};
      const depositFeeMode = adminSettings.deposit_fee_mode || 'none'; // 'percentage', 'fixed', or 'none'
      const depositFeeValue = adminSettings.deposit_fee_value || 0;
      
      let adminDepositFee = 0;
      if (depositFeeMode === 'percentage') {
        adminDepositFee = (depositAmount * depositFeeValue) / 100;
      } else if (depositFeeMode === 'fixed') {
        adminDepositFee = depositFeeValue;
      }
      
      // Round to 2 decimal places
      adminDepositFee = Math.round(adminDepositFee * 100) / 100;
      
      // Net amount to credit = settled amount - admin fee
      const netAmount = depositAmount - adminDepositFee;
      
      console.log(`💰 Fee Breakdown:`);
      console.log(`   Transaction Amount: ₦${transactionAmount}`);
      console.log(`   StroWallet Fee: ₦${feeAmount}`);
      console.log(`   Settled Amount: ₦${depositAmount}`);
      console.log(`   Admin Deposit Fee (${depositFeeMode}): ₦${adminDepositFee.toFixed(2)}`);
      console.log(`   Net Amount to Credit: ₦${netAmount.toFixed(2)}`);
      
      // Validate net amount
      if (netAmount <= 0) {
        console.error('Invalid net amount after fees:', netAmount);
        const response = createWebhookErrorResponse('Deposit amount too low after fees', 400);
        res.status(response.statusCode).send(response.body);
        return;
      }

      // ========================================================================
      // STEP 7: Credit User Wallet
      // ========================================================================
      console.log(`Crediting wallet: userId=${userId}, amount=₦${netAmount}`);

      const creditResult = await creditWallet({
        user_id: userId,
        amount: netAmount,
        reference: sessionId,
        description: `Deposit via ${webhookPayload.sourceBankName} - ₦${transactionAmount} (StroWallet fee: ₦${feeAmount}, Admin fee: ₦${adminDepositFee.toFixed(2)})`,
        source: 'virtual_account',
        metadata: {
          session_id: sessionId,
          account_number: accountNumber,
          source_account: webhookPayload.sourceAccountNumber,
          source_account_name: webhookPayload.sourceAccountName,
          source_bank: webhookPayload.sourceBankName,
          transaction_amount: transactionAmount,
          strowallet_fee: feeAmount,
          admin_deposit_fee: adminDepositFee,
          settled_amount: depositAmount,
          net_amount: netAmount,
          transaction_ref: webhookPayload.initiationTranRef,
          settlement_id: webhookPayload.settlementId,
          channel_id: webhookPayload.channelId,
          tran_date_time: webhookPayload.tranDateTime,
        },
      });

      if (!creditResult.success) {
        console.error('Failed to credit wallet:', creditResult.error);
        const response = createWebhookErrorResponse(creditResult.error || 'Failed to credit wallet', 500);
        res.status(response.statusCode).send(response.body);
        return;
      }

      console.log(`Wallet credited successfully: newBalance=₦${creditResult.new_balance}`);

      // ========================================================================
      // STEP 8: Update Virtual Account Stats
      // ========================================================================
      await updateVirtualAccountStats(accountNumber, netAmount);

      // ========================================================================
      // STEP 9: Create RTDB Deposit Notification
      // ========================================================================
      await createRTDBDepositNotification(
        userId,
        sessionId,
        netAmount,
        accountNumber,
        webhookPayload.sourceAccountNumber,
        webhookPayload.sourceBankName
      );

      // ========================================================================
      // STEP 10: Send FCM Push Notification
      // ========================================================================
      try {
        const fcmMessage = {
          notification: {
            title: '💰 Wallet Funded',
            body: `₦${netAmount.toLocaleString()} credited to your wallet`,
          },
          data: {
            type: 'wallet_deposit',
            amount: netAmount.toString(),
            session_id: sessionId,
            new_balance: creditResult.new_balance?.toString() || '0',
            transaction_id: creditResult.transaction_id || '',
            admin_fee: adminDepositFee.toString(),
          },
          topic: `user_${userId}`,
        };

        await admin.messaging().send(fcmMessage);
        console.log('FCM notification sent successfully');
      } catch (fcmError) {
        // Don't fail the webhook if FCM fails
        console.error('Failed to send FCM notification:', fcmError);
      }

      // ========================================================================
      // STEP 11: Log Activity
      // ========================================================================
      const duration = Date.now() - startTime;
      console.log(`Webhook processed successfully in ${duration}ms`);

      await admin.firestore().collection('admin_activity_logs').add({
        admin_id: 'system',
        admin_email: 'system@zealchat.app',
        action: 'webhook_deposit_processed',
        details: {
          user_id: userId,
          session_id: sessionId,
          transaction_amount: transactionAmount,
          strowallet_fee: feeAmount,
          admin_deposit_fee: adminDepositFee,
          net_amount: netAmount,
          new_balance: creditResult.new_balance,
          source_bank: webhookPayload.sourceBankName,
          duration_ms: duration,
        },
        timestamp: admin.firestore.Timestamp.now(),
      }).catch(() => {
        // Silently fail if logging fails
      });

      // ========================================================================
      // STEP 12: Return Success Response
      // ========================================================================
      const response = createWebhookSuccessResponse();
      res.status(response.statusCode).send(response.body);
      return;

    } catch (error: any) {
      console.error('Error processing webhook:', error);

      const duration = Date.now() - startTime;

      // Log error
      await admin.firestore().collection('admin_activity_logs').add({
        admin_id: 'system',
        admin_email: 'system@zealchat.app',
        action: 'webhook_error',
        details: {
          error: error.message,
          stack: error.stack,
          duration_ms: duration,
        },
        timestamp: admin.firestore.Timestamp.now(),
      }).catch(() => {
        // Silently fail if logging fails
      });

      const response = createWebhookErrorResponse('Internal server error', 500);
      res.status(response.statusCode).send(response.body);
      return;
    }
  }
);

// ============================================================================
// EXPORTS
// ============================================================================

export default stroWalletWebhook;
