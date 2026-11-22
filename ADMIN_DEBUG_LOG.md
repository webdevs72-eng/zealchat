# Admin Dashboard Debug Logging

## Summary
Added detailed logging to admin dashboard screens to debug issues with:
1. Profit settings not saving/retrieving properly
2. Transaction reports loading
3. Transaction monitoring display

## Logging Added

### 1. Profit Settings Screen (`lib/features/admin/screens/profit_settings_screen.dart`)

**Form Initialization (`_initializeForm`)**:
- Logs raw settings received
- Logs profit mode and deposit fee mode
- Logs all margin values (airtime, data, cable_tv, electricity)
- Logs deposit fee value

**Save Settings (`_saveSettings`)**:
- Logs form validation result
- Logs profit mode and deposit fee mode before save
- Logs margins being saved
- Logs updateProfitSettings call start and completion
- Logs deposit fee settings being saved to Firestore
- Logs success/error with full stack trace

### 2. Transaction Reports Provider (`lib/features/admin/providers/admin_providers.dart`)

**Transaction Report Provider**:
- Logs report fetch start with parameters (start date, end date, category)
- Logs successful report fetch with totals
- Logs errors with full stack trace

### 3. Transaction Monitoring Provider (`lib/features/admin/providers/admin_providers.dart`)

**All Transactions Provider**:
- Logs stream setup with filter parameters
- Logs number of transactions received
- Logs sample transaction for verification
- Logs stream errors with stack trace

### 4. Transaction Repository (`lib/features/admin/repositories/admin_repository.dart`)

**Stream All Transactions**:
- Logs first normalized transaction of each type showing:
  - Transaction ID
  - User ID (mapped from snake_case to camelCase)
  - Category
  - Status

**Dashboard Stats**:
- Logs cloud function call start
- Logs response received with data types
- Logs stats parsing with data types
- Logs success or errors with stack trace

## How to View Logs

### On Device (via ADB):
```powershell
# All admin logs
adb logcat | Select-String -Pattern "ProfitSettings|TransactionReport|TransactionMonitoring|getDashboardStats"

# Specific screen
adb logcat | Select-String -Pattern "ProfitSettings"
adb logcat | Select-String -Pattern "TransactionReport"
adb logcat | Select-String -Pattern "TransactionMonitoring"
```

### In VS Code:
1. Open Debug Console
2. Look for prints with emojis:
   - 📝 = Form/data initialization
   - 💾 = Save operation
   - 📊 = Data fetch/stats
   - 📡 = Cloud function call
   - 💰 = Deposit fee operations
   - 💳 = Transaction operations
   - ✅ = Success
   - ❌ = Error

## Testing Steps

### Test Profit Settings:
1. Navigate to Admin → Profit Settings
2. Check logs for form initialization
3. Modify values
4. Click Save
5. Check logs for:
   - Validation
   - Cloud function call
   - Firestore write
   - Success/error messages

### Test Transaction Reports:
1. Navigate to Admin → Transaction Reports
2. Select date range
3. Check logs for:
   - Report fetch with parameters
   - Report data received
   - Parsing success/errors

### Test Transaction Monitoring:
1. Navigate to Admin → Transaction Monitoring
2. Check logs for:
   - Stream setup
   - Transaction count
   - Sample transaction structure
   - User ID mapping (snake_case → camelCase)

## Common Issues to Look For

1. **Profit Settings Not Saving**:
   - Check if cloud function is being called
   - Check Firestore write permission errors
   - Verify deposit_fee_mode and deposit_fee_value are being written

2. **Transaction Reports Empty**:
   - Check date range parameters
   - Verify cloud function returns data
   - Check Map casting errors (Map<Object?> vs Map<String, dynamic>)

3. **Transaction Monitoring Shows "Unknown"**:
   - Verify user_id → userId mapping is working
   - Check if transactions have user_id field
   - Verify Timestamp → DateTime conversion

4. **Dashboard Stats Infinite Loading**:
   - Check if getDashboardStats cloud function is called
   - Verify response structure
   - Check DashboardStats.fromJson parsing
