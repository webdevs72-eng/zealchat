/**
 * Transaction Type Definitions
 * 
 * Canonical types for bill payment transactions
 */

import { Timestamp } from 'firebase-admin/firestore';
import { BillType } from '../constants/billTypes';
import { TransactionStatus, Environment } from '../constants/statuses';
import { ProviderId } from '../constants/providers';

/**
 * Complete bill transaction document
 */
export interface BillTransaction {
  transactionId: string;
  idempotencyKey: string;
  userId: string;
  billType: BillType;
  providerId: ProviderId;
  environment: Environment;
  
  // Amounts (all in Naira)
  amount: number;                // Original bill amount
  discountAmount: number;        // ZealPoints discount
  payableAmount: number;         // amount - discountAmount
  profitAmount: number;          // Platform profit
  totalCharged: number;          // payableAmount + profitAmount (debited from wallet)
  
  // Recipient & Product Details
  recipient: string;             // Phone number, meter number, smartcard number, etc.
  variationCode: string | null;  // Plan/package code (data plans, TV bouquets, etc.)
  
  // Status & Response
  status: TransactionStatus;
  needsReview: boolean;          // True if no response rule matched
  matchedRuleId: string | null;  // Response rule that matched
  providerReference: string | null;  // Provider's transaction reference
  rawResponse: Record<string, any> | string | null;  // Complete provider response
  errorMessage: string | null;
  
  // ZealPoints
  pointsEarned: number;
  pointsRedeemed: number;
  
  // Metadata (bill-specific extra data)
  metadata: Record<string, any>;
  
  // Timestamps
  createdAt: Timestamp;
  updatedAt: Timestamp;
  completedAt: Timestamp | null;
}

/**
 * Request to create a new bill payment transaction
 */
export interface CreateTransactionRequest {
  userId: string;
  billType: BillType;
  recipient: string;
  amount: number;
  variationCode?: string | null;
  pointsToRedeem?: number;
  pin: string;
  idempotencyKey: string;
  metadata?: Record<string, any>;
}

/**
 * Response from processBillPayment Cloud Function
 */
export interface ProcessBillPaymentResponse {
  success: boolean;
  transactionId: string;
  status: TransactionStatus;
  message: string;
  needsReview?: boolean;
  error?: string;
}

/**
 * Transaction list item (for history screens)
 */
export interface TransactionListItem {
  transactionId: string;
  billType: BillType;
  recipient: string;
  amount: number;
  totalCharged: number;
  status: TransactionStatus;
  createdAt: Timestamp;
  providerReference: string | null;
}

/**
 * Transaction receipt (for receipt screen)
 */
export interface TransactionReceipt extends BillTransaction {
  billTypeDisplayName: string;
  statusDisplayName: string;
  formattedAmount: string;
  formattedDate: string;
}
