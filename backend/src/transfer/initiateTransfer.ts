/**
 * Initiate Bank Transfer
 * 
 * Processes a bank transfer/withdrawal from user wallet to a Nigerian bank account
 */

import * as admin from 'firebase-admin';
import axios from 'axios';
import { getPayscribeConfig } from '../config/payscribe.config';
import { logAPIActivity } from '../helpers/apiLogger';
import { notifyAdmins } from '../helpers/adminNotificationHelper';
import { CallableContext, HttpsError } from '../types/callable.types';

interface InitiateTransferRequest {
  amount: number;
  accountNumber: string;
  accountName: string;
  bankCode: string;
  bankName: string;
  narration?: string;
  pin: string;
  saveBeneficiary?: boolean;
  beneficiaryNickname?: string;
}

/**
 * Initiate a bank transfer from user's wallet
 */
export const initiateTransfer = async (
  data: InitiateTransferRequest,
  context: CallableContext
) => {
  const startTime = Date.now();
  const db = admin.firestore();

  try {
    // Check authentication
    if (!context.auth) {
      throw new HttpsError(
        'unauthenticated',
        'User must be authenticated'
      );
    }

    const userId = context.auth.uid;
    const {
      amount,
      accountNumber,
      accountName,
      bankCode,
      bankName,
      narration,
      pin,
      saveBeneficiary,
      beneficiaryNickname,
    } = data;

    // Validate inputs
    if (!amount || amount <= 0) {
      throw new HttpsError(
        'invalid-argument',
        'Invalid transfer amount'
      );
    }

    if (!accountNumber || !bankCode || !accountName) {
      throw new HttpsError(
        'invalid-argument',
        'Account details are required'
      );
    }

    if (!pin || pin.length !== 4) {
      throw new HttpsError(
        'invalid-argument',
        'Valid 4-digit PIN is required'
      );
    }

    console.log('💸 [TRANSFER] Initiating transfer...');
    console.log(`   User: ${userId}`);
    console.log(`   Amount: ₦${amount}`);
    console.log(`   Account: ${accountNumber} (${bankName})`);
    console.log(`   Recipient: ${accountName}`);

    // Get user document
    const userDoc = await db.collection('users').doc(userId).get();
    
    if (!userDoc.exists) {
      throw new HttpsError(
        'not-found',
        'User not found'
      );
    }

    const userData = userDoc.data()!;

    // Verify PIN
    const pinHash = userData.pin_hash;
    
    if (!pinHash) {
      throw new HttpsError(
        'failed-precondition',
        'Please set up your transaction PIN first'
      );
    }

    // Import PIN helper to verify hash
    const { verifyPIN } = await import('../helpers/pinHelper');
    const isPinValid = await verifyPIN(pin, pinHash);

    if (!isPinValid) {
      console.log('⚠️ [TRANSFER] Invalid PIN attempt');
      
      // Increment failed attempts
      const failedAttempts = (userData.pin_failed_attempts || 0) + 1;
      await db.collection('users').doc(userId).update({
        pin_failed_attempts: failedAttempts,
      });
      
      throw new HttpsError(
        'permission-denied',
        'Invalid PIN'
      );
    }

    // Reset failed attempts on successful PIN entry
    if (userData.pin_failed_attempts && userData.pin_failed_attempts > 0) {
      await db.collection('users').doc(userId).update({
        pin_failed_attempts: 0,
      });
    }

    // Get wallet balance
    const walletDoc = await db.collection('wallet_balances').doc(userId).get();
    
    if (!walletDoc.exists) {
      throw new HttpsError(
        'not-found',
        'Wallet not found'
      );
    }

    const currentBalance = walletDoc.data()!.balance || 0;

    // Get admin settings for withdrawal fees
    const adminSettingsDoc = await db.collection('admin_settings').doc('main').get();
    const adminSettings = adminSettingsDoc.exists ? adminSettingsDoc.data()! : {};
    
    const withdrawalFeeMode = adminSettings.withdrawal_fee_mode || 'none';
    const withdrawalFeeValue = adminSettings.withdrawal_fee_value || 0;
    const minWithdrawalAmount = adminSettings.min_withdrawal_amount || 100;

    // Check minimum withdrawal
    if (amount < minWithdrawalAmount) {
      throw new HttpsError(
        'invalid-argument',
        `Minimum withdrawal amount is ₦${minWithdrawalAmount}`
      );
    }

    // Calculate fees
    let adminFee = 0;
    if (withdrawalFeeMode === 'percentage') {
      adminFee = (amount * withdrawalFeeValue) / 100;
    } else if (withdrawalFeeMode === 'fixed') {
      adminFee = withdrawalFeeValue;
    }

    // Payscribe charges approximately ₦50 + 0.5% for transfers
    const payscribeFee = 50 + (amount * 0.005);
    
    const totalDeduction = amount + adminFee + payscribeFee;

    console.log(`💰 Fee Breakdown:`);
    console.log(`   Transfer Amount: ₦${amount}`);
    console.log(`   Admin Fee (${withdrawalFeeMode}): ₦${adminFee.toFixed(2)}`);
    console.log(`   Payscribe Fee: ₦${payscribeFee.toFixed(2)}`);
    console.log(`   Total Deduction: ₦${totalDeduction.toFixed(2)}`);

    // Check sufficient balance
    if (currentBalance < totalDeduction) {
      throw new HttpsError(
        'failed-precondition',
        `Insufficient balance. Required: ₦${totalDeduction.toFixed(2)}, Available: ₦${currentBalance.toFixed(2)}`
      );
    }

    // Generate unique reference
    const reference = `TRF_${Date.now()}_${userId.substring(0, 8)}`;

    // Get Payscribe configuration
    const config = await getPayscribeConfig();

    // Initiate transfer via Payscribe
    console.log('🚀 [TRANSFER] Calling Payscribe API...');
    
    const requestPayload = {
      amount: amount.toString(),
      bank: bankCode,
      account: accountNumber,
      currency: 'NGN',
      narration: narration || `Transfer to ${accountName}`,
      ref: reference,
    };
    
    console.log('📦 Request payload:', JSON.stringify(requestPayload, null, 2));
    console.log('🔑 Using API key:', config.secretKey ? `${config.secretKey.substring(0, 10)}...` : 'MISSING');
    
    let transferResponse;
    try {
      transferResponse = await axios.post(
        `${config.baseUrl}/payouts/transfer`,
        requestPayload,
        {
          headers: {
            'Authorization': `Bearer ${config.secretKey}`,
            'Content-Type': 'application/json',
          },
          timeout: 60000, // 60 seconds for transfer
        }
      );
      
      console.log('✅ Transfer response:', JSON.stringify(transferResponse.data, null, 2));
    } catch (error: any) {
      console.error('❌ Transfer error details:');
      console.error('  Status:', error.response?.status);
      console.error('  Headers:', JSON.stringify(error.response?.headers, null, 2));
      console.error('  Data:', JSON.stringify(error.response?.data, null, 2));
      console.error('  Config:', JSON.stringify({
        url: error.config?.url,
        method: error.config?.method,
        headers: error.config?.headers,
        data: error.config?.data
      }, null, 2));
      
      throw error;
    }

    if (!transferResponse.data || !transferResponse.data.status) {
      console.error('❌ [TRANSFER] Transfer failed:', transferResponse.data);
      
      const errorMessage = transferResponse.data?.message?.description || 
                         transferResponse.data?.message || 
                         'Transfer failed';

      throw new HttpsError(
        'internal',
        errorMessage
      );
    }

    const transId = transferResponse.data.message?.details?.trans_id || 
                   transferResponse.data.data?.trans_id ||
                   transferResponse.data.trans_id;

    console.log(`✅ [TRANSFER] Transfer initiated: ${transId}`);

    // Deduct from wallet
    const newBalance = currentBalance - totalDeduction;

    await db.collection('wallet_balances').doc(userId).update({
      balance: newBalance,
      updated_at: admin.firestore.FieldValue.serverTimestamp(),
    });

    console.log(`💰 Wallet debited: ₦${currentBalance} → ₦${newBalance}`);

    // Create wallet transaction record
    const transactionRef = await db.collection('wallet_transactions').add({
      user_id: userId,
      type: 'debit',
      category: 'bank_transfer',
      amount: totalDeduction,
      transfer_amount: amount,
      admin_fee: adminFee,
      payscribe_fee: payscribeFee,
      balance_before: currentBalance,
      balance_after: newBalance,
      status: 'completed',
      reference: reference,
      payscribe_trans_id: transId,
      recipient: {
        account_number: accountNumber,
        account_name: accountName,
        bank_code: bankCode,
        bank_name: bankName,
      },
      narration: narration || `Transfer to ${accountName}`,
      created_at: admin.firestore.FieldValue.serverTimestamp(),
      created_at_iso: new Date().toISOString(),
    });

    console.log(`📝 Transaction recorded: ${transactionRef.id}`);

    // Save beneficiary if requested
    if (saveBeneficiary) {
      try {
        await db.collection('beneficiaries').add({
          user_id: userId,
          account_number: accountNumber,
          account_name: accountName,
          bank_code: bankCode,
          bank_name: bankName,
          nickname: beneficiaryNickname || accountName,
          created_at: admin.firestore.FieldValue.serverTimestamp(),
          last_used_at: admin.firestore.FieldValue.serverTimestamp(),
        });
        
        console.log('✅ [TRANSFER] Beneficiary saved');
      } catch (err) {
        console.warn('⚠️ [TRANSFER] Failed to save beneficiary:', err);
        // Don't fail the transfer if beneficiary save fails
      }
    }

    const duration = Date.now() - startTime;

    // Log API activity
    await logAPIActivity({
      user_id: userId,
      operation: 'bank_transfer',
      category: 'transfer',
      status: 'success',
      metadata: {
        amount: amount,
        total_deduction: totalDeduction,
        admin_fee: adminFee,
        payscribe_fee: payscribeFee,
        bank_name: bankName,
        account_number_masked: accountNumber.replace(/\d(?=\d{4})/g, '*'),
        trans_id: transId,
        reference: reference,
        duration_ms: duration,
      },
    });

    // Send push notification to user
    try {
      // Check both fcm_token (new) and fcmToken (old) for compatibility
      const fcmToken = userData.fcm_token || userData.fcmToken;
      
      if (fcmToken) {
        await admin.messaging().send({
          token: fcmToken,
          notification: {
            title: '✅ Transfer Successful',
            body: `₦${amount.toLocaleString()} sent to ${accountName}`,
          },
          data: {
            type: 'bank_transfer_success',
            amount: amount.toString(),
            recipient: accountName,
            transaction_id: transactionRef.id,
            trans_id: transId,
            reference: reference,
          },
        });
        
        console.log('📱 User notification sent');
      }
    } catch (notifError) {
      console.warn('⚠️ Failed to send user notification:', notifError);
    }

    // Send notification to admins (if enabled)
    try {
      // Get user display name
      let userName = `${userData.firstName || ''} ${userData.lastName || ''}`.trim();
      if (!userName) {
        userName = userData.phone_number || userData.phoneNumber || '';
        if (!userName && userData.email) {
          userName = userData.email.split('@')[0];
        }
        if (!userName) {
          userName = 'User';
        }
      }

      await notifyAdmins(
        'wallet_transfer',
        '💸 Wallet Withdrawal',
        `${userName} withdrew ₦${amount.toLocaleString()} to ${bankName}`,
        {
          user_id: userId,
          user_name: userName,
          amount: amount.toString(),
          total_deduction: totalDeduction.toString(),
          fees: (adminFee + payscribeFee).toString(),
          bank_name: bankName,
          account_name: accountName,
          transaction_id: transactionRef.id,
          trans_id: transId,
          reference: reference,
          timestamp: new Date().toISOString(),
        }
      );

      console.log('✅ Admin notifications sent');
    } catch (adminNotifError) {
      console.warn('⚠️ Failed to send admin notifications:', adminNotifError);
    }

    return {
      success: true,
      transactionId: transactionRef.id,
      transId: transId,
      reference: reference,
      amount: amount,
      totalDeduction: totalDeduction,
      adminFee: adminFee,
      payscribeFee: payscribeFee,
      newBalance: newBalance,
      recipient: {
        accountNumber: accountNumber,
        accountName: accountName,
        bankName: bankName,
      },
      timestamp: new Date().toISOString(),
    };
  } catch (error: any) {
    const duration = Date.now() - startTime;
    
    console.error('❌ [TRANSFER] Error:', error.message);

    // Log failed attempt
    if (context.auth) {
      await logAPIActivity({
        user_id: context.auth.uid,
        operation: 'bank_transfer',
        category: 'transfer',
        status: 'failed',
        error: {
          message: error.message,
        },
        metadata: {
          amount: data.amount,
          bank_code: data.bankCode,
          duration_ms: duration,
        },
      });
    }

    if (error instanceof HttpsError) {
      throw error;
    }

    throw new HttpsError(
      'internal',
      error.message || 'Transfer failed'
    );
  }
};
      const {
        amount,
        accountNumber,
        accountName,
        bankCode,
        bankName,
        narration,
        pin,
        saveBeneficiary,
        beneficiaryNickname,
      } = data;

      // Validate inputs
      if (!amount || amount <= 0) {
        throw new functions.https.HttpsError(
          'invalid-argument',
          'Invalid transfer amount'
        );
      }

      if (!accountNumber || !bankCode || !accountName) {
        throw new functions.https.HttpsError(
          'invalid-argument',
          'Account details are required'
        );
      }

      if (!pin || pin.length !== 4) {
        throw new functions.https.HttpsError(
          'invalid-argument',
          'Valid 4-digit PIN is required'
        );
      }

      console.log('💸 [TRANSFER] Initiating transfer...');
      console.log(`   User: ${userId}`);
      console.log(`   Amount: ₦${amount}`);
      console.log(`   Account: ${accountNumber} (${bankName})`);
      console.log(`   Recipient: ${accountName}`);

      // Get user document
      const userDoc = await db.collection('users').doc(userId).get();
      
      if (!userDoc.exists) {
        throw new functions.https.HttpsError(
          'not-found',
          'User not found'
        );
      }

      const userData = userDoc.data()!;

      // Verify PIN
      const pinHash = userData.pin_hash;
      
      if (!pinHash) {
        throw new functions.https.HttpsError(
          'failed-precondition',
          'Please set up your transaction PIN first'
        );
      }

      // Import PIN helper to verify hash
      const { verifyPIN } = await import('../helpers/pinHelper');
      const isPinValid = await verifyPIN(pin, pinHash);

      if (!isPinValid) {
        console.log('⚠️ [TRANSFER] Invalid PIN attempt');
        
        // Increment failed attempts
        const failedAttempts = (userData.pin_failed_attempts || 0) + 1;
        await db.collection('users').doc(userId).update({
          pin_failed_attempts: failedAttempts,
        });
        
        throw new functions.https.HttpsError(
          'permission-denied',
          'Invalid PIN'
        );
      }

      // Reset failed attempts on successful PIN entry
      if (userData.pin_failed_attempts && userData.pin_failed_attempts > 0) {
        await db.collection('users').doc(userId).update({
          pin_failed_attempts: 0,
        });
      }

      // Get wallet balance
      const walletDoc = await db.collection('wallet_balances').doc(userId).get();
      
      if (!walletDoc.exists) {
        throw new functions.https.HttpsError(
          'not-found',
          'Wallet not found'
        );
      }

      const currentBalance = walletDoc.data()!.balance || 0;

      // Get admin settings for withdrawal fees
      const adminSettingsDoc = await db.collection('admin_settings').doc('main').get();
      const adminSettings = adminSettingsDoc.exists ? adminSettingsDoc.data()! : {};
      
      const withdrawalFeeMode = adminSettings.withdrawal_fee_mode || 'none';
      const withdrawalFeeValue = adminSettings.withdrawal_fee_value || 0;
      const minWithdrawalAmount = adminSettings.min_withdrawal_amount || 100;

      // Check minimum withdrawal
      if (amount < minWithdrawalAmount) {
        throw new functions.https.HttpsError(
          'invalid-argument',
          `Minimum withdrawal amount is ₦${minWithdrawalAmount}`
        );
      }

      // Calculate fees
      let adminFee = 0;
      if (withdrawalFeeMode === 'percentage') {
        adminFee = (amount * withdrawalFeeValue) / 100;
      } else if (withdrawalFeeMode === 'fixed') {
        adminFee = withdrawalFeeValue;
      }

      // Payscribe charges approximately ₦50 + 0.5% for transfers
      const payscribeFee = 50 + (amount * 0.005);
      
      const totalDeduction = amount + adminFee + payscribeFee;

      console.log(`💰 Fee Breakdown:`);
      console.log(`   Transfer Amount: ₦${amount}`);
      console.log(`   Admin Fee (${withdrawalFeeMode}): ₦${adminFee.toFixed(2)}`);
      console.log(`   Payscribe Fee: ₦${payscribeFee.toFixed(2)}`);
      console.log(`   Total Deduction: ₦${totalDeduction.toFixed(2)}`);

      // Check sufficient balance
      if (currentBalance < totalDeduction) {
        throw new functions.https.HttpsError(
          'failed-precondition',
          `Insufficient balance. Required: ₦${totalDeduction.toFixed(2)}, Available: ₦${currentBalance.toFixed(2)}`
        );
      }

      // Generate unique reference
      const reference = `TRF_${Date.now()}_${userId.substring(0, 8)}`;

      // Get Payscribe configuration
      const config = await getPayscribeConfig();

      // Initiate transfer via Payscribe
      console.log('🚀 [TRANSFER] Calling Payscribe API...');
      
      const requestPayload = {
        amount: amount.toString(),
        bank: bankCode,
        account: accountNumber,
        currency: 'NGN',
        narration: narration || `Transfer to ${accountName}`,
        ref: reference,
      };
      
      console.log('📦 Request payload:', JSON.stringify(requestPayload, null, 2));
      console.log('🔑 Using API key:', config.secretKey ? `${config.secretKey.substring(0, 10)}...` : 'MISSING');
      
      let transferResponse;
      try {
        transferResponse = await axios.post(
          `${config.baseUrl}/payouts/transfer`,
          requestPayload,
          {
            headers: {
              'Authorization': `Bearer ${config.secretKey}`,
              'Content-Type': 'application/json',
            },
            timeout: 60000, // 60 seconds for transfer
          }
        );
        
        console.log('✅ Transfer response:', JSON.stringify(transferResponse.data, null, 2));
      } catch (error: any) {
        console.error('❌ Transfer error details:');
        console.error('  Status:', error.response?.status);
        console.error('  Headers:', JSON.stringify(error.response?.headers, null, 2));
        console.error('  Data:', JSON.stringify(error.response?.data, null, 2));
        console.error('  Config:', JSON.stringify({
          url: error.config?.url,
          method: error.config?.method,
          headers: error.config?.headers,
          data: error.config?.data
        }, null, 2));
        
        throw error;
      }

      if (!transferResponse.data || !transferResponse.data.status) {
        console.error('❌ [TRANSFER] Transfer failed:', transferResponse.data);
        
        const errorMessage = transferResponse.data?.message?.description || 
                           transferResponse.data?.message || 
                           'Transfer failed';

        throw new functions.https.HttpsError(
          'internal',
          errorMessage
        );
      }

      const transId = transferResponse.data.message?.details?.trans_id || 
                     transferResponse.data.data?.trans_id ||
                     transferResponse.data.trans_id;

      console.log(`✅ [TRANSFER] Transfer initiated: ${transId}`);

      // Deduct from wallet
      const newBalance = currentBalance - totalDeduction;

      await db.collection('wallet_balances').doc(userId).update({
        balance: newBalance,
        updated_at: admin.firestore.FieldValue.serverTimestamp(),
      });

      console.log(`💰 Wallet debited: ₦${currentBalance} → ₦${newBalance}`);

      // Create wallet transaction record
      const transactionRef = await db.collection('wallet_transactions').add({
        user_id: userId,
        type: 'debit',
        category: 'bank_transfer',
        amount: totalDeduction,
        transfer_amount: amount,
        admin_fee: adminFee,
        payscribe_fee: payscribeFee,
        balance_before: currentBalance,
        balance_after: newBalance,
        status: 'completed',
        reference: reference,
        payscribe_trans_id: transId,
        recipient: {
          account_number: accountNumber,
          account_name: accountName,
          bank_code: bankCode,
          bank_name: bankName,
        },
        narration: narration || `Transfer to ${accountName}`,
        created_at: admin.firestore.FieldValue.serverTimestamp(),
        created_at_iso: new Date().toISOString(),
      });

      console.log(`📝 Transaction recorded: ${transactionRef.id}`);

      // Save beneficiary if requested
      if (saveBeneficiary) {
        try {
          await db.collection('beneficiaries').add({
            user_id: userId,
            account_number: accountNumber,
            account_name: accountName,
            bank_code: bankCode,
            bank_name: bankName,
            nickname: beneficiaryNickname || accountName,
            created_at: admin.firestore.FieldValue.serverTimestamp(),
            last_used_at: admin.firestore.FieldValue.serverTimestamp(),
          });
          
          console.log('✅ [TRANSFER] Beneficiary saved');
        } catch (err) {
          console.warn('⚠️ [TRANSFER] Failed to save beneficiary:', err);
          // Don't fail the transfer if beneficiary save fails
        }
      }

      const duration = Date.now() - startTime;

      // Log API activity
      await logAPIActivity({
        user_id: userId,
        operation: 'bank_transfer',
        category: 'transfer',
        status: 'success',
        metadata: {
          amount: amount,
          total_deduction: totalDeduction,
          admin_fee: adminFee,
          payscribe_fee: payscribeFee,
          bank_name: bankName,
          account_number_masked: accountNumber.replace(/\d(?=\d{4})/g, '*'),
          trans_id: transId,
          reference: reference,
          duration_ms: duration,
        },
      });

      // Send push notification to user
      try {
        // Check both fcm_token (new) and fcmToken (old) for compatibility
        const fcmToken = userData.fcm_token || userData.fcmToken;
        
        if (fcmToken) {
          await admin.messaging().send({
            token: fcmToken,
            notification: {
              title: '✅ Transfer Successful',
              body: `₦${amount.toLocaleString()} sent to ${accountName}`,
            },
            data: {
              type: 'bank_transfer_success',
              amount: amount.toString(),
              recipient: accountName,
              transaction_id: transactionRef.id,
              trans_id: transId,
              reference: reference,
            },
          });
          
          console.log('📱 User notification sent');
        }
      } catch (notifError) {
        console.warn('⚠️ Failed to send user notification:', notifError);
      }

      // Send notification to admins (if enabled)
      try {
        // Get user display name
        let userName = `${userData.firstName || ''} ${userData.lastName || ''}`.trim();
        if (!userName) {
          userName = userData.phone_number || userData.phoneNumber || '';
          if (!userName && userData.email) {
            userName = userData.email.split('@')[0];
          }
          if (!userName) {
            userName = 'User';
          }
        }

        await notifyAdmins(
          'wallet_transfer',
          '💸 Wallet Withdrawal',
          `${userName} withdrew ₦${amount.toLocaleString()} to ${bankName}`,
          {
            user_id: userId,
            user_name: userName,
            amount: amount.toString(),
            total_deduction: totalDeduction.toString(),
            fees: (adminFee + payscribeFee).toString(),
            bank_name: bankName,
            account_name: accountName,
            transaction_id: transactionRef.id,
            trans_id: transId,
            reference: reference,
            timestamp: new Date().toISOString(),
          }
        );

        console.log('✅ Admin notifications sent');
      } catch (adminNotifError) {
        console.warn('⚠️ Failed to send admin notifications:', adminNotifError);
      }

      return {
        success: true,
        transactionId: transactionRef.id,
        transId: transId,
        reference: reference,
        amount: amount,
        totalDeduction: totalDeduction,
        adminFee: adminFee,
        payscribeFee: payscribeFee,
        newBalance: newBalance,
        recipient: {
          accountNumber: accountNumber,
          accountName: accountName,
          bankName: bankName,
        },
        timestamp: new Date().toISOString(),
      };
    } catch (error: any) {
      const duration = Date.now() - startTime;
      
      console.error('❌ [TRANSFER] Error:', error.message);

      // Log failed attempt
      if (context.auth) {
        await logAPIActivity({
          user_id: context.auth.uid,
          operation: 'bank_transfer',
          category: 'transfer',
          status: 'failed',
          error: {
            message: error.message,
          },
          metadata: {
            amount: data.amount,
            bank_code: data.bankCode,
            duration_ms: duration,
          },
        });
      }

      if (error instanceof functions.https.HttpsError) {
        throw error;
      }

      throw new functions.https.HttpsError(
        'internal',
        error.message || 'Transfer failed'
      );
    }
  }
);
