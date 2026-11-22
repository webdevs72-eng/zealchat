/**
 * Admin Cloud Function: Update Payscribe Configuration
 * Allows admins to update Payscribe API keys and settings
 */

import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';

interface UpdatePayscribeConfigRequest {
  publicKey?: string;
  secretKey?: string;
  baseUrl?: string;
  usePayscribe?: boolean; // Feature flag
}

export const updatePayscribeConfig = functions.https.onCall(
  async (data: UpdatePayscribeConfigRequest, context) => {
    // ========================================================================
    // STEP 1: Check Authentication
    // ========================================================================
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'User must be authenticated to update configuration.'
      );
    }

    const userId = context.auth.uid;

    try {
      // ========================================================================
      // STEP 2: Verify Admin Privileges
      // ========================================================================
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

      const adminData = adminDoc.data();
      const role = adminData?.role;

      // Only super_admin and admin can update config
      if (role !== 'super_admin' && role !== 'admin') {
        throw new functions.https.HttpsError(
          'permission-denied',
          'Insufficient permissions to update configuration.'
        );
      }

      console.log(`Admin ${userId} updating Payscribe configuration`);

      // ========================================================================
      // STEP 3: Validate Input
      // ========================================================================
      if (data.baseUrl && !data.baseUrl.startsWith('https://')) {
        throw new functions.https.HttpsError(
          'invalid-argument',
          'Base URL must start with https://'
        );
      }

      // ========================================================================
      // STEP 4: Prepare Update Data
      // ========================================================================
      const updateData: any = {
        updated_at: admin.firestore.FieldValue.serverTimestamp(),
        updated_by: userId,
      };

      if (data.publicKey !== undefined) {
        updateData.payscribe_public_key = data.publicKey;
        console.log('✅ Updating public key');
      }
      
      if (data.secretKey !== undefined) {
        updateData.payscribe_secret_key = data.secretKey;
        console.log('✅ Updating secret key');
      }
      
      if (data.baseUrl !== undefined) {
        updateData.payscribe_base_url = data.baseUrl;
        console.log('✅ Updating base URL:', data.baseUrl);
      }
      
      if (data.usePayscribe !== undefined) {
        updateData.use_payscribe = data.usePayscribe;
        console.log('✅ Updating feature flag:', data.usePayscribe);
      }

      // ========================================================================
      // STEP 5: Update Configuration in Firestore
      // ========================================================================
      await admin
        .firestore()
        .collection('admin_settings')
        .doc('default')
        .set(updateData, { merge: true });

      console.log('💾 Payscribe configuration updated in Firestore');

      // ========================================================================
      // STEP 6: Log Admin Activity
      // ========================================================================
      await admin
        .firestore()
        .collection('admin_activity_logs')
        .add({
          admin_id: userId,
          admin_email: context.auth.token.email || 'unknown',
          action: 'updatePayscribeConfig',
          details: {
            fields_updated: Object.keys(updateData).filter(
              (k) => k !== 'updated_at' && k !== 'updated_by'
            ),
            use_payscribe: data.usePayscribe,
          },
          timestamp: admin.firestore.FieldValue.serverTimestamp(),
          ip_address: context.rawRequest?.ip || null,
        });

      console.log('📝 Admin activity logged');

      return {
        success: true,
        message: 'Payscribe configuration updated successfully',
        updated_fields: Object.keys(updateData).filter(
          (k) => k !== 'updated_at' && k !== 'updated_by'
        ),
      };
    } catch (error: any) {
      console.error('❌ Error updating Payscribe config:', error);

      if (error instanceof functions.https.HttpsError) {
        throw error;
      }

      throw new functions.https.HttpsError(
        'internal',
        'Failed to update Payscribe configuration',
        error.message
      );
    }
  }
);
