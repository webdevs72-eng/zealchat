/**
 * Call System Messages Cloud Function
 * 
 * Listens to call status changes in Firestore and creates system messages
 * in the chat conversation documenting call events
 */

import * as functions from '../firebase-functions-mock';
import * as admin from "firebase-admin";

const db = admin.firestore();

/**
 * Creates a system message in the chat when a call status changes
 */
export const onCallStatusChange = functions.firestore
  .document("calls/{callId}")
  .onUpdate(async (change: any, context: any) => {
    const callId = context.params.callId;
    const beforeData = change.before.data();
    const afterData = change.after.data();

    console.log(`📞 [Call System Message] Call ${callId} status changed`);
    console.log(`   Before status: ${beforeData.status}`);
    console.log(`   After status: ${afterData.status}`);
    console.log(`   conversationId: ${afterData.conversationId}`);
    console.log(`   Before data:`, JSON.stringify(beforeData));
    console.log(`   After data:`, JSON.stringify(afterData));

    // Only create system message when call ends
    if (afterData.status === "ended") {
      console.log(`🎯 [Call System Message] Call ended, checking if message exists...`);
      
      try {
        const conversationId = afterData.conversationId;
        if (!conversationId) {
          console.log(`⚠️ [Call System Message] No conversationId found for call ${callId}`);
          console.log(`   Call data: ${JSON.stringify(afterData)}`);
          return;
        }

        // Check if a message already exists for this call
        const existingMessages = await db
          .collection("conversations")
          .doc(conversationId)
          .collection("messages")
          .where("type", "==", "call")
          .where("call_id", "==", callId)
          .limit(1)
          .get();

        if (!existingMessages.empty) {
          console.log(`⏭️ [Call System Message] Message already exists for call ${callId}, skipping...`);
          return;
        }

        console.log(`📝 [Call System Message] Creating message in conversation: ${conversationId}`);

        const callType = afterData.type || "audio"; // 'audio' or 'video'
        const callTypeLabel = callType === "video" ? "Video" : "Voice";
        const initiatorId = afterData.initiatorId;
        
        // Calculate call duration
        let durationText = "";
        if (afterData.startedAt && afterData.endedAt) {
          const startTime = afterData.startedAt.toMillis();
          const endTime = afterData.endedAt.toMillis();
          const durationSeconds = Math.floor((endTime - startTime) / 1000);
          
          const hours = Math.floor(durationSeconds / 3600);
          const minutes = Math.floor((durationSeconds % 3600) / 60);
          const seconds = durationSeconds % 60;
          
          if (hours > 0) {
            durationText = `${hours}h ${minutes}m ${seconds}s`;
          } else if (minutes > 0) {
            durationText = `${minutes}m ${seconds}s`;
          } else {
            durationText = `${seconds}s`;
          }
        } else {
          durationText = "0s";
        }

        // Determine call outcome
        let messageText = "";
        const participants = afterData.participants || {};
        const participantIds = Object.keys(participants);
        
        // Check if anyone accepted the call
        const anyAccepted = participantIds.some(
          (id) => participants[id].status === "accepted" || participants[id].status === "left"
        );

        if (anyAccepted) {
          // Call was answered
          messageText = `${callTypeLabel} call • ${durationText}`;
        } else {
          // Call was missed/declined
          const allDeclined = participantIds.every(
            (id) => id === initiatorId || participants[id].status === "declined"
          );
          
          if (allDeclined) {
            messageText = `${callTypeLabel} call declined`;
          } else {
            messageText = `${callTypeLabel} call missed`;
          }
        }

        // Create system message
        const systemMessage = {
          type: "call",
          content: messageText,
          sender_id: initiatorId,
          created_at: admin.firestore.FieldValue.serverTimestamp(),
          call_type: callType, // 'audio' or 'video'
          call_id: callId, // Reference to the call document
          deleted_at: null,
        };

        // Add message to conversation
        await db
          .collection("conversations")
          .doc(conversationId)
          .collection("messages")
          .add(systemMessage);

        // Update conversation's lastMessage
        await db
          .collection("conversations")
          .doc(conversationId)
          .update({
            last_message: messageText,
            last_message_at: admin.firestore.FieldValue.serverTimestamp(),
            last_message_type: "call",
            updated_at: admin.firestore.FieldValue.serverTimestamp(),
          });

        console.log(`✅ [Call System Message] Created system message for call ${callId}`);
        console.log(`   Message: ${messageText}`);
      } catch (error) {
        console.error(`❌ [Call System Message] Error creating message for call ${callId}:`, error);
      }
    }
  });
