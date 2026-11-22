// Admin Cloud Function: Update Profit Settings
// Allows admins to configure profit margins per category

import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';

interface ProfitSettings {
  enabled?: boolean;
  mode?: 'percentage' | 'flat';
  airtime?: {
    percentage?: number;
    flat_amount?: number;
  };
  data?: {
    percentage?: number;
    flat_amount?: number;
  };
  cable?: {
    percentage?: number;
    flat_amount?: number;
  };
  electricity?: {
    percentage?: number;
    flat_amount?: number;
  };
}

export const updateProfitSettings = functions.https.onCall(
  async (data: ProfitSettings, context) => {
    // Check authentication
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'User must be authenticated to update profit settings.'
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

      // Only super_admin and admin can update profit settings
      if (role !== 'super_admin' && role !== 'admin') {
        throw new functions.https.HttpsError(
          'permission-denied',
          'Insufficient permissions to update profit settings.'
        );
      }

      // Validate input
      if (data.mode && !['percentage', 'flat'].includes(data.mode)) {
        throw new functions.https.HttpsError(
          'invalid-argument',
          'Profit mode must be either "percentage" or "flat".'
        );
      }

      // Validate percentage values (0-100)
      const validatePercentage = (value: number | undefined, field: string) => {
        if (value !== undefined && (value < 0 || value > 100)) {
          throw new functions.https.HttpsError(
            'invalid-argument',
            `${field} percentage must be between 0 and 100.`
          );
        }
      };

      validatePercentage(data.airtime?.percentage, 'Airtime');
      validatePercentage(data.data?.percentage, 'Data');
      validatePercentage(data.cable?.percentage, 'Cable');
      validatePercentage(data.electricity?.percentage, 'Electricity');

      // Prepare update data
      const updateData: any = {
        updated_at: admin.firestore.FieldValue.serverTimestamp(),
        updated_by: userId,
      };

      if (data.enabled !== undefined) {
        updateData.enabled = data.enabled;
      }
      if (data.mode !== undefined) {
        updateData.mode = data.mode;
      }
      if (data.airtime !== undefined) {
        updateData.airtime = data.airtime;
      }
      if (data.data !== undefined) {
        updateData.data = data.data;
      }
      if (data.cable !== undefined) {
        updateData.cable = data.cable;
      }
      if (data.electricity !== undefined) {
        updateData.electricity = data.electricity;
      }

      // Update settings
      await admin
        .firestore()
        .collection('admin_settings')
        .doc('bill_payment_settings')
        .set(updateData, { merge: true });

      // Log activity
      await admin
        .firestore()
        .collection('admin_activity_logs')
        .add({
          admin_id: userId,
          admin_email: context.auth.token.email || 'unknown',
          action: 'updateProfitSettings',
          details: {
            enabled: data.enabled,
            mode: data.mode,
            categories_updated: Object.keys(data).filter(
              (k) => !['enabled', 'mode'].includes(k)
            ),
          },
          timestamp: admin.firestore.FieldValue.serverTimestamp(),
          ip_address: context.rawRequest?.ip || null,
        });

      return {
        success: true,
        message: 'Profit settings updated successfully',
      };
    } catch (error: any) {
      console.error('Error updating profit settings:', error);

      if (error instanceof functions.https.HttpsError) {
        throw error;
      }

      throw new functions.https.HttpsError(
        'internal',
        'Failed to update profit settings',
        error.message
      );
    }
  }
);
