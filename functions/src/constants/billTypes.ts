/**
 * Canonical Bill Type Constants
 * 
 * USE THESE EXACT VALUES EVERYWHERE
 * Never use string literals - always import from this file
 * 
 * BREAKING CHANGE from old system:
 * - 'electricity' → 'power'
 * - 'cable' → 'tv'
 */

export enum BillType {
  AIRTIME = 'airtime',
  DATA = 'data',
  POWER = 'power',
  TV = 'tv',
  RECHARGE_PIN = 'recharge_pin',
}

export const BILL_TYPE_DISPLAY_NAMES: Record<BillType, string> = {
  [BillType.AIRTIME]: 'Airtime Top-Up',
  [BillType.DATA]: 'Data Bundle',
  [BillType.POWER]: 'Electricity Payment',
  [BillType.TV]: 'Cable TV Subscription',
  [BillType.RECHARGE_PIN]: 'Recharge Card Printing',
};

/**
 * Validation helper
 */
export function isValidBillType(value: string): value is BillType {
  return Object.values(BillType).includes(value as BillType);
}

/**
 * Map legacy BillCategory to new BillType
 */
export function migrateLegacyBillCategory(legacy: string): BillType | null {
  const mapping: Record<string, BillType> = {
    'airtime': BillType.AIRTIME,
    'data': BillType.DATA,
    'electricity': BillType.POWER,
    'cable': BillType.TV,
    'cable_tv': BillType.TV,
    'recharge_pin': BillType.RECHARGE_PIN,
    'recharge_card': BillType.RECHARGE_PIN,
  };
  
  return mapping[legacy.toLowerCase()] || null;
}
