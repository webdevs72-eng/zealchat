# StroWallet Phase 4: Admin Dashboard Testing Guide

## Overview
This guide provides comprehensive testing instructions for the Admin Dashboard for Bill Payment System Configuration and Monitoring.

**Phase 4 Status:** ✅ Complete (100%)
**Last Updated:** December 2024

---

## Table of Contents
1. [Pre-Testing Setup](#pre-testing-setup)
2. [Component Testing](#component-testing)
3. [Feature Testing](#feature-testing)
4. [Security Testing](#security-testing)
5. [Integration Testing](#integration-testing)
6. [Performance Testing](#performance-testing)
7. [Known Issues](#known-issues)
8. [Deployment Checklist](#deployment-checklist)

---

## Pre-Testing Setup

### 1. Firebase Configuration

#### Deploy Security Rules
```bash
# Deploy Firestore rules
firebase deploy --only firestore:rules

# Deploy Realtime Database rules
firebase deploy --only database
```

#### Deploy Cloud Functions
```bash
cd functions
npm run build
firebase deploy --only functions:updateStroWalletConfig,functions:updateProfitSettings,functions:getTransactionReports,functions:checkStroWalletBalance,functions:getDashboardStats
```

**Note:** If deployment fails with 503 error, retry individual functions:
```bash
firebase deploy --only functions:updateProfitSettings
firebase deploy --only functions:getTransactionReports
firebase deploy --only functions:checkStroWalletBalance
firebase deploy --only functions:getDashboardStats
```

### 2. Create Test Admin User

Use Firebase Console or create via Firestore:

**Collection:** `admins`  
**Document ID:** Use Firebase Auth UID

```json
{
  "id": "test_admin_uid",
  "displayName": "Test Admin",
  "email": "admin@test.com",
  "role": "super_admin",
  "permissions": [
    "view_dashboard",
    "view_transactions",
    "view_users",
    "view_reports",
    "view_system_health",
    "view_logs",
    "update_config",
    "update_profit_settings",
    "manage_admins",
    "check_balance",
    "export_data",
    "manage_users",
    "refund_transactions",
    "modify_transactions"
  ],
  "isActive": true,
  "createdAt": "2024-12-01T00:00:00.000Z",
  "lastLogin": "2024-12-01T00:00:00.000Z"
}
```

### 3. Initialize StroWallet Configuration

**Collection:** `admin_settings`  
**Document ID:** `strowallet_config`

```json
{
  "sandbox_api_key": "mptp_f831c912be844f2fbd460565449c5b17_2b1526",
  "live_api_key": "mptp_your_live_key_here",
  "webhook_url": "https://your-domain.com/webhook/strowallet",
  "is_live_mode": false,
  "updated_at": "2024-12-01T00:00:00.000Z",
  "updated_by": "test_admin_uid"
}
```

### 4. Initialize Profit Settings

**Collection:** `admin_settings`  
**Document ID:** `profit_settings`

```json
{
  "profit_mode": "percentage",
  "margins": {
    "airtime": 2.0,
    "data": 3.0,
    "cable_tv": 5.0,
    "electricity": 2.5
  },
  "updated_at": "2024-12-01T00:00:00.000Z",
  "updated_by": "test_admin_uid"
}
```

---

## Component Testing

### 1. Admin Models (`admin_models.dart`)

**Test Cases:**

✅ **AdminUser Model**
- Create admin with all roles (super_admin, admin, support, viewer)
- Verify `hasPermission()` returns correct results
- Test `toMap()` and `fromFirestore()` conversions
- Verify default permissions for each role

✅ **AdminActivityLog Model**
- Create log with all required fields
- Test serialization/deserialization
- Verify timestamp handling

✅ **TransactionReport Model**
- Create report with category breakdown
- Calculate success rate correctly
- Verify average transaction value calculation

✅ **SystemHealthStatus Model**
- Test `isHealthy` computed property
- Verify all component statuses

✅ **DashboardStats Model**
- Test with sample data
- Verify category breakdown structure

### 2. Admin Repository (`admin_repository.dart`)

**Test Each Method:**

#### Admin User Operations
```dart
// Test: Get current admin
final admin = await repository.getCurrentAdmin();
expect(admin, isNotNull);
expect(admin!.email, 'admin@test.com');

// Test: Create admin
await repository.createAdmin(
  email: 'newadmin@test.com',
  displayName: 'New Admin',
  role: AdminRole.admin,
);

// Test: Update admin role
await repository.updateAdminRole('admin_id', AdminRole.support);

// Test: Delete admin
await repository.deleteAdmin('admin_id');
```

#### Configuration Operations
```dart
// Test: Get StroWallet config
final config = await repository.getStroWalletConfig();
expect(config['sandbox_api_key'], isNotNull);

// Test: Update config
await repository.updateStroWalletConfig(
  sandboxApiKey: 'mptp_test_key',
  liveApiKey: 'mptp_live_key',
  webhookUrl: 'https://test.com/webhook',
  isLiveMode: false,
);
```

#### Reports & Statistics
```dart
// Test: Get dashboard stats
final stats = await repository.getDashboardStats();
expect(stats.todayTransactions, greaterThanOrEqualTo(0));

// Test: Get transaction report
final report = await repository.getTransactionReport(
  startDate: DateTime.now().subtract(Duration(days: 7)),
  endDate: DateTime.now(),
);
expect(report.totalTransactions, greaterThanOrEqualTo(0));
```

### 3. Admin Providers (`admin_providers.dart`)

**Test Providers:**

```dart
// Test: Current admin provider
final adminAsync = ref.watch(currentAdminProvider);
adminAsync.when(
  data: (admin) => expect(admin, isNotNull),
  loading: () => fail('Should load'),
  error: (e, _) => fail('Should not error: $e'),
);

// Test: Permission check provider
final hasPermission = ref.watch(
  hasPermissionProvider(AdminPermission.viewDashboard)
);
expect(hasPermission, isTrue);

// Test: Dashboard stats with auto-refresh
final statsStream = ref.watch(dashboardStatsAutoRefreshProvider);
// Should refresh every 30 seconds
```

---

## Feature Testing

### Screen 1: Admin Dashboard Home

**Location:** `admin_dashboard_home_screen.dart`

#### Test Cases:

✅ **Today's Performance Cards**
- [ ] Verify transactions count displays correctly
- [ ] Verify revenue shows with ₦ symbol and formatting
- [ ] Verify profit calculation is accurate
- [ ] Verify success rate calculation (completed/total × 100)

✅ **Overall Statistics**
- [ ] Total users count is accurate
- [ ] Active users count is accurate
- [ ] Total revenue sum is correct
- [ ] Total profit sum is correct
- [ ] Total transactions count is correct

✅ **Category Breakdown**
- [ ] All 4 categories display (Airtime, Data, Cable TV, Electricity)
- [ ] Transaction counts per category are correct
- [ ] Revenue per category is accurate
- [ ] Profit per category is accurate

✅ **Recent Transactions**
- [ ] Shows up to 10 most recent transactions
- [ ] Transaction details are complete
- [ ] Status colors are correct (green=success, orange=pending, red=failed)
- [ ] Click "View All" navigates to monitoring screen

✅ **Quick Actions**
- [ ] All 6 action cards display
- [ ] Each action navigates to correct screen
- [ ] Icons and colors are appropriate

✅ **System Health Alert**
- [ ] Shows only when system is unhealthy
- [ ] Lists specific issues (API down, Firestore issues, etc.)

✅ **Auto-Refresh**
- [ ] Stats refresh every 30 seconds automatically
- [ ] Pull-to-refresh works manually

**Manual Test:**
1. Login as admin
2. Navigate to Dashboard Home
3. Verify all stats display
4. Wait 30 seconds, verify auto-refresh
5. Pull down to refresh manually
6. Click each quick action card

---

### Screen 2: StroWallet Configuration

**Location:** `strowallet_config_screen.dart`

#### Test Cases:

✅ **Environment Toggle**
- [ ] Toggle switches between Sandbox/Live mode
- [ ] Correct API key is used based on mode
- [ ] Warning message shows for Live mode

✅ **API Key Management**
- [ ] Sandbox key field shows/hides with eye icon
- [ ] Live key field shows/hides with eye icon
- [ ] Copy button copies key to clipboard
- [ ] Validation fails for empty keys
- [ ] Validation fails for keys not starting with "mptp_"

✅ **Webhook URL**
- [ ] Optional field (can be empty)
- [ ] Validation requires HTTPS if provided
- [ ] Copy button works

✅ **System Status**
- [ ] Shows StroWallet balance
- [ ] Shows API connection status
- [ ] Shows database health status
- [ ] Shows last checked timestamp

✅ **Permissions**
- [ ] Users without `update_config` permission see warning
- [ ] Save button disabled for unauthorized users
- [ ] Config still readable by all admins

✅ **Save Configuration**
- [ ] Loading state shows while saving
- [ ] Success message on save
- [ ] Error message on failure
- [ ] Config updates in Firestore
- [ ] Activity log entry created

**Manual Test:**
1. Open StroWallet Configuration
2. Toggle environment mode
3. Update sandbox API key to: `mptp_test_key_12345`
4. Update webhook URL to: `https://test.com/webhook`
5. Click Save
6. Verify Firestore `admin_settings/strowallet_config` updated
7. Verify activity log entry created

---

### Screen 3: Profit Settings

**Location:** `profit_settings_screen.dart`

#### Test Cases:

✅ **Profit Mode Selection**
- [ ] Percentage mode selected by default
- [ ] Fixed amount mode can be selected
- [ ] Radio buttons work correctly

✅ **Category Margins**
- [ ] All 4 categories display with correct icons/colors
- [ ] Input fields accept decimal numbers
- [ ] Validation rejects negative values
- [ ] Validation rejects >100% in percentage mode
- [ ] Empty fields show error

✅ **Example Calculation**
- [ ] Example updates as airtime margin changes
- [ ] Percentage calculation: ₦1000 × (margin/100)
- [ ] Fixed calculation: constant margin value
- [ ] Result displays in green with ₦ symbol

✅ **Save Settings**
- [ ] Loading state during save
- [ ] Success message on save
- [ ] Error handling on failure
- [ ] Firestore updates correctly
- [ ] Activity log created

**Manual Test:**
1. Open Profit Settings
2. Select "Percentage" mode
3. Set margins:
   - Airtime: 2.0%
   - Data: 3.0%
   - Cable TV: 5.0%
   - Electricity: 2.5%
4. Verify example calculation: ₦1000 × 2% = ₦20
5. Switch to "Fixed Amount" mode
6. Set Airtime margin: ₦50
7. Verify example calculation: ₦50 (constant)
8. Save and verify Firestore update

---

### Screen 4: Transaction Monitoring

**Location:** `transaction_monitoring_screen.dart`

#### Test Cases:

✅ **Transaction List**
- [ ] Displays real-time transactions
- [ ] Shows all transaction details (category, amount, status, user)
- [ ] Icons match categories
- [ ] Status colors correct
- [ ] Transactions sorted by timestamp (newest first)

✅ **Search Functionality**
- [ ] Search by user ID works
- [ ] Search by transaction ID works
- [ ] Clear button removes search
- [ ] Real-time filtering

✅ **Status Filter**
- [ ] Filter by "Completed" works
- [ ] Filter by "Pending" works
- [ ] Filter by "Failed" works
- [ ] "All" shows unfiltered list
- [ ] Active filter chips display

✅ **Category Filter**
- [ ] Filter by Airtime works
- [ ] Filter by Data works
- [ ] Filter by Cable TV works
- [ ] Filter by Electricity works
- [ ] Multiple filters can combine

✅ **Transaction Details Modal**
- [ ] Opens on transaction tap
- [ ] Shows all transaction fields
- [ ] Displays formatted timestamp
- [ ] Close button works

✅ **Real-time Updates**
- [ ] New transactions appear automatically
- [ ] Status changes update live
- [ ] Pull-to-refresh works

**Manual Test:**
1. Perform a bill payment transaction as a user
2. Open Transaction Monitoring as admin
3. Verify new transaction appears in list
4. Search for the transaction by ID
5. Filter by category
6. Tap transaction to view details
7. Verify all fields are correct

---

### Screen 5: Transaction Reports

**Location:** `transaction_reports_screen.dart`

#### Test Cases:

✅ **Period Selection**
- [ ] Today preset works
- [ ] Yesterday preset works
- [ ] Last 7 Days preset works
- [ ] Last 30 Days preset works
- [ ] This Month preset works
- [ ] Last Month preset works
- [ ] Custom date range works

✅ **Custom Date Range**
- [ ] Start date picker opens
- [ ] End date picker opens
- [ ] Date range validation (start < end)
- [ ] Report generates with custom range

✅ **Category Filter**
- [ ] "All Categories" default selected
- [ ] Individual category filtering works
- [ ] Report updates when category changes

✅ **Summary Cards**
- [ ] Total transactions count correct
- [ ] Success rate calculation accurate
- [ ] Total revenue sum correct
- [ ] Total profit sum correct

✅ **Category Breakdown Table**
- [ ] All categories display
- [ ] Transaction counts per category
- [ ] Revenue per category
- [ ] Profit per category
- [ ] Proper formatting with ₦ symbol

✅ **Top Metrics**
- [ ] Average transaction value calculated
- [ ] Successful transactions count
- [ ] Failed transactions count
- [ ] Profit margin percentage calculated

✅ **Export Feature**
- [ ] Export button visible
- [ ] Shows "coming soon" message (not implemented yet)

**Manual Test:**
1. Open Transaction Reports
2. Select "Last 7 Days"
3. Verify report generates
4. Select custom date range (e.g., Dec 1 - Dec 7)
5. Verify report updates
6. Filter by "Airtime" category
7. Verify only airtime transactions counted
8. Calculate manually to verify accuracy

---

### Screen 6: User Management

**Location:** `user_management_screen.dart`

#### Test Cases:

✅ **User List**
- [ ] Displays all users with pagination (50 per page)
- [ ] Shows user avatar with initial
- [ ] Shows display name, email, phone
- [ ] Shows join date
- [ ] Shows active/inactive status badge

✅ **Search Functionality**
- [ ] Search by display name works
- [ ] Search by email works
- [ ] Search by phone number works
- [ ] Case-insensitive search
- [ ] Clear button removes search

✅ **User Details Modal**
- [ ] Opens on user tap
- [ ] Shows complete user info
- [ ] Shows wallet balance with ₦ symbol
- [ ] Shows recent transactions (up to 10)
- [ ] Transaction details are accurate
- [ ] Modal scrolls if content is long

✅ **Wallet Information**
- [ ] Balance displays correctly
- [ ] Currency code shows (NGN)
- [ ] Formatted with commas

✅ **Recent Transactions Section**
- [ ] Shows up to 10 recent transactions
- [ ] Transaction cards show category, amount, status
- [ ] Icons and colors match categories
- [ ] Timestamps formatted correctly

✅ **Pull-to-Refresh**
- [ ] Refreshes user list
- [ ] Shows loading indicator

**Manual Test:**
1. Open User Management
2. Verify user list loads
3. Search for specific user by name
4. Tap user to view details
5. Verify wallet balance is correct
6. Verify recent transactions display
7. Close modal and search by email
8. Pull to refresh list

---

### Screen 7: System Health

**Location:** `system_health_screen.dart`

#### Test Cases:

✅ **Overall Status Card**
- [ ] Shows green "All Systems Operational" when healthy
- [ ] Shows red "System Issues Detected" when unhealthy
- [ ] Lists specific issues when unhealthy
- [ ] Shows "Last checked" timestamp

✅ **StroWallet Balance Card**
- [ ] Displays current balance with ₦ symbol
- [ ] Shows "Check Now" button for authorized users
- [ ] Shows "Low balance" warning if < ₦10,000
- [ ] Shows "Balance is healthy" otherwise

✅ **Check Balance Action**
- [ ] Opens loading dialog
- [ ] Calls Cloud Function
- [ ] Shows updated balance in success dialog
- [ ] Shows error message on failure
- [ ] Updates system health after check

✅ **System Components Status**
- [ ] StroWallet API status displays
- [ ] Firestore Database status displays
- [ ] Realtime Database status displays
- [ ] Firebase Functions status displays
- [ ] Icons and colors match status (green=healthy, red=down)

✅ **Error Logs**
- [ ] Shows "No recent errors" when none exist
- [ ] Lists errors with severity badges
- [ ] Error messages display correctly
- [ ] Timestamps formatted
- [ ] Severity colors: red=critical, orange=warning, grey=info

✅ **Quick Actions**
- [ ] "Check StroWallet Balance" button works
- [ ] "Refresh System Status" button works
- [ ] "View Configuration" navigates correctly

✅ **Permissions**
- [ ] Only users with `check_balance` permission can check
- [ ] All admins can view health status

**Manual Test:**
1. Open System Health
2. Verify overall status shows
3. Click "Check Now" to check StroWallet balance
4. Verify balance updates
5. Check all component statuses
6. Pull to refresh
7. Navigate to Configuration from quick actions

---

### Screen 8: Activity Logs

**Location:** `activity_logs_screen.dart`

#### Test Cases:

✅ **Log List**
- [ ] Displays all admin activity logs (up to 100)
- [ ] Shows action, details, admin name, timestamp
- [ ] Shows IP address if available
- [ ] Icons match action types (create=green, update=blue, delete=red, view=grey)
- [ ] Sorted by timestamp (newest first)

✅ **Search Functionality**
- [ ] Search by action name works
- [ ] Search by details content works
- [ ] Search by admin name works
- [ ] Case-insensitive search
- [ ] Clear button removes search

✅ **Action Filter**
- [ ] Filter by "Create" actions
- [ ] Filter by "Update" actions
- [ ] Filter by "Delete" actions
- [ ] Filter by "View" actions
- [ ] "All" shows unfiltered logs
- [ ] Active filter chips display

✅ **Log Details Modal**
- [ ] Opens on log tap
- [ ] Shows all log fields
- [ ] Shows log ID, action, details
- [ ] Shows admin name and ID
- [ ] Shows formatted timestamp
- [ ] Shows IP address if available
- [ ] Shows additional metadata if present

✅ **Metadata Display**
- [ ] Extra metadata fields display correctly
- [ ] Key-value pairs formatted
- [ ] Long values don't break layout

✅ **Real-time Updates**
- [ ] New logs appear automatically
- [ ] Pull-to-refresh works

**Manual Test:**
1. Perform an admin action (e.g., update config)
2. Open Activity Logs
3. Verify new log appears at top
4. Search for your action
5. Filter by action type
6. Tap log to view full details
7. Verify all fields present
8. Pull to refresh

---

## Security Testing

### 1. Firestore Rules Testing

Use Firebase Emulator or test in console:

```javascript
// Test: Non-admin cannot read admin collection
const result = await db.collection('admins').get(); // Should fail

// Test: Admin can read own profile
const admin = await db.collection('admins').doc(currentAdminId).get(); // Should succeed

// Test: Super admin can read all admins
const allAdmins = await db.collection('admins').get(); // Should succeed for super_admin

// Test: Regular admin cannot create new admin
await db.collection('admins').add({...}); // Should fail unless super_admin

// Test: Admin with update_config permission can update config
await db.collection('admin_settings').doc('strowallet_config').update({...}); // Should succeed

// Test: Admin without permission cannot update config
await db.collection('admin_settings').doc('strowallet_config').update({...}); // Should fail
```

### 2. RTDB Rules Testing

```javascript
// Test: Admin can read real-time stats
const stats = await rtdb.ref('admin_dashboard/real_time_stats').once('value'); // Should succeed

// Test: Non-admin cannot read admin dashboard
const stats = await rtdb.ref('admin_dashboard/real_time_stats').once('value'); // Should fail

// Test: Admin can read their own notifications
const notifs = await rtdb.ref('admin_dashboard/notifications/' + adminId).once('value'); // Should succeed

// Test: Admin cannot read another admin's notifications
const notifs = await rtdb.ref('admin_dashboard/notifications/other_admin_id').once('value'); // Should fail
```

### 3. Cloud Functions Security

Test each function with different permission levels:

```typescript
// Test: Unauthorized user calls admin function
const result = await functions.httpsCallable('updateStroWalletConfig')({...}); // Should fail with "Unauthorized"

// Test: Admin without permission calls restricted function
const result = await functions.httpsCallable('updateProfitSettings')({...}); // Should fail with "Insufficient permissions"

// Test: Super admin calls any function
const result = await functions.httpsCallable('updateStroWalletConfig')({...}); // Should succeed
```

---

## Integration Testing

### End-to-End Workflows

#### Workflow 1: Complete Admin Setup
1. Create super admin user in Firestore
2. Login as super admin
3. Access admin dashboard
4. Configure StroWallet API keys
5. Set profit margins
6. Verify configuration saved
7. Check activity logs for setup actions

#### Workflow 2: Transaction Monitoring
1. User performs airtime purchase
2. Admin receives real-time notification
3. Transaction appears in monitoring screen
4. Admin filters by category
5. Admin views transaction details
6. Admin checks user wallet history
7. Admin generates report for the day

#### Workflow 3: User Support
1. Admin searches for user by phone
2. Admin views user wallet balance
3. Admin checks user transaction history
4. Admin views specific failed transaction
5. Admin logs support action
6. Admin generates report on user's activity

#### Workflow 4: System Health Check
1. Admin opens system health screen
2. Admin checks StroWallet balance
3. Admin reviews error logs
4. Admin identifies low balance warning
5. Admin navigates to configuration
6. Admin contacts StroWallet for top-up
7. Admin re-checks balance

---

## Performance Testing

### 1. Dashboard Load Time
- [ ] Dashboard home screen loads in < 2 seconds
- [ ] Stats auto-refresh doesn't lag UI
- [ ] Smooth scrolling on all screens

### 2. Transaction List Performance
- [ ] 100 transactions load in < 3 seconds
- [ ] Real-time updates don't cause jank
- [ ] Search filters apply instantly
- [ ] Pagination works smoothly

### 3. Reports Generation
- [ ] 7-day report generates in < 5 seconds
- [ ] 30-day report generates in < 10 seconds
- [ ] Custom range report generates reasonably
- [ ] Large datasets don't crash app

### 4. Memory Usage
- [ ] No memory leaks on screen transitions
- [ ] Providers properly disposed
- [ ] Streams cancelled when not needed
- [ ] Images loaded efficiently

---

## Known Issues

### Issue 1: Cloud Function Deployment 503 Error
**Status:** Temporary Firebase issue  
**Workaround:** Deploy functions individually with retry  
**Impact:** Low - Functions work once deployed

### Issue 2: Auto-refresh May Miss Updates
**Status:** Known limitation  
**Details:** 30-second refresh interval may miss very recent transactions  
**Workaround:** Pull-to-refresh manually for latest data  
**Impact:** Low - Real-time streams handle most updates

### Issue 3: Export Feature Not Implemented
**Status:** Planned for future release  
**Details:** Report export button shows "coming soon" message  
**Impact:** Low - Data can be viewed on screen

---

## Deployment Checklist

### Pre-Deployment
- [ ] All Cloud Functions deployed successfully
- [ ] Firestore security rules deployed
- [ ] RTDB security rules deployed
- [ ] StroWallet API keys configured (sandbox for testing)
- [ ] Profit settings initialized
- [ ] At least one super admin created
- [ ] Test admin can login and access dashboard

### Production Deployment
- [ ] Update StroWallet API key to live mode (if ready)
- [ ] Verify webhook URL is correct
- [ ] Test all admin screens in production
- [ ] Verify security rules block unauthorized access
- [ ] Test real bill payment transaction end-to-end
- [ ] Verify transactions appear in admin dashboard
- [ ] Test report generation with real data
- [ ] Verify system health monitoring works
- [ ] Check activity logs are being created
- [ ] Load test with multiple concurrent admins

### Post-Deployment Monitoring
- [ ] Monitor Cloud Function execution logs
- [ ] Check for any security rule violations
- [ ] Verify StroWallet API calls succeeding
- [ ] Monitor transaction success rates
- [ ] Check system health status regularly
- [ ] Review activity logs for anomalies
- [ ] Monitor Firebase quota usage
- [ ] Check app performance metrics

---

## Test User Credentials

### Super Admin
- **Email:** admin@zealchat.com
- **Password:** (Set in Firebase Auth)
- **Role:** super_admin
- **All permissions:** ✅

### Regular Admin
- **Email:** support@zealchat.com
- **Password:** (Set in Firebase Auth)
- **Role:** admin
- **Permissions:** View-only + update config

### Support Staff
- **Email:** support1@zealchat.com
- **Password:** (Set in Firebase Auth)
- **Role:** support
- **Permissions:** View-only

### Viewer
- **Email:** viewer@zealchat.com
- **Password:** (Set in Firebase Auth)
- **Role:** viewer
- **Permissions:** View-only (no config updates)

---

## Support & Troubleshooting

### Common Issues

**Issue:** Cannot access admin dashboard  
**Solution:** Verify user exists in `admins` collection with correct permissions

**Issue:** "Unauthorized" error on Cloud Functions  
**Solution:** Check Firebase Auth token is valid and admin record exists

**Issue:** Stats not loading  
**Solution:** Verify Cloud Function `getDashboardStats` is deployed and check logs

**Issue:** Transactions not appearing  
**Solution:** Check Firestore `bill_payment_transactions` collection and security rules

**Issue:** Balance check fails  
**Solution:** Verify StroWallet API key is correct and has sufficient balance

### Debug Mode

Enable debug logging:
```dart
// In main.dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Enable debug mode
  if (kDebugMode) {
    print('🐛 Admin Dashboard Debug Mode Enabled');
  }
  
  runApp(MyApp());
}
```

### Firebase Console Checks

1. **Firestore Data:**
   - `admins/` - Admin users
   - `admin_settings/` - Configuration
   - `admin_activity_logs/` - Activity logs
   - `bill_payment_transactions/` - Transactions

2. **Cloud Functions Logs:**
   - Check execution logs for errors
   - Verify function timeouts
   - Check API call responses

3. **Authentication:**
   - Verify admin users in Auth
   - Check custom claims if used

---

## Success Criteria

Phase 4 is successfully deployed when:

✅ All 8 admin screens are functional  
✅ All 5 Cloud Functions deployed  
✅ Security rules properly restrict access  
✅ Real-time transaction monitoring works  
✅ Reports generate accurately  
✅ System health monitoring operational  
✅ Activity logging captures all admin actions  
✅ StroWallet integration working  
✅ All test cases pass  
✅ No critical bugs in production

---

## Next Steps

After Phase 4 completion:

1. **Phase 5 (Optional):** Advanced Analytics
   - Revenue trends and charts
   - Predictive analytics
   - Custom report builder
   - Email report scheduling

2. **Phase 6 (Optional):** Admin Mobile App
   - Dedicated admin mobile app
   - Push notifications for critical events
   - Quick actions from notifications
   - Offline report viewing

3. **Enhancements:**
   - Export reports to PDF/Excel
   - Advanced search with filters
   - Bulk operations on users
   - Automated alerts and thresholds
   - Two-factor authentication for admins

---

## Document Revision History

| Version | Date | Changes | Author |
|---------|------|---------|--------|
| 1.0 | Dec 2024 | Initial testing guide created | AI Assistant |

---

**End of Testing Guide**
