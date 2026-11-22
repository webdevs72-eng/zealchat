#!/usr/bin/env node

/**
 * Make User Admin Script
 * Usage: node functions/scripts/make-admin.js <user-id>
 * Example: node functions/scripts/make-admin.js pgYn5YwCFphwp0Rw1sY6BDwNfLs1
 */

const admin = require('firebase-admin');

// Initialize Firebase Admin SDK
// Uses default credentials from Firebase CLI or service account
if (!admin.apps.length) {
  admin.initializeApp();
}

const db = admin.firestore();

async function makeUserAdmin(userId) {
  try {
    console.log(`\n🔧 Making user ${userId} an admin...`);

    // Get user details from users collection
    const userDoc = await db.collection('users').doc(userId).get();
    
    if (!userDoc.exists) {
      console.error('❌ User not found in users collection');
      console.log('   Please check the user ID is correct');
      process.exit(1);
    }

    const userData = userDoc.data();
    console.log(`✅ Found user: ${userData.full_name} (${userData.email})`);

    // Create admin document
    const adminData = {
      uid: userId,
      email: userData.email || '',
      full_name: userData.full_name || 'Admin User',
      role: 'super_admin',
      permissions: ['all'],
      is_active: true,
      created_at: admin.firestore.FieldValue.serverTimestamp(),
      updated_at: admin.firestore.FieldValue.serverTimestamp(),
    };

    await db.collection('admins').doc(userId).set(adminData);
    console.log('✅ Admin document created in /admins collection');

    // Update user document to mark as admin
    await db.collection('users').doc(userId).update({
      is_admin: true,
      admin_role: 'super_admin',
      updated_at: admin.firestore.FieldValue.serverTimestamp(),
    });
    console.log('✅ User document updated with admin flag');

    console.log('\n🎉 SUCCESS! User is now a full admin with all privileges.');
    console.log('   They can now access the Admin Dashboard.\n');
    
    process.exit(0);
  } catch (error) {
    console.error('❌ Error making user admin:', error.message);
    process.exit(1);
  }
}

// Get user ID from command line arguments
const userId = process.argv[2];

if (!userId) {
  console.error('❌ Error: User ID is required\n');
  console.log('Usage: node functions/scripts/make-admin.js <user-id>');
  console.log('Example: node functions/scripts/make-admin.js pgYn5YwCFphwp0Rw1sY6BDwNfLs1\n');
  process.exit(1);
}

makeUserAdmin(userId);
