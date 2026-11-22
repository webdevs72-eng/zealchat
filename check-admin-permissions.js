// Quick script to check admin permissions
// Run with: node check-admin-permissions.js YOUR_USER_ID

const admin = require('firebase-admin');
const serviceAccount = require('./serviceAccountKey.json');

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

const db = admin.firestore();

async function checkAdminStatus(userId) {
  try {
    console.log(`\nChecking admin status for user: ${userId}\n`);
    
    // Check users collection
    const userDoc = await db.collection('users').doc(userId).get();
    if (userDoc.exists) {
      const userData = userDoc.data();
      console.log('✓ User document exists');
      console.log(`  - is_admin: ${userData.is_admin}`);
      console.log(`  - role: ${userData.role || 'not set'}`);
      console.log(`  - email: ${userData.email || 'not set'}`);
    } else {
      console.log('✗ User document NOT found in users collection');
    }
    
    console.log('');
    
    // Check admins collection
    const adminDoc = await db.collection('admins').doc(userId).get();
    if (adminDoc.exists) {
      const adminData = adminDoc.data();
      console.log('✓ Admin document exists');
      console.log(`  - role: ${adminData.role || 'not set'}`);
      console.log(`  - permissions: ${JSON.stringify(adminData.permissions || [])}`);
      console.log(`  - email: ${adminData.email || 'not set'}`);
    } else {
      console.log('✗ Admin document NOT found in admins collection');
    }
    
    console.log('');
    
    // Try to read admin_settings/default
    try {
      const settingsDoc = await db.collection('admin_settings').doc('default').get();
      if (settingsDoc.exists) {
        console.log('✓ admin_settings/default document exists');
        const data = settingsDoc.data();
        console.log(`  - deposit_fee_mode: ${data.deposit_fee_mode || 'not set'}`);
        console.log(`  - deposit_fee_value: ${data.deposit_fee_value || 0}`);
      } else {
        console.log('ℹ admin_settings/default document does not exist yet');
      }
    } catch (error) {
      console.log(`✗ Error reading admin_settings: ${error.message}`);
    }
    
    console.log('\n--- Summary ---');
    const isAdmin = (userDoc.exists && userDoc.data().is_admin === true) || adminDoc.exists;
    console.log(isAdmin ? '✓ User HAS admin access' : '✗ User DOES NOT have admin access');
    console.log('');
    
    process.exit(0);
  } catch (error) {
    console.error('Error:', error);
    process.exit(1);
  }
}

const userId = process.argv[2];
if (!userId) {
  console.error('Usage: node check-admin-permissions.js YOUR_USER_ID');
  process.exit(1);
}

checkAdminStatus(userId);
