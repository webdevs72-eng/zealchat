const admin = require('firebase-admin');
const serviceAccount = require('./zealchat-flutter-firebase-adminsdk-mwi7t-a8c3e66f0c.json');

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

const db = admin.firestore();

async function clearCache() {
  const doc = await db.collection('system_cache').doc('nigerian_banks').get();
  if (doc.exists) {
    console.log('Current cache:', JSON.stringify(doc.data(), null, 2));
    await db.collection('system_cache').doc('nigerian_banks').delete();
    console.log('Cache cleared!');
  } else {
    console.log('No cache found');
  }
  process.exit(0);
}

clearCache();
