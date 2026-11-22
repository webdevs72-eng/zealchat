@echo off
echo ================================================
echo Android 17 Persistence Fix - Rebuild Script
echo ================================================
echo.
echo This will:
echo  1. Clean all build artifacts
echo  2. Clean Android Gradle cache
echo  3. Rebuild release APK with new persistence layer
echo.
pause

echo.
echo [1/4] Flutter clean...
call flutter clean
if %ERRORLEVEL% NEQ 0 (
    echo ERROR: Flutter clean failed!
    pause
    exit /b 1
)

echo.
echo [2/4] Android Gradle clean...
cd android
call gradlew clean
if %ERRORLEVEL% NEQ 0 (
    echo ERROR: Gradle clean failed!
    cd ..
    pause
    exit /b 1
)
cd ..

echo.
echo [3/4] Getting Flutter dependencies...
call flutter pub get
if %ERRORLEVEL% NEQ 0 (
    echo ERROR: Pub get failed!
    pause
    exit /b 1
)

echo.
echo [4/4] Building release APK...
call flutter build apk --release
if %ERRORLEVEL% NEQ 0 (
    echo ERROR: Build failed!
    pause
    exit /b 1
)

echo.
echo ================================================
echo BUILD SUCCESSFUL!
echo ================================================
echo.
echo APK Location:
echo build\app\outputs\flutter-apk\app-release.apk
echo.
echo NEXT STEPS:
echo  1. Uninstall old app from device completely
echo  2. Install new APK: build\app\outputs\flutter-apk\app-release.apk
echo  3. Login and test persistence
echo  4. Check logs for: "Dual-layer auth persistence complete"
echo.
pause
