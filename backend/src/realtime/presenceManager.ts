/**
 * Presence Manager - Self-Hosted on Railway
 * 
 * Replaces Firebase RTDB presence system with Redis/PostgreSQL
 * Tracks user online/offline status, last seen, typing indicators
 * 
 * Features:
 * - Real-time online status updates
 * - Automatic offline detection (heartbeat timeout)
 * - Last seen timestamp
 * - Typing indicators
 * - Conversation-specific presence
 */

import * as admin from 'firebase-admin';

const db = admin.firestore();

// In-memory presence cache (for Railway instance)
// TODO: Replace with Redis for multi-instance support
interface PresenceData {
  userId: string;
  status: 'online' | 'offline' | 'away';
  lastSeen: number;
  lastHeartbeat: number;
  deviceId?: string;
  platform?: string;
}

interface TypingIndicator {
  userId: string;
  conversationId: string;
  isTyping: boolean;
  timestamp: number;
}

const presenceCache = new Map<string, PresenceData>();
const typingCache = new Map<string, TypingIndicator>(); // key: `${convId}_${userId}`

// Heartbeat timeout: 30 seconds
const HEARTBEAT_TIMEOUT_MS = 30 * 1000;

// Cleanup interval: check for stale presence every 10 seconds
setInterval(() => {
  cleanupStalePresence();
}, 10000);

/**
 * Update user presence (heartbeat)
 */
export async function updatePresence(
  userId: string,
  status: 'online' | 'offline' | 'away',
  deviceId?: string,
  platform?: string
): Promise<void> {
  const now = Date.now();
  
  const presenceData: PresenceData = {
    userId,
    status,
    lastSeen: now,
    lastHeartbeat: now,
    deviceId,
    platform,
  };
  
  // Update in-memory cache
  presenceCache.set(userId, presenceData);
  
  // Update Firestore (for persistence and cross-instance sync)
  // Filter out undefined values to avoid Firestore errors
  const firestoreData: any = {
    status,
    last_seen: admin.firestore.Timestamp.fromMillis(now),
    last_heartbeat: admin.firestore.Timestamp.fromMillis(now),
  };
  
  // Only add optional fields if they're defined
  if (deviceId !== undefined) {
    firestoreData.device_id = deviceId;
  }
  if (platform !== undefined) {
    firestoreData.platform = platform;
  }
  
  await db.collection('user_presence').doc(userId).set(firestoreData, { merge: true });
  
  console.log(`✅ Presence updated: ${userId} -> ${status}`);
}

/**
 * Get user presence
 */
export async function getPresence(userId: string): Promise<PresenceData | null> {
  // Check cache first
  const cached = presenceCache.get(userId);
  if (cached) {
    // Check if heartbeat is recent (< 30 seconds old)
    const isStale = Date.now() - cached.lastHeartbeat > HEARTBEAT_TIMEOUT_MS;
    if (!isStale) {
      return cached;
    }
  }
  
  // Fallback to Firestore
  const doc = await db.collection('user_presence').doc(userId).get();
  if (!doc.exists) {
    return null;
  }
  
  const data = doc.data()!;
  return {
    userId,
    status: data.status,
    lastSeen: data.last_seen?.toMillis() || 0,
    lastHeartbeat: data.last_heartbeat?.toMillis() || 0,
    deviceId: data.device_id,
    platform: data.platform,
  };
}

/**
 * Get multiple users' presence (batch)
 */
export async function getMultiplePresence(userIds: string[]): Promise<Map<string, PresenceData>> {
  const result = new Map<string, PresenceData>();
  
  // Check cache first
  const uncachedIds: string[] = [];
  for (const userId of userIds) {
    const cached = presenceCache.get(userId);
    if (cached && Date.now() - cached.lastHeartbeat <= HEARTBEAT_TIMEOUT_MS) {
      result.set(userId, cached);
    } else {
      uncachedIds.push(userId);
    }
  }
  
  // Fetch uncached from Firestore in batches (max 10 per batch)
  const batchSize = 10;
  for (let i = 0; i < uncachedIds.length; i += batchSize) {
    const batch = uncachedIds.slice(i, i + batchSize);
    const docs = await Promise.all(
      batch.map(userId => db.collection('user_presence').doc(userId).get())
    );
    
    docs.forEach((doc, index) => {
      if (doc.exists) {
        const data = doc.data()!;
        const presenceData: PresenceData = {
          userId: batch[index],
          status: data.status,
          lastSeen: data.last_seen?.toMillis() || 0,
          lastHeartbeat: data.last_heartbeat?.toMillis() || 0,
          deviceId: data.device_id,
          platform: data.platform,
        };
        result.set(batch[index], presenceData);
      }
    });
  }
  
  return result;
}

/**
 * Set user offline
 */
export async function setOffline(userId: string): Promise<void> {
  const now = Date.now();
  
  // Update cache
  const cached = presenceCache.get(userId);
  if (cached) {
    cached.status = 'offline';
    cached.lastSeen = now;
  }
  
  // Update Firestore
  await db.collection('user_presence').doc(userId).update({
    status: 'offline',
    last_seen: admin.firestore.Timestamp.fromMillis(now),
  });
  
  console.log(`🔴 User went offline: ${userId}`);
}

/**
 * Cleanup stale presence (users who haven't sent heartbeat in 30s)
 */
function cleanupStalePresence(): void {
  const now = Date.now();
  let cleanedCount = 0;
  
  for (const [userId, presence] of presenceCache.entries()) {
    const timeSinceHeartbeat = now - presence.lastHeartbeat;
    
    if (timeSinceHeartbeat > HEARTBEAT_TIMEOUT_MS && presence.status !== 'offline') {
      // Mark as offline in cache
      presence.status = 'offline';
      presence.lastSeen = now;
      
      // Update Firestore (async, don't await)
      db.collection('user_presence').doc(userId).update({
        status: 'offline',
        last_seen: admin.firestore.Timestamp.fromMillis(now),
      }).catch(err => {
        console.error(`Error updating offline status for ${userId}:`, err);
      });
      
      cleanedCount++;
    }
  }
  
  if (cleanedCount > 0) {
    console.log(`🧹 Cleaned up ${cleanedCount} stale presence entries`);
  }
}

/**
 * Set typing indicator
 */
export async function setTyping(
  userId: string,
  conversationId: string,
  isTyping: boolean
): Promise<void> {
  const key = `${conversationId}_${userId}`;
  const now = Date.now();
  
  if (isTyping) {
    typingCache.set(key, {
      userId,
      conversationId,
      isTyping: true,
      timestamp: now,
    });
  } else {
    typingCache.delete(key);
  }
  
  // Store in Firestore for real-time listeners
  await db.collection('conversations').doc(conversationId)
    .collection('typing_indicators').doc(userId)
    .set({
      is_typing: isTyping,
      timestamp: admin.firestore.Timestamp.fromMillis(now),
    });
}

/**
 * Get typing indicators for a conversation
 */
export async function getTyping(conversationId: string): Promise<TypingIndicator[]> {
  const result: TypingIndicator[] = [];
  const now = Date.now();
  
  // Check cache first (remove stale entries > 5 seconds old)
  for (const [key, indicator] of typingCache.entries()) {
    if (indicator.conversationId === conversationId) {
      const isStale = now - indicator.timestamp > 5000;
      if (isStale) {
        typingCache.delete(key);
      } else {
        result.push(indicator);
      }
    }
  }
  
  return result;
}

/**
 * Cleanup old typing indicators (run periodically)
 */
setInterval(() => {
  const now = Date.now();
  let cleanedCount = 0;
  
  for (const [key, indicator] of typingCache.entries()) {
    const timeSinceUpdate = now - indicator.timestamp;
    if (timeSinceUpdate > 5000) { // 5 seconds timeout
      typingCache.delete(key);
      cleanedCount++;
    }
  }
  
  if (cleanedCount > 0) {
    console.log(`🧹 Cleaned up ${cleanedCount} stale typing indicators`);
  }
}, 5000);

export default {
  updatePresence,
  getPresence,
  getMultiplePresence,
  setOffline,
  setTyping,
  getTyping,
};
