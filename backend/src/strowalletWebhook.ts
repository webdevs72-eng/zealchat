import * as functions from './firebase-functions-mock';
import * as admin from "firebase-admin";

/**
 * StroWallet Webhook Handler
 * 
 * This Cloud Function receives payment notifications from StroWallet
 * when users transfer money to their virtual accounts.
 * 
 * Endpoint: https://your-project.cloudfunctions.net/strowalletWebhook
 * Method: POST
 * 
 * Expected Payload from StroWallet:
 * {
 *   "account_number": "1234567890",
 *   "amount": 5000,
 *   "reference": "STW_12345",
 *   "customer_name": "Sender Name",
 *   "transaction_date": "2024-01-01T12:00:00Z",
 *   "status": "success"
 * }
 */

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

export async function strowalletWebhook(req: any, res: any): Promise<void> {
  // Only accept POST requests
  if (req.method !== "POST") {
    console.warn("❌ Invalid method:", req.method);
    res.status(405).send("Method Not Allowed");
    return;
  }

  try {
    const payload: StroWalletWebhookPayload = req.body;
    
    console.log("📨 Received StroWallet webhook:", JSON.stringify(payload, null, 2));

    // Validate required fields
    if (!payload.account_number || !payload.amount || !payload.reference) {
      console.error("❌ Missing required fields in webhook payload");
      res.status(400).send("Missing required fields");
      return;
    }

    // Only process successful transactions
    if (payload.status !== "success" && payload.status !== "successful") {
      console.warn("⚠️ Non-successful transaction status:", payload.status);
      res.status(200).send("Acknowledged (non-success status)");
      return;
    }

    // Find user by account number
    const db = admin.firestore();
    const virtualAccountsSnapshot = await db
      .collection("virtual_accounts")
      .where("accountNumber", "==", payload.account_number)
      .limit(1)
      .get();

    if (virtualAccountsSnapshot.empty) {
      console.error("❌ No user found for account number:", payload.account_number);
      res.status(404).send("Account not found");
      return;
    }

    const userId = virtualAccountsSnapshot.docs[0].id;
    console.log("✅ Found user:", userId);

    // Check for duplicate transaction
    const existingTransaction = await db
      .collection("wallet_transactions")
      .where("reference", "==", payload.reference)
      .limit(1)
      .get();

    if (!existingTransaction.empty) {
      console.warn("⚠️ Duplicate transaction detected:", payload.reference);
      res.status(200).send("Transaction already processed");
      return;
    }

    // Credit user's wallet using Firestore transaction
    await db.runTransaction(async (transaction) => {
      const balanceRef = db.collection("wallet_balances").doc(userId);
      const balanceDoc = await transaction.get(balanceRef);

      let currentBalance = 0;
      if (balanceDoc.exists) {
        currentBalance = balanceDoc.data()?.balance || 0;
      }

      const newBalance = currentBalance + payload.amount;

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
      const transactionRef = db.collection("wallet_transactions").doc();
      transaction.set(transactionRef, {
        id: transactionRef.id,
        user_id: userId,
        type: "credit",
        amount: payload.amount,
        balance_before: currentBalance,
        balance_after: newBalance,
        reference: payload.reference,
        source: "bank_transfer",
        status: "completed",
        description: `Wallet funded via bank transfer${payload.customer_name ? ` from ${payload.customer_name}` : ""}`,
        metadata: {
          account_number: payload.account_number,
          customer_name: payload.customer_name || "Unknown",
          bank_name: payload.bank_name || "Unknown",
          narration: payload.narration || "",
          transaction_date: payload.transaction_date || new Date().toISOString(),
        },
        created_at: admin.firestore.FieldValue.serverTimestamp(),
      });

      console.log(`✅ Credited ₦${payload.amount} to user ${userId}. New balance: ₦${newBalance}`);
    });

    // Send push notification to user (optional)
    try {
      const userDoc = await db.collection("users").doc(userId).get();
      // Check both fcm_token (new) and fcmToken (old) for compatibility
      const fcmToken = userDoc.data()?.fcm_token || userDoc.data()?.fcmToken;

      if (fcmToken) {
        await admin.messaging().send({
          token: fcmToken,
          notification: {
            title: "💰 Wallet Funded",
            body: `Your wallet has been credited with ₦${payload.amount.toFixed(2)}`,
          },
          data: {
            type: "wallet_credit",
            amount: payload.amount.toString(),
            reference: payload.reference,
          },
        });
        console.log("📱 Push notification sent to user");
      }
    } catch (notificationError) {
      console.warn("⚠️ Failed to send notification:", notificationError);
      // Don't fail the webhook if notification fails
    }

    res.status(200).send({ 
      success: true, 
      message: "Payment processed successfully",
      userId: userId,
      amount: payload.amount
    });
  } catch (error) {
    console.error("❌ Error processing webhook:", error);
    res.status(500).send({ 
      success: false, 
      error: error instanceof Error ? error.message : "Internal server error" 
    });
  }
}
