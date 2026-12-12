/**
 * Admin Settings Type Definitions (Extended)
 * 
 * Includes API discount rates and notification preferences
 */

import { Timestamp } from 'firebase-admin/firestore';

// ============================================================================
// Profit Configuration (Updated with API Discounts)
// ============================================================================

export enum ProfitMode {
  PERCENTAGE = 'percentage',
  FIXED = 'fixed',
}

export interface BillTypeProfitConfig {
  // Platform profit (added to customer price)
  profit_mode: ProfitMode;
  profit_value: number; // Percentage or fixed amount
  
  // API discount (discount we receive from StroWallet)
  api_discount_mode: ProfitMode;
  api_discount_value: number; // Percentage or fixed amount
  
  // Calculated fields (for display)
  enabled?: boolean;
}

// ============================================================================
// Admin Notification Preferences
// ============================================================================

export interface AdminNotificationPreferences {
  // Deposit notifications
  deposit_success: boolean;
  deposit_failure: boolean;
  
  // Bill payment notifications (NEW)
  bill_payments: boolean; // All bill payment purchases
  
  // User activity notifications
  new_user_registration?: boolean;
  kyc_submission?: boolean;
  
  // System alerts
  low_strowallet_balance?: boolean;
  transaction_errors?: boolean;
}

// ============================================================================
// Admin Settings Document
// ============================================================================

export interface AdminSettings {
  // StroWallet API Configuration
  strowallet_public_key: string;
  strowallet_secret_key: string;
  
  // Feature toggles
  bill_payment_enabled: boolean;
  zealpoint_enabled?: boolean;
  
  // Profit settings per bill type
  airtime_profit_config: BillTypeProfitConfig;
  data_profit_config: BillTypeProfitConfig;
  electricity_profit_config: BillTypeProfitConfig;
  cable_tv_profit_config: BillTypeProfitConfig;
  
  // Notification preferences per admin
  admin_notifications?: Record<string, AdminNotificationPreferences>; // Key: admin user ID
  
  // System metadata
  last_updated: Timestamp;
  updated_by?: string; // Admin user ID
}

// ============================================================================
// Profit Calculation Result
// ============================================================================

export interface ProfitCalculation {
  original_amount: number; // What customer should pay to service provider
  platform_profit: number; // Our markup
  api_discount: number; // Discount from StroWallet
  total_profit: number; // platform_profit + api_discount
  customer_pays: number; // original_amount + platform_profit
  cost_to_us: number; // original_amount - api_discount
}

// ============================================================================
// API Request/Response Types
// ============================================================================

export interface UpdateProfitSettingsRequest {
  bill_type: 'airtime' | 'data' | 'electricity' | 'cable_tv';
  profit_config: Partial<BillTypeProfitConfig>;
}

export interface UpdateProfitSettingsResponse {
  success: boolean;
  updated_config: BillTypeProfitConfig;
}

export interface CalculateProfitRequest {
  bill_type: 'airtime' | 'data' | 'electricity' | 'cable_tv';
  amount: number;
}

export interface CalculateProfitResponse {
  calculation: ProfitCalculation;
}

export interface UpdateAdminNotificationPreferencesRequest {
  preferences: Partial<AdminNotificationPreferences>;
}

export interface UpdateAdminNotificationPreferencesResponse {
  success: boolean;
  preferences: AdminNotificationPreferences;
}
