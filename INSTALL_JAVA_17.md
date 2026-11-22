# Quick Fix: Install Java 17

Your build is failing because Gradle needs Java 17 but can't find it. Here's the fastest way to fix this:

## ✅ Solution: Install Java 17 (5 minutes)

### Step 1: Download Java 17
1. Open this link: https://adoptium.net/temurin/releases/?version=17
2. Select:
   - **Operating System**: Windows
   - **Architecture**: x64
   - **Package Type**: JDK
   - **Version**: 17 (LTS)
3. Click **Download .msi** (about 180MB)

### Step 2: Install
1. Run the downloaded `.msi` file
2. **Important**: During installation, check the box that says:
   - ✅ **"Set JAVA_HOME variable"**
   - ✅ **"Add to PATH"**
3. Click through the installer (accept defaults)

### Step 3: Verify Installation
Open a **NEW** PowerShell window and run:
```powershell
java -version
```

You should see:
```
openjdk version "17.0.x" 2024-xx-xx
OpenJDK Runtime Environment Temurin-17.x.x+x (build 17.0.x+x)
OpenJDK 64-Bit Server VM Temurin-17.x.x+x (build 17.0.x+x, mixed mode, sharing)
```

### Step 4: Build Your App
```powershell
cd C:\Projects\zeal\zeal\ZealChat-main\zealchat_flutter
flutter build apk --release
```

The build should now work! ✅

---

## Alternative: Use Chocolatey (if you have it)

If you have Chocolatey installed:
```powershell
choco install temurin17 -y
```

Then verify:
```powershell
java -version
```

---

## After Java 17 is Installed

The build will take a few minutes the first time. You'll see:
- Downloading dependencies...
- Building Android APK...
- ✓ Built build\app\outputs\flutter-apk\app-release.apk (XX.XMB)

Then install and test:
```powershell
adb install -r build\app\outputs\flutter-apk\app-release.apk
```

---

## Why is this needed?

The `flutter_callkit_incoming` plugin requires Java 17 to compile its Android code. Your system either doesn't have Java 17 installed, or it's not in the PATH where Gradle can find it.

Once Java 17 is installed, all future builds will work without this issue!
