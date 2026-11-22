plugins {
    id("com.android.application")
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services")
}

android {
    namespace = "com.zealchat.com"
    compileSdk = 35
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    signingConfigs {
        create("release") {
            keyAlias = "zealchat-key"
            keyPassword = "zealchat123!"
            storeFile = file("C:\\Users\\PC\\AppData\\Local\\Android\\zealchat.jks")
            storePassword = "zealchat123!"
        }
    }

    defaultConfig {
        applicationId = "com.zealchat.com"
        minSdk = flutter.minSdkVersion
        targetSdk = 35
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        multiDexEnabled = true
        
        // CRITICAL: Register MainApplication for CallKit event handling
        manifestPlaceholders["applicationName"] = "com.zealchat.com.MainApplication"
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
            isMinifyEnabled = false // Disabled temporarily to fix Jitsi WebRTC crash
            isShrinkResources = false // Disabled temporarily
            // proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
        }
    }

    packaging {
        resources {
            excludes += listOf("META-INF/proguard/androidx-*.pro")
            excludes += listOf("META-INF/DEPENDENCIES")
            excludes += listOf("META-INF/LICENSE")
            excludes += listOf("META-INF/LICENSE.txt")
            excludes += listOf("META-INF/NOTICE")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

configurations.all {
    resolutionStrategy {
        // Force the correct Agora version to match agora_rtc_engine 6.5.4
        force("io.agora.rtc:agora-special-full:4.5.3.131")
        force("io.agora.rtc:iris-rtc:4.5.3.131-build.1")
        
        // Exclude conflicting older version
        dependencySubstitution {
            substitute(module("io.agora.rtc:agora-special-full:4.5.3.70"))
                .using(module("io.agora.rtc:agora-special-full:4.5.3.131"))
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    
    // Glide for image loading in IncomingCallActivity
    implementation("com.github.bumptech.glide:glide:4.16.0")
    
    // AndroidX AppCompat for IncomingCallActivity theme
    implementation("androidx.appcompat:appcompat:1.6.1")
}
