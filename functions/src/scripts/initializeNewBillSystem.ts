/**
 * Initialize New Bill Payment System
 * 
 * Creates Firestore collections and default configuration
 * 
 * Run with: npx ts-node src/scripts/initializeNewBillSystem.ts
 */

import * as admin from 'firebase-admin';
import { BillType } from '../constants/billTypes';
import { ProviderId } from '../constants/providers';
import { Environment, RuleOutcome } from '../constants/statuses';
import { COLLECTIONS, ADMIN_SETTINGS_DOCS } from '../constants/collections';

// Initialize Firebase Admin
admin.initializeApp();
const db = admin.firestore();

async function initializeCollections() {
  console.log('═══════════════════════════════════════════════════════════');
  console.log('🚀 Initializing New Bill Payment System');
  console.log('═══════════════════════════════════════════════════════════');
  
  try {
    // ========================================================================
    // 1. PROVIDER CONFIGS
    // ========================================================================
    console.log('\n📦 Creating Provider Configs...');
    
    // VTU.ng Config
    await db.collection(COLLECTIONS.PROVIDER_CONFIGS).doc('vtung').set({
      providerId: ProviderId.VTUNG,
      displayName: 'VTU.ng',
      supportedBillTypes: [
        BillType.AIRTIME,
        BillType.DATA,
        BillType.POWER,
        BillType.TV,
        BillType.RECHARGE_PIN,
      ],
      activeEnvironment: Environment.SANDBOX,
      enabled: true,
      sandbox: {
        baseUrl: 'https://sandbox.vtu.ng/wp-json',
        credentialsPath: 'secret:VTUNG_SANDBOX',
      },
      live: {
        baseUrl: 'https://vtu.ng/wp-json',
        credentialsPath: 'secret:VTUNG_LIVE',
      },
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    console.log('✅ Created VTU.ng provider config');
    
    // Payscribe Config
    await db.collection(COLLECTIONS.PROVIDER_CONFIGS).doc('payscribe').set({
      providerId: ProviderId.PAYSCRIBE,
      displayName: 'Payscribe',
      supportedBillTypes: [
        BillType.AIRTIME,
        BillType.DATA,
        BillType.POWER,
        BillType.TV,
      ],
      activeEnvironment: Environment.SANDBOX,
      enabled: false,  // Disabled until ready
      sandbox: {
        baseUrl: 'https://sandbox.payscribe.ng/api/v1',
        credentialsPath: 'secret:PAYSCRIBE_SANDBOX',
      },
      live: {
        baseUrl: 'https://api.payscribe.ng/api/v1',
        credentialsPath: 'secret:PAYSCRIBE_LIVE',
      },
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    console.log('✅ Created Payscribe provider config');
    
    // ========================================================================
    // 2. BILL ROUTING RULES
    // ========================================================================
    console.log('\n🔀 Creating Bill Routing Rules...');
    
    const billTypes = [
      BillType.AIRTIME,
      BillType.DATA,
      BillType.POWER,
      BillType.TV,
      BillType.RECHARGE_PIN,
    ];
    
    for (const billType of billTypes) {
      await db.collection(COLLECTIONS.BILL_ROUTING_RULES).doc(billType).set({
        billType,
        primaryProviderId: ProviderId.VTUNG,
        fallbackProviderId: null,
        enabled: true,
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      });
      console.log(`✅ Created routing rule: ${billType} → vtung`);
    }
    
    // ========================================================================
    // 3. DEFAULT RESPONSE RULES (VTU.ng patterns)
    // ========================================================================
    console.log('\n📋 Creating Default Response Rules...');
    
    // Rule 1: VTU.ng success code 000
    await db.collection(COLLECTIONS.RESPONSE_RULES).add({
      providerId: ProviderId.VTUNG,
      billType: null,  // Applies to all bill types
      targetField: 'code',
      matchType: 'equals',
      pattern: '000',
      caseSensitive: false,
      resolvedStatus: RuleOutcome.SUCCESS,
      priority: 100,
      active: true,
      description: 'VTU.ng success code 000',
      createdBy: 'system',
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      lastMatchedAt: null,
      matchCount: 0,
    });
    console.log('✅ Created rule: VTU.ng code=000 → success');
    
    // Rule 2: VTU.ng response_description contains "success"
    await db.collection(COLLECTIONS.RESPONSE_RULES).add({
      providerId: ProviderId.VTUNG,
      billType: null,
      targetField: 'response_description',
      matchType: 'contains',
      pattern: 'success',
      caseSensitive: false,
      resolvedStatus: RuleOutcome.SUCCESS,
      priority: 90,
      active: true,
      description: 'VTU.ng response contains "success"',
      createdBy: 'system',
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      lastMatchedAt: null,
      matchCount: 0,
    });
    console.log('✅ Created rule: VTU.ng description contains "success" → success');
    
    // Rule 3: VTU.ng response_description contains "failed"
    await db.collection(COLLECTIONS.RESPONSE_RULES).add({
      providerId: ProviderId.VTUNG,
      billType: null,
      targetField: 'response_description',
      matchType: 'contains',
      pattern: 'failed',
      caseSensitive: false,
      resolvedStatus: RuleOutcome.FAILED,
      priority: 90,
      active: true,
      description: 'VTU.ng response contains "failed"',
      createdBy: 'system',
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      lastMatchedAt: null,
      matchCount: 0,
    });
    console.log('✅ Created rule: VTU.ng description contains "failed" → failed');
    
    // Rule 4: VTU.ng code "pending" or "processing"
    await db.collection(COLLECTIONS.RESPONSE_RULES).add({
      providerId: ProviderId.VTUNG,
      billType: null,
      targetField: 'code',
      matchType: 'regex',
      pattern: '^(pending|processing)$',
      caseSensitive: false,
      resolvedStatus: RuleOutcome.PENDING,
      priority: 85,
      active: true,
      description: 'VTU.ng code=pending or processing',
      createdBy: 'system',
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      lastMatchedAt: null,
      matchCount: 0,
    });
    console.log('✅ Created rule: VTU.ng code=pending/processing → pending');
    
    // ========================================================================
    // 4. FIRESTORE INDEXES (write to firestore.indexes.json)
    // ========================================================================
    console.log('\n📇 Note: Remember to update firestore.indexes.json with:');
    console.log(`
{
  "indexes": [
    {
      "collectionGroup": "${COLLECTIONS.BILL_TRANSACTIONS}",
      "queryScope": "COLLECTION",
      "fields": [
        { "fieldPath": "userId", "order": "ASCENDING" },
        { "fieldPath": "createdAt", "order": "DESCENDING" }
      ]
    },
    {
      "collectionGroup": "${COLLECTIONS.BILL_TRANSACTIONS}",
      "queryScope": "COLLECTION",
      "fields": [
        { "fieldPath": "userId", "order": "ASCENDING" },
        { "fieldPath": "billType", "order": "ASCENDING" },
        { "fieldPath": "createdAt", "order": "DESCENDING" }
      ]
    },
    {
      "collectionGroup": "${COLLECTIONS.BILL_TRANSACTIONS}",
      "queryScope": "COLLECTION",
      "fields": [
        { "fieldPath": "userId", "order": "ASCENDING" },
        { "fieldPath": "status", "order": "ASCENDING" },
        { "fieldPath": "createdAt", "order": "DESCENDING" }
      ]
    },
    {
      "collectionGroup": "${COLLECTIONS.BILL_TRANSACTIONS}",
      "queryScope": "COLLECTION",
      "fields": [
        { "fieldPath": "needsReview", "order": "ASCENDING" },
        { "fieldPath": "createdAt", "order": "DESCENDING" }
      ]
    },
    {
      "collectionGroup": "${COLLECTIONS.RESPONSE_RULES}",
      "queryScope": "COLLECTION",
      "fields": [
        { "fieldPath": "providerId", "order": "ASCENDING" },
        { "fieldPath": "active", "order": "ASCENDING" },
        { "fieldPath": "priority", "order": "DESCENDING" }
      ]
    },
    {
      "collectionGroup": "${COLLECTIONS.RESPONSE_REVIEW_QUEUE}",
      "queryScope": "COLLECTION",
      "fields": [
        { "fieldPath": "reviewed", "order": "ASCENDING" },
        { "fieldPath": "createdAt", "order": "DESCENDING" }
      ]
    }
  ]
}
    `);
    
    console.log('\n═══════════════════════════════════════════════════════════');
    console.log('✅ Initialization Complete!');
    console.log('═══════════════════════════════════════════════════════════');
    console.log('\nNext Steps:');
    console.log('1. Configure Firebase secrets (see functions/src/config/secretsManager.ts)');
    console.log('2. Update firestore.indexes.json (see output above)');
    console.log('3. Deploy indexes: firebase deploy --only firestore:indexes');
    console.log('4. Test in sandbox environment first');
    console.log('\n');
    
  } catch (error) {
    console.error('❌ Initialization failed:', error);
    throw error;
  }
}

// Run initialization
initializeCollections()
  .then(() => {
    console.log('🎉 Script completed successfully');
    process.exit(0);
  })
  .catch((error) => {
    console.error('💥 Script failed:', error);
    process.exit(1);
  });
