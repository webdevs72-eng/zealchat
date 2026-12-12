/**
 * Update ZealPoint Settings (Admin Only)
 * 
 * Allows admins to update ZealPoint system configuration
 */

import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import {
  UpdateZealPointSettingsRequest,
  UpdateZealPointSettingsResponse,
} from '../types/zealpoints.types';
import { getZealPointSettings } from '../helpers/zealpointHelper';
import { isAdmin } from '../helpers/adminHelper';

export const updateZealPointSettings = functions.https.onCall(
  async (
    data: UpdateZealPointSettingsRequest,
    context
  ): Promise<UpdateZealPointSettingsResponse> => {
    // Check authentication
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'User must be authenticated'
      );
    }

    const adminId = context.auth.uid;

    try {
      const db = admin.firestore();

      // Verify admin privileges
      const adminUser = await isAdmin(adminId);
      if (!adminUser) {
        throw new functions.https.HttpsError(
          'permission-denied',
          'Only admins can update ZealPoint settings'
        );
      }

      // Get current settings
      const currentSettings = await getZealPointSettings(db);

      // Prepare update data
      const updateData: any = {
        last_updated: admin.firestore.Timestamp.now(),
        updated_by: adminId,
      };

      // Update global settings
      if (data.system_enabled !== undefined) {
        updateData.system_enabled = data.system_enabled;
      }
      if (data.allow_redemption !== undefined) {
        updateData.allow_redemption = data.allow_redemption;
      }
      if (data.redemption_rate !== undefined) {
        if (data.redemption_rate <= 0) {
          throw new functions.https.HttpsError(
            'invalid-argument',
            'Redemption rate must be greater than 0'
          );
        }
        updateData.redemption_rate = data.redemption_rate;
      }
      if (data.min_redemption_points !== undefined) {
        updateData.min_redemption_points = data.min_redemption_points;
      }
      if (data.max_redemption_percentage !== undefined) {
        if (
          data.max_redemption_percentage < 0 ||
          data.max_redemption_percentage > 100
        ) {
          throw new functions.https.HttpsError(
            'invalid-argument',
            'Max redemption percentage must be between 0 and 100'
          );
        }
        updateData.max_redemption_percentage = data.max_redemption_percentage;
      }

      // Update bill type configurations
      const billTypes = ['airtime', 'data', 'electricity', 'cable_tv'] as const;
      for (const billType of billTypes) {
        if (data[billType]) {
          const currentConfig = currentSettings[billType];
          updateData[billType] = {
            ...currentConfig,
            ...data[billType],
          };
        }
      }

      // Update settings document
      await db
        .collection('admin_settings')
        .doc('zealpoint_settings')
        .set(updateData, { merge: true });

      // Fetch updated settings
      const updatedSettings = await getZealPointSettings(db);

      functions.logger.info(
        `✅ Admin ${adminId} updated ZealPoint settings`
      );

      return {
        success: true,
        settings: updatedSettings,
      };
    } catch (error: any) {
      functions.logger.error(
        `❌ Error updating ZealPoint settings:`,
        error
      );

      if (error instanceof functions.https.HttpsError) {
        throw error;
      }

      throw new functions.https.HttpsError(
        'internal',
        'Failed to update ZealPoint settings'
      );
    }
  }
);
