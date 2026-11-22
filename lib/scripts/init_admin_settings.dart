import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import '../firebase_options.dart';

/// One-time script to initialize admin settings in Firestore
/// 
/// Run this once to set up SendChamp credentials and other admin settings.
/// 
/// Usage:
/// dart run lib/scripts/init_admin_settings.dart
Future<void> main() async {
  print('🚀 Initializing Firebase...');
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  print('📝 Creating admin_settings document...');
  
  final firestore = FirebaseFirestore.instance;
  
  try {
    await firestore.collection('admin_settings').doc('app_config').set({
      // SendChamp SMS Configuration (for OTP fallback)
      'sendchamp_api_key': 'sendchamp_live_\$2a\$10\$0.D0oJ52K1uSimU49aASr.0aB3zMK1LgXJRJYUQf9xp4dQmXoN.rW',
      'sendchamp_sender_id': 'ZealChat', // Update with your approved sender ID if different
      
      // LiveKit Configuration (for voice/video calls - can be added later)
      'livekit_url': '',
      'livekit_api_key': '',
      'livekit_api_secret': '',
      
      // Metadata
      'updated_at': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    
    print('✅ Admin settings created successfully!');
    print('');
    print('SendChamp API Key: sendchamp_live_\$2a\$10\$0.D0oJ52K1uSimU49aASr.0aB3zMK1LgXJRJYUQf9xp4dQmXoN.rW');
    print('SendChamp Sender ID: ZealChat');
    print('');
    print('⚠️  IMPORTANT: If you have a different sender ID approved by SendChamp,');
    print('   update it in Firebase Console > Firestore > admin_settings > app_config');
    
  } catch (e) {
    print('❌ Error creating admin settings: $e');
    print('');
    print('Please create manually in Firebase Console:');
    print('1. Go to Firestore Database');
    print('2. Create collection: admin_settings');
    print('3. Create document: app_config');
    print('4. Add fields as shown above');
  }
}
