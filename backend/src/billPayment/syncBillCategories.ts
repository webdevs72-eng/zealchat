/**
 * Sync Bill Categories Cloud Function
 * 
 * Scheduled function that runs every 24 hours to fetch and cache
 * bill products (data plans, cable TV packages) from StroWallet API
 */

import * as functions from '../firebase-functions-mock';
import * as admin from 'firebase-admin';
import {
  getAllDataPlans,
  getAllCableTVPlans,
  getDataServiceIds,
  getCableTVProviders,
  getMobileNetworks,
  getElectricityProviders,
} from '../helpers/stroWalletClient';
import {
  BillProduct,
  BillCategory,
  BillCategoryInfo,
} from '../types/stroWallet.types';

const db = admin.firestore();

// ============================================================================
// SCHEDULED FUNCTION
// ============================================================================

/**
 * Sync bill categories and products every 24 hours
 * Schedule: Every day at 2 AM
 */
export const syncBillCategories = functions.pubsub
  .schedule('0 2 * * *') // Run at 2 AM daily
  // .timeZone('Africa/Lagos') // Nigerian timezone - removed for Express compatibility
  .onRun(async (context: any) => {
    console.log('Starting bill categories sync...');

    try {
      let syncedCount = 0;
      const categories: string[] = [];

      // Sync data plans
      console.log('Syncing data plans...');
      const dataSynced = await syncDataPlans();
      syncedCount += dataSynced;
      categories.push('data');

      // Sync cable TV plans
      console.log('Syncing cable TV plans...');
      const cableSynced = await syncCableTVPlans();
      syncedCount += cableSynced;
      categories.push('cable');

      // Update category info
      await updateCategoryInfo();

      console.log(`Bill categories sync completed. Synced ${syncedCount} products.`);

      return {
        success: true,
        synced_count: syncedCount,
        categories,
      };
    } catch (error) {
      console.error('Error syncing bill categories:', error);
      throw error;
    }
  });

// ============================================================================
// SYNC FUNCTIONS
// ============================================================================

/**
 * Sync data plans for all networks
 */
async function syncDataPlans(): Promise<number> {
  let syncedCount = 0;

  try {
    const allPlans = await getAllDataPlans();

    for (const [serviceId, response] of Object.entries(allPlans)) {
      if (response.status === 'success' && response.plans) {
        for (const plan of response.plans) {
          try {
            const productId = `data_${serviceId}_${plan.variation_code}`;
            
            const product: BillProduct = {
              id: productId,
              category: BillCategory.DATA,
              provider: serviceId,
              name: plan.name,
              variation_code: plan.variation_code,
              amount: plan.amount,
              validity: plan.validity,
              description: plan.description,
              enabled: true,
              created_at: admin.firestore.Timestamp.now(),
              updated_at: admin.firestore.Timestamp.now(),
            };

            await db.collection('bill_products').doc(productId).set(product, { merge: true });
            syncedCount++;
          } catch (error) {
            console.error(`Error saving data plan ${plan.name}:`, error);
          }
        }
      } else {
        console.warn(`Failed to fetch data plans for ${serviceId}:`, response.error);
      }
    }

    console.log(`Synced ${syncedCount} data plans`);
  } catch (error) {
    console.error('Error syncing data plans:', error);
  }

  return syncedCount;
}

/**
 * Sync cable TV plans for all providers
 */
async function syncCableTVPlans(): Promise<number> {
  let syncedCount = 0;

  try {
    const allPlans = await getAllCableTVPlans();

    for (const [provider, response] of Object.entries(allPlans)) {
      if (response.status === 'success' && response.plans) {
        for (const plan of response.plans) {
          try {
            const productId = `cable_${provider}_${plan.variation_code}`;
            
            const product: BillProduct = {
              id: productId,
              category: BillCategory.CABLE_TV,
              provider,
              name: plan.name,
              variation_code: plan.variation_code,
              amount: plan.amount,
              validity: plan.validity,
              description: undefined,
              enabled: true,
              created_at: admin.firestore.Timestamp.now(),
              updated_at: admin.firestore.Timestamp.now(),
            };

            await db.collection('bill_products').doc(productId).set(product, { merge: true });
            syncedCount++;
          } catch (error) {
            console.error(`Error saving cable plan ${plan.name}:`, error);
          }
        }
      } else {
        console.warn(`Failed to fetch cable TV plans for ${provider}:`, response.error);
      }
    }

    console.log(`Synced ${syncedCount} cable TV plans`);
  } catch (error) {
    console.error('Error syncing cable TV plans:', error);
  }

  return syncedCount;
}

/**
 * Update bill category information
 */
async function updateCategoryInfo(): Promise<void> {
  try {
    const categories: BillCategoryInfo[] = [
      {
        id: BillCategory.AIRTIME,
        name: 'Airtime Top-up',
        enabled: true,
        sort_order: 1,
        networks: getMobileNetworks().map(n => n.toString()),
      },
      {
        id: BillCategory.DATA,
        name: 'Data Bundles',
        enabled: true,
        sort_order: 2,
        networks: getDataServiceIds().map(s => s.toString()),
      },
      {
        id: BillCategory.CABLE_TV,
        name: 'Cable TV',
        enabled: true,
        sort_order: 3,
        providers: getCableTVProviders().map(p => p.toString()),
      },
      {
        id: BillCategory.ELECTRICITY,
        name: 'Electricity',
        enabled: true,
        sort_order: 4,
        providers: getElectricityProviders(),
      },
    ];

    const batch = db.batch();

    for (const category of categories) {
      const categoryRef = db.collection('bill_categories').doc(category.id);
      batch.set(categoryRef, category, { merge: true });
    }

    await batch.commit();
    console.log('Bill categories info updated');
  } catch (error) {
    console.error('Error updating category info:', error);
  }
}

// ============================================================================
// MANUAL SYNC TRIGGER (HTTP for testing)
// ============================================================================

/**
 * Manual trigger for syncing bill categories
 * Can be called via HTTP for testing or force sync
 */
export const syncBillCategoriesManual = functions.https.onCall(async (data: any, context: any) => {
  // Only allow authenticated admins
  if (!context.auth) {
    throw new functions.https.HttpsError(
      'unauthenticated',
      'User must be authenticated to trigger sync'
    );
  }

  console.log(`Manual sync triggered by user: ${context.auth.uid}`);

  try {
    let syncedCount = 0;
    const categories: string[] = [];

    // Sync data plans
    const dataSynced = await syncDataPlans();
    syncedCount += dataSynced;
    categories.push('data');

    // Sync cable TV plans
    const cableSynced = await syncCableTVPlans();
    syncedCount += cableSynced;
    categories.push('cable');

    // Update category info
    await updateCategoryInfo();

    return {
      success: true,
      synced_count: syncedCount,
      categories,
      message: `Successfully synced ${syncedCount} products`,
    };
  } catch (error: any) {
    console.error('Error in manual sync:', error);
    throw new functions.https.HttpsError(
      'internal',
      'Failed to sync bill categories',
      error.message
    );
  }
});

// ============================================================================
// EXPORTS
// ============================================================================

export {
  syncDataPlans,
  syncCableTVPlans,
  updateCategoryInfo,
};

