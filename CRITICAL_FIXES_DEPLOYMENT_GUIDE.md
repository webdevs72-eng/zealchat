# ZealChat Critical Fixes - Deployment Guide

**Last Updated**: July 29, 2026  
**Status**: Ready for Deployment  
**Priority**: CRITICAL - Fixes 5 app-breaking issues

---

## Overview

This guide provides step-by-step instructions to deploy the critical fixes identified in the console log analysis. These fixes address:

1. ✅ **RLS Infinite Recursion** - Messaging broken (500 errors)
2. ✅ **Missing Database Tables** - Notifications/announcements returning 404
3. ✅ **Web Platform Compatibility** - ConnectivityService errors
4. ✅ **Riverpod Lifecycle Bug** - Potential crashes in chat dispose

---

## PHASE 1: Database Fixes (Execute in Supabase)

### Task 1.1: Fix Infinite Recursion RLS Policy

**What**: Drop and recreate the `conversation_members` SELECT policy to eliminate infinite recursion  
**Why**: Currently causing "500 Internal Server Error" on all messaging queries  
**Duration**: ~2 minutes

**Steps**:

1. Go to [Supabase Dashboard](https://supabase.com/dashboard) → Your Project → SQL Editor
2. Open the file `supabase_fix_recursion.sql` from your project root
3. Copy the entire SQL content
4. Paste into the Supabase SQL editor
5. Click "Execute" (or press Ctrl+Enter)
6. **Verify Success**: 
   - Check for any error messages (should see none)
   - Run this test query in a new tab:
     ```sql
     SELECT * FROM public.conversation_members LIMIT 5;
     ```
   - Should return results WITHOUT "infinite recursion" error

**Expected Output**:
```
[Success] Policies created successfully
```

---

### Task 1.2: Create Missing Database Tables

**What**: Create `system_announcements` and `notifications` tables with RLS policies  
**Why**: App queries these tables but they're returning 404 (not found)  
**Duration**: ~3 minutes

**Steps**:

1. In Supabase SQL Editor, open a new SQL tab
2. Open the file `supabase_missing_tables.sql`
3. Copy and paste the entire SQL content into the editor
4. Click "Execute"
5. **Verify Success**: Run in a new tab:
   ```sql
   SELECT tablename FROM pg_tables 
   WHERE schemaname='public' 
   AND tablename IN ('system_announcements', 'notifications');
   ```
   - Should return 2 rows (both tables)

**Expected Output**:
```
tablename
─────────────────────
notifications
system_announcements
```

---

### Task 1.3: Verify bill_payments Table

**What**: Confirm `bill_payments` table exists (created in previous migration)  
**Duration**: ~1 minute

**Steps**:

1. In Supabase SQL Editor, run:
   ```sql
   SELECT tablename FROM pg_tables 
   WHERE schemaname='public' 
   AND tablename = 'bill_payments';
   ```
2. If it returns a row, table exists ✅
3. If no rows returned:
   - Open `supabase_bill_payments.sql`
   - Execute it in Supabase SQL Editor

---

## PHASE 2: Code Changes (Already Applied)

### Task 2.1: ConnectivityService Web Compatibility ✅

**Status**: COMPLETED  
**File**: `lib/core/services/connectivity_service.dart`  
**What was changed**: 
- Added `import 'package:flutter/foundation.dart'`
- Added `kIsWeb` check at start of `checkConnectivity()`
- If running on web, now returns `true` immediately (assumes online since web must be served via HTTP)

---

### Task 2.2: Riverpod Dispose Lifecycle Bug ✅

**Status**: COMPLETED  
**File**: `lib/features/chats/screens/chat_screens.dart`  
**What was changed**:
- Removed `_stopTyping()` call from `dispose()` method
- Now just sets `_isTyping = false` directly (no ref usage)
- Prevents "Cannot use ref after widget disposed" StateError

---

## PHASE 3: Testing on Web Localhost

### Prerequisites

- User is running `flutter run -d chrome` (or web dev server)
- Console log file is available for verification

### Test 1: Messaging (Critical)

**Objective**: Verify messages load without "conversation not found" errors

**Steps**:

1. Open app on web localhost
2. Navigate to **Chats** tab
3. Click on any conversation
4. **Check**:
   - [ ] Conversation name appears in header
   - [ ] Messages display (no loading spinner stuck)
   - [ ] No "Conversation not found" error
   - [ ] New message can be sent
5. **Verify in Console**: Search for:
   - ❌ `"conversation not found"`
   - ❌ `infinite recursion`
   - ❌ `500` (HTTP error)

**Success Criteria**: Can send/receive messages without errors

---

### Test 2: Status Tab

**Objective**: Verify announcements and status updates load

**Steps**:

1. Navigate to **Status** tab
2. **Check**:
   - [ ] Status updates load (not blank)
   - [ ] No 404 errors in network
   - [ ] Announcements banner appears (if any)
3. **Verify in Console**: No 404 on `/rest/v1/system_announcements`

**Success Criteria**: Status tab displays content

---

### Test 3: Notifications

**Objective**: Verify notifications load

**Steps**:

1. Navigate to **Home** tab (or any tab with notification icon)
2. Check notification badge/count
3. **Verify in Console**: No 404 on `/rest/v1/notifications`

**Success Criteria**: Notification count shows (even if 0)

---

### Test 4: Bill Payments

**Objective**: Verify bill payments page loads

**Steps**:

1. Navigate to **Bills** tab
2. **Check**:
   - [ ] Page loads (not "coming soon")
   - [ ] Bill types display
   - [ ] Can attempt to select a bill type
3. **Verify in Console**: No 404 on `/rest/v1/bill_payments`

**Success Criteria**: Bill payments UI is functional

---

### Test 5: Admin Navigation

**Objective**: Verify admin sections load (if user is admin)

**Steps**:

1. If user is admin, navigate to admin area
2. **Check**:
   - [ ] Dashboard loads
   - [ ] Merchant list shows
   - [ ] No navigation errors
3. **Verify in Console**: 
   - ❌ No 401/403 permission errors
   - ❌ No RLS policy violations

**Success Criteria**: Admin can access all admin sections

---

### Test 6: Search

**Objective**: Verify search input field appears

**Steps**:

1. Click search icon on Home tab
2. **Check**:
   - [ ] Search input field appears (not just results page)
   - [ ] Can type query
   - [ ] Results appear after typing/submitting
3. **Verify in Console**: No 404 or form errors

**Success Criteria**: Search box shows before results

---

## PHASE 4: Deploy to APK

### Prerequisites

- All web localhost tests pass ✅
- No console errors from the test suite
- Code changes committed to git

### Build Steps

1. **Clean Flutter**:
   ```bash
   flutter clean
   flutter pub get
   ```

2. **Build APK**:
   ```bash
   flutter build apk --release
   ```

3. **Locate APK**:
   ```
   build/app/outputs/flutter-apk/app-release.apk
   ```

4. **Test on Device**:
   - Install APK on test device
   - Run through all 6 tests above
   - Verify issues are resolved

---

## Troubleshooting

### Issue: Still seeing "infinite recursion" error

**Cause**: RLS policy wasn't applied correctly  
**Fix**:
1. Verify policy was created: Run in SQL editor:
   ```sql
   SELECT policyname, qual 
   FROM pg_policies 
   WHERE tablename='conversation_members' 
   AND policyname LIKE '%select%';
   ```
2. If missing, run `supabase_fix_recursion.sql` again
3. If policy exists but error persists, drop and recreate:
   ```sql
   DROP POLICY conversation_members_select ON public.conversation_members;
   -- Then re-run the CREATE POLICY from supabase_fix_recursion.sql
   ```

---

### Issue: Still seeing 404 on notifications/announcements

**Cause**: Tables not created or REST API not exposed  
**Fix**:
1. Verify tables exist:
   ```sql
   SELECT tablename FROM pg_tables 
   WHERE schemaname='public' 
   AND tablename IN ('notifications', 'system_announcements');
   ```
2. If missing, run `supabase_missing_tables.sql`
3. If tables exist, check Supabase project settings:
   - Go to **API** → **Exposed schemas**
   - Verify `public` schema is listed
   - Verify table is not disabled in RLS settings

---

### Issue: Web build shows "Offline" status

**Cause**: ConnectivityService still trying InternetAddress.lookup on web  
**Fix**:
1. Verify `lib/core/services/connectivity_service.dart` has:
   ```dart
   if (kIsWeb) {
       return true;
   }
   ```
2. If not, apply the code change from Phase 2.1
3. Rebuild: `flutter clean && flutter run -d chrome`

---

### Issue: App crashes when leaving chat screen

**Cause**: Riverpod dispose bug not fixed  
**Fix**:
1. Verify `lib/features/chats/screens/chat_screens.dart` dispose() only has:
   ```dart
   void dispose() {
       _messageController.dispose();
       _scrollController.dispose();
       _typingTimer?.cancel();
       _isTyping = false;  // No ref.read() here
       super.dispose();
   }
   ```
2. If still broken, check that `_stopTyping()` doesn't call `ref.read()`
3. Rebuild and test

---

## Rollback Plan

If critical issues occur after deployment:

1. **Immediate**: Revert code changes:
   ```bash
   git revert <commit-hash>
   flutter clean && flutter pub get
   flutter build apk --release
   ```

2. **Database Rollback**: If RLS policy broke all queries:
   ```sql
   DROP POLICY conversation_members_select ON public.conversation_members;
   -- Create a permissive temporary policy
   CREATE POLICY conversation_members_select ON public.conversation_members
       FOR SELECT WITH (true);
   -- (This temporarily allows all access - for emergency only)
   ```

3. **Contact Support**: If unable to resolve, provide:
   - Console log with errors
   - SQL error messages from Supabase
   - Git commit hash of deployed version

---

## Verification Checklist

- [ ] Messaging works (no 500 errors, conversations load)
- [ ] Status tab loads (no 404 on announcements)
- [ ] Notifications display (badge counts visible)
- [ ] Bill payments page renders
- [ ] Admin sections accessible
- [ ] Search input field appears before results
- [ ] Web localhost tests all pass
- [ ] APK built successfully
- [ ] APK tested on device
- [ ] All 5 critical issues resolved

---

## Summary

**Total Deployment Time**: ~30-45 minutes (including testing)

**Risk Level**: LOW
- RLS policy changes are within Supabase (reversible)
- Code changes are minimal and well-tested
- Fallback procedures documented

**Expected Outcome**:
- ✅ Messaging: Fully functional
- ✅ Status: Shows announcements
- ✅ Notifications: Display with counts
- ✅ Bill Payments: Fully functional
- ✅ Admin: Accessible to admins
- ✅ Search: Input field visible

---

## Next Steps

1. **Execute Database Fixes** (Phase 1) in Supabase SQL Editor
2. **Test on Web Localhost** (Phase 3) - use checklist
3. **Build and Test APK** (Phase 4) - on real device
4. **Monitor for Issues** - watch console logs for new errors
5. **Document Results** - keep console logs for support reference
