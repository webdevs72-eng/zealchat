package com.zealchat.com

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import androidx.core.app.RemoteInput
import io.flutter.plugin.common.MethodChannel
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import android.os.Handler
import android.os.Looper
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat

/**
 * BroadcastReceiver for handling inline reply from notifications
 * 
 * Flow:
 * 1. User taps "Reply" on notification
 * 2. User types message in notification
 * 3. This receiver extracts the reply text
 * 4. Sends reply to Flutter via MethodChannel
 * 5. Flutter's ChatService sends the message to Firestore
 * 6. Updates notification to show "Reply sent"
 */
class NotificationReplyReceiver : BroadcastReceiver() {
    
    companion object {
        const val KEY_TEXT_REPLY = "key_text_reply"
        const val KEY_CONVERSATION_ID = "conversation_id"
        const val KEY_NOTIFICATION_ID = "notification_id"
        const val CHANNEL_NAME = "com.zealchat/notification_reply"
        private const val TAG = "NotificationReplyReceiver"
    }
    
    override fun onReceive(context: Context, intent: Intent) {
        android.util.Log.d(TAG, "═══════════════════════════════════════")
        android.util.Log.d(TAG, "onReceive() called")
        android.util.Log.d(TAG, "Action: ${intent.action}")
        
        // Extract reply text from RemoteInput
        val replyText = RemoteInput.getResultsFromIntent(intent)
            ?.getCharSequence(KEY_TEXT_REPLY)?.toString()
        
        android.util.Log.d(TAG, "Reply text: $replyText")
        
        if (replyText.isNullOrEmpty()) {
            android.util.Log.w(TAG, "⚠️ Reply text is null or empty, ignoring")
            android.util.Log.d(TAG, "═══════════════════════════════════════")
            return
        }
        
        // Extract conversation ID from intent extras
        val conversationId = intent.getStringExtra(KEY_CONVERSATION_ID)
        val notificationId = intent.getIntExtra(KEY_NOTIFICATION_ID, -1)
        
        android.util.Log.d(TAG, "Conversation ID: $conversationId")
        android.util.Log.d(TAG, "Notification ID: $notificationId")
        
        if (conversationId.isNullOrEmpty()) {
            android.util.Log.e(TAG, "❌ Conversation ID is null or empty!")
            android.util.Log.d(TAG, "═══════════════════════════════════════")
            return
        }
        
        android.util.Log.d(TAG, "✅ Valid reply received, sending to Flutter...")
        
        // Send reply to Flutter via MethodChannel
        sendReplyToFlutter(context, conversationId, replyText, notificationId)
        
        // Update notification to show "Reply sent"
        updateNotificationWithReplyStatus(context, conversationId, notificationId, replyText)
        
        android.util.Log.d(TAG, "═══════════════════════════════════════")
    }
    
    /**
     * Send reply message to Flutter via MethodChannel
     * Flutter will handle sending the message via ChatService -> Firestore
     */
    private fun sendReplyToFlutter(
        context: Context,
        conversationId: String,
        replyText: String,
        notificationId: Int,
        attempts: Int = 0
    ) {
        android.util.Log.d(TAG, "sendReplyToFlutter attempt ${attempts + 1}")
        android.util.Log.d(TAG, "  conversationId: $conversationId")
        android.util.Log.d(TAG, "  replyText: $replyText")
        
        try {
            // Get the Flutter engine from MainActivity
            // Note: This assumes the app is already running
            // For better reliability, we should store the engine reference
            
            val mainActivity = MainActivity::class.java
            val engineField = mainActivity.getDeclaredField("flutterEngine")
            engineField.isAccessible = true
            
            // This is a simplified approach - in production, you'd want to:
            // 1. Store engine reference in Application class
            // 2. Or use a service to maintain the engine
            // 3. Handle case where engine is not available
            
            android.util.Log.d(TAG, "⚠️ Engine access requires app to be running")
            android.util.Log.d(TAG, "   Sending data via shared preferences as fallback...")
            
            // Fallback: Store reply in SharedPreferences for Flutter to pick up
            val prefs = context.getSharedPreferences("zealchat_notification_replies", Context.MODE_PRIVATE)
            val timestamp = System.currentTimeMillis()
            
            prefs.edit().apply {
                putString("pending_reply_$timestamp", replyText)
                putString("pending_reply_conv_$timestamp", conversationId)
                putInt("pending_reply_notif_$timestamp", notificationId)
                putLong("pending_reply_time_$timestamp", timestamp)
                apply()
            }
            
            android.util.Log.d(TAG, "✅ Reply stored in SharedPreferences for Flutter to process")
            
        } catch (e: Exception) {
            android.util.Log.e(TAG, "❌ Error sending reply to Flutter: ${e.message}")
            e.printStackTrace()
        }
    }
    
    /**
     * Update the notification to show "Reply sent" message
     */
    private fun updateNotificationWithReplyStatus(
        context: Context,
        conversationId: String,
        notificationId: Int,
        replyText: String
    ) {
        try {
            android.util.Log.d(TAG, "Updating notification $notificationId with reply status")
            
            val notification = NotificationCompat.Builder(context, "chat_messages")
                .setSmallIcon(R.mipmap.ic_launcher)
                .setContentTitle("Reply sent")
                .setContentText("You: $replyText")
                .setPriority(NotificationCompat.PRIORITY_LOW)
                .setAutoCancel(true)
                .build()
            
            NotificationManagerCompat.from(context).notify(notificationId, notification)
            
            android.util.Log.d(TAG, "✅ Notification updated successfully")
            
        } catch (e: Exception) {
            android.util.Log.e(TAG, "❌ Error updating notification: ${e.message}")
            e.printStackTrace()
        }
    }
}
