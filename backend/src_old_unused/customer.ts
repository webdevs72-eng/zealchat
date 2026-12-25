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
 * POST /api/v1/payscribe/createCustomer (matches Flutter call exactly)
 * Create Payscribe customer account
 */
router.post('/createCustomer', convertCallableToExpress(createPayscribeCustomer));

/**
 * POST /api/v1/payscribe/upgradeTier1 (matches Flutter call exactly)
 * Upgrade Payscribe account to Tier 1
 */
router.post('/upgradeTier1', convertCallableToExpress(upgradePayscribeToTier1));

/**
 * POST /api/v1/customer/migrate-tier1
 * Migrate existing users to Tier 1 (admin)
 */
router.post('/migrate-tier1', convertCallableToExpress(migrateExistingTier1Users));

export default router;
