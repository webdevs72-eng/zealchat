/// Canonical Firestore Collection Names
/// 
/// NEVER use string literals - always import from this file
class Collections {
  // Bill Payment Collections (NEW)
  static const billTransactions = 'billTransactions';
  static const providerConfigs = 'providerConfigs';
  static const billRoutingRules = 'billRoutingRules';
  static const responseRules = 'responseRules';
  static const responseReviewQueue = 'responseReviewQueue';
  
  // Wallet Collections (EXISTING)
  static const wallets = 'wallet_balances';
  static const walletLedger = 'walletLedger';
  static const walletTransactions = 'wallet_transactions';
  
  // ZealPoints Collections
  static const zealPointsBalances = 'zealpoint_balances';
  static const zealPointsLedger = 'zealPointsLedger';
  static const zealPointsTransactions = 'zealpoint_transactions';
  
  // User & Auth
  static const users = 'users';
  static const profiles = 'profiles';
  
  // Beneficiaries
  static const beneficiaries = 'beneficiaries';
  static const savedBeneficiaries = 'saved_beneficiaries';
  
  // Admin
  static const adminSettings = 'admin_settings';
  
  // Legacy (for migration period)
  static const legacyBillTransactions = 'bill_payment_transactions';
}

/// Admin Settings Document IDs
class AdminSettingsDocs {
  static const billPayment = 'bill_payment_settings';
  static const zealPoints = 'zealpoint_settings';
  static const profitConfig = 'profit_settings';
  static const vtuNg = 'vtu_ng';
  static const payscribe = 'payscribe';
  static const stroWallet = 'strowallet_config';
}
