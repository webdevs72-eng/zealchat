/**
 * Profit Calculation Module
 * 
 * Calculates platform profit margins for bill payments
 */

import * as admin from 'firebase-admin';
import { BillType } from '../../constants/billTypes';
import { COLLECTIONS, ADMIN_SETTINGS_DOCS } from '../../constants/collections';

export interface ProfitConfig {
  billType: BillType;
  profitType: 'percentage' | 'fixed';
  profitValue: number;         // Percentage (e.g., 2.5) or fixed amount (e.g., 50)
  minProfit: number;           // Minimum profit (for percentage type)
  maxProfit: number;           // Maximum profit (for percentage type)
}

const DEFAULT_PROFIT_CONFIGS: Record<BillType, ProfitConfig> = {
  [BillType.AIRTIME]: {
    billType: BillType.AIRTIME,
    profitType: 'percentage',
    profitValue: 2.5,           // 2.5%
    minProfit: 10,              // Minimum ₦10
    maxProfit: 500,             // Maximum ₦500
  },
  [BillType.DATA]: {
    billType: BillType.DATA,
    profitType: 'percentage',
    profitValue: 3.0,           // 3%
    minProfit: 20,
    maxProfit: 1000,
  },
  [BillType.POWER]: {
    billType: BillType.POWER,
    profitType: 'percentage',
    profitValue: 1.5,           // 1.5%
    minProfit: 50,
    maxProfit: 2000,
  },
  [BillType.TV]: {
    billType: BillType.TV,
    profitType: 'percentage',
    profitValue: 2.0,           // 2%
    minProfit: 30,
    maxProfit: 1500,
  },
  [BillType.RECHARGE_PIN]: {
    billType: BillType.RECHARGE_PIN,
    profitType: 'fixed',
    profitValue: 100,           // Fixed ₦100 per card
    minProfit: 100,
    maxProfit: 100,
  },
};

/**
 * Get profit configuration from Firestore
 * 
 * Falls back to defaults if not configured
 * 
 * @param billType - Bill type
 * @returns Profit configuration
 */
async function getProfitConfig(billType: BillType): Promise<ProfitConfig> {
  try {
    const configDoc = await admin
      .firestore()
      .collection(COLLECTIONS.ADMIN_SETTINGS)
      .doc(ADMIN_SETTINGS_DOCS.PROFIT_CONFIG)
      .get();
    
    if (configDoc.exists) {
      const configs = configDoc.data();
      if (configs && configs[billType]) {
        return configs[billType] as ProfitConfig;
      }
    }
    
    // Fall back to default
    return DEFAULT_PROFIT_CONFIGS[billType];
  } catch (error) {
    console.error('Get profit config error:', error);
    return DEFAULT_PROFIT_CONFIGS[billType];
  }
}

/**
 * Calculate profit amount for a bill payment
 * 
 * @param billType - Bill type
 * @param amount - Bill amount (before profit)
 * @returns Calculated profit amount
 */
export async function calculateProfit(billType: BillType, amount: number): Promise<number> {
  const config = await getProfitConfig(billType);
  
  let profit: number;
  
  if (config.profitType === 'percentage') {
    // Calculate percentage
    profit = (amount * config.profitValue) / 100;
    
    // Apply min/max bounds
    profit = Math.max(config.minProfit, Math.min(config.maxProfit, profit));
  } else {
    // Fixed amount
    profit = config.profitValue;
  }
  
  // Round to 2 decimal places
  return Math.round(profit * 100) / 100;
}

/**
 * Calculate total amount to charge user (amount + profit)
 * 
 * @param billType - Bill type
 * @param amount - Bill amount
 * @returns Total to charge
 */
export async function calculateTotalCharge(billType: BillType, amount: number): Promise<{
  amount: number;
  profit: number;
  total: number;
}> {
  const profit = await calculateProfit(billType, amount);
  const total = amount + profit;
  
  return {
    amount,
    profit,
    total,
  };
}

/**
 * Update profit configuration (admin function)
 * 
 * @param billType - Bill type to configure
 * @param config - New profit configuration
 * @returns Success status
 */
export async function updateProfitConfig(
  billType: BillType,
  config: ProfitConfig
): Promise<{ success: boolean; error?: string }> {
  try {
    await admin
      .firestore()
      .collection(COLLECTIONS.ADMIN_SETTINGS)
      .doc(ADMIN_SETTINGS_DOCS.PROFIT_CONFIG)
      .set(
        {
          [billType]: config,
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        },
        { merge: true }
      );
    
    console.log(`Profit config updated for ${billType}:`, config);
    
    return { success: true };
  } catch (error) {
    console.error('Update profit config error:', error);
    return {
      success: false,
      error: 'Failed to update profit configuration',
    };
  }
}

/**
 * Get all profit configurations
 * 
 * @returns Map of bill type to profit config
 */
export async function getAllProfitConfigs(): Promise<Record<BillType, ProfitConfig>> {
  try {
    const configDoc = await admin
      .firestore()
      .collection(COLLECTIONS.ADMIN_SETTINGS)
      .doc(ADMIN_SETTINGS_DOCS.PROFIT_CONFIG)
      .get();
    
    if (configDoc.exists) {
      const configs = configDoc.data();
      
      // Merge with defaults
      return {
        ...DEFAULT_PROFIT_CONFIGS,
        ...configs,
      };
    }
    
    return DEFAULT_PROFIT_CONFIGS;
  } catch (error) {
    console.error('Get all profit configs error:', error);
    return DEFAULT_PROFIT_CONFIGS;
  }
}
