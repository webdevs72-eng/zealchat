/**
 * Cloud Function: onMessageCreate
 * 
 * Triggers when a new message is created in Firestore
 * 1. Updates unread counts in RTDB for all participants except the sender
 * 2. Updates conversation's last message fields in Firestore
 * 
 * RTDB Structure:
 *   read_receipts/
 *     {convId}/
 *       unread_counts/
 *         {userId}: number
 */

import * as functions from '../firebase-functions-mock';
import * as admin from 'firebase-admin';

const db = admin.firestore();

// Lazy load RTDB  
function getRTDB() {
  return admin.database();
}

export const onMessageCreate = functions.firestore
  .document('conversations/{convId}/messages/{msgId}')
  .onCreate(async (snapshot: any, context: any) => {
    const { convId, msgId } = context.params;
    const message = snapshot.data();
    
    if (!message) {
      console.log('❌ No message data');
      return null;
    }
    
    const senderId = message.sender_id as string;
    const messageContent = message.content as string || '';
    const messageType = message.type as string || 'text';
    const createdAt = message.created_at;
    
    console.log(`📨 New message ${msgId} in ${convId} from ${senderId}`);
    
    try {
      // Get conversation to find all participants
      const convDoc = await db.collection('conversations').doc(convId).get();
      
      if (!convDoc.exists) {
        console.log('❌ Conversation not found');
        return null;
      }
      
      const participantIds = convDoc.data()?.participant_ids as string[] || [];
      console.log(`👥 Participants: ${participantIds.join(', ')}`);
      
      // === 1. Update RTDB unread counts ===
      const rtdbUpdates: Record<string, any> = {};
      
      for (const userId of participantIds) {
        if (userId === senderId) {
          // Sender's unread count should be 0
          rtdbUpdates[`read_receipts/${convId}/unread_counts/${userId}`] = 0;
          console.log(`✓ Reset unread count for sender ${userId}`);
        } else {
          // Increment unread count for other participants
          const currentCount = await getRTDB()
            .ref(`read_receipts/${convId}/unread_counts/${userId}`)
            .once('value');
          
          const newCount = (currentCount.val() || 0) + 1;
          rtdbUpdates[`read_receipts/${convId}/unread_counts/${userId}`] = newCount;
          console.log(`✓ Incremented unread count for ${userId}: ${newCount}`);
        }
      }
      
      // Apply all RTDB updates in one batch
      await getRTDB().ref().update(rtdbUpdates);
      console.log(`✅ Updated unread counts for conversation ${convId}`);
      
      // === 2. Update Firestore conversation last message fields ===
      const firestoreUpdates: Record<string, any> = {
        last_message: messageContent,  // Match Dart model field name
        last_message_type: messageType,
        last_message_at: createdAt,
        last_message_sender_id: senderId,
        updated_at: admin.firestore.FieldValue.serverTimestamp(),
      };
      
      console.log(`📝 Updating conversation with fields:`, firestoreUpdates);
      await db.collection('conversations').doc(convId).update(firestoreUpdates);
      console.log(`✅ Updated conversation ${convId} last message fields`);
      
      return null;
    } catch (error) {
      console.error('❌ Error in onMessageCreate:', error);
      return null;
    }
  });

