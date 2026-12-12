/**
 * Review Queue Manager Module
 * 
 * Manages responses that need admin review (no matching rule)
 */

import * as admin from 'firebase-admin';
import { ProviderId } from '../../constants/providers';
import { BillType } from '../../constants/billTypes';
import { Environment, RuleOutcome } from '../../constants/statuses';
import { COLLECTIONS } from '../../constants/collections';
import { ResponseReviewQueueEntry } from '../../types/responseRule.types';
import { extractCandidateFields } from './responseParser';

/**
 * Add response to review queue
 * 
 * @param transactionId - Transaction ID
 * @param providerId - Provider ID
 * @param billType - Bill type
 * @param environment - Environment
 * @param userId - User ID
 * @param amount - Transaction amount
 * @param recipient - Recipient
 * @param rawResponse - Raw provider response
 * @param httpStatus - HTTP status code
 * @returns Queue entry ID
 */
export async function addToReviewQueue(
  transactionId: string,
  providerId: ProviderId,
  billType: BillType,
  environment: Environment,
  userId: string,
  amount: number,
  recipient: string,
  rawResponse: any,
  httpStatus: number
): Promise<string> {
  try {
    // Extract candidate fields to help admin
    const candidates = extractCandidateFields(rawResponse);
    
    const queueEntry: Omit<ResponseReviewQueueEntry, 'queueId'> = {
      transactionId,
      providerId,
      billType,
      environment,
      userId,
      amount,
      recipient,
      rawResponse: typeof rawResponse === 'object' ? rawResponse : { raw: rawResponse },
      httpStatus,
      extractedCandidates: candidates,
      reviewed: false,
      reviewedBy: null,
      reviewedAt: null,
      resolvedStatus: null,
      adminNotes: null,
      createdAt: admin.firestore.FieldValue.serverTimestamp() as any,
    };
    
    const docRef = await admin
      .firestore()
      .collection(COLLECTIONS.RESPONSE_REVIEW_QUEUE)
      .add(queueEntry);
    
    console.log(`Added to review queue: ${docRef.id}`, {
      transactionId,
      providerId,
      billType,
    });
    
    return docRef.id;
  } catch (error) {
    console.error('Add to review queue error:', error);
    return '';
  }
}

/**
 * Get pending review queue entries
 * 
 * @param limit - Maximum number of entries
 * @returns List of pending entries
 */
export async function getPendingReviews(limit: number = 50): Promise<ResponseReviewQueueEntry[]> {
  try {
    const snapshot = await admin
      .firestore()
      .collection(COLLECTIONS.RESPONSE_REVIEW_QUEUE)
      .where('reviewed', '==', false)
      .orderBy('createdAt', 'desc')
      .limit(limit)
      .get();
    
    return snapshot.docs.map(doc => ({
      ...doc.data(),
      queueId: doc.id,
    } as ResponseReviewQueueEntry));
  } catch (error) {
    console.error('Get pending reviews error:', error);
    return [];
  }
}

/**
 * Get review queue entries by provider
 * 
 * @param providerId - Provider ID
 * @param reviewedOnly - Only return reviewed entries
 * @param limit - Maximum entries
 * @returns List of entries
 */
export async function getReviewsByProvider(
  providerId: ProviderId,
  reviewedOnly: boolean = false,
  limit: number = 50
): Promise<ResponseReviewQueueEntry[]> {
  try {
    let query = admin
      .firestore()
      .collection(COLLECTIONS.RESPONSE_REVIEW_QUEUE)
      .where('providerId', '==', providerId);
    
    if (reviewedOnly) {
      query = query.where('reviewed', '==', true);
    }
    
    const snapshot = await query
      .orderBy('createdAt', 'desc')
      .limit(limit)
      .get();
    
    return snapshot.docs.map(doc => ({
      ...doc.data(),
      queueId: doc.id,
    } as ResponseReviewQueueEntry));
  } catch (error) {
    console.error('Get reviews by provider error:', error);
    return [];
  }
}

/**
 * Mark review entry as reviewed
 * 
 * @param queueId - Queue entry ID
 * @param adminId - Admin user ID
 * @param resolvedStatus - Final status determination
 * @param adminNotes - Admin notes
 * @returns Success status
 */
export async function markAsReviewed(
  queueId: string,
  adminId: string,
  resolvedStatus: RuleOutcome,
  adminNotes: string | null = null
): Promise<{ success: boolean; error?: string }> {
  try {
    await admin
      .firestore()
      .collection(COLLECTIONS.RESPONSE_REVIEW_QUEUE)
      .doc(queueId)
      .update({
        reviewed: true,
        reviewedBy: adminId,
        reviewedAt: admin.firestore.FieldValue.serverTimestamp(),
        resolvedStatus,
        adminNotes,
      });
    
    console.log(`Review marked as reviewed: ${queueId}`, {
      adminId,
      resolvedStatus,
    });
    
    return { success: true };
  } catch (error) {
    console.error('Mark as reviewed error:', error);
    return {
      success: false,
      error: 'Failed to mark as reviewed',
    };
  }
}

/**
 * Get review queue stats
 * 
 * @returns Queue statistics
 */
export async function getReviewQueueStats(): Promise<{
  totalPending: number;
  totalReviewed: number;
  byProvider: Record<string, { pending: number; reviewed: number }>;
}> {
  try {
    const allDocs = await admin
      .firestore()
      .collection(COLLECTIONS.RESPONSE_REVIEW_QUEUE)
      .get();
    
    let totalPending = 0;
    let totalReviewed = 0;
    const byProvider: Record<string, { pending: number; reviewed: number }> = {};
    
    allDocs.docs.forEach(doc => {
      const data = doc.data();
      const reviewed = data.reviewed === true;
      const providerId = data.providerId;
      
      if (reviewed) {
        totalReviewed++;
      } else {
        totalPending++;
      }
      
      if (!byProvider[providerId]) {
        byProvider[providerId] = { pending: 0, reviewed: 0 };
      }
      
      if (reviewed) {
        byProvider[providerId].reviewed++;
      } else {
        byProvider[providerId].pending++;
      }
    });
    
    return {
      totalPending,
      totalReviewed,
      byProvider,
    };
  } catch (error) {
    console.error('Get review queue stats error:', error);
    return {
      totalPending: 0,
      totalReviewed: 0,
      byProvider: {},
    };
  }
}

/**
 * Delete old reviewed entries (cleanup task)
 * 
 * @param olderThanDays - Delete entries older than this
 * @returns Number deleted
 */
export async function cleanupOldReviews(olderThanDays: number = 30): Promise<number> {
  const cutoffTime = admin.firestore.Timestamp.fromMillis(
    Date.now() - (olderThanDays * 24 * 60 * 60 * 1000)
  );
  
  try {
    const oldDocs = await admin
      .firestore()
      .collection(COLLECTIONS.RESPONSE_REVIEW_QUEUE)
      .where('reviewed', '==', true)
      .where('createdAt', '<', cutoffTime)
      .limit(500)
      .get();
    
    const batch = admin.firestore().batch();
    
    oldDocs.docs.forEach(doc => {
      batch.delete(doc.ref);
    });
    
    await batch.commit();
    
    console.log(`Cleaned up ${oldDocs.size} old review entries`);
    
    return oldDocs.size;
  } catch (error) {
    console.error('Cleanup old reviews error:', error);
    return 0;
  }
}
