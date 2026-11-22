/**
 * Script to make a user an admin
 * 
 * Usage: node make-admin.js <email> [role] [--first]
 * 
 * Examples:
 *   node make-admin.js user@example.com super_admin --first
 *   node make-admin.js support@example.com support
 */

const admin = require('firebase-admin');

// Initialize Firebase Admin
const serviceAccount = require('./flutterpay-b3e07-firebase-adminsdk-g7x5r-b68b84cc5c.json');

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
});

const db = admin.firestore();

async function makeUserAdmin(email, role = 'admin', isFirstAdmin = false) {
  try {
    console.log(`\n🔍 Looking up user: ${email}`);
    
    // Get the user by email
    let userRecord;
    try {
      userRecord = await admin.auth().getUserByEmail(email);
      console.log(`✅ Found user: ${userRecord.uid}`);
    } catch (error) {
      console.error(`❌ User not found: ${email}`);
      console.log('\n💡 Please create this user first by signing up in the app');
      process.exit(1);
    }

    const userId = userRecord.uid;

    // Check if user is already an admin
    const existingAdminDoc = await db.collection('admins').doc(userId).get();
    if (existingAdminDoc.exists) {
      console.log(`⚠️  User is already an admin with role: ${existingAdminDoc.data().role}`);
      
      // Ask if they want to update
      console.log('\n📝 Updating admin role...');
    }

    // Set permissions based on role
    let permissions = [];
    if (role === 'super_admin') {
      permissions = [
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
    } else if (role === 'admin') {
      permissions = [
        'view_dashboard',
        'view_users',
        'view_transactions',
        'view_reports',
        'view_system_health',
      ];
    } else if (role === 'support') {
      permissions = [
        'view_dashboard',
        'view_users',
        'view_system_health',
      ];
    }

    console.log(`\n📋 Creating admin with role: ${role}`);
    console.log(`📋 Permissions: ${permissions.join(', ')}`);

    // Create admin document
    const adminData = {
      uid: userId,
      email: email,
      role: role,
      permissions: permissions,
      is_active: true,
      created_at: admin.firestore.FieldValue.serverTimestamp(),
      created_by: 'script',
    };

    await db.collection('admins').doc(userId).set(adminData, { merge: true });
    console.log('✅ Admin document created');

    // Update users document if it exists
    const userDoc = await db.collection('users').doc(userId).get();
    if (userDoc.exists) {
      await db.collection('users').doc(userId).update({
        role: 'admin',
        is_admin: true,
        updated_at: admin.firestore.FieldValue.serverTimestamp(),
      });
      console.log('✅ User document updated');
    }

    // Log the activity
    await db.collection('admin_activity_logs').add({
      admin_id: 'script',
      action: 'create_admin',
      target_user_id: userId,
      target_user_email: email,
      details: {
        role: role,
        permissions: permissions,
      },
      timestamp: admin.firestore.FieldValue.serverTimestamp(),
    });
    console.log('✅ Activity logged');

    console.log(`\n🎉 Successfully made ${email} a ${role}!`);
    console.log(`\n👤 Admin Details:`);
    console.log(`   User ID: ${userId}`);
    console.log(`   Email: ${email}`);
    console.log(`   Role: ${role}`);
    console.log(`   Permissions: ${permissions.length}`);
    
    process.exit(0);
  } catch (error) {
    console.error('\n❌ Error:', error.message);
    process.exit(1);
  }
}

// Parse command line arguments
const args = process.argv.slice(2);
if (args.length === 0) {
  console.log('\n📖 Usage: node make-admin.js <email> [role] [--first]');
  console.log('\nRoles:');
  console.log('  - super_admin (full access)');
  console.log('  - admin (view and manage)');
  console.log('  - support (view only)');
  console.log('\nExamples:');
  console.log('  node make-admin.js user@example.com super_admin --first');
  console.log('  node make-admin.js support@example.com support\n');
  process.exit(1);
}

const email = args[0];
const role = args[1] || 'super_admin';
const isFirstAdmin = args.includes('--first');

// Validate role
const validRoles = ['super_admin', 'admin', 'support'];
if (!validRoles.includes(role)) {
  console.error(`❌ Invalid role: ${role}`);
  console.log(`Valid roles: ${validRoles.join(', ')}`);
  process.exit(1);
}

// Run the function
makeUserAdmin(email, role, isFirstAdmin);
