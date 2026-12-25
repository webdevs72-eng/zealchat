/**
 * Fetch Products Cloud Functions
 * 
 * Fetches available products/plans from the active provider:
 * - Data plans for each network
 * - Cable TV packages for each provider
 * 
 * Results are cached to reduce API calls
 */

import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import { ProviderFactory } from './providers/ProviderFactory';

// Cache duration: 1 hour
const CACHE_DURATION_MS = 60 * 60 * 1000;

interface DataPlan {
  planId: string;
  name: string;
  amount: number;
  validity: string;
  dataAmount: string;
}

interface CablePlan {
  packageId: string;
  name: string;
  amount: number;
  validity: string;
}

/**
 * Fetch Data Plans - Cloud Function
 */
export const fetchDataPlans = functions.https.onCall(
  async (
    data: { network: string },
    context
  ): Promise<{ plans: DataPlan[] }> => {
    console.log('📊 fetchDataPlans called:', { network: data.network });

    // ========================================================================
    // STEP 1: AUTHENTICATION
    // ========================================================================
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'User must be authenticated'
      );
    }

    // ========================================================================
    // STEP 2: VALIDATE INPUT
    // ========================================================================
    if (!data.network) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Network is required'
      );
    }

    const network = data.network.toLowerCase();

    // Validate network
    const validNetworks = ['mtn', 'airtel', 'glo', '9mobile', 'etisalat'];
    if (!validNetworks.includes(network)) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        `Invalid network. Must be one of: ${validNetworks.join(', ')}`
      );
    }

    try {
      const db = admin.firestore();

      // ========================================================================
      // STEP 3: CHECK CACHE
      // ========================================================================
      const cacheRef = db
        .collection('bill_payment_cache')
        .doc(`data_plans_${network}`);

      const cacheDoc = await cacheRef.get();

      if (cacheDoc.exists) {
        const cacheData = cacheDoc.data()!;
        const cacheAge = Date.now() - cacheData.cached_at.toMillis();

        if (cacheAge < CACHE_DURATION_MS) {
          console.log(`♻️ Returning cached data plans for ${network}`);
          return { plans: cacheData.plans };
        }
      }

      // ========================================================================
      // STEP 4: GET ACTIVE PROVIDER
      // ========================================================================
      console.log('🏭 Getting active payment provider...');
      const provider = await ProviderFactory.getActiveProvider();

      console.log(`✅ Using provider: ${provider.providerName}`);

      // ========================================================================
      // STEP 5: FETCH FROM PROVIDER
      // ========================================================================
      const plans = await provider.fetchDataPlans(network);

      console.log(`📥 Fetched ${plans.length} data plans for ${network}`);

      // ========================================================================
      // STEP 6: CACHE RESULTS
      // ========================================================================
      await cacheRef.set({
        network: network,
        plans: plans,
        cached_at: admin.firestore.FieldValue.serverTimestamp(),
        provider: provider.providerType,
      });

      return { plans };
    } catch (error: any) {
      console.error('❌ Error fetching data plans:', error);

      throw new functions.https.HttpsError(
        'internal',
        error.message || 'Failed to fetch data plans. Please try again later.'
      );
    }
  }
);

/**
 * Fetch Cable TV Plans - Cloud Function
 */
export const fetchCablePlans = functions.https.onCall(
  async (
    data: { provider: string },
    context
  ): Promise<{ plans: CablePlan[] }> => {
    console.log('📺 fetchCablePlans called:', { provider: data.provider });

    // ========================================================================
    // STEP 1: AUTHENTICATION
    // ========================================================================
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'User must be authenticated'
      );
    }

    // ========================================================================
    // STEP 2: VALIDATE INPUT
    // ========================================================================
    if (!data.provider) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Provider is required'
      );
    }

    const cableProvider = data.provider.toLowerCase();

    // Validate provider
    const validProviders = ['dstv', 'gotv', 'startimes'];
    if (!validProviders.includes(cableProvider)) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        `Invalid provider. Must be one of: ${validProviders.join(', ')}`
      );
    }

    try {
      const db = admin.firestore();

      // ========================================================================
      // STEP 3: CHECK CACHE
      // ========================================================================
      const cacheRef = db
        .collection('bill_payment_cache')
        .doc(`cable_plans_${cableProvider}`);

      const cacheDoc = await cacheRef.get();

      if (cacheDoc.exists) {
        const cacheData = cacheDoc.data()!;
        const cacheAge = Date.now() - cacheData.cached_at.toMillis();

        if (cacheAge < CACHE_DURATION_MS) {
          console.log(`♻️ Returning cached cable plans for ${cableProvider}`);
          return { plans: cacheData.plans };
        }
      }

      // ========================================================================
      // STEP 4: GET ACTIVE PROVIDER
      // ========================================================================
      console.log('🏭 Getting active payment provider...');
      const provider = await ProviderFactory.getActiveProvider();

      console.log(`✅ Using provider: ${provider.providerName}`);

      // ========================================================================
      // STEP 5: FETCH FROM PROVIDER
      // ========================================================================
      const plans = await provider.fetchCablePlans(cableProvider);

      console.log(`📥 Fetched ${plans.length} cable plans for ${cableProvider}`);

      // ========================================================================
      // STEP 6: CACHE RESULTS
      // ========================================================================
      await cacheRef.set({
        cable_provider: cableProvider,
        plans: plans,
        cached_at: admin.firestore.FieldValue.serverTimestamp(),
        provider: provider.providerType,
      });

      return { plans };
    } catch (error: any) {
      console.error('❌ Error fetching cable plans:', error);

      throw new functions.https.HttpsError(
        'internal',
        error.message || 'Failed to fetch cable plans. Please try again later.'
      );
    }
  }
);

/**
 * Clear Product Cache - Cloud Function (Admin only)
 */
export const clearProductCache = functions.https.onCall(
  async (data: {}, context): Promise<{ success: boolean; message: string }> => {
    console.log('🗑️ clearProductCache called');

    // ========================================================================
    // AUTHENTICATION & AUTHORIZATION
    // ========================================================================
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'User must be authenticated'
      );
    }

    // Check if user is admin
    const db = admin.firestore();
    const userDoc = await db.collection('users').doc(context.auth.uid).get();

    if (!userDoc.exists || userDoc.data()?.role !== 'admin') {
      throw new functions.https.HttpsError(
        'permission-denied',
        'Only admins can clear the cache'
      );
    }

    try {
      // Delete all cached products
      const cacheRef = db.collection('bill_payment_cache');
      const snapshot = await cacheRef.get();

      const batch = db.batch();
      snapshot.docs.forEach((doc) => {
        batch.delete(doc.ref);
      });

      await batch.commit();

      console.log(`✅ Cleared ${snapshot.size} cached items`);

      return {
        success: true,
        message: `Successfully cleared ${snapshot.size} cached items`,
      };
    } catch (error: any) {
      console.error('❌ Error clearing cache:', error);

      throw new functions.https.HttpsError(
        'internal',
        error.message || 'Failed to clear cache'
      );
    }
  }
);
