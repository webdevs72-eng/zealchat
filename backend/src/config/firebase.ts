/**
 * Firebase Admin SDK Configuration
 * Initializes Firebase for use in Express server
 */

import * as admin from 'firebase-admin';

export function initializeFirebase() {
  if (admin.apps.length > 0) {
    console.log('✅ Firebase already initialized');
    return;
  }

  try {
    // Initialize with environment variables
    const privateKey = process.env.FIREBASE_PRIVATE_KEY?.replace(/\\n/g, '\n');
    
    if (!process.env.FIREBASE_PROJECT_ID || !privateKey || !process.env.FIREBASE_CLIENT_EMAIL) {
      throw new Error('Missing Firebase environment variables');
    }

    admin.initializeApp({
      credential: admin.credential.cert({
        projectId: process.env.FIREBASE_PROJECT_ID,
        privateKey: privateKey,
        clientEmail: process.env.FIREBASE_CLIENT_EMAIL,
      }),
      projectId: process.env.FIREBASE_PROJECT_ID,
      databaseURL: process.env.FIREBASE_DATABASE_URL || `https://${process.env.FIREBASE_PROJECT_ID}-default-rtdb.firebaseio.com`,
    });

    console.log(`✅ Firebase initialized for project: ${process.env.FIREBASE_PROJECT_ID}`);
  } catch (error) {
    console.error('❌ Failed to initialize Firebase:', error);
    throw error;
  }
}

// Export Firebase services
export const db = admin.firestore();
export const auth = admin.auth();
export const messaging = admin.messaging();
export const storage = admin.storage();

// Realtime Database - lazy loaded (only initialized when needed)
let _realtimeDb: admin.database.Database | null = null;
export function getRealtimeDb(): admin.database.Database {
  if (!_realtimeDb) {
    _realtimeDb = admin.database();
  }
  return _realtimeDb;
}

export default admin;
