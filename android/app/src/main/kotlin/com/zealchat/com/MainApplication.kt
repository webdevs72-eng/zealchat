package com.zealchat.com

import android.app.Application
import android.util.Log

/**
 * MainApplication - Application-level initialization
 * 
 * Note: Native CallkitEventCallback API requires flutter_callkit_incoming v3.0+
 * Current version (2.5.8) doesn't support this API.
 * 
 * Alternative approach: MainActivity already detects decline intents via onNewIntent()
 * This works for foreground/background states. For terminated state, cloud function
 * timeout (60s) acts as a safety net.
 * 
 * To enable native callback support in the future:
 * 1. Upgrade to flutter_callkit_incoming: ^3.1.5
 * 2. Add CallkitEventCallback registration code
 * 3. Follow implementation guide in NATIVE_DECLINE_IMPLEMENTATION.md
 */
class MainApplication : Application() {
    
    companion object {
        private const val TAG = "ZealChat.MainApplication"
        
        // Singleton instance
        private var instance: MainApplication? = null
        
        fun getInstance(): MainApplication? = instance
    }
    
    override fun onCreate() {
        super.onCreate()
        instance = this
        
        Log.d(TAG, "═══════════════════════════════════════")
        Log.d(TAG, "📱 ZealChat Application Starting...")
        Log.d(TAG, "⚠️ Using MainActivity intent detection for decline")
        Log.d(TAG, "⚠️ To enable native callbacks, upgrade flutter_callkit_incoming to 3.x")
        Log.d(TAG, "═══════════════════════════════════════")
    }
}
