/**
 * Bill Payment Callable Routes
 * Wrapped Firebase callable functions for bill payments
 */

import { Router } from 'express';
import { convertCallableToExpress } from '../utils/convertCallable';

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

/**
 * POST /api/v1/billpayments-callable/airtime/purchase
 * Purchase airtime (callable version)
 */
router.post('/airtime/purchase', convertCallableToExpress(purchaseAirtime));

/**
 * POST /api/v1/billpayments-callable/data/purchase
 * Purchase data bundle (callable version)
 */
router.post('/data/purchase', convertCallableToExpress(purchaseData));

/**
 * POST /api/v1/billpayments-callable/cable/purchase
 * Purchase cable TV subscription (callable version)
 */
router.post('/cable/purchase', convertCallableToExpress(purchaseCableTV));

/**
 * POST /api/v1/billpayments-callable/electricity/purchase
 * Purchase electricity token (callable version)
 */
router.post('/electricity/purchase', convertCallableToExpress(purchaseElectricity));

/**
 * POST /api/v1/billpayments-callable/airtime/convert
 * Convert airtime to cash (callable version)
 */
router.post('/airtime/convert', convertCallableToExpress(convertAirtimeToCash));

/**
 * POST /api/v1/billpayments-callable/betting/fund
 * Fund betting wallet (callable version)
 */
router.post('/betting/fund', convertCallableToExpress(fundBettingWallet));

/**
 * POST /api/v1/billpayments-callable/recharge-pins/print
 * Print recharge PINs (callable version)
 */
router.post('/recharge-pins/print', convertCallableToExpress(printRechargePins));

/**
 * POST /api/v1/billpayments-callable/validate/customer
 * Validate bill customer (callable version)
 */
router.post('/validate/customer', convertCallableToExpress(validateBillCustomer));

/**
 * POST /api/v1/billpayments-callable/validate/cable-smartcard
 * Validate cable TV smartcard (callable version)
 */
router.post('/validate/cable-smartcard', convertCallableToExpress(validateCableSmartcard));

/**
 * POST /api/v1/billpayments-callable/validate/electricity-meter
 * Validate electricity meter number (callable version)
 */
router.post('/validate/electricity-meter', convertCallableToExpress(validateElectricityMeter));

/**
 * GET /api/v1/billpayments-callable/data/plans
 * Fetch available data plans (callable version)
 */
router.get('/data/plans', convertCallableToExpress(fetchDataPlans));

/**
 * GET /api/v1/billpayments-callable/cable/plans
 * Fetch available cable TV plans (callable version)
 */
router.get('/cable/plans', convertCallableToExpress(fetchCableTVPlans));

/**
 * GET /api/v1/billpayments-callable/products
 * Get all bill payment products (callable version)
 */
router.get('/products', convertCallableToExpress(getBillProducts));

/**
 * GET /api/v1/billpayments-callable/wallet/balance
 * Get wallet balance (callable version)
 */
router.get('/wallet/balance', convertCallableToExpress(getWalletBalance));

/**
 * POST /api/v1/billpayments-callable/virtual-account/create
 * Create virtual account for deposits (callable version)
 */
router.post('/virtual-account/create', convertCallableToExpress(createVirtualAccount));

export default router;
