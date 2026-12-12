/**
 * Fetch Cable TV Plans/Bouquets from VTU.ng with Caching
 * 
 * Caching Strategy:
 * - Cache bouquets in Firestore for 24 hours
 * - Return cached data if fresh
 * - Refresh cache if stale or missing
 * 
 * Request: { service?: string } - Optional: 'dstv', 'gotv', 'startimes', 'showmax'
 * Response: { success: boolean, plans: Array, cached: boolean, error?: string }
 */

import { CallableContext, HttpsError } from '../types/callable.types';
import * as admin from 'firebase-admin';
import { getCableTVVariations } from '../helpers/vtuNgClient';

const db = admin.firestore();

export const fetchCableTVPlans = async (data: any, context: CallableContext) => {
  const requestId = `fetch-cable-plans-${Date.now()}`;
  
  console.log('═══════════════════════════════════════════════════════════');
  console.log(`📺 [FETCH CABLE TV PLANS] Function invoked - ${requestId}`);
  console.log('═══════════════════════════════════════════════════════════');

  try {
    const service = data.service as string | undefined;
    
    console.log(`📺 [FETCH CABLE TV PLANS] Service filter: ${service || 'ALL'}`);

    // Define cache parameters
    const CACHE_DURATION_MS = 24 * 60 * 60 * 1000; // 24 hours
    const cacheKey = service ? `cable_plans_vtu_${service.toLowerCase()}` : 'cable_plans_vtu_all';
    const now = Date.now();

    console.log(`🗄️ [FETCH CABLE TV PLANS] Checking cache: ${cacheKey}`);

    // Try to get cached data from Firestore
    const cacheRef = db.collection('vtu_cache').doc(cacheKey);
    const cacheDoc = await cacheRef.get();

    if (cacheDoc.exists) {
      const cacheData = cacheDoc.data();
      const cacheTimestamp = cacheData?.timestamp || 0;
      const cacheAge = now - cacheTimestamp;

      console.log(`⏱️ [FETCH CABLE TV PLANS] Cache found, age: ${Math.floor(cacheAge / 1000 / 60)} minutes`);

      // Return cached data if fresh (less than 24 hours old)
      if (cacheAge < CACHE_DURATION_MS && cacheData?.plans) {
        console.log('✅ [FETCH CABLE TV PLANS] Returning cached data');
        return {
          success: true,
          plans: cacheData.plans,
          cached: true,
          cacheAge: Math.floor(cacheAge / 1000 / 60), // in minutes
        };
      } else {
        console.log('⚠️ [FETCH CABLE TV PLANS] Cache stale, refreshing...');
      }
    } else {
      console.log('❌ [FETCH CABLE TV PLANS] No cache found, fetching from VTU.ng...');
    }

    // Fetch fresh data from VTU.ng
    console.log('🚀 [FETCH CABLE TV PLANS] Calling VTU.ng API...');
    
    // VTU.ng supports fetching all or filtered by service_id
    const vtuResponse = await getCableTVVariations(service?.toLowerCase());
    
    console.log(`📦 [FETCH CABLE TV PLANS] VTU.ng response code: ${vtuResponse.code}`);
    
    if (vtuResponse.code !== 'success' || !Array.isArray(vtuResponse.data)) {
      throw new Error(`VTU.ng API error: ${vtuResponse.message || 'Invalid response'}`);
    }

    const allPlans = vtuResponse.data;
    console.log(`📋 [FETCH CABLE TV PLANS] Total plans fetched: ${allPlans.length}`);

    if (allPlans.length === 0) {
      throw new Error('No cable TV plans available from VTU.ng');
    }

    // Transform VTU.ng plans to match our app's format
    const transformedPlans = allPlans
      .filter((plan: any) => plan.availability === 'Available') // Only show available plans
      .map((plan: any) => {
        /*
         * VTU.ng format:
         * {
         *   variation_id: 2691,
         *   service_name: "Startimes",
         *   service_id: "startimes",
         *   package_bouquet: "Smart",
         *   price: "5100",
         *   availability: "Available"
         * }
         */
        
        const baseAmount = parseFloat(plan.price || '0');
        const bouquetName = plan.package_bouquet || 'Unknown Package';
        
        return {
          id: plan.variation_id.toString(),
          name: bouquetName,
          service: plan.service_id || 'unknown',
          serviceName: plan.service_name || plan.service_id,
          amount: baseAmount,
          price: baseAmount,
          description: `${plan.service_name} - ${bouquetName}`,
          variation_id: plan.variation_id.toString(), // VTU.ng uses variation_id
          service_id: plan.service_id,
          category: 'Cable TV',
        };
      })
      .sort((a: any, b: any) => a.amount - b.amount); // ✅ Sort by price (ascending)

    console.log(`✅ [FETCH CABLE TV PLANS] Transformed and sorted ${transformedPlans.length} plans`);

    // Log first plan for debugging
    if (transformedPlans.length > 0) {
      console.log('📦 [FETCH CABLE TV PLANS] Sample original plan:', JSON.stringify(allPlans[0], null, 2));
      console.log('✨ [FETCH CABLE TV PLANS] Sample transformed plan:', JSON.stringify(transformedPlans[0], null, 2));
    }

    // Store in cache
    await cacheRef.set({
      plans: transformedPlans,
      timestamp: now,
      service: service || 'all',
      updated_at: new Date().toISOString(),
    });

    console.log('💾 [FETCH CABLE TV PLANS] Cache updated successfully');

    return {
      success: true,
      plans: transformedPlans,
      cached: false,
      totalPlans: transformedPlans.length,
    };

  } catch (error: any) {
    console.error(`❌ [FETCH CABLE TV PLANS] Error: ${error.message}`);
    console.error(`Stack: ${error.stack}`);

    return {
      success: false,
      plans: [],
      cached: false,
      error: error.message || 'Failed to fetch cable TV plans',
    };
  }
};
