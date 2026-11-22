// File: android/app/src/main/kotlin/com/zealchat/zealchat_flutter/MainActivity.kt
//
// INSTRUCTIONS:
// 1. BACKUP your existing MainActivity.kt first!
// 2. Add the MethodChannel code to your existing MainActivity
// 3. Don't replace the entire file, just add the configureFlutterEngine method

package com.zealchat.zealchat_flutter

import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {
    private val CHANNEL = "com.zealchat/incoming_call"
    
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        // Setup MethodChannel for incoming call notifications
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "showIncomingCall" -> {
                        val callId = call.argument<String>("callId")
                        val callerId = call.argument<String>("callerId")
                        val callerName = call.argument<String>("callerName")
                        val callerAvatar = call.argument<String>("callerAvatar")
                        val callType = call.argument<String>("callType")
                        
                        if (callId != null && callerId != null && callerName != null && callType != null) {
                            showIncomingCallActivity(callId, callerId, callerName, callerAvatar, callType)
                            result.success(true)
                        } else {
                            result.error("INVALID_ARGUMENTS", "Missing required arguments", null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }
    
    /**
     * Launch IncomingCallActivity with call data
     */
    private fun showIncomingCallActivity(
        callId: String,
        callerId: String,
        callerName: String,
        callerAvatar: String?,
        callType: String
    ) {
        val intent = IncomingCallActivity.createIntent(
            this,
            callId,
            callerId,
            callerName,
            callerAvatar,
            callType
        )
        startActivity(intent)
    }
}
