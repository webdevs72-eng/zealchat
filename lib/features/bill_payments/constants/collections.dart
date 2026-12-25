/**
 * Firestore Collections Constants
 * 
 * Centralized collection names for bill payments
 */

class BillPaymentCollections {
  // Transactions
  static const String billPaymentTransactions = 'bill_payment_transactions';
  static const String walletTransactions = 'wallet_transactions';
  static const String walletBalances = 'wallet_balances';
  
  // Products & Plans
  static const String billPaymentCache = 'bill_payment_cache';
  
  // Configurations
  static const String paymentApiConfig = 'payment_api_config';
  static const String billPaymentSettings = 'settings';
  
  // Ledger
  static const String billPaymentLedger = 'bill_payment_ledger';
  
  // Users
  static const String users = 'users';
  
  // Notifications
  static const String notifications = 'notifications';
}

class BillPaymentSubcollections {
  // User specific
  static const String beneficiaries = 'beneficiaries';
  static const String favorites = 'favorites';
}
