/**
 * Transaction Helper Functions
 * 
 * Helper functions for wallet operations, profit calculations,
 * transaction records, and refunds
 */

import * as admin from 'firebase-admin';
import {
  Wallet,
  WalletTransaction,
  WalletTransactionType,
  TransactionStatus,
  BillPaymentTransaction,
  BillCategory,
  DebitWalletRequest,
  DebitWalletResponse,
  CreditWalletRequest,
  CreditWalletResponse,
  ProfitCalculationRequest,
  ProfitCalculationResponse,
  ProfitMode,
  BillProfitSettings,
  ProcessBillPaymentRequest,
} from '../types/stroWallet.types';

const db = admin.firestore();

// ============================================================================
// WALLET OPERATIONS
// ============================================================================

/**
 * Get user wallet with error handling
 */
export async function getWallet(userId: string): Promise<Wallet | null> {
  try {
    // Read from wallet_balances collection (not wallets)
    const walletRef = db.collection('wallet_balances').doc(userId);
    const walletDoc = await walletRef.get();

    if (!walletDoc.exists) {
      return null;
    }

    return walletDoc.data() as Wallet;
  } catch (error) {
    console.error('Error fetching wallet:', error);
    throw new Error('Failed to fetch wallet');
  }
}

/**
 * Create wallet for new user
 */
export async function createWallet(userId: string): Promise<Wallet> {
  try {
    const wallet: Wallet = {
      user_id: userId,
      balance: 0,
      currency: 'NGN',
      created_at: admin.firestore.Timestamp.now(),
      updated_at: admin.firestore.Timestamp.now(),
      total_deposits: 0,
      total_debits: 0,
      total_refunds: 0,
    };

    await db.collection('wallet_balances').doc(userId).set(wallet);
    console.log(`Wallet created for user: ${userId}`);

    return wallet;
  } catch (error) {
    console.error('Error creating wallet:', error);
    throw new Error('Failed to create wallet');
  }
}

/**
 * Get or create wallet for user
 */
export async function getOrCreateWallet(userId: string): Promise<Wallet> {
  let wallet = await getWallet(userId);

  if (!wallet) {
    wallet = await createWallet(userId);
  }

  return wallet;
}

/**
 * Credit user wallet (add funds)
 */
export async function creditWallet(
  request: CreditWalletRequest
): Promise<CreditWalletResponse> {
  const { user_id, amount, reference, description, source, metadata } = request;

  try {
    // Validate amount
    if (amount <= 0) {
      return {
        success: false,
        error: 'Amount must be greater than zero',
      };
    }

    // Get or create wallet
    const wallet = await getOrCreateWallet(user_id);

    // Calculate new balance
    const newBalance = wallet.balance + amount;

    // Create transaction record
    const transactionId = db.collection('wallet_transactions').doc().id;
    const transaction: WalletTransaction = {
      id: transactionId,
      user_id,
      type: WalletTransactionType.CREDIT,
      amount,
      balance_before: wallet.balance,
      balance_after: newBalance,
      reference,
      description,
      source,
      metadata: metadata || {},
      status: TransactionStatus.COMPLETED,
      created_at: admin.firestore.Timestamp.now(),
      completed_at: admin.firestore.Timestamp.now(),
    };

    // Update wallet and create transaction in a batch
    const batch = db.batch();

    const walletRef = db.collection('wallet_balances').doc(user_id);
    batch.update(walletRef, {
      balance: newBalance,
      updated_at: admin.firestore.Timestamp.now(),
      last_transaction_id: transactionId,
      total_deposits: admin.firestore.FieldValue.increment(amount),
    });

    const transactionRef = db.collection('wallet_transactions').doc(transactionId);
    batch.set(transactionRef, transaction);

    await batch.commit();

    // Update RTDB for real-time balance updates
    await updateRealtimeBalance(user_id, newBalance);

    console.log(`Wallet credited: ${user_id} +${amount} = ${newBalance}`);

    return {
      success: true,
      transaction_id: transactionId,
      new_balance: newBalance,
    };
  } catch (error) {
    console.error('Error crediting wallet:', error);
    return {
      success: false,
      error: 'Failed to credit wallet',
    };
  }
}

/**
 * Debit user wallet (deduct funds)
 */
export async function debitWallet(
  request: DebitWalletRequest
): Promise<DebitWalletResponse> {
  const { user_id, amount, reference, description, metadata } = request;

  try {
    // Validate amount
    if (amount <= 0) {
      return {
        success: false,
        error: 'Amount must be greater than zero',
      };
    }

    // Get wallet
    const wallet = await getWallet(user_id);
    if (!wallet) {
      return {
        success: false,
        error: 'Wallet not found',
      };
    }

    // Check sufficient balance
    if (wallet.balance < amount) {
      return {
        success: false,
        error: 'Insufficient wallet balance',
      };
    }

    // Calculate new balance
    const newBalance = wallet.balance - amount;

    // Create transaction record
    const transactionId = db.collection('wallet_transactions').doc().id;
    const transaction: WalletTransaction = {
      id: transactionId,
      user_id,
      type: WalletTransactionType.DEBIT,
      amount,
      balance_before: wallet.balance,
      balance_after: newBalance,
      reference,
      description,
      source: 'bill_payment',
      metadata: metadata || {},
      status: TransactionStatus.COMPLETED,
      created_at: admin.firestore.Timestamp.now(),
      completed_at: admin.firestore.Timestamp.now(),
    };

    // Update wallet and create transaction in a batch
    const batch = db.batch();

    const walletRef = db.collection('wallet_balances').doc(user_id);
    batch.update(walletRef, {
      balance: newBalance,
      updated_at: admin.firestore.Timestamp.now(),
      last_transaction_id: transactionId,
      total_debits: admin.firestore.FieldValue.increment(amount),
    });

    const transactionRef = db.collection('wallet_transactions').doc(transactionId);
    batch.set(transactionRef, transaction);

    await batch.commit();

    // Update RTDB for real-time balance updates
    await updateRealtimeBalance(user_id, newBalance);

    console.log(`Wallet debited: ${user_id} -${amount} = ${newBalance}`);

    return {
      success: true,
      transaction_id: transactionId,
      new_balance: newBalance,
    };
  } catch (error) {
    console.error('Error debiting wallet:', error);
    return {
      success: false,
      error: 'Failed to debit wallet',
    };
  }
}

/**
 * Refund user wallet (reverse a transaction)
 */
export async function refundWallet(
  userId: string,
  amount: number,
  originalTransactionId: string,
  reason: string
): Promise<CreditWalletResponse> {
  return creditWallet({
    user_id: userId,
    amount,
    reference: `refund-${originalTransactionId}`,
    description: `Refund: ${reason}`,
    source: 'refund',
    metadata: {
      original_transaction_id: originalTransactionId,
      reason,
    },
  });
}

/**
 * Update real-time balance in RTDB
 */
async function updateRealtimeBalance(
  userId: string,
  balance: number
): Promise<void> {
  try {
    const rtdb = admin.database();
    const balanceRef = rtdb.ref(`wallet_balance_updates/${userId}`);

    await balanceRef.set({
      balance,
      last_updated: admin.database.ServerValue.TIMESTAMP,
    });
  } catch (error) {
    console.error('Error updating realtime balance:', error);
    // Don't throw - RTDB update failure shouldn't fail the transaction
  }
}

// ============================================================================
// PROFIT CALCULATIONS
// ============================================================================

/**
 * Get profit settings for a bill category
 */
export async function getProfitSettings(
  category: BillCategory,
  provider?: string
): Promise<BillProfitSettings | null> {
  try {
    const settingsRef = db.collection('bill_profit_settings').doc(category);
    const settingsDoc = await settingsRef.get();

    if (!settingsDoc.exists) {
      return null;
    }

    const settings = settingsDoc.data() as BillProfitSettings;

    // Check for provider-specific settings
    if (provider && settings.provider_specific && settings.provider_specific[provider]) {
      return {
        ...settings,
        ...settings.provider_specific[provider],
      };
    }

    return settings;
  } catch (error) {
    console.error('Error fetching profit settings:', error);
    return null;
  }
}

/**
 * Calculate profit for a bill payment
 * NOW INCLUDES: Platform profit + API discount
 */
export async function calculateProfit(
  request: ProfitCalculationRequest
): Promise<ProfitCalculationResponse> {
  const { bill_amount, category } = request;

  try {
    // Get admin settings for profit configuration
    const adminSettingsRef = db.collection('admin_settings').doc('default');
    const adminSettingsDoc = await adminSettingsRef.get();
    
    if (!adminSettingsDoc.exists) {
      throw new Error('Admin settings not configured');
    }

    const adminSettings = adminSettingsDoc.data();
    
    // Get profit config based on category
    let profitConfig;
    switch (category) {
      case BillCategory.AIRTIME:
        profitConfig = adminSettings!.airtime_profit_config;
        break;
      case BillCategory.DATA:
        profitConfig = adminSettings!.data_profit_config;
        break;
      case BillCategory.ELECTRICITY:
        profitConfig = adminSettings!.electricity_profit_config;
        break;
      case BillCategory.CABLE_TV:
        profitConfig = adminSettings!.cable_tv_profit_config;
        break;
      case BillCategory.BETTING:
        // Use data profit config for betting (similar to other bill payments)
        profitConfig = adminSettings!.data_profit_config;
        break;
      case BillCategory.RECHARGE_CARD:
        // Use data profit config for recharge cards (similar product)
        profitConfig = adminSettings!.data_profit_config;
        break;
      default:
        throw new Error(`Unknown bill category: ${category}`);
    }

    if (!profitConfig) {
      throw new Error(`Profit configuration not found for ${category}`);
    }

    // ========================================================================
    // CALCULATE PLATFORM MARKUP (what we charge customer above bill cost)
    // ========================================================================
    let platformProfit = 0;
    if (profitConfig.profit_mode === 'percentage') {
      platformProfit = (bill_amount * profitConfig.profit_value) / 100;
    } else {
      platformProfit = profitConfig.profit_value;
    }

    // ========================================================================
    // CALCULATE API DISCOUNT (discount we receive from StroWallet)
    // ========================================================================
    let apiDiscount = 0;
    if (profitConfig.api_discount_mode && profitConfig.api_discount_value) {
      if (profitConfig.api_discount_mode === 'percentage') {
        apiDiscount = (bill_amount * profitConfig.api_discount_value) / 100;
      } else {
        apiDiscount = profitConfig.api_discount_value;
      }
    }

    // ========================================================================
    // TOTAL PROFIT = Platform Markup + API Discount
    // ========================================================================
    const totalProfit = platformProfit + apiDiscount;
    const totalCharged = bill_amount + platformProfit;

    console.log(`Profit Calculation for ${category}:`);
    console.log(`  Bill Amount: ₦${bill_amount}`);
    console.log(`  Platform Profit: ₦${platformProfit} (${profitConfig.profit_mode}: ${profitConfig.profit_value})`);
    console.log(`  API Discount: ₦${apiDiscount} (${profitConfig.api_discount_mode}: ${profitConfig.api_discount_value || 0})`);
    console.log(`  Total Profit: ₦${totalProfit}`);
    console.log(`  Customer Pays: ₦${totalCharged}`);
    console.log(`  Cost to Us: ₦${bill_amount - apiDiscount}`);

    return {
      profit_amount: Math.round(platformProfit),
      api_discount_amount: Math.round(apiDiscount),
      total_profit: Math.round(totalProfit),
      total_charged: Math.round(totalCharged),
      profit_mode: profitConfig.profit_mode as ProfitMode,
      profit_value: profitConfig.profit_value,
      api_discount_mode: profitConfig.api_discount_mode as ProfitMode,
      api_discount_value: profitConfig.api_discount_value,
    };
  } catch (error) {
    console.error('Error calculating profit:', error);
    throw new Error('Failed to calculate profit');
  }
}

// ============================================================================
// BILL PAYMENT TRANSACTIONS
// ============================================================================

/**
 * Create bill payment transaction record
 */
export async function createBillPaymentTransaction(
  request: ProcessBillPaymentRequest,
  profit: ProfitCalculationResponse,
  status: TransactionStatus = TransactionStatus.PENDING
): Promise<string> {
  try {
    const transactionId = db.collection('bill_payment_transactions').doc().id;

    const transaction: BillPaymentTransaction = {
      id: transactionId,
      user_id: request.user_id,
      category: request.category,
      provider: request.provider,
      recipient: request.recipient,
      amount: request.amount,
      profit: profit.profit_amount,
      total_charged: profit.total_charged,
      ...(request.variation_code && { variation_code: request.variation_code }), // Only include if defined
      status,
      metadata: request.metadata || {},
      created_at: admin.firestore.Timestamp.now(),
      updated_at: admin.firestore.Timestamp.now(),
    };

    await db.collection('bill_payment_transactions').doc(transactionId).set(transaction);

    console.log(`Bill payment transaction created: ${transactionId}`);

    return transactionId;
  } catch (error) {
    console.error('Error creating bill payment transaction:', error);
    throw new Error('Failed to create transaction record');
  }
}

/**
 * Update bill payment transaction status
 */
export async function updateBillPaymentTransaction(
  transactionId: string,
  updates: Partial<BillPaymentTransaction>
): Promise<void> {
  try {
    const transactionRef = db.collection('bill_payment_transactions').doc(transactionId);

    await transactionRef.update({
      ...updates,
      updated_at: admin.firestore.Timestamp.now(),
    });

    // Update RTDB for real-time status updates
    if (updates.status) {
      await updateRealtimeTransactionStatus(transactionId, updates.status);
    }

    console.log(`Transaction updated: ${transactionId}`);
  } catch (error) {
    console.error('Error updating transaction:', error);
    throw new Error('Failed to update transaction');
  }
}

/**
 * Update real-time transaction status in RTDB
 */
async function updateRealtimeTransactionStatus(
  transactionId: string,
  status: TransactionStatus
): Promise<void> {
  try {
    const rtdb = admin.database();
    const statusRef = rtdb.ref(`bill_transaction_status/${transactionId}`);

    await statusRef.set({
      status,
      last_updated: admin.database.ServerValue.TIMESTAMP,
    });
  } catch (error) {
    console.error('Error updating realtime transaction status:', error);
    // Don't throw - RTDB update failure shouldn't fail the transaction
  }
}

// ============================================================================
// SYSTEM LEDGER
// ============================================================================

/**
 * Record system ledger entry for profit tracking
 * NOW INCLUDES: API discount tracking
 */
export async function recordLedgerEntry(
  transactionId: string,
  category: BillCategory,
  provider: string,
  billAmount: number,
  userCharged: number,
  profitAmount: number,
  profitMode: ProfitMode,
  profitValue: number,
  apiDiscountAmount?: number, // NEW
  apiDiscountMode?: ProfitMode, // NEW
  apiDiscountValue?: number // NEW
): Promise<void> {
  try {
    const ledgerId = db.collection('system_ledger').doc().id;

    const totalProfit = profitAmount + (apiDiscountAmount || 0);

    const ledgerEntry: any = {
      id: ledgerId,
      transaction_id: transactionId,
      category,
      provider,
      bill_amount: billAmount,
      user_charged: userCharged,
      profit_amount: profitAmount, // Platform markup
      api_discount_amount: apiDiscountAmount || 0, // API discount
      total_profit: totalProfit, // Total profit
      profit_mode: profitMode,
      profit_value: profitValue,
      created_at: admin.firestore.Timestamp.now(),
    };
    
    // Only add optional fields if they're defined
    if (apiDiscountMode !== undefined) {
      ledgerEntry.api_discount_mode = apiDiscountMode;
    }
    if (apiDiscountValue !== undefined) {
      ledgerEntry.api_discount_value = apiDiscountValue;
    }

    await db.collection('system_ledger').doc(ledgerId).set(ledgerEntry);

    console.log(`Ledger entry recorded: ${ledgerId} (Total Profit: ₦${totalProfit})`);
  } catch (error) {
    console.error('Error recording ledger entry:', error);
    // Don't throw - ledger failure shouldn't fail the transaction
  }
}

// ============================================================================
// VALIDATION HELPERS
// ============================================================================

/**
 * Check if user has sufficient balance
 */
export async function hasSufficientBalance(
  userId: string,
  requiredAmount: number
): Promise<{ sufficient: boolean; current_balance: number; error?: string }> {
  try {
    const wallet = await getWallet(userId);

    if (!wallet) {
      return {
        sufficient: false,
        current_balance: 0,
        error: 'Wallet not found',
      };
    }

    return {
      sufficient: wallet.balance >= requiredAmount,
      current_balance: wallet.balance,
    };
  } catch (error) {
    console.error('Error checking balance:', error);
    return {
      sufficient: false,
      current_balance: 0,
      error: 'Failed to check balance',
    };
  }
}

/**
 * Check minimum wallet balance requirement
 */
export async function checkMinimumBalance(
  userId: string
): Promise<{ meets_minimum: boolean; current_balance: number; minimum_required: number }> {
  try {
    const wallet = await getWallet(userId);
    const settingsRef = db.collection('admin_settings').doc('bill_payment_settings');
    const settingsDoc = await settingsRef.get();

    const minimumBalance = settingsDoc.exists
      ? settingsDoc.data()!.minimum_wallet_balance || 0
      : 0;

    return {
      meets_minimum: wallet ? wallet.balance >= minimumBalance : false,
      current_balance: wallet?.balance || 0,
      minimum_required: minimumBalance,
    };
  } catch (error) {
    console.error('Error checking minimum balance:', error);
    throw new Error('Failed to check minimum balance');
  }
}

// ============================================================================
// EXPORTS
// ============================================================================

// Functions are already exported above with export keyword
