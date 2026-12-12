import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import {lookupDataPlans} from '../helpers/payscribeClient';

const db = admin.firestore();

/**
 * Fetch Data Plans from Payscribe with Caching
 * 
 * Caching Strategy:
 * - Cache data plans in Firestore for 24 hours
 * - Return cached data if fresh
 * - Refresh cache if stale or missing
 * 
 * Request: { network?: string }
 * Response: { success: boolean, plans: Array, cached: boolean, error?: string }
 */
export const fetchDataPlans = functions.https.onCall(async (data, context) => {
  const requestId = `fetch-data-plans-${Date.now()}`;
  
  console.log('═══════════════════════════════════════════════════════════');
  console.log(`📊 [FETCH DATA PLANS] Function invoked - ${requestId}`);
  console.log('═══════════════════════════════════════════════════════════');

  try {
    const network = data.network as string | undefined;
    
    console.log(`📡 [FETCH DATA PLANS] Network filter: ${network || 'ALL'}`);

    // Define cache parameters
    const CACHE_DURATION_MS = 24 * 60 * 60 * 1000; // 24 hours
    const cacheKey = network ? `data_plans_${network}` : 'data_plans_all';
    const now = Date.now();

    console.log(`🗄️ [FETCH DATA PLANS] Checking cache: ${cacheKey}`);

    // Try to get cached data from Firestore
    const cacheRef = db.collection('payscribe_cache').doc(cacheKey);
    const cacheDoc = await cacheRef.get();

    if (cacheDoc.exists) {
      const cacheData = cacheDoc.data();
      const cacheTimestamp = cacheData?.timestamp || 0;
      const cacheAge = now - cacheTimestamp;

      console.log(`⏱️ [FETCH DATA PLANS] Cache found, age: ${Math.floor(cacheAge / 1000 / 60)} minutes`);

      // Return cached data if fresh (less than 24 hours old)
      if (cacheAge < CACHE_DURATION_MS && cacheData?.plans) {
        console.log('✅ [FETCH DATA PLANS] Returning cached data');
        return {
          success: true,
          plans: cacheData.plans,
          cached: true,
          cacheAge: Math.floor(cacheAge / 1000 / 60), // in minutes
        };
      } else {
        console.log('⚠️ [FETCH DATA PLANS] Cache stale, refreshing...');
      }
    } else {
      console.log('❌ [FETCH DATA PLANS] No cache found, fetching from Payscribe...');
    }

    // Fetch fresh data from Payscribe
    console.log('🚀 [FETCH DATA PLANS] Calling Payscribe SDK...');
    
    // If network is specified, fetch only that network's plans
    // Otherwise, fetch all networks
    const networks = network ? [network] : ['mtn', 'airtel', 'glo', '9mobile'];
    const allPlans: any[] = [];

    for (const net of networks) {
      try {
        console.log(`📡 [FETCH DATA PLANS] Fetching plans for ${net}...`);
        const planData = await lookupDataPlans(net);
        
        console.log(`📦 [FETCH DATA PLANS] Raw response for ${net}:`, JSON.stringify(planData?.slice(0, 2), null, 2));
        
        if (planData && Array.isArray(planData)) {
          allPlans.push(...planData.map((plan: any) => ({
            ...plan,
            network: net,
          })));
          console.log(`✅ [FETCH DATA PLANS] Fetched ${planData.length} plans for ${net}`);
        } else {
          console.warn(`⚠️ [FETCH DATA PLANS] Invalid response for ${net}:`, typeof planData);
        }
      } catch (networkError: any) {
        console.error(`⚠️ [FETCH DATA PLANS] Failed to fetch plans for ${net}: ${networkError.message}`);
        // Continue with other networks even if one fails
      }
    }

    console.log(`📋 [FETCH DATA PLANS] Total plans fetched: ${allPlans.length}`);
    
    if (allPlans.length === 0) {
      throw new Error('No data plans available from Payscribe');
    }

    // Filter by network if specified (already done above, but double-check)
    let plans = allPlans;
    
    // Transform plans to a more usable format (WITHOUT profit for now - add later)
    const transformedPlans = plans.map((plan: any) => {
      // Payscribe API returns: plan_code, name, alias, amount (price in Naira)
      const baseAmount = parseFloat(plan.amount || plan.price || plan.plan_amount || '0');
      const planCode = plan.plan_code || plan.code || plan.variation_code || plan.plan_id || `${plan.network}-${baseAmount}`;
      const planName = plan.name || plan.plan_name || plan.product_name || 'Unknown Plan';
      
      // Extract data size from name (e.g., "110MB Daily" → "110MB")
      const sizeMatch = planName.match(/(\d+(?:\.\d+)?)\s*(MB|GB)/i);
      const dataSize = sizeMatch ? `${sizeMatch[1]}${sizeMatch[2].toUpperCase()}` : null;
      
      const transformed = {
        id: planCode,
        name: planName,
        network: plan.network || 'unknown',
        amount: baseAmount, // Base price for now (profit added later)
        base_amount: baseAmount,
        size: dataSize, // Data size extracted from name
        validity: plan.validity || plan.duration || plan.plan_validity || null,
        description: plan.description || plan.plan_description || plan.alias || null,
        code: planCode,
        service_id: plan.service_id || `${plan.network}-data`,
        category: plan.category || plan.plan_category || null,
        alias: plan.alias || null,
      };
      
      // Log first plan for debugging
      if (plans.indexOf(plan) === 0) {
        console.log('📦 [FETCH DATA PLANS] Sample original plan:', JSON.stringify(plan, null, 2));
        console.log('✨ [FETCH DATA PLANS] Sample transformed plan:', JSON.stringify(transformed, null, 2));
      }
      
      return transformed;
    });

    console.log(`✅ [FETCH DATA PLANS] Transformed ${transformedPlans.length} plans`);

    // Store in cache
    await cacheRef.set({
      plans: transformedPlans,
      timestamp: now,
      network: network || 'all',
      updated_at: new Date().toISOString(),
    });

    console.log('💾 [FETCH DATA PLANS] Cache updated successfully');

    return {
      success: true,
      plans: transformedPlans,
      cached: false,
      totalPlans: transformedPlans.length,
    };

  } catch (error: any) {
    console.error(`❌ [FETCH DATA PLANS] Error: ${error.message}`);
    console.error(`Stack: ${error.stack}`);

    return {
      success: false,
      plans: [],
      cached: false,
      error: error.message || 'Failed to fetch data plans',
    };
  }
});
