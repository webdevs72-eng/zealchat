/**
 * Create admin document directly in Firestore
 * Run: node create-admin-document.js <userId>
 */

const admin = require('./functions/node_modules/firebase-admin');

// Initialize Firebase Admin
try {
  admin.initializeApp({
    projectId: 'flutterpay-b3e07',
  });
} catch (error) {
  console.log('⚠️  Admin already initialized');
}

const db = admin.firestore();

async function createAdminDocument(userId) {
  try {
    console.log(`\n🔧 Creating admin document for user: ${userId}\n`);
    
    // Get user info from Auth
    let userEmail = 'unknown@example.com';
    try {
      const userRecord = await admin.auth().getUser(userId);
      userEmail = userRecord.email || userEmail;
      console.log(`✅ Found user in Auth: ${userEmail}`);
    } catch (error) {
      console.log(`⚠️  Could not get user from Auth, using default email`);
    }
    
    // Create admin document with full permissions
    const adminData = {
      uid: userId,
      email: userEmail,
      role: 'super_admin',
      permissions: [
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
      ],
      is_active: true,
      created_at: admin.firestore.FieldValue.serverTimestamp(),
      created_by: 'script',
    };
    
    await db.collection('admins').doc(userId).set(adminData, { merge: true });
    console.log('✅ Admin document created in /admins collection');
    
    // Update users document
    const userDoc = await db.collection('users').doc(userId).get();
    if (userDoc.exists) {
      await db.collection('users').doc(userId).update({
        role: 'admin',
        is_admin: true,
        updated_at: admin.firestore.FieldValue.serverTimestamp(),
      });
      console.log('✅ User document updated in /users collection');
    } else {
      console.log('⚠️  User document not found in /users collection');
    }
    
    console.log(`\n🎉 Successfully made user ${userId} a super_admin!\n`);
    console.log('📋 Details:');
    console.log(`   User ID: ${userId}`);
    console.log(`   Email: ${userEmail}`);
    console.log(`   Role: super_admin`);
    console.log(`   Permissions: 10 permissions granted`);
    console.log('\n✅ You can now access the admin dashboard!\n');
    
    process.exit(0);
  } catch (error) {
    console.error('\n❌ Error:', error.message);
    console.error(error);
    process.exit(1);
  }
}

// Get user ID from command line
const userId = process.argv[2];

if (!userId) {
  console.log('\n❌ User ID is required!\n');
  console.log('📖 Usage: node create-admin-document.js <userId>\n');
  console.log('Example:');
  console.log('   node create-admin-document.js 5AgXTgDmFBNMuZ7WXga4rXLEnLv1\n');
  console.log('💡 Get your user ID from:');
  console.log('   1. Firebase Console → Authentication → Users');
  console.log('   2. Browser console when logged in');
  console.log('   3. Cloud Functions logs (see above)\n');
  process.exit(1);
}

console.log('🚀 Starting admin creation process...');
createAdminDocument(userId);
