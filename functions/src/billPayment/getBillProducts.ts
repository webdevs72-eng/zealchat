/**
 * Get Bill Products Cloud Function
 * 
 * Callable function to retrieve cached bill products by category
 */

import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import type { firestore } from 'firebase-admin';
import {
  GetBillProductsCallableRequest,
  GetBillProductsCallableResponse,
  BillProduct,
  BillCategory,
} from '../types/stroWallet.types';

const db = admin.firestore();

// ============================================================================
// CALLABLE FUNCTION
// ============================================================================

/**
 * Get bill products by category and optional provider
 */
export const getBillProducts = functions.https.onCall(
  async (data: GetBillProductsCallableRequest, context): Promise<GetBillProductsCallableResponse> => {
    // Verify authentication
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'User must be authenticated to get bill products'
      );
    }

    const { category, provider } = data;

    // Validate input
    if (!category) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Category is required'
      );
    }

    // Validate category
    const validCategories = Object.values(BillCategory);
    if (!validCategories.includes(category)) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        `Invalid category. Must be one of: ${validCategories.join(', ')}`
      );
    }

    console.log(`Fetching bill products: category=${category}, provider=${provider || 'all'}`);

    try {
      // Build query
      let query: firestore.Query = db
        .collection('bill_products')
        .where('category', '==', category)
        .where('enabled', '==', true);

      // Filter by provider if specified
      if (provider) {
        query = query.where('provider', '==', provider);
      }

      // Execute query
      const snapshot = await query.get();

      const products: BillProduct[] = [];
      snapshot.forEach((doc) => {
        products.push(doc.data() as BillProduct);
      });

      // Sort by amount (ascending)
      products.sort((a, b) => a.amount - b.amount);

      // Get last sync time
      const lastSynced = await getLastSyncTime();

      console.log(`Found ${products.length} products for ${category}`);

      return {
        success: true,
        products,
        last_synced: lastSynced,
      };
    } catch (error: any) {
      console.error('Error fetching bill products:', error);
      throw new functions.https.HttpsError(
        'internal',
        'Failed to fetch bill products',
        error.message
      );
    }
  }
);

// ============================================================================
// HELPER FUNCTIONS
// ============================================================================

/**
 * Get last sync timestamp
 */
async function getLastSyncTime(): Promise<number> {
  try {
    // Check for any product's updated_at timestamp
    const snapshot = await db
      .collection('bill_products')
      .orderBy('updated_at', 'desc')
      .limit(1)
      .get();

    if (snapshot.empty) {
      return 0;
    }

    const product = snapshot.docs[0].data();
    return product.updated_at?.toMillis() || 0;
  } catch (error) {
    console.error('Error getting last sync time:', error);
    return 0;
  }
}

// ============================================================================
// ADDITIONAL ENDPOINTS
// ============================================================================

/**
 * Get bill categories
 */
export const getBillCategories = functions.https.onCall(async (data, context) => {
  // Verify authentication
  if (!context.auth) {
    throw new functions.https.HttpsError(
      'unauthenticated',
      'User must be authenticated'
    );
  }

  try {
    const snapshot = await db
      .collection('bill_categories')
      .where('enabled', '==', true)
      .orderBy('sort_order', 'asc')
      .get();

    const categories: any[] = [];
    snapshot.forEach((doc) => {
      categories.push(doc.data());
    });

    return {
      success: true,
      categories,
    };
  } catch (error: any) {
    console.error('Error fetching bill categories:', error);
    throw new functions.https.HttpsError(
      'internal',
      'Failed to fetch bill categories',
      error.message
    );
  }
});

/**
 * Get specific bill product by ID
 */
export const getBillProductById = functions.https.onCall(async (data, context) => {
  // Verify authentication
  if (!context.auth) {
    throw new functions.https.HttpsError(
      'unauthenticated',
      'User must be authenticated'
    );
  }

  const { product_id } = data;

  if (!product_id) {
    throw new functions.https.HttpsError(
      'invalid-argument',
      'Product ID is required'
    );
  }

  try {
    const productDoc = await db.collection('bill_products').doc(product_id).get();

    if (!productDoc.exists) {
      throw new functions.https.HttpsError(
        'not-found',
        'Product not found'
      );
    }

    return {
      success: true,
      product: productDoc.data(),
    };
  } catch (error: any) {
    console.error('Error fetching bill product:', error);
    
    if (error instanceof functions.https.HttpsError) {
      throw error;
    }

    throw new functions.https.HttpsError(
      'internal',
      'Failed to fetch bill product',
      error.message
    );
  }
});

// ============================================================================
// EXPORTS
// ============================================================================

export default {
  getBillProducts,
  getBillCategories,
  getBillProductById,
};
