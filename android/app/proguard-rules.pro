# Firebase and Google Services
-keep class com.google.firebase.** { *; }
-keep class com.google.android.gms.** { *; }
-dontwarn com.google.firebase.**
-dontwarn com.google.android.gms.**

# Firebase Auth Persistence - CRITICAL: Prevents auth session loss in release builds
# Android 17 (SDK 37) requires explicit preservation of all auth-related classes
-keep class com.google.firebase.auth.** { *; }
-keep class com.google.firebase.auth.internal.** { *; }
-keep class com.google.android.gms.internal.firebase-auth-api.** { *; }
-keepclassmembers class com.google.firebase.auth.** { *; }
-keepclassmembers class com.google.firebase.auth.internal.** { *; }
-keepclassmembers class com.google.android.gms.internal.firebase-auth-api.** { *; }

# CRITICAL: Preserve Firebase Auth token storage classes (Android 17 fix)
-keep class com.google.firebase.auth.api.internal.** { *; }
-keep class com.google.firebase.auth.FirebaseAuth { *; }
-keep class com.google.firebase.auth.FirebaseUser { *; }
-keep class com.google.firebase.auth.GetTokenResult { *; }
-keep class com.google.firebase.auth.AuthResult { *; }
-keep class com.google.firebase.auth.FirebaseAuthException { *; }

# Preserve all serializable classes used by Firebase Auth
-keepnames class * implements java.io.Serializable
-keepclassmembers class * implements java.io.Serializable {
    static final long serialVersionUID;
    private static final java.io.ObjectStreamField[] serialPersistentFields;
    !static !transient <fields>;
    private void writeObject(java.io.ObjectOutputStream);
    private void readObject(java.io.ObjectInputStream);
    java.lang.Object writeReplace();
    java.lang.Object readResolve();
}

# SharedPreferences - Firebase Auth uses this for token storage
-keep class android.content.SharedPreferences { *; }
-keep class android.content.SharedPreferences$Editor { *; }
-keep class android.content.SharedPreferences$OnSharedPreferenceChangeListener { *; }
-keepclassmembers class android.content.SharedPreferences { *; }
-keepclassmembers class android.content.SharedPreferences$Editor { *; }

# Gson - Used by Firebase for JSON serialization
-keepattributes Signature
-keepattributes *Annotation*
-keepattributes EnclosingMethod
-keep class com.google.gson.** { *; }
-keep class * implements com.google.gson.TypeAdapter
-keep class * implements com.google.gson.TypeAdapterFactory
-keep class * implements com.google.gson.JsonSerializer
-keep class * implements com.google.gson.JsonDeserializer

# OkHttp v3 and v2 (grpc uses old okhttp)
-keep class okhttp3.** { *; }
-keep class com.squareup.okhttp.** { *; }
-dontwarn okhttp3.**
-dontwarn com.squareup.okhttp.**

# gRPC and dependencies
-keep class io.grpc.** { *; }
-dontwarn io.grpc.**

# Keep all javax.net.ssl
-keep class javax.net.ssl.** { *; }

# BouncyCastle (optional for SSL/TLS)
-dontwarn org.bouncycastle.jsse.**
-dontwarn org.bouncycastle.jsse.provider.**
-keep class org.bouncycastle.jsse.** { *; }
-keep class org.bouncycastle.jsse.provider.** { *; }

# Conscrypt (optional for SSL/TLS)
-dontwarn org.conscrypt.**
-keep class org.conscrypt.** { *; }

# OpenJSSE (optional for SSL/TLS)
-dontwarn org.openjsse.javax.net.ssl.**
-dontwarn org.openjsse.net.ssl.**
-keep class org.openjsse.javax.net.ssl.** { *; }
-keep class org.openjsse.net.ssl.** { *; }

# Cronet (optional for networking - AWS IVS dependency)
-dontwarn org.chromium.net.**
-keep class org.chromium.net.** { *; }

# AWS IVS
-dontwarn com.amazonaws.ivs.**
-keep class com.amazonaws.ivs.** { *; }

# Ktor - keep all utilities
-keep class io.ktor.** { *; }
-dontwarn io.ktor.**

# Java Management utilities (optional but keep anyway)
-dontwarn java.lang.management.**
-keep class java.lang.management.** { *; }

# SLF4J
-dontwarn org.slf4j.impl.**
-keep class org.slf4j.** { *; }

# Agora SDK
-keep class io.agora.** { *; }
-dontwarn io.agora.**

# Cloud Firestore and related
-keep class com.google.cloud.firestore.** { *; }
-keep class com.google.protobuf.** { *; }
-dontwarn com.google.cloud.firestore.**
-dontwarn com.google.protobuf.**

# Keep all Flutter and native code
-keep class flutter.** { *; }
-dontwarn flutter.**

# Keep native method names
-keepclasseswithmembernames class * {
    native <methods>;
}

# Keep enums
-keepclassmembers enum * {
    public static **[] values();
    public static ** valueOf(java.lang.String);
}

# Keep R classes
-keep class **.R
-keep class **.R$* {
    <fields>;
}

# Preserve line numbers for stack traces
-keepattributes SourceFile,LineNumberTable
-renamesourcefileattribute SourceFile

# Keep Exception constructors
-keep class * extends java.lang.Exception { *; }

# Additional rules for libraries that depend on reflection
-keepclassmembers class * {
    *** *(...);
}

# Don't warn about commonly missing optional classes
-dontwarn javax.naming.**
-dontwarn javax.lang.model.**
-dontwarn org.w3c.dom.bootstrap.**
-dontwarn org.apache.**

# ============================================================================
# 100ms HMS SDK (CRITICAL for Android 17+)
# ============================================================================

# Keep all HMS SDK classes
-keep class live.hms.** { *; }
-keep interface live.hms.** { *; }
-keep enum live.hms.** { *; }
-dontwarn live.hms.**

# Keep HMS SDK models and data classes
-keepclassmembers class live.hms.** {
    <fields>;
    <methods>;
}

# Keep HMS SDK callbacks and listeners
-keep class * extends live.hms.video.sdk.models.HMSPeer { *; }
-keep class * implements live.hms.video.sdk.listeners.** { *; }

# HMS SDK uses reflection for peer connection
-keepclassmembers class * {
    @live.hms.** <fields>;
    @live.hms.** <methods>;
}

# WebRTC (used by HMS SDK)
-keep class org.webrtc.** { *; }
-keepclassmembers class org.webrtc.** {
    <fields>;
    <methods>;
}
-dontwarn org.webrtc.**

# Keep native methods for WebRTC
-keepclasseswithmembernames class * {
    native <methods>;
}

# Preserve HMS SDK annotations and signatures
-keepattributes *Annotation*,Signature,Exception,InnerClasses

# Keep HMS VideoView and related classes
-keep class live.hms.video.sdk.views.** { *; }
-keep class live.hms.video.utils.** { *; }

# HMS audio/video codecs
-keep class live.hms.video.media.** { *; }
-keep class live.hms.video.audio.** { *; }



# ============================================================================
# Jitsi Meet SDK (for Jitsi video calls)
# CRITICAL: WebRTC crashes in release mode without these rules
# ============================================================================

# Keep all Jitsi Meet SDK classes
-keep class org.jitsi.meet.** { *; }
-keep class org.jitsi.meet.sdk.** { *; }
-keepclassmembers class org.jitsi.meet.** { *; }
-dontwarn org.jitsi.meet.**

# Keep Jitsi Meet Flutter SDK wrapper
-keep class org.jitsi.jitsi_meet_flutter_sdk.** { *; }
-keepclassmembers class org.jitsi.jitsi_meet_flutter_sdk.** { *; }

# Keep React Native (used by Jitsi) - CRITICAL
-keep,allowobfuscation @interface com.facebook.proguard.annotations.DoNotStrip
-keep,allowobfuscation @interface com.facebook.proguard.annotations.KeepGettersAndSetters
-keep,allowobfuscation @interface com.facebook.common.internal.DoNotStrip

# Do not strip any method/class that is annotated with @DoNotStrip
-keep @com.facebook.proguard.annotations.DoNotStrip class *
-keep @com.facebook.common.internal.DoNotStrip class *
-keepclassmembers class * {
    @com.facebook.proguard.annotations.DoNotStrip *;
    @com.facebook.common.internal.DoNotStrip *;
}

-keepclassmembers @com.facebook.proguard.annotations.KeepGettersAndSetters class * {
  void set*(***);
  *** get*();
}

-keep class * extends com.facebook.react.bridge.JavaScriptModule { *; }
-keep class * extends com.facebook.react.bridge.NativeModule { *; }
-keepclassmembers,includedescriptorclasses class * { native <methods>; }
-keepclassmembers class *  { @com.facebook.react.uimanager.annotations.ReactProp <methods>; }
-keepclassmembers class *  { @com.facebook.react.uimanager.annotations.ReactPropGroup <methods>; }

-dontwarn com.facebook.react.**
-keep,includedescriptorclasses class com.facebook.react.bridge.** { *; }
-keep class com.facebook.react.** { *; }
-keep class com.facebook.react.modules.** { *; }
-keep class com.facebook.react.views.** { *; }

# Keep Fresco (image library used by Jitsi/React Native)
-keep class com.facebook.imagepipeline.** { *; }
-keep class com.facebook.drawee.** { *; }
-keep class com.facebook.fresco.** { *; }
-dontwarn com.facebook.imagepipeline.**
-dontwarn com.facebook.drawee.**
-dontwarn com.facebook.fresco.**

# Keep native code for Fresco
-keep class com.facebook.imagepipeline.nativecode.** { *; }
-dontwarn com.facebook.imagepipeline.nativecode.**

# Keep WebP transcoder (optional Fresco feature)
-keep class com.facebook.imagepipeline.nativecode.WebpTranscoder { *; }
-keep class com.facebook.imagepipeline.nativecode.WebpTranscoderImpl { *; }
-dontwarn com.facebook.imagepipeline.nativecode.WebpTranscoder
-dontwarn com.facebook.imagepipeline.nativecode.WebpTranscoderImpl

# Keep SoLoader (used by React Native to load native libraries)
-keep class com.facebook.soloader.** { *; }
-dontwarn com.facebook.soloader.**

# ============================================================================
# WebRTC - CRITICAL: Must keep ALL WebRTC classes to prevent crashes
# ============================================================================

# Keep ALL WebRTC classes without obfuscation
-keep class org.webrtc.** { *; }
-keepclassmembers class org.webrtc.** { *; }
-keepnames class org.webrtc.** { *; }
-dontwarn org.webrtc.**

# Keep WebRTC native methods
-keepclasseswithmembernames class org.webrtc.** {
    native <methods>;
}

# Keep WebRTC logging
-keep class org.webrtc.Logging { *; }
-keep class org.webrtc.Logging$Severity { *; }

# Keep WebRTC peer connection
-keep class org.webrtc.PeerConnectionFactory { *; }
-keep class org.webrtc.PeerConnectionFactory$* { *; }
-keep class org.webrtc.PeerConnection { *; }
-keep class org.webrtc.PeerConnection$* { *; }

# Keep WebRTC data channel
-keep class org.webrtc.DataChannel { *; }
-keep class org.webrtc.DataChannel$* { *; }

# Keep WebRTC media stream
-keep class org.webrtc.MediaStream { *; }
-keep class org.webrtc.MediaStreamTrack { *; }
-keep class org.webrtc.AudioTrack { *; }
-keep class org.webrtc.VideoTrack { *; }

# Keep WebRTC video capturer
-keep class org.webrtc.VideoCapturer { *; }
-keep class org.webrtc.CameraVideoCapturer { *; }
-keep class org.webrtc.Camera2Capturer { *; }
-keep class org.webrtc.Camera1Capturer { *; }

# Keep WebRTC video renderer
-keep class org.webrtc.SurfaceViewRenderer { *; }
-keep class org.webrtc.VideoRenderer { *; }
-keep class org.webrtc.EglBase { *; }
-keep class org.webrtc.EglBase$* { *; }
-keep class org.webrtc.EglRenderer { *; }

# Keep WebRTC audio device module
-keep class org.webrtc.AudioDeviceModule { *; }
-keep class org.webrtc.JavaAudioDeviceModule { *; }
-keep class org.webrtc.JavaAudioDeviceModule$* { *; }

# Keep WebRTC video encoder/decoder
-keep class org.webrtc.VideoEncoder { *; }
-keep class org.webrtc.VideoEncoder$* { *; }
-keep class org.webrtc.VideoDecoder { *; }
-keep class org.webrtc.VideoDecoder$* { *; }
-keep class org.webrtc.HardwareVideoEncoder { *; }
-keep class org.webrtc.HardwareVideoDecoder { *; }

# Keep WebRTC native library loader
-keep class org.webrtc.NativeLibrary { *; }
-keep class org.webrtc.LibraryLoader { *; }

# Preserve WebRTC annotations
-keepattributes *Annotation*,Signature,Exception

# ============================================================================
# com.oney.WebRTCModule (React Native WebRTC bridge used by Jitsi)
# ============================================================================
-keep class com.oney.WebRTCModule.** { *; }
-keepclassmembers class com.oney.WebRTCModule.** { *; }
-keep class com.oney.WebRTCModule.WebRTCModule { *; }
-dontwarn com.oney.WebRTCModule.**
