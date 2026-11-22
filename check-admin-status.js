// Check Admin Status - Diagnostic Script
// Run from project root: node check-admin-status.js

const admin = require('./functions/node_modules/firebase-admin');

// Initialize Firebase Admin with service account
const serviceAccount = require('./flutterpay-b3e07-firebase-adminsdk-g7x5r-b68b84cc5c.json');

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
});

const db = admin.firestore();

async function checkAdminStatus() {
  console.log('\n🔍 Checking Admin Status...\n');

  try {
    // Get all documents in admins collection
    const adminsSnapshot = await db.collection('admins').get();
    
    console.log(`📁 Found ${adminsSnapshot.size} document(s) in /admins collection:\n`);
    
    if (adminsSnapshot.empty) {
      console.log('❌ NO ADMIN DOCUMENTS FOUND!');
      console.log('   The /admins collection is empty.');
      console.log('   You need to create an admin document first.\n');
      
      // Check if 'admin' (singular) collection exists
      const adminSnapshot = await db.collection('admin').get();
      if (!adminSnapshot.empty) {
        console.log('⚠️  Found documents in /admin (singular) collection instead!');
        console.log('   The function expects /admins (plural)\n');
      }
    } else {
      adminsSnapshot.forEach((doc) => {
        const data = doc.data();
        console.log(`✅ Admin Document ID: ${doc.id}`);
        console.log(`   Email: ${data.email}`);
        console.log(`   Name: ${data.full_name}`);
        console.log(`   Role: ${data.role}`);
        console.log(`   Active: ${data.is_active}`);
        console.log(`   Permissions: ${data.permissions}`);
        console.log();
      });
    }

    // Show recent getDashboardStats errors
    console.log('📊 Recent User IDs that tried to access dashboard:\n');
    console.log('   Check Firebase Functions logs in console\n');
    
    console.log('✅ Diagnostic complete!\n');
    
    if (adminsSnapshot.empty) {
      console.log('🔧 TO FIX:');
      console.log('   1. Get your user ID from browser console or Firebase Authentication');
      console.log('   2. Run: node functions/scripts/make-admin.js YOUR_USER_ID');
      console.log('   3. Or use the "Make Me Admin" button in Settings\n');
    } else {
      console.log('🔧 TO FIX:');
      console.log('   1. Make sure you\'re logged in with the user ID shown above');
      console.log('   2. Logout and login again to refresh token');
      console.log('   3. Hard refresh browser (Ctrl + Shift + R)');
      console.log('   4. Clear browser cache\n');
    }

  } catch (error) {
    console.error('❌ Error:', error.message);
  }

  process.exit(0);
}

checkAdminStatus();
