// Admin Cloud Function: Update StroWallet Configuration
// Allows admins to update API keys, environment, and webhook settings

import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';

interface UpdateConfigRequest {
  publicKey?: string;
  secretKey?: string;
  environment?: 'sandbox' | 'live';
  webhookUrl?: string;
}

export const updateStroWalletConfig = functions.https.onCall(
  async (data: UpdateConfigRequest, context) => {
    // Check authentication
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'User must be authenticated to update configuration.'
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

      const adminData = adminDoc.data();
      const role = adminData?.role;

      // Only super_admin and admin can update config
      if (role !== 'super_admin' && role !== 'admin') {
        throw new functions.https.HttpsError(
          'permission-denied',
          'Insufficient permissions to update configuration.'
        );
      }

      // Validate input
      if (data.environment && !['sandbox', 'live'].includes(data.environment)) {
        throw new functions.https.HttpsError(
          'invalid-argument',
          'Environment must be either "sandbox" or "live".'
        );
      }

      // Prepare update data
      const updateData: any = {
        updated_at: admin.firestore.FieldValue.serverTimestamp(),
        updated_by: userId,
      };

      if (data.publicKey !== undefined) {
        updateData.public_key = data.publicKey;
      }
      if (data.secretKey !== undefined) {
        updateData.secret_key = data.secretKey;
      }
      if (data.environment !== undefined) {
        updateData.environment = data.environment;
      }
      if (data.webhookUrl !== undefined) {
        updateData.webhook_url = data.webhookUrl;
      }

      // Update configuration
      await admin
        .firestore()
        .collection('admin_settings')
        .doc('strowallet_config')
        .set(updateData, { merge: true });

      // Log activity
      await admin
        .firestore()
        .collection('admin_activity_logs')
        .add({
          admin_id: userId,
          admin_email: context.auth.token.email || 'unknown',
          action: 'updateConfig',
          details: {
            fields_updated: Object.keys(updateData).filter(
              (k) => k !== 'updated_at' && k !== 'updated_by'
            ),
            environment: data.environment,
          },
          timestamp: admin.firestore.FieldValue.serverTimestamp(),
          ip_address: context.rawRequest?.ip || null,
        });

      return {
        success: true,
        message: 'StroWallet configuration updated successfully',
      };
    } catch (error: any) {
      console.error('Error updating StroWallet config:', error);

      if (error instanceof functions.https.HttpsError) {
        throw error;
      }

      throw new functions.https.HttpsError(
        'internal',
        'Failed to update configuration',
        error.message
      );
    }
  }
);
