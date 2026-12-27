/**
 * Firestore Listeners
 * 
 * Replaces Firebase Cloud Functions triggers with real-time Firestore listeners
 * These run continuously in the Express app on Railway
 * 
 * CRITICAL SAFETY FEATURES:
 * - Only processes documents created AFTER listener starts (prevents historical spam)
 * - Checks notification_sent field to prevent duplicates
 * - Uses tracking set to prevent double-processing
 * - Optimized queries to reduce Firestore reads (Spark plan friendly)
 */

import * as admin from 'firebase-admin';

const db = admin.firestore();

// Import trigger handlers
import { sendChatMessageNotification, sendChatNotificationOnUploadComplete } from '../sendChatNotification';
import { onMessageCreate } from '../messaging/onMessageCreate';
import { onMerchantFollowed, onMerchantUnfollowed, onProductCreated } from '../follows/followNotifications';
import unreadManager from '../realtime/unreadManager';

// Track processed documents to avoid duplicate processing
const processedDocs = new Set<string>();
const CLEANUP_INTERVAL = 3600000; // Clean up tracking set every hour

// Periodically clean up old entries from tracking set
setInterval(() => {
  if (processedDocs.size > 10000) {
    console.log(`🧹 Cleaning up Firestore listener tracking set (size: ${processedDocs.size})`);
    processedDocs.clear();
  }
}, CLEANUP_INTERVAL);

/**
 * Initialize all Firestore listeners
 * Call this once when the Express app starts
 */
export function initializeFirestoreListeners() {
  console.log('🔥 Initializing Firestore listeners...');
  console.log('⚠️  IMPORTANT: Only processing documents created AFTER listener starts');
  console.log('⚠️  IMPORTANT: Checking notification_sent field to prevent duplicates');
  
  // 1. Listen for new messages in all conversations
  listenForNewMessages();
  
  // 2. Listen for message updates (upload completion)
  listenForMessageUpdates();
  
  // 3. Listen for merchant follow/unfollow
  listenForMerchantFollows();
  
  // 4. Listen for new products
  listenForNewProducts();
  
  console.log('✅ All Firestore listeners initialized');
}

/**
 * Listen for new messages created
 * Triggers: onMessageCreate + sendChatMessageNotification
 * 
 * SAFETY CHECKS (prevents 40+ notification spam):
 * 1. Only query messages from last hour (reduces initial snapshot)
 * 2. Skip messages created before listener started
 * 3. Skip messages with notification_sent=true
 * 4. Use tracking set to prevent double-processing
 */
function listenForNewMessages() {
  const startTime = admin.firestore.Timestamp.now();
  console.log(`  ⏰ Message listener start time: ${startTime.toDate().toISOString()}`);
  console.log(`  ℹ️  Will ONLY process messages created AFTER this timestamp`);
  
  // Query only recent messages (last hour) to reduce initial snapshot size
  const oneHourAgo = admin.firestore.Timestamp.fromMillis(Date.now() - 60 * 60 * 1000);
  
  db.collectionGroup('messages')
    .where('created_at', '>=', oneHourAgo)
    .onSnapshot(async (snapshot) => {
    
    let processedCount = 0;
    let skippedOldCount = 0;
    let skippedDuplicateCount = 0;
    let skippedAlreadyNotifiedCount = 0;
    
    for (const change of snapshot.docChanges()) {
      if (change.type === 'added') {
        const doc = change.doc;
        const messageData = doc.data();
        const docId = doc.id;
        const docPath = doc.ref.path;
        
        // SAFETY CHECK 1: Skip messages created before listener started
        const messageCreatedAt = messageData.created_at;
        if (!messageCreatedAt || messageCreatedAt < startTime) {
          skippedOldCount++;
          continue;
        }
        
        // SAFETY CHECK 2: Skip if notification already sent (by Cloud Functions or previous run)
        if (messageData.notification_sent === true) {
          skippedAlreadyNotifiedCount++;
          continue;
        }
        
        // SAFETY CHECK 3: Check tracking set for duplicates
        const trackingKey = `msg_create_${docPath}`;
        if (processedDocs.has(trackingKey)) {
          skippedDuplicateCount++;
          continue;
        }
        processedDocs.add(trackingKey);
        
        try {
          // Extract conversationId from path: conversations/{convId}/messages/{msgId}
          const pathParts = docPath.split('/');
          const convId = pathParts[1];
          const msgId = pathParts[3];
          
          console.log(`📨 [Listener] Processing NEW message: ${msgId} in ${convId}`);
          
          // Simulate Cloud Function context
          const context = {
            params: {
              convId,
              msgId,
              conversationId: convId,
              messageId: msgId,
            },
            eventId: `${Date.now()}-${docId}`,
            timestamp: new Date().toISOString(),
          };
          
          // Run onMessageCreate (updates unread counts + last message)
          await onMessageCreate.handler(doc as any, context);
          
          // Run sendChatMessageNotification (sends FCM)
          await sendChatMessageNotification.handler(doc as any, context);
          
          processedCount++;
          console.log(`✅ [Listener] Processed message: ${msgId}`);
        } catch (error) {
          console.error(`❌ [Listener] Error processing message ${docId}:`, error);
        }
      }
    }
    
    // Log summary (only if there was activity)
    if (processedCount > 0 || skippedOldCount > 0 || skippedDuplicateCount > 0 || skippedAlreadyNotifiedCount > 0) {
      console.log(`📊 [Message Listener] Processed: ${processedCount} | Skipped: old=${skippedOldCount}, duplicate=${skippedDuplicateCount}, notified=${skippedAlreadyNotifiedCount}`);
    }
  }, (error) => {
    console.error('❌ [Listener] Error in message listener:', error);
  });
  
  console.log('  ✓ Listening for new messages (onCreate) - Query: messages from last hour only');
}

/**
 * Listen for message updates (upload completion)
 * Triggers: sendChatNotificationOnUploadComplete
 * 
 * SAFETY CHECKS:
 * 1. Only query messages from last hour
 * 2. Skip updates before listener started
 * 3. Skip if notification already sent
 */
function listenForMessageUpdates() {
  const startTime = admin.firestore.Timestamp.now();
  console.log(`  ⏰ Message update listener start time: ${startTime.toDate().toISOString()}`);
  
  const oneHourAgo = admin.firestore.Timestamp.fromMillis(Date.now() - 60 * 60 * 1000);
  
  db.collectionGroup('messages')
    .where('created_at', '>=', oneHourAgo)
    .onSnapshot(async (snapshot) => {
    
    let processedCount = 0;
    let skippedCount = 0;
    
    for (const change of snapshot.docChanges()) {
      if (change.type === 'modified') {
        const afterDoc = change.doc;
        const messageData = afterDoc.data();
        const docPath = afterDoc.ref.path;
        
        // SAFETY CHECK 1: Skip if created before listener started
        const createdAt = messageData.created_at;
        if (!createdAt || createdAt < startTime) {
          skippedCount++;
          continue;
        }
        
        // SAFETY CHECK 2: Skip if notification already sent
        if (messageData.notification_sent === true) {
          skippedCount++;
          continue;
        }
        
        // SAFETY CHECK 3: Check tracking set
        const trackingKey = `msg_update_${docPath}_${afterDoc.updateTime?.toMillis()}`;
        if (processedDocs.has(trackingKey)) {
          skippedCount++;
          continue;
        }
        processedDocs.add(trackingKey);
        
        try {
          const pathParts = docPath.split('/');
          const convId = pathParts[1];
          const msgId = pathParts[3];
          
          const context = {
            params: {
              convId,
              msgId,
              conversationId: convId,
              messageId: msgId,
            },
            eventId: `${Date.now()}-${afterDoc.id}`,
            timestamp: new Date().toISOString(),
          };
          
          // Create change object with before/after (before is approximated)
          const changeObj = {
            before: { data: () => ({ ...messageData, upload_status: 'uploading' }) } as any,
            after: afterDoc as any,
          };
          
          // Run sendChatNotificationOnUploadComplete
          await sendChatNotificationOnUploadComplete.handler(changeObj as any, context);
          processedCount++;
        } catch (error) {
          console.error(`❌ [Listener] Error processing message update ${afterDoc.id}:`, error);
        }
      }
    }
    
    if (processedCount > 0 || skippedCount > 0) {
      console.log(`📊 [Message Update Listener] Processed: ${processedCount} | Skipped: ${skippedCount}`);
    }
  }, (error) => {
    console.error('❌ [Listener] Error in message update listener:', error);
  });
  
  console.log('  ✓ Listening for message updates (onUpdate) - Query: messages from last hour only');
}

/**
 * Listen for merchant follows/unfollows
 * Triggers: onMerchantFollowed, onMerchantUnfollowed
 * 
 * SAFETY CHECK: Only process follows created AFTER listener starts
 */
function listenForMerchantFollows() {
  const startTime = admin.firestore.Timestamp.now();
  console.log(`  ⏰ Follow listener start time: ${startTime.toDate().toISOString()}`);
  
  db.collection('merchant_follows').onSnapshot(async (snapshot) => {
    let processedCount = 0;
    let skippedCount = 0;
    
    for (const change of snapshot.docChanges()) {
      const doc = change.doc;
      const docId = doc.id;
      const followData = doc.data();
      
      if (change.type === 'added') {
        // SAFETY CHECK: Skip follows created before listener started
        const createdAt = followData.created_at || followData.followed_at;
        if (createdAt && createdAt < startTime) {
          skippedCount++;
          continue;
        }
        
        const trackingKey = `follow_add_${docId}`;
        if (processedDocs.has(trackingKey)) {
          skippedCount++;
          continue;
        }
        processedDocs.add(trackingKey);
        
        try {
          const context = {
            params: { followId: docId },
            eventId: `${Date.now()}-${docId}`,
            timestamp: new Date().toISOString(),
          };
          
          await onMerchantFollowed.handler(doc as any, context);
          processedCount++;
        } catch (error) {
          console.error(`❌ [Listener] Error processing follow ${docId}:`, error);
        }
      } else if (change.type === 'removed') {
        const trackingKey = `follow_del_${docId}`;
        if (processedDocs.has(trackingKey)) {
          continue;
        }
        processedDocs.add(trackingKey);
        
        try {
          const context = {
            params: { followId: docId },
            eventId: `${Date.now()}-${docId}`,
            timestamp: new Date().toISOString(),
          };
          
          await onMerchantUnfollowed.handler(doc as any, context);
          processedCount++;
        } catch (error) {
          console.error(`❌ [Listener] Error processing unfollow ${docId}:`, error);
        }
      }
    }
    
    if (processedCount > 0 || skippedCount > 0) {
      console.log(`📊 [Follow Listener] Processed: ${processedCount} | Skipped: ${skippedCount}`);
    }
  }, (error) => {
    console.error('❌ [Listener] Error in follow listener:', error);
  });
  
  console.log('  ✓ Listening for merchant follows/unfollows');
}

/**
 * Listen for new products
 * Triggers: onProductCreated
 * 
 * SAFETY CHECK: Only process products created AFTER listener starts
 */
function listenForNewProducts() {
  const startTime = admin.firestore.Timestamp.now();
  console.log(`  ⏰ Product listener start time: ${startTime.toDate().toISOString()}`);
  
  db.collection('products').onSnapshot(async (snapshot) => {
    let processedCount = 0;
    let skippedCount = 0;
    
    for (const change of snapshot.docChanges()) {
      if (change.type === 'added') {
        const doc = change.doc;
        const docId = doc.id;
        const productData = doc.data();
        
        // SAFETY CHECK: Skip products created before listener started
        const createdAt = productData.created_at;
        if (createdAt && createdAt < startTime) {
          skippedCount++;
          continue;
        }
        
        const trackingKey = `product_add_${docId}`;
        if (processedDocs.has(trackingKey)) {
          skippedCount++;
          continue;
        }
        processedDocs.add(trackingKey);
        
        try {
          const context = {
            params: { productId: docId },
            eventId: `${Date.now()}-${docId}`,
            timestamp: new Date().toISOString(),
          };
          
          await onProductCreated.handler(doc as any, context);
          processedCount++;
        } catch (error) {
          console.error(`❌ [Listener] Error processing product ${docId}:`, error);
        }
      }
    }
    
    if (processedCount > 0 || skippedCount > 0) {
      console.log(`📊 [Product Listener] Processed: ${processedCount} | Skipped: ${skippedCount}`);
    }
  }, (error) => {
    console.error('❌ [Listener] Error in product listener:', error);
  });
  
  console.log('  ✓ Listening for new products');
}
