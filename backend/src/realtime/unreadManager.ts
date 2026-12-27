/**
 * Unread Manager - Self-Hosted on Railway
 * 
 * Replaces Firebase RTDB unread counts with Firestore-based system
 * Tracks unread message counts per conversation per user
 * 
 * Features:
 * - Per-conversation unread counts
 * - Batch updates for efficiency
 * - Real-time sync via Firestore listeners (client-side)
 * - Total unread count across all conversations
 */

import * as admin from 'firebase-admin';

const db = admin.firestore();

// In-memory cache for quick access
interface UnreadData {
  conversationId: string;
  userId: string;
  unreadCount: number;
  lastUpdated: number;
}

const unreadCache = new Map<string, UnreadData>(); // key: `${convId}_${userId}`

/**
 * Increment unread count for a user in a conversation
 */
export async function incrementUnread(
  conversationId: string,
  userId: string
): Promise<number> {
  const key = `${conversationId}_${userId}`;
  
  // Update cache
  const cached = unreadCache.get(key);
  const newCount = cached ? cached.unreadCount + 1 : 1;
  
  unreadCache.set(key, {
    conversationId,
    userId,
    unreadCount: newCount,
    lastUpdated: Date.now(),
  });
  
  // Update Firestore (for persistence and real-time sync)
  const unreadRef = db.collection('conversations').doc(conversationId)
    .collection('unread_counts').doc(userId);
  
  await unreadRef.set({
    count: admin.firestore.FieldValue.increment(1),
    last_updated: admin.firestore.FieldValue.serverTimestamp(),
  }, { merge: true });
  
  // Update user's total unread count
  await updateTotalUnread(userId, 1);
  
  console.log(`📬 Incremented unread: conv=${conversationId}, user=${userId}, count=${newCount}`);
  
  return newCount;
}

/**
 * Reset unread count for a user in a conversation (mark as read)
 */
export async function resetUnread(
  conversationId: string,
  userId: string
): Promise<void> {
  const key = `${conversationId}_${userId}`;
  
  // Get current count before resetting (for total unread adjustment)
  const cached = unreadCache.get(key);
  const previousCount = cached?.unreadCount || 0;
  
  // Update cache
  unreadCache.set(key, {
    conversationId,
    userId,
    unreadCount: 0,
    lastUpdated: Date.now(),
  });
  
  // Update Firestore
  const unreadRef = db.collection('conversations').doc(conversationId)
    .collection('unread_counts').doc(userId);
  
  await unreadRef.set({
    count: 0,
    last_updated: admin.firestore.FieldValue.serverTimestamp(),
  });
  
  // Update user's total unread count (decrement by previous count)
  if (previousCount > 0) {
    await updateTotalUnread(userId, -previousCount);
  }
  
  console.log(`✅ Reset unread: conv=${conversationId}, user=${userId}`);
}

/**
 * Get unread count for a specific conversation
 */
export async function getUnread(
  conversationId: string,
  userId: string
): Promise<number> {
  const key = `${conversationId}_${userId}`;
  
  // Check cache first
  const cached = unreadCache.get(key);
  if (cached) {
    return cached.unreadCount;
  }
  
  // Fallback to Firestore
  const unreadRef = db.collection('conversations').doc(conversationId)
    .collection('unread_counts').doc(userId);
  
  const doc = await unreadRef.get();
  if (!doc.exists) {
    return 0;
  }
  
  const count = doc.data()?.count || 0;
  
  // Update cache
  unreadCache.set(key, {
    conversationId,
    userId,
    unreadCount: count,
    lastUpdated: Date.now(),
  });
  
  return count;
}

/**
 * Get unread counts for all conversations of a user
 */
export async function getAllUnread(userId: string): Promise<Map<string, number>> {
  const result = new Map<string, number>();
  
  // Query Firestore for all conversations this user is in
  const conversationsSnapshot = await db.collection('conversations')
    .where('participant_ids', 'array-contains', userId)
    .get();
  
  // For each conversation, get the unread count
  const unreadPromises = conversationsSnapshot.docs.map(async (convDoc) => {
    const convId = convDoc.id;
    const unreadRef = convDoc.ref.collection('unread_counts').doc(userId);
    const unreadDoc = await unreadRef.get();
    
    const count = unreadDoc.exists ? (unreadDoc.data()?.count || 0) : 0;
    
    if (count > 0) {
      result.set(convId, count);
      
      // Update cache
      const key = `${convId}_${userId}`;
      unreadCache.set(key, {
        conversationId: convId,
        userId,
        unreadCount: count,
        lastUpdated: Date.now(),
      });
    }
  });
  
  await Promise.all(unreadPromises);
  
  return result;
}

/**
 * Get total unread count across all conversations
 */
export async function getTotalUnread(userId: string): Promise<number> {
  const doc = await db.collection('user_unread_totals').doc(userId).get();
  
  if (!doc.exists) {
    return 0;
  }
  
  return doc.data()?.total || 0;
}

/**
 * Update user's total unread count
 * @param delta - positive to increment, negative to decrement
 */
async function updateTotalUnread(userId: string, delta: number): Promise<void> {
  const totalRef = db.collection('user_unread_totals').doc(userId);
  
  await totalRef.set({
    total: admin.firestore.FieldValue.increment(delta),
    last_updated: admin.firestore.FieldValue.serverTimestamp(),
  }, { merge: true });
}

/**
 * Batch update unread counts (for efficiency)
 * Used when processing multiple messages at once
 */
export async function batchUpdateUnread(
  updates: Array<{
    conversationId: string;
    userId: string;
    delta: number; // positive = increment, negative = decrement, 0 = reset
  }>
): Promise<void> {
  const batch = db.batch();
  
  for (const update of updates) {
    const { conversationId, userId, delta } = update;
    const key = `${conversationId}_${userId}`;
    
    const unreadRef = db.collection('conversations').doc(conversationId)
      .collection('unread_counts').doc(userId);
    
    if (delta === 0) {
      // Reset
      batch.set(unreadRef, {
        count: 0,
        last_updated: admin.firestore.FieldValue.serverTimestamp(),
      });
      
      unreadCache.set(key, {
        conversationId,
        userId,
        unreadCount: 0,
        lastUpdated: Date.now(),
      });
    } else {
      // Increment/decrement
      batch.set(unreadRef, {
        count: admin.firestore.FieldValue.increment(delta),
        last_updated: admin.firestore.FieldValue.serverTimestamp(),
      }, { merge: true });
      
      const cached = unreadCache.get(key);
      const newCount = Math.max(0, (cached?.unreadCount || 0) + delta);
      
      unreadCache.set(key, {
        conversationId,
        userId,
        unreadCount: newCount,
        lastUpdated: Date.now(),
      });
    }
    
    // Update total
    const totalRef = db.collection('user_unread_totals').doc(userId);
    batch.set(totalRef, {
      total: admin.firestore.FieldValue.increment(delta),
      last_updated: admin.firestore.FieldValue.serverTimestamp(),
    }, { merge: true });
  }
  
  await batch.commit();
  
  console.log(`📦 Batch updated ${updates.length} unread counts`);
}

export default {
  incrementUnread,
  resetUnread,
  getUnread,
  getAllUnread,
  getTotalUnread,
  batchUpdateUnread,
};
