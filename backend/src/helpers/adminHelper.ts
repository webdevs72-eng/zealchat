/**
 * Admin Helper Functions
 * 
 * Functions for checking admin privileges
 */

import * as admin from 'firebase-admin';

/**
 * Check if a user is an admin
 * Returns admin user data if they are an admin, null otherwise
 */
export async function isAdmin(userId: string): Promise<any | null> {
  const db = admin.firestore();
  
  const userDoc = await db.collection('users').doc(userId).get();
  
  if (!userDoc.exists) {
    return null;
  }
  
  const userData = userDoc.data();
  
  if (userData && userData.is_admin === true) {
    return userData;
  }
  
  return null;
}

/**
 * Require admin privileges (throws error if not admin)
 */
export async function requireAdmin(userId: string): Promise<void> {
  const adminUser = await isAdmin(userId);
  
  if (!adminUser) {
    throw new Error('Admin privileges required');
  }
}

/**
 * Check if user has specific admin permission
 * (For future role-based access control)
 */
export async function hasPermission(
  userId: string,
  permission: string
): Promise<boolean> {
  const adminUser = await isAdmin(userId);
  
  if (!adminUser) {
    return false;
  }
  
  // Currently all admins have all permissions
  // In future, check specific permissions: adminUser.permissions?.includes(permission)
  return true;
}
