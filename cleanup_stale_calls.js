// Cleanup Stale HMS Calls Script
// Run with: node cleanup_stale_calls.js

const admin = require('firebase-admin');

// Initialize Firebase Admin
const serviceAccount = require('./zealchat-flutter-firebase-adminsdk.json');
admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

const db = admin.firestore();

async function cleanupStaleCalls() {
  console.log('🧹 Starting cleanup of stale calls...\n');
  
  try {
    // Get all active/ringing/initiating calls
    const callsRef = db.collection('calls');
    const staleStatuses = ['active', 'ringing', 'initiating', 'connecting'];
    
    const snapshot = await callsRef
      .where('status', 'in', staleStatuses)
      .get();
    
    console.log(`📊 Found ${snapshot.size} calls with status: ${staleStatuses.join(', ')}\n`);
    
    if (snapshot.empty) {
      console.log('✅ No stale calls found!');
      return;
    }
    
    const batch = db.batch();
    let count = 0;
    
    snapshot.forEach(doc => {
      const data = doc.data();
      const callId = doc.id;
      
      console.log(`🔧 Cleaning call ${callId}:`);
      console.log(`   Status: ${data.status}`);
      console.log(`   Type: ${data.type}`);
      console.log(`   Initiator: ${data.initiatorId}`);
      console.log(`   Created: ${data.createdAt?.toDate()}`);
      
      // Update call to 'cancelled' status
      batch.update(doc.ref, {
        status: 'cancelled',
        endedAt: admin.firestore.FieldValue.serverTimestamp(),
        endReason: 'cleaned_up_stale_call'
      });
      
      // Update all participants to 'left' status
      if (data.participants) {
        const participants = data.participants;
        Object.keys(participants).forEach(userId => {
          participants[userId].status = 'left';
          participants[userId].leftAt = admin.firestore.FieldValue.serverTimestamp();
        });
        
        batch.update(doc.ref, {
          participants: participants
        });
      }
      
      count++;
      console.log(`   ✅ Marked for cleanup\n`);
    });
    
    if (count > 0) {
      await batch.commit();
      console.log(`✅ Successfully cleaned up ${count} stale call(s)!`);
    }
    
  } catch (error) {
    console.error('❌ Error during cleanup:', error);
    throw error;
  }
}

// Run cleanup
cleanupStaleCalls()
  .then(() => {
    console.log('\n✅ Cleanup complete!');
    process.exit(0);
  })
  .catch((error) => {
    console.error('\n❌ Cleanup failed:', error);
    process.exit(1);
  });
