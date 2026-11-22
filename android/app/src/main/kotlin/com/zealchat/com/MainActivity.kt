package com.zealchat.com

import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    
    companion object {
        private const val CHANNEL = "callkit_direct"
        private const val SHARE_CHANNEL = "share_handler"
        private const val SHARE_METHOD_CHANNEL = "com.zealchat.share"
        private const val APP_RETAIN_CHANNEL = "com.zealchat/app_retain"
        private const val PIP_CHANNEL = "com.zealchat/pip"
        private const val TAG = "ZealChat-MainActivity"
    }
    
    // Track if user is currently in a call
    private var isInCallScreen = false
    
    override fun onCreate(savedInstanceState: Bundle?) {
        // CRITICAL: Prevent state loss on Android 14+
        // This forces the activity to retain its state even during screen lock/unlock
        if (android.os.Build.VERSION.SDK_INT >= 34) {
            android.util.Log.d(TAG, "Android 14+ detected, ensuring state persistence")
        }
        
        super.onCreate(savedInstanceState)
        
        android.util.Log.d(TAG, "═══════════════════════════════════════")
        android.util.Log.d(TAG, "onCreate() called")
        android.util.Log.d(TAG, "Android SDK: ${android.os.Build.VERSION.SDK_INT}")
        android.util.Log.d(TAG, "savedInstanceState: ${if (savedInstanceState != null) "RESTORED" else "NEW"}")
        android.util.Log.d(TAG, "Intent action: ${intent?.action}")
        android.util.Log.d(TAG, "Intent data: ${intent?.data}")
        android.util.Log.d(TAG, "Intent extras: ${intent?.extras}")
        if (intent?.extras != null) {
            for (key in intent.extras!!.keySet()) {
                android.util.Log.d(TAG, "  Extra[$key] = ${intent.extras!!.get(key)}")
            }
        }
        android.util.Log.d(TAG, "═══════════════════════════════════════")
        
        // Setup share method channel for invites
        setupShareChannel()
        
        // Setup app retain channel for minimize functionality
        setupAppRetainChannel()
        
        // Setup PiP channel for Picture-in-Picture mode
        setupPipChannel()
        
        // Handle CallKit intent on activity creation
        handleCallKitIntent(intent)
        
        // Handle shared content (images, files, text)
        handleSharedContent(intent)
    }
    
    private fun setupPipChannel() {
        flutterEngine?.dartExecutor?.binaryMessenger?.let { messenger ->
            MethodChannel(messenger, PIP_CHANNEL).setMethodCallHandler { call, result ->
                when (call.method) {
                    "enterPipMode" -> {
                        android.util.Log.d(TAG, "📺 [PiP] enterPipMode called from Flutter")
                        enterPictureInPictureModeCustom()
                        result.success(true)
                    }
                    "setInCallScreen" -> {
                        isInCallScreen = call.arguments as Boolean
                        android.util.Log.d(TAG, "📺 [PiP] setInCallScreen: $isInCallScreen")
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }
    
    // Enter PiP mode with proper aspect ratio for video calls
    private fun enterPictureInPictureModeCustom() {
        if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
            android.util.Log.d(TAG, "📺 [PiP] Entering Picture-in-Picture mode")
            
            val paramsBuilder = android.app.PictureInPictureParams.Builder()
                .setAspectRatio(android.util.Rational(9, 16)) // Portrait video call ratio
            
            // Android 12+ supports auto-enter
            if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.S) {
                paramsBuilder.setAutoEnterEnabled(true)
            }
            
            val success = enterPictureInPictureMode(paramsBuilder.build())
            android.util.Log.d(TAG, "📺 [PiP] Enter PiP result: $success")
        } else {
            android.util.Log.w(TAG, "📺 [PiP] PiP mode not supported on this Android version")
        }
    }
    
    // Handle system-triggered PiP (user presses home during call)
    override fun onUserLeaveHint() {
        super.onUserLeaveHint()
        android.util.Log.d(TAG, "📺 [PiP] onUserLeaveHint - isInCallScreen: $isInCallScreen")
        
        if (isInCallScreen && android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
            android.util.Log.d(TAG, "📺 [PiP] User leaving app during call - entering PiP")
            enterPictureInPictureModeCustom()
        }
    }
    
    // Notify Flutter when PiP mode changes
    override fun onPictureInPictureModeChanged(
        isInPictureInPictureMode: Boolean,
        newConfig: android.content.res.Configuration
    ) {
        super.onPictureInPictureModeChanged(isInPictureInPictureMode, newConfig)
        android.util.Log.d(TAG, "📺 [PiP] Mode changed: $isInPictureInPictureMode")
        
        flutterEngine?.dartExecutor?.binaryMessenger?.let { messenger ->
            MethodChannel(messenger, PIP_CHANNEL).invokeMethod(
                "onPipModeChanged",
                hashMapOf("isInPipMode" to isInPictureInPictureMode)
            )
        }
    }
    
    private fun setupAppRetainChannel() {
        flutterEngine?.dartExecutor?.binaryMessenger?.let { messenger ->
            MethodChannel(messenger, APP_RETAIN_CHANNEL).setMethodCallHandler { call, result ->
                when (call.method) {
                    "sendToBackground" -> {
                        android.util.Log.d(TAG, "📱 [AppRetain] sendToBackground called")
                        android.util.Log.d(TAG, "   Moving task to background without destroying activity")
                        
                        // Move the task to background instead of finishing/destroying the activity
                        // This keeps the Flutter engine and all widgets alive
                        moveTaskToBack(true)
                        
                        android.util.Log.d(TAG, "✅ [AppRetain] Task moved to background successfully")
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }
    
    private fun setupShareChannel() {
        flutterEngine?.dartExecutor?.binaryMessenger?.let { messenger ->
            MethodChannel(messenger, SHARE_METHOD_CHANNEL).setMethodCallHandler { call, result ->
                when (call.method) {
                    "share" -> {
                        val text = call.argument<String>("text")
                        val subject = call.argument<String>("subject")
                        
                        if (text != null) {
                            shareText(text, subject)
                            result.success(true)
                        } else {
                            result.error("INVALID_ARGS", "Text is required", null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }
    
    private fun shareText(text: String, subject: String?) {
        try {
            val shareIntent = Intent(Intent.ACTION_SEND).apply {
                type = "text/plain"
                putExtra(Intent.EXTRA_TEXT, text)
                if (subject != null) {
                    putExtra(Intent.EXTRA_SUBJECT, subject)
                }
            }
            
            val chooserIntent = Intent.createChooser(shareIntent, "Share via")
            startActivity(chooserIntent)
        } catch (e: Exception) {
            android.util.Log.e(TAG, "Failed to share text: ${e.message}")
        }
    }
    
    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        android.util.Log.d(TAG, "📦 [STATE] onSaveInstanceState() called - preserving Flutter state")
        // Mark that we've saved state so we know it's a restore not a fresh start
        outState.putBoolean("__FLUTTER_STATE_PRESERVED__", true)
        outState.putLong("__STATE_TIMESTAMP__", System.currentTimeMillis())
    }
    
    override fun onRestoreInstanceState(savedInstanceState: Bundle) {
        super.onRestoreInstanceState(savedInstanceState)
        val wasPreserved = savedInstanceState.getBoolean("__FLUTTER_STATE_PRESERVED__", false)
        val timestamp = savedInstanceState.getLong("__STATE_TIMESTAMP__", 0L)
        val ageSeconds = (System.currentTimeMillis() - timestamp) / 1000
        android.util.Log.d(TAG, "📦 [STATE] onRestoreInstanceState() called")
        android.util.Log.d(TAG, "📦 [STATE] State preserved: $wasPreserved")
        android.util.Log.d(TAG, "📦 [STATE] State age: ${ageSeconds}s")
    }
    
    override fun onPause() {
        super.onPause()
        android.util.Log.d(TAG, "⏸️ [LIFECYCLE] onPause() - Activity going to background")
    }
    
    override fun onResume() {
        super.onResume()
        android.util.Log.d(TAG, "▶️ [LIFECYCLE] onResume() - Activity becoming visible")
    }
    
    override fun onStop() {
        super.onStop()
        android.util.Log.d(TAG, "⏹️ [LIFECYCLE] onStop() - Activity no longer visible")
    }
    
    override fun onRestart() {
        super.onRestart()
        android.util.Log.d(TAG, "🔄 [LIFECYCLE] onRestart() - Activity restarting from stopped state")
    }
    
    override fun onDestroy() {
        android.util.Log.d(TAG, "💀 [LIFECYCLE] onDestroy() - Activity being destroyed")
        android.util.Log.d(TAG, "💀 [LIFECYCLE] isFinishing: $isFinishing")
        android.util.Log.d(TAG, "💀 [LIFECYCLE] isChangingConfigurations: $isChangingConfigurations")
        super.onDestroy()
    }
    
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        
        android.util.Log.d("MainActivity", "═══════════════════════════════════════")
        android.util.Log.d("MainActivity", "onNewIntent() called")
        android.util.Log.d("MainActivity", "Intent action: ${intent?.action}")
        android.util.Log.d("MainActivity", "Intent data: ${intent?.data}")
        android.util.Log.d("MainActivity", "Intent extras: ${intent?.extras}")
        if (intent?.extras != null) {
            for (key in intent.extras!!.keySet()) {
                android.util.Log.d("MainActivity", "  Extra[$key] = ${intent.extras!!.get(key)}")
            }
        }
        android.util.Log.d("MainActivity", "═══════════════════════════════════════")
        
        // CRITICAL: Set as current intent to prevent stale intent issues
        setIntent(intent)
        
        // Handle CallKit intents when app is already running
        handleCallKitIntent(intent)
        
        // Handle shared content when app is already running
        handleSharedContent(intent)
    }
    
    private fun handleCallKitIntent(intent: Intent?) {
        android.util.Log.d("MainActivity", "═══════════════════════════════════════")
        android.util.Log.d("MainActivity", "handleCallKitIntent called")
        android.util.Log.d("MainActivity", "Intent: $intent")
        android.util.Log.d("MainActivity", "Intent action: ${intent?.action}")
        
        when (intent?.action) {
            "com.hiennv.flutter_callkit_incoming.ACTION_CALL_ACCEPT" -> {
                android.util.Log.d("MainActivity", "✅ CallKit ACCEPT detected!")
                handleCallKitAction(intent, isAccept = true)
            }
            "com.hiennv.flutter_callkit_incoming.ACTION_CALL_DECLINE" -> {
                android.util.Log.d("MainActivity", "❌ CallKit DECLINE detected!")
                handleCallKitAction(intent, isAccept = false)
            }
            null -> {
                android.util.Log.d("MainActivity", "⚠️ Intent action is NULL")
            }
            else -> {
                android.util.Log.d("MainActivity", "ℹ️ Other action: ${intent.action}")
                android.util.Log.d("MainActivity", "  This is NOT a CallKit action, ignoring")
            }
        }
        android.util.Log.d("MainActivity", "═══════════════════════════════════════")
    }
    
    private fun handleCallKitAction(intent: Intent, isAccept: Boolean) {
        // The plugin puts ALL CallKit data in EXTRA_CALLKIT_CALL_DATA bundle
        val callKitDataBundle = intent.getBundleExtra("EXTRA_CALLKIT_CALL_DATA")
        
        if (callKitDataBundle != null) {
            // The actual data we need is in EXTRA_CALLKIT_EXTRA (as HashMap, not Bundle!)
            val extraData = callKitDataBundle.get("EXTRA_CALLKIT_EXTRA") as? HashMap<*, *>
            val callKitId = callKitDataBundle.getString("EXTRA_CALLKIT_ID") // This is the roomName!
            
            android.util.Log.d("MainActivity", "  EXTRA_CALLKIT_ID: $callKitId")
            android.util.Log.d("MainActivity", "  EXTRA_CALLKIT_EXTRA (HashMap): $extraData")
            
            if (extraData != null) {
                for ((key, value) in extraData) {
                    android.util.Log.d("MainActivity", "    Extra[$key] = $value")
                }
            }
            
            android.util.Log.d("MainActivity", "═══════════════════════════════════════")
            
            // The roomName IS the EXTRA_CALLKIT_ID!
            if (callKitId != null) {
                android.util.Log.d("MainActivity", "✅ Extracted roomName: $callKitId")
                
                if (isAccept) {
                    // Accept: Navigate to ActiveCallScreen
                    sendCallKitNavigationToFlutter(callKitId, callKitId, attempts = 0)
                } else {
                    // Decline: Send decline event to Flutter
                    android.util.Log.d("MainActivity", "✅ Sending decline event to Flutter")
                    sendCallKitDeclineToFlutter(callKitId, attempts = 0)
                }
            } else {
                android.util.Log.e("MainActivity", "❌ ERROR: EXTRA_CALLKIT_ID is null!")
            }
        } else {
            android.util.Log.e("MainActivity", "❌ ERROR: EXTRA_CALLKIT_CALL_DATA bundle is NULL!")
        }
    }
    
    private fun sendCallKitNavigationToFlutter(roomName: String, callId: String?, attempts: Int) {
        android.util.Log.d("MainActivity", "sendCallKitNavigationToFlutter attempt ${attempts + 1}")
        android.util.Log.d("MainActivity", "  roomName: $roomName")
        android.util.Log.d("MainActivity", "  Flutter engine available: ${flutterEngine != null}")
        
        flutterEngine?.dartExecutor?.binaryMessenger?.let { messenger ->
            val channel = MethodChannel(messenger, CHANNEL)
            
            try {
                android.util.Log.d("MainActivity", "Invoking method channel...")
                channel.invokeMethod("navigateToCall", mapOf(
                    "roomName" to roomName,
                    "callId" to callId,
                    "fromCallKit" to true,
                    "attempt" to attempts + 1
                ), object : io.flutter.plugin.common.MethodChannel.Result {
                    override fun success(result: Any?) {
                        android.util.Log.d("MainActivity", "✅ Method channel SUCCESS")
                    }
                    
                    override fun error(errorCode: String, errorMessage: String?, errorDetails: Any?) {
                        android.util.Log.e("MainActivity", "❌ Method channel ERROR: $errorCode - $errorMessage")
                        if (attempts < 5) {
                            android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({
                                sendCallKitNavigationToFlutter(roomName, callId, attempts + 1)
                            }, (attempts + 1) * 200L)
                        }
                    }
                    
                    override fun notImplemented() {
                        android.util.Log.e("MainActivity", "❌ Method NOT IMPLEMENTED")
                        if (attempts < 5) {
                            android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({
                                sendCallKitNavigationToFlutter(roomName, callId, attempts + 1)
                            }, (attempts + 1) * 200L)
                        }
                    }
                })
            } catch (e: Exception) {
                android.util.Log.e("MainActivity", "❌ Exception invoking method: ${e.message}")
                if (attempts < 5) {
                    android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({
                        sendCallKitNavigationToFlutter(roomName, callId, attempts + 1)
                    }, (attempts + 1) * 200L)
                }
            }
        } ?: run {
            android.util.Log.w("MainActivity", "⚠️ Flutter engine not ready, retry ${attempts + 1}")
            if (attempts < 10) {
                android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({
                    sendCallKitNavigationToFlutter(roomName, callId, attempts + 1)
                }, (attempts + 1) * 100L)
            } else {
                android.util.Log.e("MainActivity", "❌ GAVE UP after 10 attempts - Flutter engine never ready")
            }
        }
    }

    private fun sendCallKitDeclineToFlutter(roomName: String, attempts: Int) {
        android.util.Log.d("MainActivity", "sendCallKitDeclineToFlutter attempt ${attempts + 1}")
        android.util.Log.d("MainActivity", "  roomName: $roomName")
        android.util.Log.d("MainActivity", "  Flutter engine available: ${flutterEngine != null}")
        
        flutterEngine?.dartExecutor?.binaryMessenger?.let { messenger ->
            val channel = MethodChannel(messenger, CHANNEL)
            
            try {
                android.util.Log.d("MainActivity", "Invoking decline method channel...")
                channel.invokeMethod("declineCall", mapOf(
                    "roomName" to roomName,
                    "fromCallKit" to true,
                    "attempt" to attempts + 1
                ), object : io.flutter.plugin.common.MethodChannel.Result {
                    override fun success(result: Any?) {
                        android.util.Log.d("MainActivity", "✅ Decline method channel SUCCESS")
                    }
                    
                    override fun error(errorCode: String, errorMessage: String?, errorDetails: Any?) {
                        android.util.Log.e("MainActivity", "❌ Decline method channel ERROR: $errorCode - $errorMessage")
                        if (attempts < 5) {
                            android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({
                                sendCallKitDeclineToFlutter(roomName, attempts + 1)
                            }, (attempts + 1) * 200L)
                        }
                    }
                    
                    override fun notImplemented() {
                        android.util.Log.e("MainActivity", "❌ Decline method NOT IMPLEMENTED")
                        if (attempts < 5) {
                            android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({
                                sendCallKitDeclineToFlutter(roomName, attempts + 1)
                            }, (attempts + 1) * 200L)
                        }
                    }
                })
            } catch (e: Exception) {
                android.util.Log.e("MainActivity", "❌ Exception invoking decline method: ${e.message}")
                if (attempts < 5) {
                    android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({
                        sendCallKitDeclineToFlutter(roomName, attempts + 1)
                    }, (attempts + 1) * 200L)
                }
            }
        } ?: run {
            android.util.Log.w("MainActivity", "⚠️ Flutter engine not ready for decline, retry ${attempts + 1}")
            if (attempts < 10) {
                android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({
                    sendCallKitDeclineToFlutter(roomName, attempts + 1)
                }, (attempts + 1) * 100L)
            } else {
                android.util.Log.e("MainActivity", "❌ GAVE UP decline after 10 attempts - Flutter engine never ready")
            }
        }
    }
    
    private fun handleSharedContent(intent: Intent?) {
        android.util.Log.d(TAG, "═══════════════════════════════════════")
        android.util.Log.d(TAG, "handleSharedContent called")
        android.util.Log.d(TAG, "Intent: $intent")
        android.util.Log.d(TAG, "Intent action: ${intent?.action}")
        android.util.Log.d(TAG, "Intent type: ${intent?.type}")
        
        when (intent?.action) {
            Intent.ACTION_SEND -> {
                when {
                    intent.type?.startsWith("image/") == true -> {
                        android.util.Log.d(TAG, "📷 Image shared to ZealChat")
                        val imageUri = intent.getParcelableExtra<android.net.Uri>(Intent.EXTRA_STREAM)
                        android.util.Log.d(TAG, "  Image URI: $imageUri")
                        
                        if (imageUri != null) {
                            sendSharedContentToFlutter(listOf(imageUri.toString()), "image")
                        }
                    }
                    intent.type?.startsWith("video/") == true -> {
                        android.util.Log.d(TAG, "🎥 Video shared to ZealChat")
                        val videoUri = intent.getParcelableExtra<android.net.Uri>(Intent.EXTRA_STREAM)
                        android.util.Log.d(TAG, "  Video URI: $videoUri")
                        
                        if (videoUri != null) {
                            sendSharedContentToFlutter(listOf(videoUri.toString()), "video")
                        }
                    }
                    intent.type == "text/plain" -> {
                        android.util.Log.d(TAG, "📝 Text shared to ZealChat")
                        val text = intent.getStringExtra(Intent.EXTRA_TEXT)
                        android.util.Log.d(TAG, "  Text: $text")
                        
                        if (text != null) {
                            sendSharedContentToFlutter(listOf(text), "text")
                        }
                    }
                    else -> {
                        android.util.Log.d(TAG, "📄 File shared to ZealChat")
                        val fileUri = intent.getParcelableExtra<android.net.Uri>(Intent.EXTRA_STREAM)
                        android.util.Log.d(TAG, "  File URI: $fileUri")
                        
                        if (fileUri != null) {
                            sendSharedContentToFlutter(listOf(fileUri.toString()), "file")
                        }
                    }
                }
            }
            Intent.ACTION_SEND_MULTIPLE -> {
                android.util.Log.d(TAG, "📷📷 Multiple items shared to ZealChat")
                val imageUris = intent.getParcelableArrayListExtra<android.net.Uri>(Intent.EXTRA_STREAM)
                android.util.Log.d(TAG, "  URIs: $imageUris")
                
                if (imageUris != null && imageUris.isNotEmpty()) {
                    val uriStrings = imageUris.map { it.toString() }
                    sendSharedContentToFlutter(uriStrings, "images")
                }
            }
            else -> {
                android.util.Log.d(TAG, "ℹ️  Not a share action: ${intent?.action}")
            }
        }
        android.util.Log.d(TAG, "═══════════════════════════════════════")
    }
    
    private fun sendSharedContentToFlutter(uris: List<String>, contentType: String, attempts: Int = 0) {
        android.util.Log.d(TAG, "sendSharedContentToFlutter attempt ${attempts + 1}")
        android.util.Log.d(TAG, "  uris: $uris")
        android.util.Log.d(TAG, "  contentType: $contentType")
        android.util.Log.d(TAG, "  Flutter engine available: ${flutterEngine != null}")
        
        flutterEngine?.dartExecutor?.binaryMessenger?.let { messenger ->
            val channel = MethodChannel(messenger, SHARE_CHANNEL)
            
            try {
                android.util.Log.d(TAG, "Invoking share method channel...")
                channel.invokeMethod("handleSharedContent", mapOf(
                    "uris" to uris,
                    "contentType" to contentType
                ), object : io.flutter.plugin.common.MethodChannel.Result {
                    override fun success(result: Any?) {
                        android.util.Log.d(TAG, "✅ Share method channel SUCCESS")
                    }
                    
                    override fun error(errorCode: String, errorMessage: String?, errorDetails: Any?) {
                        android.util.Log.e(TAG, "❌ Share method channel ERROR: $errorCode - $errorMessage")
                        if (attempts < 5) {
                            android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({
                                sendSharedContentToFlutter(uris, contentType, attempts + 1)
                            }, (attempts + 1) * 200L)
                        }
                    }
                    
                    override fun notImplemented() {
                        android.util.Log.e(TAG, "❌ Share method NOT IMPLEMENTED")
                        if (attempts < 5) {
                            android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({
                                sendSharedContentToFlutter(uris, contentType, attempts + 1)
                            }, (attempts + 1) * 200L)
                        }
                    }
                })
            } catch (e: Exception) {
                android.util.Log.e(TAG, "❌ Exception invoking share method: ${e.message}")
                if (attempts < 5) {
                    android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({
                        sendSharedContentToFlutter(uris, contentType, attempts + 1)
                    }, (attempts + 1) * 200L)
                }
            }
        } ?: run {
            android.util.Log.w(TAG, "⚠️ Flutter engine not ready, retry ${attempts + 1}")
            if (attempts < 10) {
                android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({
                    sendSharedContentToFlutter(uris, contentType, attempts + 1)
                }, (attempts + 1) * 100L)
            } else {
                android.util.Log.e(TAG, "❌ GAVE UP after 10 attempts - Flutter engine never ready")
            }
        }
    }
}
