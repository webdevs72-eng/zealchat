/**
 * Cloud Function to make a user an admin
 * 
 * This function allows creating admin users by adding them to the admins collection.
 * For the first admin, this can be called without authentication.
 * After that, only super_admins can create new admins.
 */

import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';

interface MakeUserAdminRequest {
  email: string;
  role?: 'super_admin' | 'admin' | 'support';
  permissions?: string[];
}

export const makeUserAdmin = functions.https.onCall(async (data: MakeUserAdminRequest, context) => {
  const db = admin.firestore();
  
  try {
    const { email, role = 'admin', permissions = [] } = data;

    if (!email) {
      throw new functions.https.HttpsError('invalid-argument', 'Email is required');
    }

    // Get the user by email
    let userRecord;
    try {
      userRecord = await admin.auth().getUserByEmail(email);
    } catch (error) {
      throw new functions.https.HttpsError('not-found', `User with email ${email} not found in Firebase Auth`);
    }

    const userId = userRecord.uid;

    // Check if there are any existing admins
    const adminsSnapshot = await db.collection('admins').limit(1).get();
    const isFirstAdmin = adminsSnapshot.empty;

    // If this is NOT the first admin, check permissions
    if (!isFirstAdmin) {
      // Must be authenticated
      if (!context.auth) {
        throw new functions.https.HttpsError('unauthenticated', 'Must be authenticated to create admins');
      }

      // Check if caller is a super_admin
      const callerAdminDoc = await db.collection('admins').doc(context.auth.uid).get();
      if (!callerAdminDoc.exists || callerAdminDoc.data()?.role !== 'super_admin') {
        throw new functions.https.HttpsError('permission-denied', 'Only super_admins can create new admins');
      }
    }

    // Check if user is already an admin
    const existingAdminDoc = await db.collection('admins').doc(userId).get();
    if (existingAdminDoc.exists) {
      throw new functions.https.HttpsError('already-exists', 'User is already an admin');
    }

    // Set default permissions based on role
    let finalPermissions = permissions;
    if (role === 'super_admin') {
      finalPermissions = [
        'view_dashboard',
        'view_users',
        'manage_users',
        'view_transactions',
        'manage_transactions',
        'view_reports',
        'update_config',
        'update_profit_settings',
        'manage_admins',
        'view_system_health',
      ];
    } else if (role === 'admin' && permissions.length === 0) {
      finalPermissions = [
        'view_dashboard',
        'view_users',
        'view_transactions',
        'view_reports',
        'view_system_health',
      ];
    } else if (role === 'support' && permissions.length === 0) {
      finalPermissions = [
        'view_dashboard',
        'view_users',
        'view_system_health',
      ];
    }

    // Create admin document
    const adminData = {
      uid: userId,
      email: email,
      role: role,
      permissions: finalPermissions,
      is_active: true,
      created_at: admin.firestore.FieldValue.serverTimestamp(),
      created_by: context.auth?.uid || 'system',
    };

    await db.collection('admins').doc(userId).set(adminData);

    // Also update the users document if it exists
    const userDoc = await db.collection('users').doc(userId).get();
    if (userDoc.exists) {
      await db.collection('users').doc(userId).update({
        role: 'admin',
        is_admin: true,
        updated_at: admin.firestore.FieldValue.serverTimestamp(),
      });
    }

    // Log the activity
    await db.collection('admin_activity_logs').add({
      admin_id: context.auth?.uid || 'system',
      action: 'create_admin',
      target_user_id: userId,
      target_user_email: email,
      details: {
        role: role,
        permissions: finalPermissions,
      },
      timestamp: admin.firestore.FieldValue.serverTimestamp(),
    });

    return {
      success: true,
      message: `Successfully made ${email} an ${role}`,
      admin_id: userId,
      role: role,
      permissions: finalPermissions,
    };
  } catch (error: any) {
    console.error('Error making user admin:', error);
    
    // If it's already an HttpsError, rethrow it
    if (error instanceof functions.https.HttpsError) {
      throw error;
    }
    
    // Otherwise, create a new HttpsError
    throw new functions.https.HttpsError('internal', error.message || 'Failed to make user admin');
  }
});
