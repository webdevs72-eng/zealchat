@echo off
echo ====================================
echo ZealChat - Deploy FCM Cloud Functions
echo ====================================
echo.

echo Step 1: Building TypeScript functions...
cd functions
call npm run build
if %errorlevel% neq 0 (
    echo ERROR: TypeScript build failed!
    pause
    exit /b %errorlevel%
)

echo.
echo Step 2: Deploying to Firebase...
call firebase deploy --only functions:sendChatMessageNotification,functions:cleanupOldChatNotifications
if %errorlevel% neq 0 (
    echo ERROR: Firebase deployment failed!
    pause
    exit /b %errorlevel%
)

echo.
echo ====================================
echo ✅ Deployment Complete!
echo ====================================
echo.
echo Chat FCM notifications are now active.
echo.
echo Test Steps:
echo 1. Install app on two physical devices
echo 2. Login as different users on each device
echo 3. Send a message from Device A to Device B
echo 4. Device B should receive a push notification
echo.
echo View logs:
echo   firebase functions:log
echo.
pause
