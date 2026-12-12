# Firebase Secret Manager Setup Guide

This guide explains how to configure all API credentials using Firebase Secret Manager.

## Prerequisites

- Firebase CLI installed: `npm install -g firebase-tools`
- Logged in to Firebase: `firebase login`
- Project selected: `firebase use <project-id>`

## Why Secret Manager?

✅ **Secure**: Secrets never stored in source code or `.env` files
✅ **Environment-specific**: Separate sandbox and live credentials
✅ **Access Control**: Only Cloud Functions can access secrets
✅ **Audit Trail**: Track when secrets are created/accessed

## Setup Instructions

### 1. VTU.ng Credentials

#### Sandbox Environment
```bash
firebase functions:secrets:set VTUNG_SANDBOX_USERNAME
# Enter: your_vtung_sandbox_username

firebase functions:secrets:set VTUNG_SANDBOX_PASSWORD
# Enter: your_vtung_sandbox_password
```

#### Live Environment
```bash
firebase functions:secrets:set VTUNG_LIVE_USERNAME
# Enter: your_vtung_live_username

firebase functions:secrets:set VTUNG_LIVE_PASSWORD
# Enter: your_vtung_live_password
```

### 2. Payscribe Credentials

#### Sandbox Environment
```bash
firebase functions:secrets:set PAYSCRIBE_SANDBOX_API_KEY
# Enter: your_payscribe_sandbox_api_key

firebase functions:secrets:set PAYSCRIBE_SANDBOX_SECRET_KEY
# Enter: your_payscribe_sandbox_secret_key

firebase functions:secrets:set PAYSCRIBE_SANDBOX_PUBLIC_KEY
# Enter: your_payscribe_sandbox_public_key
```

#### Live Environment
```bash
firebase functions:secrets:set PAYSCRIBE_LIVE_API_KEY
# Enter: your_payscribe_live_api_key

firebase functions:secrets:set PAYSCRIBE_LIVE_SECRET_KEY
# Enter: your_payscribe_live_secret_key

firebase functions:secrets:set PAYSCRIBE_LIVE_PUBLIC_KEY
# Enter: your_payscribe_live_public_key
```

## Verify Secrets

List all configured secrets:
```bash
firebase functions:secrets:list
```

View a specific secret value:
```bash
firebase functions:secrets:access VTUNG_SANDBOX_USERNAME
```

## Update Secrets

To update an existing secret:
```bash
firebase functions:secrets:set SECRET_NAME
# Enter new value
```

## Delete Secrets

⚠️ **Warning**: Only delete if you're sure no functions are using the secret

```bash
firebase functions:secrets:destroy SECRET_NAME
```

## Deployment

After setting secrets, deploy functions that use them:

```bash
# Deploy all functions
firebase deploy --only functions

# Deploy specific function
firebase deploy --only functions:vtungBillFunction
```

## Troubleshooting

### Error: "Secret not found"

**Solution**: Set the secret using `firebase functions:secrets:set SECRET_NAME`

### Error: "Permission denied"

**Solution**: Ensure you have proper IAM roles:
- Secret Manager Admin
- Cloud Functions Admin

### Error: "Quota exceeded"

**Solution**: Firebase Free tier allows limited secrets. Upgrade to Blaze plan.

## Best Practices

✅ **DO**:
- Use separate sandbox and live credentials
- Rotate secrets periodically
- Test in sandbox before using live credentials
- Document which secrets each function requires

❌ **DON'T**:
- Commit secrets to source control
- Share secrets via email or Slack
- Use live credentials in development
- Reuse passwords across environments

## Checklist

Before deploying to production:

- [ ] All VTU.ng secrets configured (sandbox & live)
- [ ] All Payscribe secrets configured (sandbox & live)
- [ ] Secrets verified with `firebase functions:secrets:list`
- [ ] Test functions deployed and working in sandbox
- [ ] Live credentials validated (but not used yet)
- [ ] Admin panel ready to switch sandbox → live

## Support

If you encounter issues:
1. Check Firebase Console → Functions → Environment Variables & Secrets
2. Review Cloud Function logs: `firebase functions:log`
3. Verify IAM permissions in Google Cloud Console
