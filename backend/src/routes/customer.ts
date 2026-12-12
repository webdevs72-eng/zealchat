/**
 * Customer Routes
 * Customer/account management - virtual accounts, tier upgrades
 */

import { Router } from 'express';
import { convertCallableToExpress } from '../utils/convertCallable';

// Import customer functions
import { createPayscribeCustomer } from '../customer/createPayscribeCustomer';
import { getVirtualAccountDetails } from '../customer/getVirtualAccountDetails';
import { upgradePayscribeToTier1 } from '../customer/upgradePayscribeToTier1';
import { syncVirtualAccount } from '../customer/syncVirtualAccount';
import { migrateExistingTier1Users } from '../customer/migrateExistingTier1Users';

const router = Router();

/**
 * POST /api/v1/customer/payscribe/create
 * Create Payscribe customer account
 */
router.post('/payscribe/create', convertCallableToExpress(createPayscribeCustomer));

/**
 * GET /api/v1/customer/virtual-account
 * Get virtual account details
 */
router.get('/virtual-account', convertCallableToExpress(getVirtualAccountDetails));

/**
 * POST /api/v1/customer/payscribe/upgrade-tier1
 * Upgrade Payscribe account to Tier 1
 */
router.post('/payscribe/upgrade-tier1', convertCallableToExpress(upgradePayscribeToTier1));

/**
 * POST /api/v1/customer/virtual-account/sync
 * Sync virtual account details
 */
router.post('/virtual-account/sync', convertCallableToExpress(syncVirtualAccount));

/**
 * POST /api/v1/customer/migrate-tier1
 * Migrate existing users to Tier 1 (admin)
 */
router.post('/migrate-tier1', convertCallableToExpress(migrateExistingTier1Users));

export default router;
