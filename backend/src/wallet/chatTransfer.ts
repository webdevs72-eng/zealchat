/**
 * Chat P2P Transfer Cloud Function
 * 
 * Allows users to send money to each other directly from chat
 * Follows the exact pattern of purchaseAirtime (which works)
 */

import * as admin from 'firebase-admin';
import {
  getUserPINData,
  isPINLocked,
  verifyPIN as verifyPINHash,
  incrementFailedAttempts,
  resetFailedAttempts,
} from '../helpers/pinHelper';
import { PIN_VALIDATION } from '../types/pin.types';
import { CallableContext, HttpsError } from '../types/callable.types';

const db = admin.firestore();

// ============================================================================
// INTERFACES
// ============================================================================

interface ChatTransferRequest {
  recipientId: string;
  amount: number;
  note?: string;
  pin: string;
}

interface ChatTransferResponse {
  success: boolean;
  reference: string;
  amount: number;
  newBalance: number;
  recipientName: string;
  senderTransactionId: string;
  recipientTransactionId: string;
}

// ============================================================================
// HELPER FUNCTIONS
// ============================================================================

/**
 * Send FCM notification
 */
async function sendNotification(
  userId: string,
  title: string,
  body: string,
  data?: Record<string, string>
): Promise<void> {
  try {
    const userDoc = await db.collection('users').doc(userId).get();
    
    if (!userDoc.exists) {
      console.log(`⚠️ User not found: ${userId}`);
      return;
    }

    const userData = userDoc.data()!;
    const fcmToken = userData.fcm_token || userData.fcmToken;

    if (!fcmToken) {
      console.log(`⚠️ No FCM token for user: ${userId}`);
      return;
    }

    await admin.messaging().send({
      token: fcmToken,
      notification: { title, body },
      data: data || {},
      android: {
        priority: 'high',
        notification: {
          sound: 'default',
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
    console.error('Error sending notification:', error);
  }
}

// ============================================================================
// CALLABLE FUNCTION
// ============================================================================

/**
 * Chat Transfer - Send money to another user
 */
export const chatTransfer = async (
  data: ChatTransferRequest,
  context: CallableContext
): Promise<ChatTransferResponse> => {
  console.log('💸 chatTransfer called:', JSON.stringify({ ...data, pin: '****' }));
  
  // ========================================================================
  // STEP 1: AUTHENTICATION
  // ========================================================================
  if (!context.auth) {
    throw new HttpsError(
      'unauthenticated',
      'User must be authenticated'
    );
  }

  const senderId = context.auth.uid;
  const { recipientId, amount, note, pin } = data;

  // ========================================================================
  // STEP 2: INPUT VALIDATION
  // ========================================================================
  if (!recipientId || !amount || !pin) {
    throw new HttpsError(
      'invalid-argument',
      'Recipient ID, amount, and PIN are required'
    );
  }

  if (amount < 100) {
    throw new HttpsError(
      'invalid-argument',
      'Minimum transfer amount is ₦100'
    );
  }

  if (amount > 1000000) {
    throw new HttpsError(
      'invalid-argument',
      'Maximum transfer amount is ₦1,000,000'
    );
  }

  if (senderId === recipientId) {
    throw new HttpsError(
      'invalid-argument',
      'Cannot transfer to yourself'
    );
  }

  // ========================================================================
  // STEP 3: PIN VERIFICATION
  // ========================================================================
  try {
    const pinData = await getUserPINData(db, senderId);

    if (pinData) {
      // Hashed PIN verification
      if (isPINLocked(pinData)) {
        throw new HttpsError(
          'failed-precondition',
          `PIN is locked. Try again after ${PIN_VALIDATION.LOCK_DURATION_MINUTES} minutes.`
        );
      }

      const isPINValid = await verifyPINHash(pin, pinData.pin_hash);
      if (!isPINValid) {
        const result = await incrementFailedAttempts(
          db,
          senderId,
          pinData.pin_failed_attempts
        );

        throw new HttpsError(
          'permission-denied',
          result.locked
            ? `Too many failed attempts. PIN locked for ${PIN_VALIDATION.LOCK_DURATION_MINUTES} minutes.`
            : `Invalid PIN. ${result.attemptsRemaining} attempt(s) remaining.`
        );
      }

      await resetFailedAttempts(db, senderId);
    } else {
      // Legacy plain-text PIN
      const senderDoc = await db.collection('users').doc(senderId).get();
      if (!senderDoc.exists) {
        throw new HttpsError('not-found', 'Sender not found');
      }

      const senderData = senderDoc.data()!;
      const storedPin = senderData.pin || senderData.transaction_pin || senderData.transactionPin;

      if (!storedPin) {
        throw new HttpsError(
          'failed-precondition',
          'No PIN set. Please set up your PIN first.'
        );
      }

      if (storedPin !== pin) {
        throw new HttpsError('permission-denied', 'Invalid PIN');
      }
    }

    console.log(`✅ PIN verified for sender: ${senderId}`);
  } catch (error) {
    if (error instanceof HttpsError) {
      throw error;
    }
    throw new HttpsError('internal', 'PIN verification failed');
  }

  // ========================================================================
  // STEP 4: GET USER DATA
  // ========================================================================
  const [senderDoc, recipientDoc] = await Promise.all([
    db.collection('users').doc(senderId).get(),
    db.collection('users').doc(recipientId).get(),
  ]);

  if (!senderDoc.exists) {
    throw new HttpsError('not-found', 'Sender account not found');
  }

  if (!recipientDoc.exists) {
    throw new HttpsError('not-found', 'Recipient account not found');
  }

  const senderData = senderDoc.data()!;
  const recipientData = recipientDoc.data()!;

  // ========================================================================
  // STEP 5: CHECK BALANCE
  // ========================================================================
  const senderBalanceDoc = await db.collection('wallet_balances').doc(senderId).get();
  const currentBalance = senderBalanceDoc.exists
    ? (senderBalanceDoc.data()?.balance || 0)
    : 0;

  if (currentBalance < amount) {
    throw new HttpsError(
      'failed-precondition',
      `Insufficient balance. Available: ₦${currentBalance.toFixed(2)}`
    );
  }

  // ========================================================================
  // STEP 6: EXECUTE TRANSFER (ATOMIC TRANSACTION)
  // ========================================================================
  const timestamp = Date.now();
  const reference = `CT${timestamp}`;
  let newSenderBalance = 0;
  let newRecipientBalance = 0;
  let senderTransactionId = '';
  let recipientTransactionId = '';

  try {
    await db.runTransaction(async (transaction) => {
      const senderBalanceRef = db.collection('wallet_balances').doc(senderId);
      const recipientBalanceRef = db.collection('wallet_balances').doc(recipientId);

      const [freshSenderBalance, freshRecipientBalance] = await Promise.all([
        transaction.get(senderBalanceRef),
        transaction.get(recipientBalanceRef),
      ]);

      const senderBalance = freshSenderBalance.exists
        ? (freshSenderBalance.data()?.balance || 0)
        : 0;
      const recipientBalance = freshRecipientBalance.exists
        ? (freshRecipientBalance.data()?.balance || 0)
        : 0;

      if (senderBalance < amount) {
        throw new HttpsError(
          'failed-precondition',
          'Insufficient balance'
        );
      }

      newSenderBalance = senderBalance - amount;
      newRecipientBalance = recipientBalance + amount;

      // Update sender balance
      transaction.set(
        senderBalanceRef,
        {
          balance: newSenderBalance,
          updated_at: admin.firestore.FieldValue.serverTimestamp(),
        },
        { merge: true }
      );

      // Update recipient balance
      transaction.set(
        recipientBalanceRef,
        {
          balance: newRecipientBalance,
          updated_at: admin.firestore.FieldValue.serverTimestamp(),
        },
        { merge: true }
      );

      // Create sender transaction (debit)
      const senderTxnRef = db.collection('wallet_transactions').doc();
      senderTransactionId = senderTxnRef.id; // Store the ID
      transaction.set(senderTxnRef, {
        id: senderTxnRef.id,
        user_id: senderId,
        type: 'debit',
        amount: amount,
        balance_before: senderBalance,
        balance_after: newSenderBalance,
        reference: reference,
        source: 'chat_transfer',
        status: 'completed',
        description: `Sent to ${recipientData.full_name || recipientData.username || 'User'}`,
        metadata: {
          recipient_id: recipientId,
          recipient_name: recipientData.full_name || recipientData.username || 'User',
          note: note || '',
        },
        created_at: admin.firestore.FieldValue.serverTimestamp(),
      });

      // Create recipient transaction (credit)
      const recipientTxnRef = db.collection('wallet_transactions').doc();
      recipientTransactionId = recipientTxnRef.id; // Store the ID
      transaction.set(recipientTxnRef, {
        id: recipientTxnRef.id,
        user_id: recipientId,
        type: 'credit',
        amount: amount,
        balance_before: recipientBalance,
        balance_after: newRecipientBalance,
        reference: reference,
        source: 'chat_transfer',
        status: 'completed',
        description: `Received from ${senderData.full_name || senderData.username || 'User'}`,
        metadata: {
          sender_id: senderId,
          sender_name: senderData.full_name || senderData.username || 'User',
          note: note || '',
        },
        created_at: admin.firestore.FieldValue.serverTimestamp(),
      });
    });

    console.log(`✅ Transfer completed: ${senderId} → ${recipientId} (₦${amount})`);
    
    // ========================================================================
    // STEP 6B: CREATE CHAT MESSAGE FOR TRANSFER
    // ========================================================================
    try {
      // Find or create conversation between sender and recipient
      const conversationsQuery = await db.collection('conversations')
        .where('participant_ids', 'array-contains', senderId)
        .get();

      let conversationId: string | null = null;

      // Find existing conversation with both users
      for (const doc of conversationsQuery.docs) {
        const data = doc.data();
        const participantIds = data.participant_ids || [];
        if (participantIds.includes(recipientId)) {
          conversationId = doc.id;
          break;
        }
      }

      // If no conversation exists, create one
      if (!conversationId) {
        const newConvRef = db.collection('conversations').doc();
        conversationId = newConvRef.id;
        
        await newConvRef.set({
          participant_ids: [senderId, recipientId],
          created_at: admin.firestore.FieldValue.serverTimestamp(),
          updated_at: admin.firestore.FieldValue.serverTimestamp(),
          last_message: `💰 Sent ₦${amount.toFixed(2)}`,
          last_message_at: admin.firestore.FieldValue.serverTimestamp(),
        });

        console.log(`✅ Created new conversation: ${conversationId}`);
      }

      // Create transfer message in conversation
      const messageRef = db.collection('conversations')
        .doc(conversationId)
        .collection('messages')
        .doc();

      const transferMessage = {
        sender_id: senderId,
        type: 'transfer',
        transfer_type: 'sent',
        amount: amount,
        reference: reference,
        transaction_id: senderTransactionId,
        recipient_id: recipientId,
        recipient_name: recipientData.full_name || recipientData.username || 'User',
        note: note || '',
        content: `💰 Sent ₦${amount.toFixed(2)}${note ? `\n"${note}"` : ''}`,
        deleted_at: null,
        created_at: admin.firestore.FieldValue.serverTimestamp(),
      };

      await messageRef.set(transferMessage);

      // Update conversation last message
      await db.collection('conversations').doc(conversationId).update({
        last_message: `💰 ₦${amount.toFixed(2)}`,
        last_message_at: admin.firestore.FieldValue.serverTimestamp(),
        updated_at: admin.firestore.FieldValue.serverTimestamp(),
      });

      console.log(`✅ Transfer message created in conversation: ${conversationId}`);
    } catch (chatError) {
      console.error('❌ Failed to create chat message (non-critical):', chatError);
      // Don't fail the transfer if chat message creation fails
    }
  } catch (error) {
    console.error('Transfer transaction failed:', error);
    if (error instanceof HttpsError) {
      throw error;
    }
    throw new HttpsError('internal', 'Transfer failed');
  }

  // ========================================================================
  // STEP 7: SEND NOTIFICATIONS (NON-BLOCKING)
  // ========================================================================
  Promise.all([
    sendNotification(
      recipientId,
      '💰 Money Received',
      `You received ₦${amount.toFixed(2)} from ${senderData.full_name || 'someone'}`,
      {
        type: 'wallet_credit',
        amount: amount.toString(),
        reference: reference,
      }
    ),
    sendNotification(
      senderId,
      '✅ Transfer Successful',
      `You sent ₦${amount.toFixed(2)} to ${recipientData.full_name || 'User'}`,
      {
        type: 'wallet_debit',
        amount: amount.toString(),
        reference: reference,
      }
    ),
  ]).catch((error) => {
    console.error('Failed to send notifications:', error);
  });

  // ========================================================================
  // STEP 8: RETURN RESPONSE
  // ========================================================================
  return {
    success: true,
    reference: reference,
    amount: amount,
    newBalance: newSenderBalance,
    recipientName: recipientData.full_name || recipientData.username || 'User',
    senderTransactionId: senderTransactionId,
    recipientTransactionId: recipientTransactionId,
  };
};

// ============================================================================
// INTERFACES
// ============================================================================

interface ChatTransferRequest {
  recipientId: string;
  amount: number;
  note?: string;
  pin: string;
}

interface ChatTransferResponse {
  success: boolean;
  reference: string;
  amount: number;
  newBalance: number;
  recipientName: string;
  senderTransactionId: string;
  recipientTransactionId: string;
}

// ============================================================================
// HELPER FUNCTIONS
// ============================================================================

/**
 * Send FCM notification
 */
async function sendNotification(
  userId: string,
  title: string,
  body: string,
  data?: Record<string, string>
): Promise<void> {
  try {
    const userDoc = await db.collection('users').doc(userId).get();
    
    if (!userDoc.exists) {
      console.log(`⚠️ User not found: ${userId}`);
      return;
    }

    const userData = userDoc.data()!;
    const fcmToken = userData.fcm_token || userData.fcmToken;

    if (!fcmToken) {
      console.log(`⚠️ No FCM token for user: ${userId}`);
      return;
    }

    await admin.messaging().send({
      token: fcmToken,
      notification: { title, body },
      data: data || {},
      android: {
        priority: 'high',
        notification: {
          sound: 'default',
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
    console.error('Error sending notification:', error);
  }
}

// ============================================================================
// CALLABLE FUNCTION
// ============================================================================

/**
 * Chat Transfer - Send money to another user
 */
export const chatTransfer = functions.https.onCall(
  async (data: ChatTransferRequest, context): Promise<ChatTransferResponse> => {
    console.log('💸 chatTransfer called:', JSON.stringify({ ...data, pin: '****' }));
    
    // ========================================================================
    // STEP 1: AUTHENTICATION
    // ========================================================================
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'User must be authenticated'
      );
    }

    const senderId = context.auth.uid;
    const { recipientId, amount, note, pin } = data;

    // ========================================================================
    // STEP 2: INPUT VALIDATION
    // ========================================================================
    if (!recipientId || !amount || !pin) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Recipient ID, amount, and PIN are required'
      );
    }

    if (amount < 100) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Minimum transfer amount is ₦100'
      );
    }

    if (amount > 1000000) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Maximum transfer amount is ₦1,000,000'
      );
    }

    if (senderId === recipientId) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Cannot transfer to yourself'
      );
    }

    // ========================================================================
    // STEP 3: PIN VERIFICATION
    // ========================================================================
    try {
      const pinData = await getUserPINData(db, senderId);

      if (pinData) {
        // Hashed PIN verification
        if (isPINLocked(pinData)) {
          throw new functions.https.HttpsError(
            'failed-precondition',
            `PIN is locked. Try again after ${PIN_VALIDATION.LOCK_DURATION_MINUTES} minutes.`
          );
        }

        const isPINValid = await verifyPINHash(pin, pinData.pin_hash);
        if (!isPINValid) {
          const result = await incrementFailedAttempts(
            db,
            senderId,
            pinData.pin_failed_attempts
          );

          throw new functions.https.HttpsError(
            'permission-denied',
            result.locked
              ? `Too many failed attempts. PIN locked for ${PIN_VALIDATION.LOCK_DURATION_MINUTES} minutes.`
              : `Invalid PIN. ${result.attemptsRemaining} attempt(s) remaining.`
          );
        }

        await resetFailedAttempts(db, senderId);
      } else {
        // Legacy plain-text PIN
        const senderDoc = await db.collection('users').doc(senderId).get();
        if (!senderDoc.exists) {
          throw new functions.https.HttpsError('not-found', 'Sender not found');
        }

        const senderData = senderDoc.data()!;
        const storedPin = senderData.pin || senderData.transaction_pin || senderData.transactionPin;

        if (!storedPin) {
          throw new functions.https.HttpsError(
            'failed-precondition',
            'No PIN set. Please set up your PIN first.'
          );
        }

        if (storedPin !== pin) {
          throw new functions.https.HttpsError('permission-denied', 'Invalid PIN');
        }
      }

      console.log(`✅ PIN verified for sender: ${senderId}`);
    } catch (error) {
      if (error instanceof functions.https.HttpsError) {
        throw error;
      }
      throw new functions.https.HttpsError('internal', 'PIN verification failed');
    }

    // ========================================================================
    // STEP 4: GET USER DATA
    // ========================================================================
    const [senderDoc, recipientDoc] = await Promise.all([
      db.collection('users').doc(senderId).get(),
      db.collection('users').doc(recipientId).get(),
    ]);

    if (!senderDoc.exists) {
      throw new functions.https.HttpsError('not-found', 'Sender account not found');
    }

    if (!recipientDoc.exists) {
      throw new functions.https.HttpsError('not-found', 'Recipient account not found');
    }

    const senderData = senderDoc.data()!;
    const recipientData = recipientDoc.data()!;

    // ========================================================================
    // STEP 5: CHECK BALANCE
    // ========================================================================
    const senderBalanceDoc = await db.collection('wallet_balances').doc(senderId).get();
    const currentBalance = senderBalanceDoc.exists
      ? (senderBalanceDoc.data()?.balance || 0)
      : 0;

    if (currentBalance < amount) {
      throw new functions.https.HttpsError(
        'failed-precondition',
        `Insufficient balance. Available: ₦${currentBalance.toFixed(2)}`
      );
    }

    // ========================================================================
    // STEP 6: EXECUTE TRANSFER (ATOMIC TRANSACTION)
    // ========================================================================
    const timestamp = Date.now();
    const reference = `CT${timestamp}`;
    let newSenderBalance = 0;
    let newRecipientBalance = 0;
    let senderTransactionId = '';
    let recipientTransactionId = '';

    try {
      await db.runTransaction(async (transaction) => {
        const senderBalanceRef = db.collection('wallet_balances').doc(senderId);
        const recipientBalanceRef = db.collection('wallet_balances').doc(recipientId);

        const [freshSenderBalance, freshRecipientBalance] = await Promise.all([
          transaction.get(senderBalanceRef),
          transaction.get(recipientBalanceRef),
        ]);

        const senderBalance = freshSenderBalance.exists
          ? (freshSenderBalance.data()?.balance || 0)
          : 0;
        const recipientBalance = freshRecipientBalance.exists
          ? (freshRecipientBalance.data()?.balance || 0)
          : 0;

        if (senderBalance < amount) {
          throw new functions.https.HttpsError(
            'failed-precondition',
            'Insufficient balance'
          );
        }

        newSenderBalance = senderBalance - amount;
        newRecipientBalance = recipientBalance + amount;

        // Update sender balance
        transaction.set(
          senderBalanceRef,
          {
            balance: newSenderBalance,
            updated_at: admin.firestore.FieldValue.serverTimestamp(),
          },
          { merge: true }
        );

        // Update recipient balance
        transaction.set(
          recipientBalanceRef,
          {
            balance: newRecipientBalance,
            updated_at: admin.firestore.FieldValue.serverTimestamp(),
          },
          { merge: true }
        );

        // Create sender transaction (debit)
        const senderTxnRef = db.collection('wallet_transactions').doc();
        senderTransactionId = senderTxnRef.id; // Store the ID
        transaction.set(senderTxnRef, {
          id: senderTxnRef.id,
          user_id: senderId,
          type: 'debit',
          amount: amount,
          balance_before: senderBalance,
          balance_after: newSenderBalance,
          reference: reference,
          source: 'chat_transfer',
          status: 'completed',
          description: `Sent to ${recipientData.full_name || recipientData.username || 'User'}`,
          metadata: {
            recipient_id: recipientId,
            recipient_name: recipientData.full_name || recipientData.username || 'User',
            note: note || '',
          },
          created_at: admin.firestore.FieldValue.serverTimestamp(),
        });

        // Create recipient transaction (credit)
        const recipientTxnRef = db.collection('wallet_transactions').doc();
        recipientTransactionId = recipientTxnRef.id; // Store the ID
        transaction.set(recipientTxnRef, {
          id: recipientTxnRef.id,
          user_id: recipientId,
          type: 'credit',
          amount: amount,
          balance_before: recipientBalance,
          balance_after: newRecipientBalance,
          reference: reference,
          source: 'chat_transfer',
          status: 'completed',
          description: `Received from ${senderData.full_name || senderData.username || 'User'}`,
          metadata: {
            sender_id: senderId,
            sender_name: senderData.full_name || senderData.username || 'User',
            note: note || '',
          },
          created_at: admin.firestore.FieldValue.serverTimestamp(),
        });
      });

      console.log(`✅ Transfer completed: ${senderId} → ${recipientId} (₦${amount})`);
      
      // ========================================================================
      // STEP 6B: CREATE CHAT MESSAGE FOR TRANSFER
      // ========================================================================
      try {
        // Find or create conversation between sender and recipient
        const conversationsQuery = await db.collection('conversations')
          .where('participant_ids', 'array-contains', senderId)
          .get();

        let conversationId: string | null = null;

        // Find existing conversation with both users
        for (const doc of conversationsQuery.docs) {
          const data = doc.data();
          const participantIds = data.participant_ids || [];
          if (participantIds.includes(recipientId)) {
            conversationId = doc.id;
            break;
          }
        }

        // If no conversation exists, create one
        if (!conversationId) {
          const newConvRef = db.collection('conversations').doc();
          conversationId = newConvRef.id;
          
          await newConvRef.set({
            participant_ids: [senderId, recipientId],
            created_at: admin.firestore.FieldValue.serverTimestamp(),
            updated_at: admin.firestore.FieldValue.serverTimestamp(),
            last_message: `💰 Sent ₦${amount.toFixed(2)}`,
            last_message_at: admin.firestore.FieldValue.serverTimestamp(),
          });

          console.log(`✅ Created new conversation: ${conversationId}`);
        }

        // Create transfer message in conversation
        const messageRef = db.collection('conversations')
          .doc(conversationId)
          .collection('messages')
          .doc();

        const transferMessage = {
          sender_id: senderId,
          type: 'transfer',
          transfer_type: 'sent',
          amount: amount,
          reference: reference,
          transaction_id: senderTransactionId,
          recipient_id: recipientId,
          recipient_name: recipientData.full_name || recipientData.username || 'User',
          note: note || '',
          content: `💰 Sent ₦${amount.toFixed(2)}${note ? `\n"${note}"` : ''}`,
          deleted_at: null,
          created_at: admin.firestore.FieldValue.serverTimestamp(),
        };

        await messageRef.set(transferMessage);

        // Update conversation last message
        await db.collection('conversations').doc(conversationId).update({
          last_message: `💰 ₦${amount.toFixed(2)}`,
          last_message_at: admin.firestore.FieldValue.serverTimestamp(),
          updated_at: admin.firestore.FieldValue.serverTimestamp(),
        });

        console.log(`✅ Transfer message created in conversation: ${conversationId}`);
      } catch (chatError) {
        console.error('❌ Failed to create chat message (non-critical):', chatError);
        // Don't fail the transfer if chat message creation fails
      }
    } catch (error) {
      console.error('Transfer transaction failed:', error);
      if (error instanceof functions.https.HttpsError) {
        throw error;
      }
      throw new functions.https.HttpsError('internal', 'Transfer failed');
    }

    // ========================================================================
    // STEP 7: SEND NOTIFICATIONS (NON-BLOCKING)
    // ========================================================================
    Promise.all([
      sendNotification(
        recipientId,
        '💰 Money Received',
        `You received ₦${amount.toFixed(2)} from ${senderData.full_name || 'someone'}`,
        {
          type: 'wallet_credit',
          amount: amount.toString(),
          reference: reference,
        }
      ),
      sendNotification(
        senderId,
        '✅ Transfer Successful',
        `You sent ₦${amount.toFixed(2)} to ${recipientData.full_name || 'User'}`,
        {
          type: 'wallet_debit',
          amount: amount.toString(),
          reference: reference,
        }
      ),
    ]).catch((error) => {
      console.error('Failed to send notifications:', error);
    });

    // ========================================================================
    // STEP 8: RETURN RESPONSE
    // ========================================================================
    return {
      success: true,
      reference: reference,
      amount: amount,
      newBalance: newSenderBalance,
      recipientName: recipientData.full_name || recipientData.username || 'User',
      senderTransactionId: senderTransactionId,
      recipientTransactionId: recipientTransactionId,
    };
  }
);
