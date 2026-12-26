/**
 * Debug: Check Routing Rules
 * 
 * Returns all billRoutingRules documents to debug provider selection
 */

import * as admin from 'firebase-admin';
import { CallableContext, HttpsError } from '../types/callable.types';

export const debugRoutingRules = async (
  data: any,
  context: CallableContext
) => {
  // Check authentication
  if (!context.auth) {
    throw new HttpsError(
      'unauthenticated',
      'User must be authenticated'
    );
  }

  try {
    console.log('🔍 Fetching all billRoutingRules documents...');
    
    const snapshot = await admin
      .firestore()
      .collection('billRoutingRules')
      .get();

    console.log(`📋 Found ${snapshot.size} routing rule documents`);

    const rules: any = {};
    snapshot.forEach((doc) => {
      const data = doc.data();
      console.log(`   - ${doc.id}:`, data);
      rules[doc.id] = data;
    });

    return {
      success: true,
      count: snapshot.size,
      rules,
    };
  } catch (error: any) {
    console.error('Error fetching routing rules:', error);
    throw new HttpsError(
      'internal',
      'Failed to fetch routing rules',
      error.message
    );
  }
};
