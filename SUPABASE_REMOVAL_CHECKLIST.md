# Supabase Removal Checklist

## Overview
This checklist guides the removal of all Supabase-related code, configurations, and dependencies from the ZealChat platform. This should be done after all Firebase services are tested and working properly.

## Phase 1: Code Cleanup

### 1.1 Configuration Files
- [ ] Delete `lib/core/config/supabase_config.dart`
  - This file initialized Supabase with URL and API keys
  - Replace all references with Firebase config

### 1.2 Deprecated Service Files
Remove old Supabase service files:
- [ ] `lib/features/authentication/services/auth_service.dart` (OLD - keep Firebase version)
  - **Status:** Already replaced with Firebase version
  - **Action:** Delete old supabase-based implementation if still exists

- [ ] `lib/features/profile/services/profile_service.dart` (OLD - keep Firebase version)
  - **Status:** Already replaced with Firebase version
  - **Action:** Delete old supabase-based implementation if still exists

- [ ] `lib/features/merchants/services/merchant_service.dart` (OLD - keep Firebase version)
  - **Status:** Already replaced with Firebase version
  - **Action:** Delete old supabase-based implementation if still exists

### 1.3 Deprecated Provider Files
Remove old Supabase provider definitions:
- [ ] `lib/features/authentication/providers/auth_providers.dart` (OLD references)
  - **Action:** Remove `supabaseClientProvider` definition
  - **Keep:** Firebase providers

- [ ] `lib/features/profile/providers/profile_providers.dart` (OLD references)
  - **Action:** Remove `supabaseClientProvider` references
  - **Keep:** Firebase providers

- [ ] `lib/features/merchants/providers/merchant_providers.dart` (OLD references)
  - **Action:** Remove `supabaseClientProvider` references
  - **Keep:** Firebase providers

### 1.4 Repository Files
Check and update repositories to remove Supabase references:
- [ ] `lib/features/authentication/repositories/auth_repository.dart`
  - **Status:** Already migrated to Firebase
  - **Action:** Verify no Supabase imports remain

- [ ] `lib/features/profile/repositories/profile_repository.dart`
  - **Action:** Remove any Supabase client initialization

- [ ] `lib/features/merchants/repositories/merchant_repository.dart`
  - **Action:** Remove any Supabase client initialization

## Phase 2: Import Cleanup

### 2.1 Remove Supabase Imports
Search for and remove all Supabase imports:
- [ ] `import 'package:supabase_flutter/supabase_flutter.dart';`
- [ ] `import 'package:supabase_core/supabase_core.dart';`
- [ ] Any other supabase-related imports

**Search Command:**
```bash
grep -r "import.*supabase" lib/
```

### 2.2 Remove Supabase Usage Patterns

Search for and replace common Supabase patterns:
- [ ] `Supabase.instance.client` → `FirebaseFirestore.instance`
- [ ] `_client.from('table')` → `_firestore.collection('collection')`
- [ ] `_client.auth` → `FirebaseAuth.instance`
- [ ] `_client.storage` → `FirebaseStorage.instance`

**Search Commands:**
```bash
grep -r "Supabase.instance" lib/
grep -r "_client\.from" lib/
grep -r "_client\.auth" lib/
grep -r "_client\.storage" lib/
```

## Phase 3: Dependencies

### 3.1 Remove from pubspec.yaml
- [ ] Remove `supabase_flutter` dependency
  - **Current entry:** `supabase_flutter: ^2.8.3`
  - **Action:** Delete this line from pubspec.yaml

### 3.2 Verify Dependencies
- [ ] Run `flutter pub get` to update dependencies
- [ ] Check for any Supabase transitive dependencies
  - **Command:** `flutter pub deps | grep -i supabase`
  - If found, investigate and remove source packages

### 3.3 Update Lock Files
- [ ] Delete `pubspec.lock`
- [ ] Run `flutter pub get` to regenerate with only Firebase dependencies

## Phase 4: Database and Storage

### 4.1 Storage Configuration
If using Supabase Storage:
- [ ] Delete Supabase storage bucket configurations
- [ ] Verify Firebase Storage is configured correctly
- [ ] Test file uploads/downloads work with Firebase Storage

### 4.2 API Keys and Secrets
- [ ] Remove Supabase URL from environment files
- [ ] Remove Supabase anon key from environment files
- [ ] Remove any Supabase service role keys
- [ ] Verify Firebase credentials are properly configured

**Files to check:**
- [ ] `.env`
- [ ] `.env.production`
- [ ] `android/local.properties`
- [ ] `ios/Runner/GoogleService-Info.plist`

### 4.3 Android Configuration
- [ ] Check `android/app/build.gradle` for Supabase dependencies
  - **Action:** Remove any Supabase-related dependencies

### 4.4 iOS Configuration
- [ ] Check `ios/Podfile` for Supabase pods
  - **Action:** Remove any Supabase-related pods
- [ ] Run `pod install --repo-update` to rebuild pods

## Phase 5: Documentation and Comments

### 5.1 Update Code Comments
Search for and update comments mentioning Supabase:
- [ ] Replace "Supabase" with "Firebase" in comments
- [ ] Update TODO comments referencing Supabase
- [ ] Update architecture documentation

**Search Command:**
```bash
grep -r "supabase\|Supabase" lib/ --include="*.dart"
```

### 5.2 Update Documentation Files
- [ ] Update README.md if it mentions Supabase
- [ ] Update any architecture docs
- [ ] Update setup instructions
- [ ] Update CHANGELOG.md

## Phase 6: Database Migration

### 6.1 Data Export from Supabase
Before completely removing Supabase:
- [ ] Export all user data from Supabase
- [ ] Export all product data
- [ ] Export all order data
- [ ] Export all conversation/message data
- [ ] Backup call history

**Export steps:**
1. Go to Supabase Dashboard
2. For each table: export as JSON/CSV
3. Store in secure location

### 6.2 Data Import to Firebase
After backup:
- [ ] Import users data to `/users` collection
- [ ] Import profiles data to `/profiles` collection
- [ ] Import merchants data to `/merchants` collection
- [ ] Import products data to `/products` collection
- [ ] Import orders data to `/orders` collection
- [ ] Import conversations data to `/conversations` collection
- [ ] Import call_history data to `/call_history` collection

**Tools for import:**
- Firebase Console UI (good for small datasets)
- `firebase-import` tool
- Custom Node.js/Python migration script

### 6.3 Data Verification
- [ ] Verify record counts match between Supabase and Firebase
- [ ] Spot-check random documents for completeness
- [ ] Verify relationships are preserved
- [ ] Test queries on imported data

## Phase 7: Build and Testing

### 7.1 Clean Build
- [ ] Delete `build/` directory
- [ ] Delete `.dart_tool/` directory
- [ ] Delete `.ios/` directory
- [ ] Run `flutter clean`
- [ ] Run `flutter pub get`

### 7.2 Build All Platforms
- [ ] `flutter build apk` (Android)
- [ ] `flutter build ios` (iOS)
- [ ] `flutter build web` (Web)
- [ ] `flutter build windows` (Windows)

### 7.3 Run Tests
- [ ] Run unit tests: `flutter test`
- [ ] Run integration tests
- [ ] Manual QA testing on all platforms

## Phase 8: Runtime Verification

### 8.1 Monitor for Supabase References
- [ ] Check app logs for any Supabase errors
- [ ] Monitor Firebase Analytics for startup issues
- [ ] Check for network requests to Supabase servers

**Check logs for:**
```
- "supabase"
- "realtime"
- "supabase.co"
```

### 8.2 Feature Testing
Test each major feature:
- [ ] Authentication (login/signup)
- [ ] Profile management
- [ ] Merchant store operations
- [ ] Product browsing and management
- [ ] Order creation and tracking
- [ ] Messaging and chat
- [ ] Voice/video calling
- [ ] Wallet operations
- [ ] Coupon validation

## Phase 9: Cleanup

### 9.1 Remove Empty Directories
- [ ] Remove empty feature directories (if any)
- [ ] Remove unused migration files

### 9.2 Version Control
- [ ] Commit changes: `git commit -m "Remove Supabase configuration"`
- [ ] Create a clean commit with only Supabase removal
- [ ] Tag version: `git tag -a v2.0-firebase -m "Firebase migration complete"`

### 9.3 Documentation
- [ ] Update CHANGELOG.md with Supabase removal notes
- [ ] Update README.md
- [ ] Update deployment docs
- [ ] Document any breaking changes

## Phase 10: Monitoring

### 10.1 Post-Migration Monitoring
- [ ] Monitor Firebase usage metrics
- [ ] Check for Firestore quota issues
- [ ] Monitor app crash rates
- [ ] Check performance metrics
- [ ] Monitor error tracking (Sentry, etc.)

### 10.2 User Communication
- [ ] Notify users of backend infrastructure change
- [ ] Document any performance improvements
- [ ] Share new features enabled by Firebase
- [ ] Monitor user feedback for issues

## Rollback Plan

If critical issues arise during Supabase removal:

1. **Keep Supabase project active for 2 weeks**
   - Don't delete Supabase project immediately
   - Keep API keys and configuration

2. **Dual-write capability** (if not already implemented)
   - Implement feature flags
   - Allow switching between Firebase and Supabase

3. **Revert procedure**
   - Revert git commits
   - Restore pubspec.yaml with Supabase dependency
   - Restore old service implementations
   - Test thoroughly before re-deploying

## Checklist Summary

Total items: ~80
- [ ] Code cleanup: 12
- [ ] Import cleanup: 15
- [ ] Dependencies: 8
- [ ] Database/Storage: 12
- [ ] Documentation: 8
- [ ] Database migration: 9
- [ ] Build/Testing: 9

## Timeline Estimate

- Phase 1-3 (Code cleanup): 2-3 hours
- Phase 4 (Config cleanup): 1-2 hours
- Phase 5 (Documentation): 1 hour
- Phase 6 (Data migration): 2-4 hours (depending on data size)
- Phase 7 (Build/Testing): 3-4 hours
- Phase 8 (Runtime verification): 2-3 hours
- Phase 9 (Cleanup & VCS): 1 hour
- Phase 10 (Monitoring): Ongoing

**Total: 15-20 hours of work**

## Success Criteria

- [ ] App builds successfully without any Supabase references
- [ ] All authentication flows work with Firebase
- [ ] All data operations use Firebase
- [ ] No network requests to Supabase servers
- [ ] All tests pass
- [ ] No crashes related to missing Supabase config
- [ ] Performance metrics stable or improved
- [ ] User feedback positive

