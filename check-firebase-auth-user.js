// Check if Firebase Auth user exists for a phone number
// Usage: node check-firebase-auth-user.js +2348107760478

const admin = require('firebase-admin');

// Initialize Firebase Admin
if (!admin.apps.length) {
  admin.initializeApp({
    credential: admin.credential.applicationDefault(),
  });
}

async function checkUser(phoneNumber) {
  try {
    console.log(`\n🔍 Checking Firebase Auth for phone: ${phoneNumber}`);
    
    // Construct email from phone
    const email = `${phoneNumber.replace(/\+/g, '').replace(/ /g, '')}@zealchat.local`;
    console.log(`📧 Email format: ${email}`);
    
    // Try to get user by email
    try {
      const userRecord = await admin.auth().getUserByEmail(email);
      console.log(`\n✅ Firebase Auth user FOUND:`);
      console.log(`   UID: ${userRecord.uid}`);
      console.log(`   Email: ${userRecord.email}`);
      console.log(`   Phone: ${userRecord.phoneNumber || 'Not set'}`);
      console.log(`   Created: ${new Date(userRecord.metadata.creationTime).toLocaleString()}`);
      console.log(`   Last Sign In: ${userRecord.metadata.lastSignInTime ? new Date(userRecord.metadata.lastSignInTime).toLocaleString() : 'Never'}`);
      console.log(`   Email Verified: ${userRecord.emailVerified}`);
      console.log(`   Disabled: ${userRecord.disabled}`);
      
      // Check Firestore user document
      const userDoc = await admin.firestore().collection('users').doc(userRecord.uid).get();
      if (userDoc.exists) {
        const userData = userDoc.data();
        console.log(`\n📄 Firestore user document FOUND:`);
        console.log(`   Username: ${userData.username}`);
        console.log(`   Full Name: ${userData.full_name}`);
        console.log(`   Phone: ${userData.phone_number}`);
        console.log(`   Has passcode_hash: ${!!userData.passcode_hash}`);
        if (userData.passcode_hash) {
          console.log(`   Passcode hash: ${userData.passcode_hash.substring(0, 20)}...`);
        }
      } else {
        console.log(`\n❌ Firestore user document NOT FOUND for UID: ${userRecord.uid}`);
      }
      
    } catch (error) {
      if (error.code === 'auth/user-not-found') {
        console.log(`\n❌ Firebase Auth user NOT FOUND for email: ${email}`);
        console.log(`\n💡 User needs to register first!`);
      } else {
        throw error;
      }
    }
    
  } catch (error) {
    console.error(`\n❌ Error: ${error.message}`);
    if (error.code) {
      console.error(`   Error code: ${error.code}`);
    }
  }
}

// Get phone from command line or use default
const phone = process.argv[2] || '+2348107760478';
checkUser(phone).then(() => process.exit(0));
