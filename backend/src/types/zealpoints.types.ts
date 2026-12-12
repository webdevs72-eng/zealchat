/**
 * ZealPoints System Type Definitions
 * 
 * ZealPoints are loyalty points users earn from bill payments
 * Can be used for discounts on future purchases
 */

import { Timestamp } from 'firebase-admin/firestore';

// ============================================================================
// ZealPoint Balance
// ============================================================================

export interface ZealPointBalance {
  user_id: string;
  balance: number; // Current available points
  total_earned: number; // Lifetime earned points
  total_spent: number; // Lifetime spent points
  total_gifted: number; // Total points received as gifts from admin
  total_revoked: number; // Total points revoked by admin
  last_updated: Timestamp;
  created_at: Timestamp;
}

// ============================================================================
// ZealPoint Transaction
// ============================================================================

export enum ZealPointTransactionType {
  EARNED = 'earned', // Points earned from bill payment
  SPENT = 'spent', // Points used for discount
  GIFTED = 'gifted', // Points gifted by admin
  REVOKED = 'revoked', // Points revoked by admin
  EXPIRED = 'expired', // Points expired (if expiration implemented)
}

export interface ZealPointTransaction {
  id?: string;
  user_id: string;
  type: ZealPointTransactionType;
  amount: number; // Positive for earned/gifted, negative for spent/revoked
  balance_before: number;
  balance_after: number;
  
  // Related to bill payment (for earned/spent types)
  bill_type?: 'airtime' | 'data' | 'electricity' | 'cable_tv';
  bill_transaction_id?: string;
  bill_amount?: number; // Original bill amount
  
  // For admin actions (gifted/revoked)
  admin_id?: string;
  admin_note?: string;
  
  description: string;
  created_at: Timestamp;
  metadata?: Record<string, any>;
}

// ============================================================================
// ZealPoint Settings (Admin Configuration)
// ============================================================================

export enum ZealPointEarnMode {
  PERCENTAGE = 'percentage', // Percentage of bill amount
  FIXED = 'fixed', // Fixed amount per transaction
}

export interface BillTypeZealPointConfig {
  enabled: boolean;
  earn_mode: ZealPointEarnMode;
  earn_value: number; // Percentage (e.g., 5 for 5%) or fixed amount
  min_points_earned?: number; // Minimum points to earn (for percentage mode)
  max_points_earned?: number; // Maximum points to earn (for percentage mode)
}

export interface ZealPointSettings {
  // Global settings
  system_enabled: boolean;
  allow_redemption: boolean; // Allow users to spend points
  
  // Redemption rules
  redemption_rate: number; // How many points = ₦1 (e.g., 10 points = ₦1)
  min_redemption_points: number; // Minimum points required to redeem
  max_redemption_percentage: number; // Max percentage of bill that can be paid with points (e.g., 50%)
  
  // Earning configuration per bill type
  airtime: BillTypeZealPointConfig;
  data: BillTypeZealPointConfig;
  electricity: BillTypeZealPointConfig;
  cable_tv: BillTypeZealPointConfig;
  
  // Statistics
  total_points_in_circulation: number;
  total_points_earned_all_time: number;
  total_points_spent_all_time: number;
  total_points_gifted_all_time: number;
  
  last_updated: Timestamp;
  updated_by?: string; // Admin user ID
}

// ============================================================================
// ZealPoint Daily Statistics
// ============================================================================

export interface ZealPointDailyStats {
  date: string; // Format: YYYY-MM-DD
  points_earned: number;
  points_spent: number;
  points_gifted: number;
  points_revoked: number;
  transactions_count: number;
  users_earned_count: number;
  users_spent_count: number;
  created_at: Timestamp;
  updated_at: Timestamp;
}

// ============================================================================
// API Request/Response Types
// ============================================================================

export interface GetZealPointBalanceRequest {
  user_id?: string; // Optional, defaults to authenticated user
}

export interface GetZealPointBalanceResponse {
  balance: number;
  total_earned: number;
  total_spent: number;
  total_gifted: number;
}

export interface GetZealPointTransactionsRequest {
  user_id?: string; // Optional, defaults to authenticated user
  limit?: number;
  start_after?: string; // Transaction ID for pagination
  type?: ZealPointTransactionType; // Filter by type
}

export interface GetZealPointTransactionsResponse {
  transactions: ZealPointTransaction[];
  has_more: boolean;
}

export interface GiftZealPointsRequest {
  user_id: string;
  amount: number;
  note?: string;
}

export interface GiftZealPointsResponse {
  success: boolean;
  new_balance: number;
  transaction_id: string;
}

export interface RevokeZealPointsRequest {
  user_id: string;
  amount: number;
  note?: string;
}

export interface RevokeZealPointsResponse {
  success: boolean;
  new_balance: number;
  transaction_id: string;
}

export interface UpdateZealPointSettingsRequest {
  system_enabled?: boolean;
  allow_redemption?: boolean;
  redemption_rate?: number;
  min_redemption_points?: number;
  max_redemption_percentage?: number;
  
  airtime?: Partial<BillTypeZealPointConfig>;
  data?: Partial<BillTypeZealPointConfig>;
  electricity?: Partial<BillTypeZealPointConfig>;
  cable_tv?: Partial<BillTypeZealPointConfig>;
}

export interface UpdateZealPointSettingsResponse {
  success: boolean;
  settings: ZealPointSettings;
}

export interface GetZealPointStatsRequest {
  date?: string; // Optional, defaults to today (YYYY-MM-DD)
  start_date?: string; // For date range
  end_date?: string;
}

export interface GetZealPointStatsResponse {
  today: {
    points_earned: number;
    points_spent: number;
    points_gifted: number;
    transactions_count: number;
  };
  total: {
    points_in_circulation: number;
    points_earned_all_time: number;
    points_spent_all_time: number;
    points_gifted_all_time: number;
  };
  daily_stats?: ZealPointDailyStats[];
}

export interface CalculateZealPointsEarnedRequest {
  bill_type: 'airtime' | 'data' | 'electricity' | 'cable_tv';
  bill_amount: number;
}

export interface CalculateZealPointsEarnedResponse {
  points_earned: number;
  config: BillTypeZealPointConfig;
}

export interface CalculateZealPointDiscountRequest {
  bill_amount: number;
  points_to_use: number;
}

export interface CalculateZealPointDiscountResponse {
  discount_amount: number; // Amount in Naira
  points_to_deduct: number; // Actual points that will be deducted
  final_bill_amount: number; // Bill amount after discount
  max_points_usable: number; // Maximum points that can be used for this bill
}
