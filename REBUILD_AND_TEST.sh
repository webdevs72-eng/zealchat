#!/bin/bash
# Rebuild APK after Firebase Console setup

echo "🔨 Rebuilding APK with latest Firebase fixes..."
cd c:\\Project\\zeal\\ZealChat-main\\zealchat_flutter

echo "📦 Cleaning build..."
flutter clean

echo "📥 Getting dependencies..."
flutter pub get

echo "🏗️ Building release APK..."
flutter build apk --release

echo ""
echo "✅ BUILD COMPLETE!"
echo ""
echo "APK Location:"
echo "c:\Project\zeal\ZealChat-main\zealchat_flutter\build\app\outputs\flutter-apk\app-release.apk"
echo ""
echo "Next steps:"
echo "1. Install APK on device/emulator"
echo "2. Test registration:"
echo "   - Full Name: Test User"
echo "   - Username: testuser123"
echo "   - Email: test@example.com"
echo "   - Password: Test@123456"
echo "3. Watch for SUCCESS messages in logs"
echo "4. Check Firebase Console for new user"
