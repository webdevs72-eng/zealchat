import * as functions from './firebase-functions-mock';
import * as admin from "firebase-admin";

/**
 * Cloud Function to send FCM notification when a new chat message is created
 * 
 * Triggers on: conversations/{conversationId}/messages/{messageId}
 * 
 * Flow:
 * 1. Extract message data and sender info
 * 2. Get conversation participants
 * 3. Get receiver's FCM token from their profile
 * 4. Check if receiver has blocked sender
 * 5. Send FCM notification to receiver
 * 6. Update message with notification status
 */
export const sendChatMessageNotification = functions.firestore
  .document("conversations/{conversationId}/messages/{messageId}")
  .onCreate(async (snapshot: any, context: any) => {
    const { conversationId, messageId } = context.params;
    const messageData = snapshot.data();

    console.log(`📨 [ChatNotification] New message in conversation: ${conversationId}`);
    console.log(`   Message ID: ${messageId}`);
    console.log(`   Sender: ${messageData.sender_id}`);
    console.log(`   Type: ${messageData.type}`);

    try {
      // Skip deleted messages
      if (messageData.deleted_at) {
        console.log("⏩ Message is deleted, skipping notification");
        return null;
      }

      // Skip messages that are still uploading
      if (messageData.upload_status === "uploading") {
        console.log("⏩ Message upload in progress, skipping notification until upload completes");
        return null;
      }

      // Skip system messages (group actions like "User enabled send-only mode")
      if (messageData.type === "system") {
        console.log("⏩ System message, skipping FCM notification");
        return null;
      }

      // Skip call messages (call history, should not send FCM)
      if (messageData.type === "call") {
        console.log("⏩ Call message, skipping FCM notification");
        return null;
      }

      const senderId = messageData.sender_id;
      const messageType = messageData.type;

      // Get conversation details
      const conversationDoc = await admin
        .firestore()
        .collection("conversations")
        .doc(conversationId)
        .get();

      if (!conversationDoc.exists) {
        console.log("❌ Conversation not found");
        return null;
      }

      const conversationData = conversationDoc.data();
      const participantIds = conversationData?.participant_ids || [];
      const isGroup = conversationData?.type === "group";

      console.log(`   Participants: ${participantIds.join(", ")}`);
      console.log(`   Is Group: ${isGroup}`);

      // Get receiver ID (not the sender)
      const receiverIds = participantIds.filter((id: string) => id !== senderId);

      if (receiverIds.length === 0) {
        console.log("⏩ No receivers found");
        return null;
      }

      // Get sender profile for notification details
      const senderDoc = await admin
        .firestore()
        .collection("users")
        .doc(senderId)
        .get();

      const senderProfile = senderDoc.data();
      const senderName = senderProfile?.full_name || "Someone";
      const senderAvatar = senderProfile?.avatar_url || null;
      const senderPhone = senderProfile?.phone_number || null;

      // Prepare notification content based on message type
      let notificationBody = "";
      switch (messageType) {
        case "text":
          notificationBody = messageData.content || "Sent a message";
          break;
        case "image":
          notificationBody = "📷 Photo";
          break;
        case "video":
          notificationBody = "🎥 Video";
          break;
        case "voice":
          notificationBody = "🎙️ Voice message";
          break;
        case "file":
          notificationBody = `📎 ${messageData.content || "File"}`;
          break;
        default:
          notificationBody = "Sent a message";
      }

      let notificationTitle = senderName;
      if (isGroup && conversationData?.name) {
        notificationTitle = `${senderName} in ${conversationData.name}`;
      }

      // Send notification to each receiver
      const notificationPromises = receiverIds.map(async (receiverId: string) => {
        try {
          console.log(`📤 Sending notification to: ${receiverId}`);

          // Check if sender is blocked by receiver
          const blockedDoc = await admin
            .firestore()
            .collection("users")
            .doc(receiverId)
            .collection("blocked_users")
            .doc(senderId)
            .get();

          if (blockedDoc.exists) {
            console.log(`🚫 Sender is blocked by ${receiverId}, skipping`);
            return { success: false, reason: "blocked" };
          }

          // Check if conversation is muted for this receiver
          const memberDoc = await admin
            .firestore()
            .collection("conversations")
            .doc(conversationId)
            .collection("members")
            .doc(receiverId)
            .get();

          if (memberDoc.exists) {
            const memberData = memberDoc.data();
            const isMuted = memberData?.is_muted || false;
            const mutedUntil = memberData?.muted_until;

            if (isMuted) {
              // Check if mute has expired
              if (mutedUntil) {
                const mutedUntilDate = mutedUntil.toDate();
                const now = new Date();
                
                if (now < mutedUntilDate) {
                  console.log(`🔇 Conversation is muted for ${receiverId} until ${mutedUntilDate}, skipping notification`);
                  return { success: false, reason: "muted" };
                } else {
                  console.log(`🔔 Mute expired for ${receiverId}, sending notification`);
                }
              } else {
                // Muted forever
                console.log(`🔇 Conversation is muted forever for ${receiverId}, skipping notification`);
                return { success: false, reason: "muted_forever" };
              }
            }
          }

          // Get receiver's FCM token
          const receiverDoc = await admin
            .firestore()
            .collection("users")
            .doc(receiverId)
            .get();

          const receiverData = receiverDoc.data();
          // Check both fcm_token (new) and fcmToken (old) for compatibility
          const fcmToken = receiverData?.fcm_token || receiverData?.fcmToken;

          if (!fcmToken) {
            console.log(`⚠️ No FCM token for ${receiverId}`);
            return { success: false, reason: "no_token" };
          }

          // Prepare FCM message
          const message: admin.messaging.Message = {
            token: fcmToken,
            notification: {
              title: notificationTitle,
              body: notificationBody,
            },
            data: {
              type: "chat_message",
              conversation_id: conversationId,
              message_id: messageId,
              sender_id: senderId,
              sender_name: senderName,
              sender_phone: senderPhone || "",
              msg_type: messageType,
              click_action: "FLUTTER_NOTIFICATION_CLICK",
            },
            android: {
              priority: "high",
              notification: {
                channelId: "chat_messages",
                priority: "high",
                sound: "default",
                icon: senderAvatar || undefined,
              },
            },
            apns: {
              payload: {
                aps: {
                  sound: "default",
                  badge: 1,
                },
              },
            },
          };

          // Send FCM notification
          const response = await admin.messaging().send(message);
          console.log(`✅ Notification sent to ${receiverId}: ${response}`);

          return { success: true, messageId: response };
        } catch (error) {
          console.error(`❌ Error sending to ${receiverId}:`, error);
          return { success: false, error: String(error) };
        }
      });

      const results = await Promise.all(notificationPromises);
      const successCount = results.filter((r) => r.success).length;

      console.log(`📊 Notification results: ${successCount}/${results.length} successful`);

      // Update message with notification status
      await snapshot.ref.update({
        notification_sent: successCount > 0,
        notification_sent_at: admin.firestore.FieldValue.serverTimestamp(),
        notification_count: successCount,
      });

      return { success: true, notificationsSent: successCount };
    } catch (error) {
      console.error("❌ Error in sendChatMessageNotification:", error);
      
      // Update message with error
      await snapshot.ref.update({
        notification_sent: false,
        notification_error: String(error),
      });

      return { success: false, error: String(error) };
    }
  });

/**
 * Cleanup function to remove old notification status from messages
 * Runs daily to keep the database clean
 */
export const cleanupOldChatNotifications = functions.pubsub
  .schedule("every 24 hours")
  .onRun(async (context) => {
    console.log("🧹 Starting cleanup of old chat notification data");

    try {
      const cutoffDate = new Date();
      cutoffDate.setDate(cutoffDate.getDate() - 7); // Remove data older than 7 days

      const firestore = admin.firestore();
      
      // Query all conversations
      const conversationsSnapshot = await firestore.collection("conversations").get();
      
      let totalCleaned = 0;

      for (const convDoc of conversationsSnapshot.docs) {
        const messagesSnapshot = await convDoc.ref
          .collection("messages")
          .where("notification_sent_at", "<", admin.firestore.Timestamp.fromDate(cutoffDate))
          .limit(500)
          .get();

        const batch = firestore.batch();
        let batchCount = 0;

        for (const messageDoc of messagesSnapshot.docs) {
          batch.update(messageDoc.ref, {
            notification_sent: admin.firestore.FieldValue.delete(),
            notification_sent_at: admin.firestore.FieldValue.delete(),
            notification_count: admin.firestore.FieldValue.delete(),
            notification_error: admin.firestore.FieldValue.delete(),
          });
          batchCount++;
        }

        if (batchCount > 0) {
          await batch.commit();
          totalCleaned += batchCount;
        }
      }

      console.log(`✅ Cleaned up ${totalCleaned} old notification records`);
      return { success: true, cleaned: totalCleaned };
    } catch (error) {
      console.error("❌ Error in cleanupOldChatNotifications:", error);
      return { success: false, error: String(error) };
    }
  });

/**
 * Cloud Function to send FCM notification when a file/media upload completes
 * 
 * Triggers on: conversations/{conversationId}/messages/{messageId} update
 * 
 * This handles notifications for messages that were created with upload_status='uploading'
 * and sends FCM only after the upload completes (upload_status='completed')
 */
export const sendChatNotificationOnUploadComplete = functions.firestore
  .document("conversations/{conversationId}/messages/{messageId}")
  .onUpdate(async (change: any, context: any) => {
    const { conversationId, messageId } = context.params;
    const beforeData = change.before.data();
    const afterData = change.after.data();

    // Only trigger if upload_status changed from 'uploading' to 'completed'
    if (beforeData.upload_status === "uploading" && afterData.upload_status === "completed") {
      console.log(`✅ [UploadComplete] Upload finished for message ${messageId}, sending notification`);
      
      try {
        // Skip deleted messages
        if (afterData.deleted_at) {
          console.log("⏩ Message is deleted, skipping notification");
          return null;
        }

        // Skip if notification already sent
        if (afterData.notification_sent) {
          console.log("⏩ Notification already sent, skipping");
          return null;
        }

        const senderId = afterData.sender_id;
        const messageType = afterData.type;

        // Get conversation details
        const conversationDoc = await admin
          .firestore()
          .collection("conversations")
          .doc(conversationId)
          .get();

        if (!conversationDoc.exists) {
          console.log("❌ Conversation not found");
          return null;
        }

        const conversationData = conversationDoc.data();
        const participantIds = conversationData?.participant_ids || [];
        const isGroup = conversationData?.type === "group";

        console.log(`   Participants: ${participantIds.join(", ")}`);
        console.log(`   Is Group: ${isGroup}`);

        // Get receiver ID (not the sender)
        const receiverIds = participantIds.filter((id: string) => id !== senderId);

        if (receiverIds.length === 0) {
          console.log("⏩ No receivers found");
          return null;
        }

        // Get sender profile for notification details
        const senderDoc = await admin
          .firestore()
          .collection("users")
          .doc(senderId)
          .get();

        const senderProfile = senderDoc.data();
        const senderName = senderProfile?.full_name || "Someone";
        const senderAvatar = senderProfile?.avatar_url || null;
        const senderPhone = senderProfile?.phone_number || null;

        // Prepare notification content based on message type
        let notificationBody = "";
        switch (messageType) {
          case "text":
            notificationBody = afterData.content || "Sent a message";
            break;
          case "image":
            notificationBody = "📷 Photo";
            break;
          case "video":
            notificationBody = "🎥 Video";
            break;
          case "voice":
            notificationBody = "🎙️ Voice message";
            break;
          case "file":
            notificationBody = `📎 ${afterData.content || "File"}`;
            break;
          default:
            notificationBody = "Sent a message";
        }

        let notificationTitle = senderName;
        if (isGroup && conversationData?.name) {
          notificationTitle = `${senderName} in ${conversationData.name}`;
        }

        // Send notification to each receiver
        const notificationPromises = receiverIds.map(async (receiverId: string) => {
          try {
            console.log(`📤 Sending notification to: ${receiverId}`);

            // Check if sender is blocked by receiver
            const blockedDoc = await admin
              .firestore()
              .collection("users")
              .doc(receiverId)
              .collection("blocked_users")
              .doc(senderId)
              .get();

            if (blockedDoc.exists) {
              console.log(`🚫 Sender is blocked by ${receiverId}, skipping`);
              return { success: false, reason: "blocked" };
            }

            // Check if conversation is muted for this receiver
            const memberDoc = await admin
              .firestore()
              .collection("conversations")
              .doc(conversationId)
              .collection("members")
              .doc(receiverId)
              .get();

            if (memberDoc.exists) {
              const memberData = memberDoc.data();
              const isMuted = memberData?.is_muted || false;
              const mutedUntil = memberData?.muted_until;

              if (isMuted) {
                // Check if mute has expired
                if (mutedUntil) {
                  const mutedUntilDate = mutedUntil.toDate();
                  const now = new Date();
                  
                  if (now < mutedUntilDate) {
                    console.log(`🔇 Conversation is muted for ${receiverId} until ${mutedUntilDate}, skipping notification`);
                    return { success: false, reason: "muted" };
                  } else {
                    console.log(`🔔 Mute expired for ${receiverId}, sending notification`);
                  }
                } else {
                  // Muted forever
                  console.log(`🔇 Conversation is muted forever for ${receiverId}, skipping notification`);
                  return { success: false, reason: "muted_forever" };
                }
              }
            }

            // Get receiver's FCM token
            const receiverDoc = await admin
              .firestore()
              .collection("users")
              .doc(receiverId)
              .get();

            const receiverData = receiverDoc.data();
            // Check both fcm_token (new) and fcmToken (old) for compatibility
            const fcmToken = receiverData?.fcm_token || receiverData?.fcmToken;

            if (!fcmToken) {
              console.log(`⚠️ No FCM token for ${receiverId}`);
              return { success: false, reason: "no_token" };
            }

            // Prepare FCM message
            const message: admin.messaging.Message = {
              token: fcmToken,
              notification: {
                title: notificationTitle,
                body: notificationBody,
              },
              data: {
                type: "chat_message",
                conversation_id: conversationId,
                message_id: messageId,
                sender_id: senderId,
                sender_name: senderName,
                sender_phone: senderPhone || "",
                msg_type: messageType,
                click_action: "FLUTTER_NOTIFICATION_CLICK",
              },
              android: {
                priority: "high",
                notification: {
                  channelId: "chat_messages",
                  priority: "high",
                  sound: "default",
                  icon: senderAvatar || undefined,
                },
              },
              apns: {
                payload: {
                  aps: {
                    sound: "default",
                    badge: 1,
                  },
                },
              },
            };

            // Send FCM notification
            const response = await admin.messaging().send(message);
            console.log(`✅ Notification sent to ${receiverId}: ${response}`);

            return { success: true, messageId: response };
          } catch (error) {
            console.error(`❌ Error sending to ${receiverId}:`, error);
            return { success: false, error: String(error) };
          }
        });

        const results = await Promise.all(notificationPromises);
        const successCount = results.filter((r) => r.success).length;

        console.log(`📊 Notification results: ${successCount}/${results.length} successful`);

        // Update message with notification status
        await change.after.ref.update({
          notification_sent: successCount > 0,
          notification_sent_at: admin.firestore.FieldValue.serverTimestamp(),
          notification_count: successCount,
        });

        return { success: true, notificationsSent: successCount };
      } catch (error) {
        console.error("❌ Error in sendChatNotificationOnUploadComplete:", error);
        
        // Update message with error
        await change.after.ref.update({
          notification_sent: false,
          notification_error: String(error),
        });

        return { success: false, error: String(error) };
      }
    }

    return null;
  });
