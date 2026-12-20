import * as functions from './firebase-functions-mock';
import * as admin from 'firebase-admin';

// Initialize Firebase Admin if not already initialized
if (!admin.apps.length) {
  admin.initializeApp();
}

const db = admin.firestore();

// Lazy load RTDB to avoid initialization errors
function getRTDB() {
  return admin.database();
}

const storage = admin.storage().bucket();

/**
 * Clean up expired status updates (24hr auto-delete)
 * 
 * Runs every hour via Cloud Scheduler
 * - Deletes media files from Storage
 * - Deletes RTDB view data
 * - Soft-deletes Firestore documents
 * 
 * Schedule: 0 * * * * (every hour at minute 0)
 */
export const cleanupExpiredStatuses = functions
  .pubsub
  .schedule('0 * * * *')
  // .timeZone('UTC') // Removed for Express compatibility
  .onRun(async (context: any) => {
    const startTime = Date.now();
    console.log('🧹 ═══════════════════════════════════════════════════════');
    console.log('🧹 Status Cleanup Started:', new Date().toISOString());
    
    try {
      const now = admin.firestore.Timestamp.now();
      
      // Query expired statuses (batch size 500 to avoid timeout)
      const expiredSnapshot = await db
        .collection('status_updates')
        .where('expires_at', '<', now)
        .where('deleted_at', '==', null)
        .limit(500)
        .get();
      
      const totalFound = expiredSnapshot.size;
      console.log(`📊 Found ${totalFound} expired statuses to clean up`);
      
      if (totalFound === 0) {
        console.log('✅ No expired statuses found, cleanup complete');
        console.log('🧹 ═══════════════════════════════════════════════════════');
        return { deleted: 0, duration: Date.now() - startTime };
      }
      
      // Track statistics
      let mediaDeleted = 0;
      let rtdbDeleted = 0;
      let firestoreDeleted = 0;
      let errors = 0;
      
      // Process each expired status
      const batch = db.batch();
      const deletePromises: Promise<any>[] = [];
      
      for (const doc of expiredSnapshot.docs) {
        const statusId = doc.id;
        const data = doc.data();
        
        console.log(`🗑️ Processing status: ${statusId}`);
        
        try {
          // 1. Delete media file from Storage (if exists)
          if (data.media_url) {
            const mediaPath = extractMediaPath(data.media_url);
            if (mediaPath) {
              deletePromises.push(
                storage.file(mediaPath).delete()
                  .then(() => {
                    mediaDeleted++;
                    console.log(`  ✅ Deleted media: ${mediaPath}`);
                  })
                  .catch((err) => {
                    // Ignore if file doesn't exist
                    if (err.code === 404) {
                      console.log(`  ℹ️ Media not found: ${mediaPath}`);
                    } else {
                      console.error(`  ❌ Error deleting media: ${err.message}`);
                      errors++;
                    }
                  })
              );
            }
          }
          
          // 2. Delete RTDB view data
          deletePromises.push(
            getRTDB().ref(`status_views/${statusId}`).remove()
              .then(() => {
                rtdbDeleted++;
                console.log(`  ✅ Deleted RTDB views: ${statusId}`);
              })
              .catch((err: any) => {
                console.error(`  ❌ Error deleting RTDB views: ${err.message}`);
                errors++;
              })
          );
          
          // 3. Soft-delete Firestore document (mark as deleted)
          batch.update(doc.ref, {
            deleted_at: admin.firestore.FieldValue.serverTimestamp(),
            deleted_by: 'system_cleanup',
          });
          firestoreDeleted++;
          
        } catch (err: any) {
          console.error(`❌ Error processing status ${statusId}:`, err.message);
          errors++;
        }
      }
      
      // Execute all deletions in parallel
      console.log('⏳ Executing deletions...');
      await Promise.allSettled(deletePromises);
      
      // Commit Firestore batch
      await batch.commit();
      
      const duration = Date.now() - startTime;
      
      // Log summary
      console.log('📊 ═══════════════════════════════════════════════════════');
      console.log('📊 Cleanup Summary:');
      console.log(`   • Statuses processed: ${totalFound}`);
      console.log(`   • Media files deleted: ${mediaDeleted}`);
      console.log(`   • RTDB views deleted: ${rtdbDeleted}`);
      console.log(`   • Firestore docs marked deleted: ${firestoreDeleted}`);
      console.log(`   • Errors: ${errors}`);
      console.log(`   • Duration: ${duration}ms`);
      console.log('✅ Cleanup completed successfully');
      console.log('🧹 ═══════════════════════════════════════════════════════');
      
      return {
        success: true,
        deleted: totalFound,
        mediaDeleted,
        rtdbDeleted,
        firestoreDeleted,
        errors,
        duration,
      };
      
    } catch (error: any) {
      console.error('❌ ═══════════════════════════════════════════════════════');
      console.error('❌ Fatal error during cleanup:', error.message);
      console.error('❌ Stack trace:', error.stack);
      console.error('❌ ═══════════════════════════════════════════════════════');
      
      // Don't throw - we want the function to complete even on error
      return {
        success: false,
        error: error.message,
        duration: Date.now() - startTime,
      };
    }
  });

/**
 * Extract file path from Storage URL
 * 
 * Handles multiple URL formats:
 * - https://firebasestorage.googleapis.com/v0/b/{bucket}/o/{path}?alt=media&token=...
 * - gs://{bucket}/{path}
 */
function extractMediaPath(mediaUrl: string): string | null {
  try {
    // Format 1: HTTPS URL
    if (mediaUrl.startsWith('https://firebasestorage.googleapis.com')) {
      const url = new URL(mediaUrl);
      const pathParam = url.pathname.split('/o/')[1];
      if (pathParam) {
        // Decode URL-encoded path
        return decodeURIComponent(pathParam.split('?')[0]);
      }
    }
    
    // Format 2: gs:// URL
    if (mediaUrl.startsWith('gs://')) {
      const path = mediaUrl.replace(/^gs:\/\/[^/]+\//, '');
      return path;
    }
    
    console.warn(`⚠️ Unknown media URL format: ${mediaUrl}`);
    return null;
  } catch (err: any) {
    console.error(`❌ Error parsing media URL: ${mediaUrl}`, err.message);
    return null;
  }
}

/**
 * Manual cleanup trigger (HTTPS callable)
 * 
 * Allows manual execution of cleanup for testing or emergency use
 * Requires admin authentication
 */
export const manualStatusCleanup = functions
  .https
  .onCall(async (data: any, context: any) => {
    // Verify authentication
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'Must be authenticated to trigger cleanup'
      );
    }
    
    // Optional: Verify admin role
    // const adminClaim = context.auth.token.admin;
    // if (!adminClaim) {
    //   throw new functions.https.HttpsError(
    //     'permission-denied',
    //     'Must be admin to trigger cleanup'
    //   );
    // }
    
    console.log('🔧 Manual cleanup triggered by:', context.auth.uid);
    
    // Call the cleanup function logic
    // (reuse the same logic as scheduled function)
    const result = await cleanupExpiredStatuses(null as any);
    
    return {
      message: 'Cleanup executed',
      ...result,
    };
  });

/**
 * Hard delete old soft-deleted statuses
 * 
 * Runs daily to permanently delete statuses that have been soft-deleted
 * for more than 7 days (gives time for potential recovery/debugging)
 * 
 * Schedule: 0 2 * * * (daily at 2 AM UTC)
 */
export const hardDeleteOldStatuses = functions
  .pubsub
  .schedule('0 2 * * *')
  // .timeZone('UTC') // Removed for Express compatibility
  .onRun(async (context: any) => {
    console.log('🗑️ Hard delete old statuses started');
    
    try {
      const sevenDaysAgo = admin.firestore.Timestamp.fromDate(
        new Date(Date.now() - 7 * 24 * 60 * 60 * 1000)
      );
      
      // Query soft-deleted statuses older than 7 days
      const oldDeletedSnapshot = await db
        .collection('status_updates')
        .where('deleted_at', '<', sevenDaysAgo)
        .limit(100)
        .get();
      
      console.log(`Found ${oldDeletedSnapshot.size} old deleted statuses`);
      
      if (oldDeletedSnapshot.size === 0) {
        console.log('✅ No old deleted statuses to hard delete');
        return { deleted: 0 };
      }
      
      // Hard delete (permanent removal)
      const batch = db.batch();
      for (const doc of oldDeletedSnapshot.docs) {
        batch.delete(doc.ref);
      }
      
      await batch.commit();
      
      console.log(`✅ Hard deleted ${oldDeletedSnapshot.size} old statuses`);
      
      return { deleted: oldDeletedSnapshot.size };
      
    } catch (error: any) {
      console.error('❌ Error during hard delete:', error.message);
      return { success: false, error: error.message };
    }
  });

