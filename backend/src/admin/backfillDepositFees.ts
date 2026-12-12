/**
 * Backfill deposit fee fields for existing checkout transactions
 * 
 * This migration adds deposit_fee, deposit_fee_mode, and deposit_fee_value fields
 * to existing checkout_transactions that don't have them.
 * 
 * Run with: firebase functions:shell
 * Then: backfillDepositFees()
 */

import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';

export const backfillDepositFees = functions.https.onCall(
  async (data, context) => {
    // Check authentication
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'User must be authenticated.'
      );
    }

    const userId = context.auth.uid;

    try {
      // Check if user is admin
      const adminDoc = await admin
        .firestore()
        .collection('admins')
        .doc(userId)
        .get();

      if (!adminDoc.exists) {
        throw new functions.https.HttpsError(
          'permission-denied',
          'User does not have admin privileges.'
        );
      }

      console.log('🔄 Starting deposit fee backfill migration...');

      // Get current deposit fee settings
      const settingsDoc = await admin
        .firestore()
        .collection('admin_settings')
        .doc('default')
        .get();

      const currentFeeMode = settingsDoc.exists
        ? settingsDoc.data()?.deposit_fee_mode || 'none'
        : 'none';
      const currentFeeValue = settingsDoc.exists
        ? settingsDoc.data()?.deposit_fee_value || 0
        : 0;

      console.log(`📋 Current fee settings: ${currentFeeMode} - ${currentFeeValue}`);

      // Get all checkout transactions
      const checkoutSnapshot = await admin
        .firestore()
        .collection('checkout_transactions')
        .get();

      let updatedCount = 0;
      let skippedCount = 0;
      const batch = admin.firestore().batch();

      for (const doc of checkoutSnapshot.docs) {
        const data = doc.data();

        // Skip if already has deposit_fee field
        if (data.deposit_fee !== undefined) {
          skippedCount++;
          continue;
        }

        // Calculate fee based on current settings
        let calculatedFee = 0;
        if (currentFeeMode === 'percentage' && data.amount) {
          calculatedFee = (data.amount * currentFeeValue) / 100;
        } else if (currentFeeMode === 'fixed') {
          calculatedFee = currentFeeValue;
        }

        // Update document with fee fields
        batch.update(doc.ref, {
          deposit_fee: calculatedFee,
          deposit_fee_mode: currentFeeMode,
          deposit_fee_value: currentFeeValue,
          backfilled: true, // Flag to indicate this was backfilled
          backfilled_at: admin.firestore.FieldValue.serverTimestamp(),
        });

        updatedCount++;

        // Commit batch every 500 documents (Firestore limit)
        if (updatedCount % 500 === 0) {
          await batch.commit();
          console.log(`✅ Committed batch: ${updatedCount} documents updated`);
        }
      }

      // Commit remaining documents
      if (updatedCount % 500 !== 0) {
        await batch.commit();
      }

      console.log('✅ Deposit fee backfill complete!');
      console.log(`   Updated: ${updatedCount} transactions`);
      console.log(`   Skipped: ${skippedCount} transactions (already have fee data)`);

      return {
        success: true,
        updated: updatedCount,
        skipped: skippedCount,
        message: `Successfully backfilled ${updatedCount} checkout transactions with fee data`,
      };
    } catch (error: any) {
      console.error('❌ Error during backfill:', error);

      if (error instanceof functions.https.HttpsError) {
        throw error;
      }

      throw new functions.https.HttpsError(
        'internal',
        'Failed to backfill deposit fees',
        error.message
      );
    }
  }
);
