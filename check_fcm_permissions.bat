@echo off
REM Check FCM permissions for Cloud Functions service account
REM Project: flutterpay-b3e07

echo ============================================
echo FCM Permission Checker
echo ============================================
echo.
echo Project: flutterpay-b3e07
echo Service Account: flutterpay-b3e07@appspot.gserviceaccount.com
echo.

echo Checking if gcloud is installed...
where gcloud >nul 2>nul
if %ERRORLEVEL% NEQ 0 (
    echo ERROR: gcloud CLI not found!
    echo.
    echo Option 1: Install Google Cloud SDK
    echo   https://cloud.google.com/sdk/docs/install
    echo.
    echo Option 2: Check manually in console
    echo   https://console.cloud.google.com/iam-admin/iam?project=flutterpay-b3e07
    pause
    exit /b 1
)

echo Checking current IAM roles for service account...
echo.

gcloud projects get-iam-policy flutterpay-b3e07 ^
  --flatten="bindings[].members" ^
  --filter="bindings.members:flutterpay-b3e07@appspot.gserviceaccount.com" ^
  --format="table(bindings.role)"

echo.
echo ============================================
echo Looking for: roles/firebasemessaging.admin
echo ============================================
echo.

gcloud projects get-iam-policy flutterpay-b3e07 ^
  --flatten="bindings[].members" ^
  --filter="bindings.members:flutterpay-b3e07@appspot.gserviceaccount.com AND bindings.role:roles/firebasemessaging.admin" ^
  --format="value(bindings.role)" > nul 2>&1

if %ERRORLEVEL% EQU 0 (
    echo ✅ FOUND: Firebase Cloud Messaging API Admin role
    echo.
    echo The service account HAS the required FCM permission!
    echo FCM should be working correctly.
    echo.
    echo If you're still seeing errors:
    echo 1. Wait a few minutes for IAM changes to propagate
    echo 2. Redeploy functions: firebase deploy --only functions
    echo 3. Check Cloud Functions logs for other errors
) else (
    echo ❌ NOT FOUND: Firebase Cloud Messaging API Admin role
    echo.
    echo The service account DOES NOT have FCM permission!
    echo This is why FCM notifications are failing.
    echo.
    echo To fix this, run: grant_fcm_permission.bat
    echo Or manually add the role in Google Cloud Console:
    echo   https://console.cloud.google.com/iam-admin/iam?project=flutterpay-b3e07
)

echo.
echo ============================================
echo Additional Checks
echo ============================================
echo.

echo Checking Firebase Admin SDK version in Cloud Functions...
if exist "functions\package.json" (
    findstr /C:"firebase-admin" functions\package.json
) else (
    echo functions\package.json not found
)

echo.
echo Checking Cloud Functions deployment...
firebase functions:list 2>nul | findstr /C:"sendFCM"

echo.
pause
