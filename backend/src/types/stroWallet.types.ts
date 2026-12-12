/**
 * StroWallet API TypeScript Type Definitions
 * 
 * Complete type definitions for StroWallet bill payment system
 * API Documentation: https://strowallet.readme.io/
 */

import type { firestore } from 'firebase-admin';

// ============================================================================
// ENUMS
// ============================================================================

export enum BillCategory {
  AIRTIME = 'airtime',
  DATA = 'data',
  CABLE_TV = 'cable',
  ELECTRICITY = 'electricity',
  EDUCATION = 'education',
  BETTING = 'betting',
  RECHARGE_CARD = 'recharge_pin',
  AIRTIME_TO_CASH = 'airtime_to_cash',
}

export enum MobileNetwork {
  MTN = 'mtn',
  AIRTEL = 'airtel',
  GLO = 'glo',
  NINE_MOBILE = 'etisalat', // Changed from '9mobile' to 'etisalat' per StroWallet API
}

export enum DataServiceId {
  MTN_DATA = 'mtn-data',
  AIRTEL_DATA = 'airtel-data',
  GLO_DATA = 'glo-data',
  ETISALAT_DATA = 'etisalat-data',
  SPECTRANET = 'spectranet',
  SMILE_DIRECT = 'smile-direct',
}

export enum CableTVProvider {
  DSTV = 'dstv',
  GOTV = 'gotv',
  STARTIMES = 'startimes',
  SHOWMAX = 'showmax',
}

export enum ElectricityProvider {
  IKEJA_ELECTRIC = 'ikeja-electric',
  EKO_ELECTRIC = 'eko-electric',
  KANO_ELECTRIC = 'kano-electric',
  PORTHARCOURT_ELECTRIC = 'portharcourt-electric',
  JOS_ELECTRIC = 'jos-electric',
  KADUNA_ELECTRIC = 'kaduna-electric',
  ABUJA_ELECTRIC = 'abuja-electric',
  IBADAN_ELECTRIC = 'ibadan-electric',
  ENUGU_ELECTRIC = 'enugu-electric',
  BENIN_ELECTRIC = 'benin-electric',
  ABA_ELECTRIC = 'aba-electric',
  YOLA_ELECTRIC = 'yola-electric',
}

export enum MeterType {
  PREPAID = 'prepaid',
  POSTPAID = 'postpaid',
}

export enum VirtualAccountBank {
  NOMBA_MFB = 'nomba',
  PAGA = 'paga',
  STERLING = 'sterling',
  FIDELITY = 'fidelity',
}

export enum TransactionStatus {
  PENDING = 'pending',
  PROCESSING = 'processing',
  COMPLETED = 'completed',
  FAILED = 'failed',
  REFUNDED = 'refunded',
  TIMEOUT = 'timeout',
}

export enum WalletTransactionType {
  DEPOSIT = 'deposit',
  DEBIT = 'debit',
  REFUND = 'refund',
  CREDIT = 'credit',
}

export enum ProfitMode {
  PERCENTAGE = 'percentage',
  FIXED = 'fixed',
  HYBRID = 'hybrid',
}

export enum Environment {
  SANDBOX = 'sandbox',
  PRODUCTION = 'production',
}

// ============================================================================
// CONFIGURATION TYPES
// ============================================================================

export interface StroWalletConfig {
  public_key: string;
  environment: Environment;
  webhook_secret?: string;
  default_bank: VirtualAccountBank;
  last_updated: firestore.Timestamp;
  updated_by: string;
}

export interface BillPaymentSettings {
  bill_payment_enabled: boolean;
  maintenance_mode: boolean;
  minimum_wallet_balance: number;
  maximum_transaction_amount: number;
  default_profit_percentage: number;
  default_profit_amount: number;
  profit_mode: ProfitMode;
  transactions_per_minute: number;
  transactions_per_hour: number;
  max_concurrent_transactions: number;
  last_updated: firestore.Timestamp;
  updated_by: string;
}

// ============================================================================
// VIRTUAL ACCOUNT TYPES
// ============================================================================

export interface CreateVirtualAccountRequest {
  public_key: string;
  email: string;
  account_name: string;
  phone: string;
  webhook_url: string;
  mode?: string; // 'sandbox' for testing
  developer_code?: string;
}

export interface CreateVirtualAccountResponse {
  status: 'success' | 'failed';
  message?: string;
  account_number?: string;
  account_name?: string;
  bank_name?: string;
  bank_code?: string;
  email?: string;
  phone?: string;
  error?: string;
}

export interface VirtualAccount {
  id: string;
  user_id: string;
  account_number: string;
  account_name: string;
  bank_name: string;
  bank_code?: string;
  email: string;
  phone: string;
  status: 'active' | 'suspended' | 'closed';
  created_at: firestore.Timestamp;
  updated_at: firestore.Timestamp;
  total_deposits: number;
  deposit_count: number;
  last_deposit_at?: firestore.Timestamp;
}

// ============================================================================
// WEBHOOK TYPES
// ============================================================================

export interface StroWalletWebhookPayload {
  sessionId: string;
  accountNumber: string;
  tranRemarks: string;
  transactionAmount: number;
  settledAmount: number;
  feeAmount: number;
  vatAmount: number;
  currency: string;
  initiationTranRef: string;
  settlementId: string;
  sourceAccountNumber: string;
  sourceAccountName: string;
  sourceBankName: string;
  channelId: string;
  tranDateTime: string;
}

export interface WebhookVerificationResult {
  isValid: boolean;
  payload?: StroWalletWebhookPayload;
  error?: string;
}

// ============================================================================
// WALLET TYPES
// ============================================================================

export interface Wallet {
  user_id: string;
  balance: number;
  currency: 'NGN';
  created_at: firestore.Timestamp;
  updated_at: firestore.Timestamp;
  last_transaction_id?: string;
  total_deposits: number;
  total_debits: number;
  total_refunds: number;
}

export interface WalletTransaction {
  id: string;
  user_id: string;
  type: WalletTransactionType;
  amount: number;
  balance_before: number;
  balance_after: number;
  reference: string;
  description: string;
  source: 'virtual_account' | 'bill_payment' | 'refund' | 'admin_credit';
  metadata: {
    session_id?: string;
    source_account?: string;
    source_bank?: string;
    transaction_id?: string;
    [key: string]: any;
  };
  status: TransactionStatus;
  created_at: firestore.Timestamp;
  completed_at?: firestore.Timestamp;
}

export interface CreditWalletRequest {
  user_id: string;
  amount: number;
  reference: string;
  description: string;
  source: 'virtual_account' | 'admin_credit' | 'refund';
  metadata?: Record<string, any>;
}

export interface CreditWalletResponse {
  success: boolean;
  transaction_id?: string;
  new_balance?: number;
  error?: string;
}

export interface DebitWalletRequest {
  user_id: string;
  amount: number;
  reference: string;
  description: string;
  metadata?: Record<string, any>;
}

export interface DebitWalletResponse {
  success: boolean;
  transaction_id?: string;
  new_balance?: number;
  error?: string;
}

// ============================================================================
// BILL PAYMENT TYPES
// ============================================================================

export interface CheckBalanceRequest {
  public_key: string;
}

export interface CheckBalanceResponse {
  status: 'success' | 'failed';
  balance?: number;
  currency?: string;
  error?: string;
}

// Airtime
export interface BuyAirtimeRequest {
  public_key: string;
  phone: string;
  amount: string;
  service_name: string; // "mtn", "glo", "airtel", "etisalat"
}

export interface BuyAirtimeResponse {
  status: 'success' | 'failed';
  reference?: string;
  message?: string;
  error?: string;
}

// Data
export interface GetDataPlansRequest {
  public_key: string;
  service_name: DataServiceId;
}

export interface DataPlan {
  variation_code: string;
  name: string;
  amount: number;
  validity?: string;
  description?: string;
}

export interface GetDataPlansResponse {
  status: 'success' | 'failed';
  plans?: DataPlan[];
  error?: string;
}

export interface BuyDataRequest {
  public_key: string;
  phone: string;
  service_id: DataServiceId;
  variation_code: string;
  amount: string;
}

export interface BuyDataResponse {
  status: 'success' | 'failed';
  reference?: string;
  message?: string;
  error?: string;
}

// Cable TV
export interface GetCableTVPlansRequest {
  public_key: string;
  service_id: CableTVProvider;
}

export interface CableTVPlan {
  variation_code: string;
  name: string;
  amount: number;
  validity?: string;
}

export interface GetCableTVPlansResponse {
  status: 'success' | 'failed';
  plans?: CableTVPlan[];
  error?: string;
}

export interface VerifySmartCardRequest {
  public_key: string;
  service_id: CableTVProvider;
  smartcard_number: string;
}

export interface VerifySmartCardResponse {
  status: 'success' | 'failed';
  customer_name?: string;
  customer_number?: string;
  error?: string;
}

export interface SubscribeCableTVRequest {
  public_key: string;
  service_id: CableTVProvider;
  smartcard_number: string;
  variation_code: string;
  amount: string;
  phone: string;
}

export interface SubscribeCableTVResponse {
  status: 'success' | 'failed';
  reference?: string;
  message?: string;
  error?: string;
}

// Electricity
export interface VerifyMeterRequest {
  public_key: string;
  service_id: ElectricityProvider;
  meter_number: string;
  meter_type: MeterType;
}

export interface VerifyMeterResponse {
  status: 'success' | 'failed';
  customer_name?: string;
  customer_address?: string;
  meter_number?: string;
  error?: string;
}

export interface BuyElectricityRequest {
  public_key: string;
  meter_number: string;
  service_id: ElectricityProvider;
  variation_code: MeterType;
  amount: string;
  phone: string;
}

export interface BuyElectricityResponse {
  status: 'success' | 'failed';
  token?: string;
  reference?: string;
  message?: string;
  error?: string;
}

// ============================================================================
// BILL PAYMENT TRANSACTION TYPES
// ============================================================================

export interface BillPaymentTransaction {
  id: string;
  user_id: string;
  category: BillCategory;
  provider: string;
  recipient: string; // phone, smartcard, meter number
  amount: number;
  profit: number;
  total_charged: number;
  variation_code?: string;
  status: TransactionStatus;
  strowallet_reference?: string; // Legacy - kept for backward compatibility
  payscribe_reference?: string; // New Payscribe reference
  token?: string; // For electricity
  error_message?: string;
  metadata: {
    network?: MobileNetwork;
    service_id?: string;
    plan_name?: string;
    customer_name?: string;
    [key: string]: any;
  };
  created_at: firestore.Timestamp;
  updated_at: firestore.Timestamp;
  completed_at?: firestore.Timestamp;
}

export interface ProcessBillPaymentRequest {
  user_id: string;
  category: BillCategory;
  provider: string;
  recipient: string;
  amount: number;
  variation_code?: string;
  metadata?: Record<string, any>;
}

export interface ProcessBillPaymentResponse {
  success: boolean;
  transaction_id?: string;
  status?: TransactionStatus;
  reference?: string;
  token?: string;
  error?: string;
}

// ============================================================================
// BILL PRODUCTS & CATEGORIES
// ============================================================================

export interface BillProduct {
  id: string;
  category: BillCategory;
  provider: string;
  name: string;
  variation_code: string;
  amount: number;
  validity?: string;
  description?: string;
  enabled: boolean;
  created_at: firestore.Timestamp;
  updated_at: firestore.Timestamp;
}

export interface BillCategoryInfo {
  id: string;
  name: string;
  icon_url?: string;
  enabled: boolean;
  sort_order: number;
  networks?: string[];
  providers?: string[];
}

// ============================================================================
// PROFIT SETTINGS
// ============================================================================

export interface BillProfitSettings {
  category: BillCategory;
  profit_mode: ProfitMode;
  profit_value: number; // percentage or fixed amount
  min_profit?: number;
  max_profit?: number;
  provider_specific?: Record<string, {
    profit_mode: ProfitMode;
    profit_value: number;
  }>;
  updated_at: firestore.Timestamp;
  updated_by: string;
}

export interface ProfitCalculationRequest {
  bill_amount: number;
  category: BillCategory;
  provider?: string;
}

export interface ProfitCalculationResponse {
  profit_amount: number; // Platform markup profit
  api_discount_amount: number; // API discount we receive
  total_profit: number; // profit_amount + api_discount_amount
  total_charged: number; // Amount customer pays
  profit_mode: ProfitMode;
  profit_value: number;
  api_discount_mode?: ProfitMode; // NEW: API discount mode
  api_discount_value?: number; // NEW: API discount value
}

// ============================================================================
// SYSTEM LEDGER
// ============================================================================

export interface SystemLedgerEntry {
  id: string;
  transaction_id: string;
  category: BillCategory;
  provider: string;
  bill_amount: number;
  user_charged: number;
  profit_amount: number; // Platform markup
  api_discount_amount: number; // NEW: API discount
  total_profit: number; // NEW: Total profit (markup + api discount)
  profit_mode: ProfitMode;
  profit_value: number;
  api_discount_mode?: ProfitMode; // NEW
  api_discount_value?: number; // NEW
  created_at: firestore.Timestamp;
}

// ============================================================================
// ADMIN TYPES
// ============================================================================

export interface Admin {
  id: string;
  email: string;
  role: 'super_admin' | 'admin' | 'support';
  permissions: string[];
  created_at: firestore.Timestamp;
  last_login?: firestore.Timestamp;
}

export interface AdminActivityLog {
  id: string;
  admin_id: string;
  admin_email: string;
  action: string;
  details: Record<string, any>;
  ip_address?: string;
  user_agent?: string;
  timestamp: firestore.Timestamp;
}

// ============================================================================
// REALTIME DATABASE TYPES
// ============================================================================

export interface RTDBWalletBalance {
  balance: number;
  last_updated: number; // timestamp
}

export interface RTDBDepositNotification {
  amount: number;
  account_number: string;
  source_account: string;
  source_bank: string;
  timestamp: number;
  status: 'pending' | 'completed';
}

export interface RTDBTransactionStatus {
  status: TransactionStatus;
  last_updated: number;
  progress_percentage?: number;
  message?: string;
}

export interface RTDBBillPaymentProcessing {
  step: 'validating' | 'debiting' | 'processing' | 'completing' | 'refunding';
  message: string;
  timestamp: number;
}

// ============================================================================
// HELPER TYPES
// ============================================================================

export interface RateLimitCheck {
  allowed: boolean;
  current_count: number;
  limit: number;
  reset_at: number;
}

export interface ValidationResult {
  isValid: boolean;
  error?: string;
}

export interface PaginationOptions {
  limit: number;
  offset?: number;
  orderBy?: string;
  orderDirection?: 'asc' | 'desc';
}

export interface PaginatedResponse<T> {
  data: T[];
  total: number;
  limit: number;
  offset: number;
  has_more: boolean;
}

// ============================================================================
// API ERROR TYPES
// ============================================================================

export interface StroWalletError {
  status: 'failed';
  message: string;
  error: string;
  code?: string;
}

export interface APIError {
  code: string;
  message: string;
  details?: any;
}

// ============================================================================
// CLOUD FUNCTION REQUEST/RESPONSE TYPES
// ============================================================================

export interface CreateVirtualAccountCallableRequest {
  email?: string;
  account_name?: string;
  phone?: string;
  bank?: VirtualAccountBank;
}

export interface CreateVirtualAccountCallableResponse {
  success: boolean;
  account_number?: string;
  account_name?: string;
  bank_name?: string;
  error?: string;
}

export interface GetWalletBalanceCallableResponse {
  success: boolean;
  balance?: number;
  currency?: string;
  error?: string;
}

export interface ProcessBillPaymentCallableRequest {
  category: BillCategory;
  provider: string;
  recipient: string;
  amount: number;
  variation_code?: string;
}

export interface ProcessBillPaymentCallableResponse {
  success: boolean;
  transaction_id?: string;
  status?: TransactionStatus;
  reference?: string;
  token?: string;
  new_balance?: number;
  error?: string;
}

// ============================================================================
// PHASE 2 SPECIFIC TYPES
// ============================================================================

export interface SyncBillCategoriesRequest {
  force_sync?: boolean;
}

export interface SyncBillCategoriesResponse {
  success: boolean;
  synced_count: number;
  categories: string[];
  error?: string;
}

export interface GetBillProductsCallableRequest {
  category: BillCategory;
  provider?: string;
}

export interface GetBillProductsCallableResponse {
  success: boolean;
  products?: BillProduct[];
  last_synced?: number;
  error?: string;
}

export interface ValidateBillCustomerCallableRequest {
  category: BillCategory;
  provider: string;
  customer_id: string; // phone, smartcard, or meter number
  meter_type?: MeterType; // Only for electricity
}

export interface ValidateBillCustomerCallableResponse {
  success: boolean;
  is_valid?: boolean;
  customer_name?: string;
  customer_details?: Record<string, any>;
  error?: string;
}

export interface PurchaseAirtimeCallableRequest {
  phone: string;
  amount: number;
  network: MobileNetwork;
  pin?: string; // 4-digit transaction PIN
  zealpoints_to_use?: number; // Optional: Points to use for discount
}

export interface PurchaseAirtimeCallableResponse {
  success: boolean;
  transaction_id?: string;
  reference?: string;
  status?: TransactionStatus;
  new_balance?: number;
  zealpoints_used?: number; // Points actually used
  zealpoint_discount?: number; // Discount amount in Naira
  requires_review?: boolean; // Transaction needs admin review
  error?: string;
}

export interface PurchaseDataCallableRequest {
  phone: string;
  service_id: DataServiceId;
  variation_code: string;
  amount: number;
  pin?: string; // 4-digit transaction PIN
  zealpoints_to_use?: number; // Optional: Points to use for discount
}

export interface PurchaseDataCallableResponse {
  success: boolean;
  transaction_id?: string;
  reference?: string;
  status?: TransactionStatus;
  new_balance?: number;
  plan_name?: string;
  zealpoints_used?: number; // Points actually used
  zealpoint_discount?: number; // Discount amount in Naira
  requires_review?: boolean; // Transaction needs admin review
  error?: string;
}

export interface PurchaseCableTVCallableRequest {
  smartcard_number: string;
  service_id: CableTVProvider;
  variation_code: string;
  plan_name?: string; // Optional plan name (from UI)
  amount: number;
  phone?: string; // Optional
  customer_name: string; // Required from validation
  pin: string; // Required for security
  zealpoints_to_use?: number; // Optional ZealPoints to redeem
}

export interface PurchaseCableTVCallableResponse {
  success: boolean;
  transaction_id?: string;
  reference?: string;
  status?: TransactionStatus;
  new_balance?: number;
  plan_name?: string;
  requires_review?: boolean; // Indicates webhook confirmation pending
  message?: string; // User-friendly message
  error?: string;
}

export interface PurchaseElectricityCallableRequest {
  meter_number: string;
  service_id: ElectricityProvider;
  meter_type: MeterType;
  amount: number;
  phone?: string; // Optional
  customer_name: string; // Required from validation
  pin: string; // Required for security
  zealpoints_to_use?: number; // Optional ZealPoints to redeem
}

export interface PurchaseElectricityCallableResponse {
  success: boolean;
  transaction_id?: string;
  reference?: string;
  token?: string;
  status?: TransactionStatus;
  new_balance?: number;
  requires_review?: boolean;
  message?: string; // User-friendly message
  error?: string;
}

export interface BillProductCache {
  category: BillCategory;
  provider: string;
  products: BillProduct[];
  last_synced: firestore.Timestamp;
  expires_at: firestore.Timestamp;
}

export interface TransactionReceipt {
  transaction_id: string;
  user_id: string;
  category: BillCategory;
  provider: string;
  recipient: string;
  amount: number;
  profit: number;
  total_charged: number;
  status: TransactionStatus;
  reference?: string;
  token?: string;
  created_at: string;
  completed_at?: string;
}
