// Verify Admin Document Exists
// Run: node verify-admin-doc.js

const { initializeApp } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');

// Initialize without credentials (will use default from Firebase CLI)
initializeApp();
const db = getFirestore();

async function verifyAdminDoc() {
  const userId = 'pgYn5YwCFphwp0Rw1sY6BDwNfLs1';
  
  console.log('\n🔍 Checking Firestore for admin document...\n');
  console.log('User ID:', userId);
  console.log('Path: /admins/' + userId);
  console.log();
  
  try {
    const docRef = db.collection('admins').doc(userId);
    const docSnap = await docRef.get();
    
    if (docSnap.exists) {
      console.log('✅ DOCUMENT EXISTS!');
      console.log('Data:', JSON.stringify(docSnap.data(), null, 2));
    } else {
      console.log('❌ DOCUMENT DOES NOT EXIST in Firestore');
      console.log();
      console.log('Checking if collection exists...');
      const adminsSnapshot = await db.collection('admins').limit(5).get();
      console.log('Documents in /admins collection:', adminsSnapshot.size);
      
      if (!adminsSnapshot.empty) {
        console.log('\nFound these admin documents:');
        adminsSnapshot.forEach(doc => {
          console.log(`  - ${doc.id}`);
        });
      }
    }
  } catch (error) {
    console.log('❌ ERROR:', error.message);
  }
  
  console.log();
  process.exit(0);
}

verifyAdminDoc();
