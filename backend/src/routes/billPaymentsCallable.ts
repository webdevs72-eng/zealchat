/**
 * Bill Payment Callable Routes
 * Production-ready endpoints for 100k users
 * 
 * Features:
 * - Rate limiting (10 requests/min per user)
 * - Idempotency (prevents duplicate transactions)
 * - Full business logic from Cloud Functions
 * - Automatic error mapping
 */

import { Router } from 'express';
import { convertCallableToExpress } from '../utils/convertCallable';
import { billPaymentLimiter } from '../middleware/rateLimiter';
import { idempotencyMiddleware } from '../middleware/idempotency';

// Import bill payment callable functions
import { purchaseAirtime } from '../billPayment/purchaseAirtime';
import { purchaseData } from '../billPayment/purchaseData';
import { purchaseCableTV } from '../billPayment/purchaseCableTV';
import { purchaseElectricity } from '../billPayment/purchaseElectricity';
import { convertAirtimeToCash } from '../billPayment/convertAirtimeToCash';
import { fundBettingWallet } from '../billPayment/fundBettingWallet';
import { printRechargePins } from '../billPayment/printRechargePins';
import { validateBillCustomer } from '../billPayment/validateBillCustomer';
import { validateCableSmartcard } from '../billPayment/validateCableSmartcard';
import { validateElectricityMeter } from '../billPayment/validateElectricityMeter';
import { fetchDataPlans } from '../billPayment/fetchDataPlans';
import { fetchCableTVPlans } from '../billPayment/fetchCableTVPlans';
import { getBillProducts } from '../billPayment/getBillProducts';
import { getWalletBalance } from '../billPayment/getWalletBalance';
import { createVirtualAccount } from '../billPayment/createVirtualAccount';

const router = Router();

// Apply production middleware to all routes
router.use(billPaymentLimiter); // Rate limit: 10 requests/min per user
router.use(idempotencyMiddleware); // Prevent duplicate transactions

// ============================================================================
// MATCH FLUTTER APP PATHS EXACTLY - NO CHANGES NEEDED IN FLUTTER
// Flutter calls: 'bills/purchaseAirtime' → /api/v1/bills/purchaseAirtime
// ============================================================================

router.post('/purchaseAirtime', convertCallableToExpress(purchaseAirtime));
router.post('/purchaseData', convertCallableToExpress(purchaseData));
router.post('/purchaseElectricity', convertCallableToExpress(purchaseElectricity));
router.post('/payElectricity', convertCallableToExpress(purchaseElectricity)); // Alias
router.post('/purchaseCableTV', convertCallableToExpress(purchaseCableTV));
router.post('/payCableTv', convertCallableToExpress(purchaseCableTV)); // Alias
router.post('/fundBettingWallet', convertCallableToExpress(fundBettingWallet));
router.post('/validateBillCustomer', convertCallableToExpress(validateBillCustomer));
router.post('/printRechargePins', convertCallableToExpress(printRechargePins));
router.post('/validateElectricityMeter', convertCallableToExpress(validateElectricityMeter));
router.post('/validateCableSmartcard', convertCallableToExpress(validateCableSmartcard));
router.post('/fetchDataPlans', convertCallableToExpress(fetchDataPlans));
router.post('/fetchCableTVPlans', convertCallableToExpress(fetchCableTVPlans));
router.post('/getBillCategories', convertCallableToExpress(getBillProducts));
router.post('/getBillProducts', convertCallableToExpress(getBillProducts));
router.post('/getWalletBalance', convertCallableToExpress(getWalletBalance));
router.post('/createVirtualAccount', convertCallableToExpress(createVirtualAccount));

export default router;

