# VTU.ng API Setup Instructions

## Step 1: Configure Credentials in Firestore

You need to manually add your VTU.ng credentials to Firestore.

### Using Firebase Console:

1. Go to: https://console.firebase.google.com/project/flutterpay-b3e07/firestore/data

2. Navigate to the `admin_settings` collection

3. Create a new document with ID: `vtu_ng`

4. Add the following fields:
   ```
   username: "your_vtu_email_or_username"  (string)
   password: "your_vtu_password"  (string)
   token: ""  (string, leave empty - will be auto-generated)
   token_expiry: null  (timestamp, leave null - will be auto-set)
   last_token_refresh: null  (timestamp, leave null - will be auto-set)
   ```

### Using Firebase CLI (Alternative):

Run this command after replacing YOUR_USERNAME and YOUR_PASSWORD:

```bash
firebase firestore:set admin_settings/vtu_ng "{\"username\":\"YOUR_USERNAME\",\"password\":\"YOUR_PASSWORD\",\"token\":\"\",\"token_expiry\":null,\"last_token_refresh\":null}"
```

## Step 2: Test the API

1. Hot reload your Flutter app (press `r` in the terminal where Flutter is running)

2. Navigate to `/test-betting-api` in your app

3. Switch to "VTU.ng" tab using the segmented button

4. Click "Test: Verify Customer" - This will:
   - Automatically generate a JWT token
   - Cache it in Firestore for 6 days
   - Verify a Bet9ja customer (ID: 422984)

5. Click "Test: Fund Betting Account" - This will:
   - Use the cached token
   - Attempt to fund a betting account with ₦100
   - Return the order status

6. Click "Test: Requery Last Order" - This will check the status of the last order

## Step 3: Review Responses

The test will show you the exact API responses, which will help understand:
- Customer verification response structure
- Betting fund success/failure responses  
- Order status messages

## Important Notes:

- VTU.ng tokens expire after 7 days but are auto-refreshed when less than 1 day remains
- The test function uses Bet9ja customer ID "422984" (from the API docs example)
- You can pass custom customer_id and service_id when calling the test

## API Endpoints Being Tested:

1. **POST /jwt-auth/v1/token** - Get JWT token
2. **POST /api/v2/verify-customer** - Verify betting customer
3. **POST /api/v2/betting** - Fund betting account
4. **POST /api/v2/requery** - Check order status

## Next Steps After Testing:

Once the API responses are confirmed working:
1. Build the betting UI screens
2. Implement the actual betting fund function
3. Set up webhook handler for VTU.ng callbacks
4. Integrate with the 3-stage safety system
