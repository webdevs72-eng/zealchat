/**
 * Fetch Data Plans from VTU.ng with Caching
 * 
 * Caching Strategy:
 * - Cache data plans in Firestore for 24 hours
 * - Return cached data if fresh
 * - Refresh cache if stale or missing
 * 
 * Request: { network?: string }
 * Response: { success: boolean, plans: Array, cached: boolean, error?: string }
 */

import { CallableContext, HttpsError } from '../types/callable.types';
import * as admin from 'firebase-admin';
import { getDataVariations } from '../helpers/vtuNgClient';

const db = admin.firestore();

export const fetchDataPlans = async (data: any, context: CallableContext) => {
  const requestId = `fetch-data-plans-${Date.now()}`;
  
  console.log('═══════════════════════════════════════════════════════════');
  console.log(`📊 [FETCH DATA PLANS] Function invoked - ${requestId}`);
  console.log('═══════════════════════════════════════════════════════════');

  try {
    const network = data.network as string | undefined;
    
    console.log(`📡 [FETCH DATA PLANS] Network filter: ${network || 'ALL'}`);

    // Define cache parameters
    const CACHE_DURATION_MS = 24 * 60 * 60 * 1000; // 24 hours
    const cacheKey = network ? `data_plans_vtu_${network}` : 'data_plans_vtu_all';
    const now = Date.now();

    console.log(`🗄️ [FETCH DATA PLANS] Checking cache: ${cacheKey}`);

    // Try to get cached data from Firestore
    const cacheRef = db.collection('vtu_cache').doc(cacheKey);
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
      console.log('❌ [FETCH DATA PLANS] No cache found, fetching from VTU.ng...');
    }

    // Fetch fresh data from VTU.ng
    console.log('🚀 [FETCH DATA PLANS] Calling VTU.ng API...');
    
    // VTU.ng supports fetching all or filtered by service_id
    const vtuResponse = await getDataVariations(network);
    
    console.log(`📦 [FETCH DATA PLANS] VTU.ng response code: ${vtuResponse.code}`);
    
    if (vtuResponse.code !== 'success' || !Array.isArray(vtuResponse.data)) {
      throw new Error(`VTU.ng API error: ${vtuResponse.message || 'Invalid response'}`);
    }

    const allPlans = vtuResponse.data;
    console.log(`📋 [FETCH DATA PLANS] Total plans fetched: ${allPlans.length}`);

    if (allPlans.length === 0) {
      throw new Error('No data plans available from VTU.ng');
    }

    // Transform VTU.ng plans to match our app's format
    const transformedPlans = allPlans
      .filter((plan: any) => plan.availability === 'Available') // Only show available plans
      .map((plan: any) => {
        /*
         * VTU.ng format:
         * {
         *   variation_id: 5580757,
         *   service_name: "Glo",
         *   service_id: "glo",
         *   data_plan: "1.75GB - Sunday",
         *   price: "249",
         *   availability: "Available"
         * }
         */
        
        const baseAmount = parseFloat(plan.price || '0');
        const planName = plan.data_plan || 'Unknown Plan';
        
        // Extract data size from name (e.g., "1.75GB - Sunday" → "1.75GB")
        const sizeMatch = planName.match(/(\d+(?:\.\d+)?)\s*(MB|GB)/i);
        const dataSize = sizeMatch ? `${sizeMatch[1]}${sizeMatch[2].toUpperCase()}` : null;
        
        // Extract validity from name (e.g., "1.75GB - Sunday" → "Sunday", "2.6GB - 30 Days" → "30 Days")
        const validityMatch = planName.match(/-\s*(.+)$/);
        const validity = validityMatch ? validityMatch[1].trim() : null;
        
        return {
          id: plan.variation_id.toString(),
          name: planName,
          network: plan.service_id || 'unknown',
          networkName: plan.service_name || plan.service_id,
          amount: baseAmount,
          base_amount: baseAmount,
          size: dataSize,
          validity: validity,
          description: planName,
          code: plan.variation_id.toString(),
          variation_code: plan.variation_id.toString(), // VTU.ng uses variation_id
          service_id: plan.service_id,
          category: 'Data',
        };
      })
      .sort((a: any, b: any) => a.amount - b.amount); // ✅ Sort by price (ascending)

    console.log(`✅ [FETCH DATA PLANS] Transformed and sorted ${transformedPlans.length} plans`);

    // Log first plan for debugging
    if (transformedPlans.length > 0) {
      console.log('📦 [FETCH DATA PLANS] Sample original plan:', JSON.stringify(allPlans[0], null, 2));
      console.log('✨ [FETCH DATA PLANS] Sample transformed plan:', JSON.stringify(transformedPlans[0], null, 2));
    }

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
};
