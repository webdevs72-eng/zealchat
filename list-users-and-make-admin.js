/**
 * List all Firebase Auth users and optionally make one an admin
 * 
 * This script uses Firebase Admin SDK without requiring a service account file
 * It relies on Application Default Credentials (works if you're logged in via Firebase CLI)
 */

const admin = require('./functions/node_modules/firebase-admin');

// Initialize without explicit credentials (uses Application Default Credentials)
try {
  admin.initializeApp({
    projectId: 'flutterpay-b3e07',
  });
} catch (error) {
  console.log('⚠️  Admin already initialized');
}

const db = admin.firestore();
const auth = admin.auth();

async function listUsers() {
  console.log('\n📋 Listing all Firebase Auth users...\n');
  
  try {
    const listUsersResult = await auth.listUsers(100);
    
    if (listUsersResult.users.length === 0) {
      console.log('❌ No users found in Firebase Authentication');
      console.log('💡 Please sign up a user first in your app\n');
      return [];
    }
    
    console.log(`Found ${listUsersResult.users.length} user(s):\n`);
    
    const users = [];
    for (let i = 0; i < listUsersResult.users.length; i++) {
      const user = listUsersResult.users[i];
      console.log(`${i + 1}. Email: ${user.email || 'No email'}`);
      console.log(`   UID: ${user.uid}`);
      console.log(`   Created: ${user.metadata.creationTime}`);
      console.log(`   Email Verified: ${user.emailVerified}`);
      
      // Check if user is already an admin
      const adminDoc = await db.collection('admins').doc(user.uid).get();
      if (adminDoc.exists) {
        console.log(`   ✅ ALREADY ADMIN (Role: ${adminDoc.data().role})`);
      }
      console.log();
      
      users.push(user);
    }
    
    return users;
  } catch (error) {
    console.error('❌ Error listing users:', error.message);
    
    if (error.code === 'auth/insufficient-permission') {
      console.log('\n⚠️  Permission denied. You need to either:');
      console.log('1. Download the service account key from Firebase Console');
      console.log('2. Or run: firebase login (if using Firebase CLI)');
    }
    
    return [];
  }
}

async function makeAdmin(userId, email, role = 'super_admin') {
  try {
    console.log(`\n🔧 Making ${email} an admin...`);
    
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
    }
    
    // Create admin document
    await db.collection('admins').doc(userId).set({
      uid: userId,
      email: email,
      role: role,
      permissions: permissions,
      is_active: true,
      created_at: admin.firestore.FieldValue.serverTimestamp(),
      created_by: 'script',
    }, { merge: true });
    
    console.log('✅ Admin document created');
    
    // Update users document
    const userDoc = await db.collection('users').doc(userId).get();
    if (userDoc.exists) {
      await db.collection('users').doc(userId).update({
        role: 'admin',
        is_admin: true,
        updated_at: admin.firestore.FieldValue.serverTimestamp(),
      });
      console.log('✅ User document updated');
    }
    
    console.log(`\n🎉 Successfully made ${email} a ${role}!\n`);
    
  } catch (error) {
    console.error('❌ Error making user admin:', error.message);
  }
}

async function main() {
  const args = process.argv.slice(2);
  
  // List all users
  const users = await listUsers();
  
  if (users.length === 0) {
    process.exit(1);
  }
  
  // If an email was provided as argument, make that user an admin
  if (args.length > 0) {
    const targetEmail = args[0];
    const targetRole = args[1] || 'super_admin';
    
    const targetUser = users.find(u => u.email === targetEmail);
    if (targetUser) {
      await makeAdmin(targetUser.uid, targetUser.email, targetRole);
    } else {
      console.log(`❌ User with email ${targetEmail} not found`);
    }
  } else {
    console.log('💡 To make a user admin, run:');
    console.log('   node list-users-and-make-admin.js <email> [role]\n');
    console.log('Example:');
    console.log('   node list-users-and-make-admin.js user@example.com super_admin\n');
  }
  
  process.exit(0);
}

main();
