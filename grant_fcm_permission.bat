@echo off
REM Grant FCM permissions to Cloud Functions service account
REM Project: flutterpay-b3e07

echo ============================================
echo FCM Permission Grant Script
echo ============================================
echo.
echo Project: flutterpay-b3e07
echo Service Account: flutterpay-b3e07@appspot.gserviceaccount.com
echo Role: Firebase Cloud Messaging API Admin
echo.

echo Checking if gcloud is installed...
where gcloud >nul 2>nul
if %ERRORLEVEL% NEQ 0 (
    echo ERROR: gcloud CLI not found!
    echo Please install Google Cloud SDK from:
    echo https://cloud.google.com/sdk/docs/install
    echo.
    echo Or use the Google Cloud Console instead:
    echo https://console.cloud.google.com/iam-admin/iam?project=flutterpay-b3e07
    pause
    exit /b 1
)

echo.
echo Granting Firebase Cloud Messaging API Admin role...
echo.

gcloud projects add-iam-policy-binding flutterpay-b3e07 ^
  --member="serviceAccount:flutterpay-b3e07@appspot.gserviceaccount.com" ^
  --role="roles/firebasemessaging.admin"

if %ERRORLEVEL% EQU 0 (
    echo.
    echo ============================================
    echo SUCCESS!
    echo ============================================
    echo.
    echo FCM permission granted successfully!
    echo.
    echo Next steps:
    echo 1. Wait 1-2 minutes for changes to propagate
    echo 2. Test FCM notification from your app
    echo 3. Check Cloud Functions logs
    echo.
    echo To verify the permission was added:
    echo gcloud projects get-iam-policy flutterpay-b3e07 --flatten="bindings[].members" --filter="bindings.members:flutterpay-b3e07@appspot.gserviceaccount.com"
) else (
    echo.
    echo ============================================
    echo FAILED!
    echo ============================================
    echo.
    echo Permission grant failed. Possible reasons:
    echo 1. Not logged into gcloud (run: gcloud auth login)
    echo 2. No permission to modify IAM (need Owner or IAM Admin role)
    echo 3. Wrong project selected (run: gcloud config set project flutterpay-b3e07)
    echo.
    echo Please use Google Cloud Console instead:
    echo https://console.cloud.google.com/iam-admin/iam?project=flutterpay-b3e07
)

echo.
pause
