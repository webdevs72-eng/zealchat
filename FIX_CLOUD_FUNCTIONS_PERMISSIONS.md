# Fix Cloud Functions Permissions - Step-by-Step Guide

## Issue
Cloud Functions deployment failed with error:
```
PERMISSION_DENIED: Unable to retrieve the repository metadata
Ensure that the Cloud Functions service account has 'artifactregistry.repositories.list' 
and 'artifactregistry.repositories.get' permissions.
```

## Solution: Grant Permissions via Google Cloud Console

### Step 1: Open Google Cloud Console
1. Go to: https://console.cloud.google.com/
2. Select your project: **flutterpay-b3e07**

### Step 2: Navigate to IAM & Admin
1. Click the hamburger menu (☰) in the top left
2. Go to **IAM & Admin** → **IAM**
3. URL: https://console.cloud.google.com/iam-admin/iam?project=flutterpay-b3e07

### Step 3: Find the Cloud Functions Service Account
1. Look for the service account that looks like:
   ```
   flutterpay-b3e07@appspot.gserviceaccount.com
   ```
   (It might be listed as "App Engine default service account")

2. If you don't see it, click **+ GRANT ACCESS** at the top

### Step 4: Grant the Required Role
1. Click the **pencil icon (✏️)** next to the service account to edit
2. Click **+ ADD ANOTHER ROLE**
3. Search for and select: **Artifact Registry Reader**
   - Role name: `roles/artifactregistry.reader`
4. Click **SAVE**

### Alternative Step 4: If you clicked "+ GRANT ACCESS"
1. In "New principals", enter:
   ```
   flutterpay-b3e07@appspot.gserviceaccount.com
   ```
2. In "Select a role", search for and select: **Artifact Registry Reader**
3. Click **SAVE**

## Verify the Fix

After granting permissions, wait 1-2 minutes for the changes to propagate, then run:

```bash
firebase deploy --only functions
```

## Additional Permissions (If Still Failing)

If the deployment still fails, you may also need to grant these roles to the same service account:

1. **Cloud Build Service Account** role
   - `roles/cloudbuild.builds.builder`

2. **Service Account User** role
   - `roles/iam.serviceAccountUser`

## Alternative: Use Firebase Console

You can also enable billing in the Firebase Console:
1. Go to: https://console.firebase.google.com/project/flutterpay-b3e07/settings/general
2. Upgrade to **Blaze Plan** (pay-as-you-go) if not already on it
3. Cloud Functions require the Blaze plan to deploy

## What These Permissions Do

- **Artifact Registry Reader**: Allows Cloud Functions to read Docker images and build artifacts from Google's Artifact Registry
- This is required for 1st Gen Cloud Functions deployment

## Need More Help?

If you're still having issues, you can:
1. Check the full error in `firebase-debug.log`
2. Ensure your Firebase project is on the Blaze (pay-as-you-go) plan
3. Make sure all required APIs are enabled (they should auto-enable during deployment)

## Once Permissions Are Fixed

Run the deployment command again:
```bash
firebase deploy --only functions
```

You should see:
```
✔  Deploy complete!
```

Then test the functions by:
1. Send a chat message in your app
2. Check Firebase Console → Functions → Logs to see the FCM notification being sent
3. Verify the notification appears on the recipient's device
