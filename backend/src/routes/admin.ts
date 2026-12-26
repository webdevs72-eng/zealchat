/**
 * Admin Routes
 * Admin-only operations for transaction management, reports, and configuration
 */

import { Router } from 'express';
import { convertCallableToExpress } from '../utils/convertCallable';

// Import admin functions
// OLD/UNUSED: import { approveTransaction } from '../admin/approveTransaction';
// OLD/UNUSED: import { rejectTransaction } from '../admin/rejectTransaction';
import { getDashboardStats } from '../admin/getDashboardStats';
import { makeUserAdmin } from '../admin/makeUserAdmin';
import { getTransactionReports } from '../admin/getTransactionReports';
import { updatePayscribeConfig } from '../admin/updatePayscribeConfig';
import { updateProfitSettings } from '../admin/updateProfitSettings';
import { updateStroWalletConfig } from '../admin/updateStroWalletConfig';
import { getAPILogs } from '../admin/getAPILogs';
import { getTempErrors } from '../admin/getTempErrors';
import { checkStroWalletBalance } from '../admin/checkStroWalletBalance';
// OLD/UNUSED: import { checkVTUNaijaBalance } from '../admin/checkVTUNaijaBalance';
import { backfillDepositFees } from '../admin/backfillDepositFees';
import { getCloudFunctionIP } from '../admin/getCloudFunctionIP';
import { sendAnnouncement } from '../notifications/sendAnnouncement';
import { debugRoutingRules } from '../admin/debugRoutingRules';

const router = Router();

/**
 * POST /api/v1/admin/transactions/approve
 * Manually approve a pending transaction
 */
// OLD/UNUSED: router.post('/transactions/approve', convertCallableToExpress(approveTransaction));

/**
 * POST /api/v1/admin/transactions/reject
 * Manually reject a pending transaction
 */
// OLD/UNUSED: router.post('/transactions/reject', convertCallableToExpress(rejectTransaction));

/**
 * POST /api/v1/admin/dashboard/stats
 * Get admin dashboard statistics
 */
router.post('/dashboard/stats', convertCallableToExpress(getDashboardStats));

/**
 * POST /api/v1/admin/getDashboardStats
 * Get admin dashboard statistics (Flutter legacy route - matches Firebase callable name)
 */
router.post('/getDashboardStats', convertCallableToExpress(getDashboardStats));

/**
 * POST /api/v1/admin/users/make-admin
 * Grant admin role to a user
 */
router.post('/users/make-admin', convertCallableToExpress(makeUserAdmin));

/**
 * POST /api/v1/admin/reports/transactions
 * Generate transaction reports
 */
router.post('/reports/transactions', convertCallableToExpress(getTransactionReports));

/**
 * POST /api/v1/admin/getTransactionReports
 * Generate transaction reports (Flutter legacy route)
 */
router.post('/getTransactionReports', convertCallableToExpress(getTransactionReports));

/**
 * POST /api/v1/admin/config/payscribe
 * Update Payscribe configuration
 */
router.post('/config/payscribe', convertCallableToExpress(updatePayscribeConfig));

/**
 * POST /api/v1/admin/config/profit
 * Update profit margin settings
 */
router.post('/config/profit', convertCallableToExpress(updateProfitSettings));

/**
 * POST /api/v1/admin/config/strowallet
 * Update StroWallet configuration
 */
router.post('/config/strowallet', convertCallableToExpress(updateStroWalletConfig));

/**
 * POST /api/v1/admin/updateStroWalletConfig
 * Update StroWallet configuration (Flutter legacy route)
 */
router.post('/updateStroWalletConfig', convertCallableToExpress(updateStroWalletConfig));

/**
 * POST /api/v1/admin/logs/api
 * Get API logs
 */
router.post('/logs/api', convertCallableToExpress(getAPILogs));

/**
 * POST /api/v1/admin/errors/temp
 * Get temporary errors for review
 */
router.post('/errors/temp', convertCallableToExpress(getTempErrors));

/**
 * POST /api/v1/admin/balance/strowallet
 * Check StroWallet balance
 */
router.post('/balance/strowallet', convertCallableToExpress(checkStroWalletBalance));

/**
 * POST /api/v1/admin/checkStroWalletBalance
 * Check StroWallet balance (Flutter legacy route)
 */
router.post('/checkStroWalletBalance', convertCallableToExpress(checkStroWalletBalance));

/**
 * POST /api/v1/admin/debug/routing-rules
 * Debug: Check all routing rules in Firestore
 */
router.post('/debug/routing-rules', convertCallableToExpress(debugRoutingRules));

/**
 * POST /api/v1/admin/balance/vtu
 * Check VTU.ng balance
 */
// OLD/UNUSED: router.post('/balance/vtu', convertCallableToExpress(checkVTUNaijaBalance));

/**
// OLD/UNUSED:  * POST /api/v1/admin/checkVTUNaijaBalance
 * Check VTU.ng balance (Flutter legacy route)
 */
// OLD/UNUSED: router.post('/checkVTUNaijaBalance', convertCallableToExpress(checkVTUNaijaBalance));

/**
 * POST /api/v1/admin/backfill/deposit-fees
 * Backfill deposit fees for historical transactions
 */
router.post('/backfill/deposit-fees', convertCallableToExpress(backfillDepositFees));

/**
 * POST /api/v1/admin/backfillDepositFees
 * Backfill deposit fees (Flutter legacy route)
 */
router.post('/backfillDepositFees', convertCallableToExpress(backfillDepositFees));

/**
 * POST /api/v1/admin/system/ip
 * Get Cloud Function IP address
 */
router.post('/system/ip', convertCallableToExpress(getCloudFunctionIP));

/**
 * POST /api/v1/admin/sendAnnouncement
 * Send announcement to users (Flutter legacy route)
 */
router.post('/sendAnnouncement', convertCallableToExpress(sendAnnouncement));

export default router;
