# Tier 1 Virtual Account Migration Guide

## Problem
Users who completed Tier 1 upgrade **before** the virtual account creation feature was added do not have virtual accounts, even though they are Tier 1.

## Solutions Implemented

### 1. Automatic Migration on Re-upgrade Attempt ✅

**File:** `functions/src/customer/upgradePayscribeToTier1.ts`

**How it works:**
- If a Tier 1 user tries to "upgrade" again (e.g., through the UI)
- The function detects they're already Tier 1
- Checks if they have a virtual account
- If NO virtual account exists:
  - Calls `createVirtualAccount()` automatically
  - Updates Firestore with account details
  - Returns the new account information

**User Experience:**
- Existing Tier 1 users can click "Complete Tier 1 Upgrade" button again
- System will create their missing virtual account
- They'll see success screen with their new account details

### 2. Manual Bulk Migration Function ✅

**File:** `functions/src/customer/migrateExistingTier1Users.ts`

**Function:** `migrateExistingTier1Users`

**What it does:**
1. Finds ALL Tier 1 users in Firestore
2. Checks each user:
   - ✅ Already has virtual account? → Skip
   - ❌ No virtual account in Firestore? → Check Payscribe
   - 🔍 Exists in Payscribe but not Firestore? → Update Firestore
   - 🏦 Doesn't exist anywhere? → Create new account
3. Returns detailed migration report

**How to run:**

#### Option A: Via Firebase Console
1. Go to Firebase Console → Functions
2. Find `migrateExistingTier1Users`
3. Click "Test function"
4. Run with empty data: `{}`
5. View results in logs

#### Option B: Via Firebase CLI
```bash
# From project root
firebase functions:call migrateExistingTier1Users

# Or with Cloud Functions API
curl -X POST \
  https://us-central1-flutterpay-b3e07.cloudfunctions.net/migrateExistingTier1Users \
  -H "Authorization: Bearer $(gcloud auth print-identity-token)" \
  -H "Content-Type: application/json" \
  -d '{}'
```

#### Option C: Via Flutter App (Admin Only)
```dart
// Call from admin dashboard
final result = await FirebaseFunctions.instance
    .httpsCallable('migrateExistingTier1Users')
    .call();

print('Migration complete: ${result.data}');
```

**Response Format:**
```json
{
  "total_tier1_users": 5,
  "users_with_accounts": 2,
  "users_without_accounts": 3,
  "accounts_created": 3,
  "errors": []
}
```

**Important Notes:**
- ⚠️ **Admin only** - Must be called by a user in the `admins` collection
- ⏱️ **Timeout**: 9 minutes (handles ~500 users)
- 🔒 **Safe to run multiple times** - Won't duplicate accounts
- 📊 **Detailed logging** - Check Cloud Functions logs for progress

---

## Deployment

### Deploy Updated Functions
```bash
cd functions
npm run build
npm run deploy
```

### Functions Updated
1. ✅ `upgradePayscribeToTier1` - Auto-migration on re-upgrade
2. ✅ `createVirtualAccount` - New helper in payscribeClient
3. ✅ `migrateExistingTier1Users` - Bulk migration function

---

## Testing

### Test Scenario 1: Existing Tier 1 User Without Account
1. User opens app, goes to wallet
2. Sees upgrade prompt card (because no virtual account)
3. Clicks "Complete Tier 1 Upgrade"
4. System detects they're already Tier 1
5. Creates virtual account automatically
6. Shows success screen
7. Wallet screen now displays virtual account card

### Test Scenario 2: New Tier 1 Upgrade
1. Tier 0 user completes KYC
2. System upgrades to Tier 1
3. Creates virtual account in same flow
4. User sees virtual account immediately

### Test Scenario 3: Bulk Migration
1. Admin runs `migrateExistingTier1Users`
2. All existing Tier 1 users get accounts
3. Check migration report for success/errors
4. Users see virtual accounts on next app open

---

## Monitoring

### Check Migration Logs
```bash
# View migration function logs
firebase functions:log --only migrateExistingTier1Users -n 100

# View upgrade function logs
firebase functions:log --only upgradePayscribeToTier1 -n 50
```

### Look for These Log Messages
- ✅ `🏦 Creating virtual account for user...`
- ✅ `✅ Virtual Account Created: 5300000XXX`
- ✅ `📝 Found existing account in Payscribe`
- ❌ `❌ Failed to create virtual account`
- ⚠️ `⚠️ User has no customer_id`

---

## Database Structure

### Before Migration
```javascript
users/{userId}: {
  payscribe_tier: "tier1",
  payscribe_customer_id: "cus_xxx",
  // ❌ NO virtual account fields
}
```

### After Migration
```javascript
users/{userId}: {
  payscribe_tier: "tier1",
  payscribe_customer_id: "cus_xxx",
  payscribe_virtual_account: "5300000217",          // ✅ Added
  payscribe_virtual_account_bank: "9PSB",           // ✅ Added
  payscribe_virtual_account_name: "John Doe",       // ✅ Added
  updated_at: Timestamp
}
```

---

## Troubleshooting

### Issue: Migration function times out
**Solution:** Function has 9-minute timeout. If you have >500 users, run in batches:
```typescript
// Modify to process in batches
.limit(100) // Add to Firestore query
```

### Issue: "No payscribe_customer_id" errors
**Cause:** User has `payscribe_tier: "tier1"` but no `payscribe_customer_id`
**Solution:** These users need to be re-onboarded or manually fixed

### Issue: Payscribe API rate limiting
**Solution:** Function has 500ms delay between requests. If still rate-limited, increase delay:
```typescript
await new Promise(resolve => setTimeout(resolve, 1000)); // Increase to 1 second
```

### Issue: Virtual account exists in Payscribe but not showing in app
**Cause:** Firestore not updated
**Solution:** Run migration function - it will sync existing accounts from Payscribe

---

## Rollback Plan

If issues occur:

1. **Stop creating new accounts:**
   - Comment out `createVirtualAccount()` call
   - Redeploy functions

2. **Revert to previous version:**
   ```bash
   git revert HEAD
   cd functions
   npm run deploy
   ```

3. **Manual cleanup:**
   - Check Payscribe dashboard
   - Deactivate problematic accounts
   - Update Firestore manually

---

## Success Criteria

✅ All Tier 1 users have virtual accounts
✅ New Tier 1 upgrades create accounts automatically
✅ Existing Tier 1 users can get accounts via re-upgrade
✅ No duplicate accounts created
✅ Firestore and Payscribe are in sync
✅ Wallet screen displays virtual accounts correctly
✅ Admin receives tier upgrade notifications

---

## Next Steps After Migration

1. **Monitor for 24 hours**
   - Check logs for errors
   - Verify no duplicate accounts

2. **User Communication**
   - Notify existing Tier 1 users about virtual accounts
   - Guide them to click "Complete Tier 1 Upgrade" if needed

3. **Analytics**
   - Track virtual account usage
   - Monitor deposit success rates

4. **Documentation**
   - Update user documentation
   - Add virtual account guide to help center

---

## Contact

If issues arise during migration:
- Check Firebase Console → Functions → Logs
- Review Payscribe dashboard
- Contact Payscribe support if API issues persist

**Status:** ✅ Ready for deployment and migration
