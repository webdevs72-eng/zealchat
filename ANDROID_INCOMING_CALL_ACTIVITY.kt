// File: android/app/src/main/kotlin/com/zealchat/zealchat_flutter/IncomingCallActivity.kt
// 
// INSTRUCTIONS:
// 1. Create this file in: android/app/src/main/kotlin/com/zealchat/zealchat_flutter/
// 2. Replace package name if different (check AndroidManifest.xml for your package)
// 3. This MUST be in the same folder as MainActivity.kt

package com.zealchat.zealchat_flutter

import android.app.KeyguardManager
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class IncomingCallActivity : FlutterActivity() {
    
    companion object {
        const val EXTRA_CALL_ID = "call_id"
        const val EXTRA_CALLER_ID = "caller_id"
        const val EXTRA_CALLER_NAME = "caller_name"
        const val EXTRA_CALLER_AVATAR = "caller_avatar"
        const val EXTRA_CALL_TYPE = "call_type"
        
        /**
         * Create intent to launch incoming call activity
         */
        fun createIntent(
            context: Context,
            callId: String,
            callerId: String,
            callerName: String,
            callerAvatar: String?,
            callType: String
        ): Intent {
            return Intent(context, IncomingCallActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or 
                        Intent.FLAG_ACTIVITY_CLEAR_TOP or
                        Intent.FLAG_ACTIVITY_NO_USER_ACTION
                
                putExtra(EXTRA_CALL_ID, callId)
                putExtra(EXTRA_CALLER_ID, callerId)
                putExtra(EXTRA_CALLER_NAME, callerName)
                putExtra(EXTRA_CALLER_AVATAR, callerAvatar ?: "")
                putExtra(EXTRA_CALL_TYPE, callType)
            }
        }
    }
    
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        
        // Show activity on lock screen and wake device
        showOnLockScreen()
    }
    
    /**
     * Configure activity to show over lock screen
     */
    private fun showOnLockScreen() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            // Android 8.1+
            setShowWhenLocked(true)
            setTurnScreenOn(true)
            
            // Dismiss keyguard (lock screen)
            val keyguardManager = getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager
            keyguardManager.requestDismissKeyguard(this, null)
        } else {
            // Android 8.0 and below
            @Suppress("DEPRECATION")
            window.addFlags(
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON or
                WindowManager.LayoutParams.FLAG_DISMISS_KEYGUARD
            )
        }
        
        // Keep screen on while activity is visible
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
    }
    
    /**
     * Override initial route to navigate to incoming call screen with parameters
     */
    override fun getInitialRoute(): String {
        val callId = intent.getStringExtra(EXTRA_CALL_ID) ?: return "/"
        val callerId = intent.getStringExtra(EXTRA_CALLER_ID) ?: ""
        val callerName = intent.getStringExtra(EXTRA_CALLER_NAME) ?: "Unknown"
        val callerAvatar = intent.getStringExtra(EXTRA_CALLER_AVATAR) ?: ""
        val callType = intent.getStringExtra(EXTRA_CALL_TYPE) ?: "voice"
        
        // Navigate to incoming call screen with query parameters
        return "/incoming-call?callId=$callId&callerId=$callerId&callerName=$callerName&callerAvatar=$callerAvatar&callType=$callType"
    }
    
    override fun onDestroy() {
        super.onDestroy()
        
        // Clear keep screen on flag
        window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
    }
}
