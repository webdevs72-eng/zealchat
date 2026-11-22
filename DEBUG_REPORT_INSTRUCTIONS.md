# 🔍 Auth Debug Report - Instructions for User

## What This Is

We've added a special debug panel to the login screen that will capture **exactly** what's happening with the authentication system on your Google Pixel device.

## How to Generate and Send Debug Report

### Step 1: Update the App
1. Your developer will send you a new APK or tell you to install the latest build
2. Install and open the app

### Step 2: Navigate to Login Screen
1. If you're logged out, you're already at the login screen ✅
2. If you're logged in, **sign out first**:
   - Go to Profile
   - Scroll down and tap "Sign Out"

### Step 3: Find the Debug Panel
1. On the login screen, scroll down
2. You'll see an orange card labeled **"Auth Debug Report"**
3. Tap on it to expand and view full diagnostics

### Step 4: Copy the Report

**OPTION A: One-Tap Copy (Recommended)**
1. Tap the **"Copy Debug Report"** button
2. You'll see: "✅ Debug log copied to clipboard!"
3. Go to your messaging app (WhatsApp, SMS, etc.)
4. Long-press and select **Paste**
5. Send to developer

**OPTION B: Manual Selection**
1. Tap to expand the debug panel
2. Long-press on the text
3. Select **"Select All"**
4. Tap **"Copy"**
5. Paste into message and send to developer

### Step 5: When to Send Report

**Send the report in these scenarios:**

**Scenario 1: After You Get Logged Out (MOST IMPORTANT)**
1. Login to the app
2. Close the app completely (swipe away from recent apps)
3. Wait 2-3 minutes
4. Reopen the app
5. If you're logged out, **immediately** go to login screen
6. Copy and send the debug report

**Scenario 2: While Still Logged In (For Comparison)**
1. When you're successfully logged in
2. Go to login screen (you may need to sign out first)
3. Copy and send the report
4. This helps us see what "normal" looks like on your device

## What the Report Contains

The debug report includes:
- 📱 Your device information (model, Android version)
- 🔐 Firebase Auth status
- 💾 Local storage state
- 📊 Diagnostic summary with identified issues

**Privacy Note:** The report does NOT contain:
- ❌ Your password or passcode
- ❌ Personal messages or data
- ❌ Contact information
- ✅ Only technical authentication diagnostics

## Example of What You'll See

```
═══════════════════════════════════════════════
🔍 AUTH PERSISTENCE DEBUG REPORT
═══════════════════════════════════════════════
Generated: 2024-10-02T00:30:00.000Z

📱 DEVICE INFORMATION:
─────────────────────────────────────────────
Platform: Android
Manufacturer: Google
Model: Pixel 7
...
```

## Tips

- **Don't modify the text** - send exactly what's copied
- **Send the full report** - don't shorten or summarize
- **Include context** - mention when you copied it (e.g., "after getting logged out")
- **Send quickly** - the report shows current state, which may change

## Questions?

Contact your developer if you:
- Can't find the debug panel
- Get an error when copying
- Need help understanding what to do

## After Sending

Once the developer receives your report, they can:
1. Identify exactly why auth is failing on your device
2. Create a targeted fix for your specific situation
3. Remove this debug panel in the next update

Thank you for helping us debug this issue! 🙏
