/**
 * ZealChat Cloud Functions
 * 
 * This file exports all Cloud Functions for the ZealChat application.
 */

export { 
  sendFCMNotification, 
  sendFCMTopicNotification,
  cleanupOldNotifications 
} from './sendFCMNotification';

export {
  sendChatMessageNotification,
  sendChatNotificationOnUploadComplete,
  cleanupOldChatNotifications
} from './sendChatNotification';

// Bill Payment Functions (StroWallet)
export { createVirtualAccount } from './billPayment/createVirtualAccount';
export { stroWalletWebhook } from './billPayment/stroWalletWebhook';
export { getWalletBalance } from './billPayment/getWalletBalance';

// Checkout Payment Functions (StroWallet - Legacy)
export { generateCheckoutLink } from './checkout/generateCheckoutLink';
export { strowalletCheckoutWebhook } from './checkout/strowalletCheckoutWebhook';

// Payscribe Payment Functions (NEW)
export { payscribeVirtualAccountWebhook } from './checkout/payscribeVirtualAccountWebhook';

// Payscribe Customer Management
export { createPayscribeCustomer } from './customer/createPayscribeCustomer';
export { upgradePayscribeToTier1 } from './customer/upgradePayscribeToTier1';
export { getVirtualAccountDetails } from './customer/getVirtualAccountDetails';
export { migrateExistingTier1Users } from './customer/migrateExistingTier1Users';
export { syncVirtualAccount } from './customer/syncVirtualAccount';

// Phase 2: Bill Categories & Products
export { syncBillCategories, syncBillCategoriesManual } from './billPayment/syncBillCategories';
export { getBillProducts, getBillCategories, getBillProductById } from './billPayment/getBillProducts';
export { validateBillCustomer } from './billPayment/validateBillCustomer';

// Phase 2: Bill Payment Processing
export { purchaseAirtime } from './billPayment/purchaseAirtime';
export { purchaseData } from './billPayment/purchaseData';
export { purchaseCableTV } from './billPayment/purchaseCableTV';
export { purchaseElectricity } from './billPayment/purchaseElectricity';
export { fundBettingWallet } from './billPayment/fundBettingWallet';
export { printRechargePins } from './billPayment/printRechargePins';
export { convertAirtimeToCash } from './billPayment/convertAirtimeToCash';
export { validateElectricityMeter } from './billPayment/validateElectricityMeter';
export { validateCableSmartcard } from './billPayment/validateCableSmartcard';

// Phase 2: Bill Payment Lookup Functions (with caching)
export { fetchDataPlans } from './billPayment/fetchDataPlans';
export { fetchCableTVPlans } from './billPayment/fetchCableTVPlans';

// Phase 4: Admin Dashboard Functions
export { updateStroWalletConfig } from './admin/updateStroWalletConfig';
export { updatePayscribeConfig } from './admin/updatePayscribeConfig';
export { updateProfitSettings } from './admin/updateProfitSettings';
export { getTransactionReports } from './admin/getTransactionReports';
export { checkStroWalletBalance } from './admin/checkStroWalletBalance';
export { checkVTUNaijaBalance } from './admin/checkVTUNaijaBalance';
export { getDashboardStats } from './admin/getDashboardStats';
export { getCloudFunctionIP } from './admin/getCloudFunctionIP';
export { makeUserAdmin } from './admin/makeUserAdmin';
export { getAPILogs, getRecentErrors } from './admin/getAPILogs';
export { backfillDepositFees } from './admin/backfillDepositFees';

// Admin Notifications
export { onDepositSuccess, onDepositFailure } from './notifications/sendDepositNotifications';
export { onBillPaymentComplete } from './notifications/sendBillPaymentNotifications';
export { checkVTUBalanceScheduled } from './notifications/checkVTUBalanceScheduled';
export { onUserRegistration } from './notifications/sendUserRegistrationNotifications';
export { 
  onMerchantApplicationSubmitted,
  onMerchantApplicationReviewed 
} from './notifications/sendMerchantApplicationNotifications';
export { sendAnnouncement } from './notifications/sendAnnouncement';
export { processScheduledAnnouncements } from './notifications/processScheduledAnnouncements';

// PIN Security Functions
export { setPIN } from './pin/setPIN';
export { verifyPIN } from './pin/verifyPIN';
export { changePIN } from './pin/changePIN';
export { checkPINStatus } from './pin/checkPINStatus';
export { resetPIN } from './pin/resetPIN';

// ZealPoints Functions
export { getZealPointBalance } from './zealpoints/getZealPointBalance';
export { getZealPointTransactions } from './zealpoints/getZealPointTransactions';
export { calculateZealPointDiscount } from './zealpoints/calculateZealPointDiscount';
export { giftZealPoints } from './zealpoints/giftZealPoints';
export { revokeZealPoints } from './zealpoints/revokeZealPoints';
export { updateZealPointSettings } from './zealpoints/updateZealPointSettings';
export { getZealPointStats } from './zealpoints/getZealPointStats';

// Bank Transfer Functions
export { listBanks } from './transfer/listBanks';
export { resolveAccountNumber } from './transfer/resolveAccountNumber';
export { initiateTransfer } from './transfer/initiateTransfer';

// Peer-to-Peer Transfer (In-Chat Transfer)
export { chatTransfer } from './wallet/chatTransfer';

// Messaging Triggers
export { onMessageCreate } from './messaging/onMessageCreate';

// Admin Transaction Review Functions
export { approveTransaction } from './admin/approveTransaction';
export { rejectTransaction } from './admin/rejectTransaction';

// Error Logging Functions (Temp Errors)
export { getTempErrors, resolveTempError, getTempErrorStats } from './admin/getTempErrors';

// Test Functions
export { testBettingAPI } from './test/testBettingAPI';
export { testVTUngAPI } from './test/testVTUngAPI';

// Payscribe Webhook Handler
export { payscribeWebhook } from './webhooks/payscribeWebhook';

// ============================================================================
// CALL SYSTEM - LIVEKIT
// ============================================================================
// LiveKit Call Functions
export {
  createLiveKitToken,
  createCall,
  joinCall,
  endCall,
  rejectCall,
  cleanupStaleCalls,
  cleanupUserStaleCalls
} from './calls/livekitCallFunctions';

// LiveKit Missed Call Scheduler
export { checkLiveKitMissedCalls } from './calls/livekitMissedCallScheduler';

// Call System Messages (generic - works with any call system)
export { onCallStatusChange } from './calls/callSystemMessages';
