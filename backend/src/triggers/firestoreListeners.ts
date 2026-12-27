/**
 * Firestore Listeners
 * 
 * Replaces Firebase Cloud Functions triggers with real-time Firestore listeners
 * These run continuously in the Express app on Railway
 */

import * as admin from 'firebase-admin';

const db = admin.firestore();

// Import trigger handlers
import { sendChatMessageNotification, sendChatNotificationOnUploadComplete } from '../sendChatNotification';
import { onMessageCreate } from '../messaging/onMessageCreate';
import { onMerchantFollowed, onMerchantUnfollowed, onProductCreated } from '../follows/followNotifications';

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
 */
function listenForNewMessages() {
  db.collectionGroup('messages').onSnapshot(async (snapshot) => {
    for (const change of snapshot.docChanges()) {
      if (change.type === 'added') {
        const doc = change.doc;
        const docId = doc.id;
        const docPath = doc.ref.path;
        
        // Check if already processed
        const trackingKey = `msg_create_${docPath}`;
        if (processedDocs.has(trackingKey)) {
          continue;
        }
        processedDocs.add(trackingKey);
        
        try {
          // Extract conversationId from path: conversations/{convId}/messages/{msgId}
          const pathParts = docPath.split('/');
          const convId = pathParts[1];
          const msgId = pathParts[3];
          
          console.log(`📨 [Listener] New message detected: ${msgId} in conversation ${convId}`);
          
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
          
          console.log(`✅ [Listener] Processed new message: ${msgId}`);
        } catch (error) {
          console.error(`❌ [Listener] Error processing new message ${docId}:`, error);
        }
      }
    }
  }, (error) => {
    console.error('❌ [Listener] Error in message listener:', error);
  });
  
  console.log('  ✓ Listening for new messages (onCreate)');
}

/**
 * Listen for message updates (upload completion)
 * Triggers: sendChatNotificationOnUploadComplete
 */
function listenForMessageUpdates() {
  db.collectionGroup('messages').onSnapshot(async (snapshot) => {
    for (const change of snapshot.docChanges()) {
      if (change.type === 'modified') {
        const beforeDoc = { data: () => change.doc.data() }; // Mock before data
        const afterDoc = change.doc;
        const docPath = afterDoc.ref.path;
        
        // Check if already processed
        const trackingKey = `msg_update_${docPath}_${afterDoc.updateTime?.toMillis()}`;
        if (processedDocs.has(trackingKey)) {
          continue;
        }
        processedDocs.add(trackingKey);
        
        try {
          // Extract conversationId and messageId from path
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
          
          // Create change object with before/after
          const changeObj = {
            before: beforeDoc as any,
            after: afterDoc as any,
          };
          
          // Run sendChatNotificationOnUploadComplete
          await sendChatNotificationOnUploadComplete.handler(changeObj as any, context);
        } catch (error) {
          console.error(`❌ [Listener] Error processing message update ${afterDoc.id}:`, error);
        }
      }
    }
  }, (error) => {
    console.error('❌ [Listener] Error in message update listener:', error);
  });
  
  console.log('  ✓ Listening for message updates (onUpdate)');
}

/**
 * Listen for merchant follows/unfollows
 * Triggers: onMerchantFollowed, onMerchantUnfollowed
 */
function listenForMerchantFollows() {
  db.collection('merchant_follows').onSnapshot(async (snapshot) => {
    for (const change of snapshot.docChanges()) {
      const doc = change.doc;
      const docId = doc.id;
      
      if (change.type === 'added') {
        const trackingKey = `follow_add_${docId}`;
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
          
          await onMerchantFollowed.handler(doc as any, context);
          console.log(`✅ [Listener] Processed merchant follow: ${docId}`);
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
          console.log(`✅ [Listener] Processed merchant unfollow: ${docId}`);
        } catch (error) {
          console.error(`❌ [Listener] Error processing unfollow ${docId}:`, error);
        }
      }
    }
  }, (error) => {
    console.error('❌ [Listener] Error in follow listener:', error);
  });
  
  console.log('  ✓ Listening for merchant follows/unfollows');
}

/**
 * Listen for new products
 * Triggers: onProductCreated
 */
function listenForNewProducts() {
  db.collection('products').onSnapshot(async (snapshot) => {
    for (const change of snapshot.docChanges()) {
      if (change.type === 'added') {
        const doc = change.doc;
        const docId = doc.id;
        
        const trackingKey = `product_add_${docId}`;
        if (processedDocs.has(trackingKey)) {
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
          console.log(`✅ [Listener] Processed new product: ${docId}`);
        } catch (error) {
          console.error(`❌ [Listener] Error processing product ${docId}:`, error);
        }
      }
    }
  }, (error) => {
    console.error('❌ [Listener] Error in product listener:', error);
  });
  
  console.log('  ✓ Listening for new products');
}
