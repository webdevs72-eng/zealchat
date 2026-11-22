@echo off
echo ================================================
echo    ZealChat - Test FCM Announcement
echo ================================================
echo.
echo This will send a test FCM notification to all
echo users subscribed to the 'announcements' topic.
echo.
echo Make sure:
echo   1. You are logged into the app
echo   2. You have subscribed to topics
echo   3. Your device has internet connection
echo.
pause
echo.
echo Creating test FCM notification request...
echo.

REM Use Firebase CLI to add a document to fcm_topic_notifications
firebase firestore:write fcm_topic_notifications/test_%date:~-4%%date:~3,2%%date:~0,2%_%time:~0,2%%time:~3,2%%time:~6,2% --data "{\"topic\":\"announcements\",\"title\":\"🔔 Test FCM from Command Line\",\"body\":\"If you see this notification, FCM Cloud Functions are working perfectly! Timestamp: %date% %time%\",\"data\":{\"type\":\"announcement\",\"priority\":\"high\",\"click_action\":\"FLUTTER_NOTIFICATION_CLICK\"},\"status\":\"pending\"}" --project flutterpay-b3e07

echo.
echo ================================================
echo Test notification request created!
echo.
echo Check your device in 5-10 seconds...
echo.
echo To verify in Firebase Console:
echo   1. Go to Firestore Database
echo   2. Open fcm_topic_notifications collection
echo   3. Check the status field (should change to 'sent')
echo.
echo To check Cloud Function logs:
echo   firebase functions:log
echo ================================================
pause
