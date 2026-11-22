# WebView Checkout Implementation & Pending Transactions

## Overview
Implemented in-app webview for checkout payments (web & Android) and added support for resuming pending payments after app restart.

## Changes Made

### 1. Added WebView Dependencies
**File:** `pubspec.yaml`

Added packages:
```yaml
webview_flutter: ^4.10.0
webview_flutter_web: ^0.2.3+2
```

### 2. Created Checkout WebView Screen
**File:** `lib/features/wallet/screens/checkout_webview_screen.dart`

Features:
- ✅ Opens checkout URL in fullscreen webview
- ✅ Works on both web (iframe) and mobile (WebViewController)
- ✅ Shows loading indicator
- ✅ Detects payment success/cancel from URL patterns
- ✅ Auto-closes and shows success message on payment completion
- ✅ Confirmation dialog before cancelling payment
- ✅ Returns boolean result (true = success, false = cancelled)

Platform-specific implementation:
- **Web**: Uses `HtmlElementView` with iframe
- **Android**: Uses `WebViewController` with navigation delegate

### 3. Updated Checkout Service
**File:** `lib/features/wallet/services/checkout_service.dart`

Changes:
- ✅ Removed `url_launcher` dependency
- ✅ Updated `openCheckoutUrl()` to navigate to webview screen
- ✅ Requires `BuildContext` parameter for navigation
- ✅ Returns `Future<bool?>` to indicate payment result

**Before:**
```dart
Future<void> openCheckoutUrl(String checkoutUrl) async {
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}
```

**After:**
```dart
Future<bool?> openCheckoutUrl(
  BuildContext context,
  String checkoutUrl,
  String transactionId,
  String reference,
) async {
  return await Navigator.push<bool>(
    context,
    MaterialPageRoute(
      builder: (context) => CheckoutWebViewScreen(...),
      fullscreenDialog: true,
    ),
  );
}
```

### 4. Updated Checkout Providers
**File:** `lib/features/wallet/providers/checkout_providers.dart`

Changes:
- ✅ Added `BuildContext` parameter to `initiateCheckout()`
- ✅ Passes context to service method

### 5. Updated Fund Wallet Dialog
**File:** `lib/features/wallet/widgets/fund_wallet_dialog.dart`

Changes:
- ✅ Passes `context` to checkout state notifier
- ✅ Updated `initiateCheckout()` call

### 6. Created Pending Checkouts Widget
**File:** `lib/features/wallet/widgets/pending_checkouts_widget.dart`

Features:
- ✅ Shows all pending (unpaid) checkout transactions
- ✅ Displays transaction details (amount, reference, created time)
- ✅ Shows time remaining before expiration
- ✅ Highlights transactions expiring soon (<10 minutes) with orange
- ✅ "Resume Payment" button to reopen checkout URL
- ✅ Auto-hides when no pending transactions
- ✅ Real-time updates via Firestore stream

UI Elements:
- Amount in large bold text
- Reference number
- Creation timestamp
- Expiration countdown
- Status badge (orange "Pending")
- Resume payment button

### 7. Created All Transactions Widget
**File:** `lib/features/wallet/widgets/all_transactions_widget.dart`

Features:
- ✅ Combines both checkout transactions and wallet transactions
- ✅ Sorts by timestamp (most recent first)
- ✅ Different UI for each transaction type
- ✅ Shows status badges (success, pending, failed)
- ✅ Color-coded by status (green = success, orange = pending, red = failed)
- ✅ Displays reference numbers for checkout transactions

Transaction Types:
1. **Checkout Transactions** (wallet funding):
   - Shows "Wallet Funding" as description
   - Displays reference number
   - Shows status (Success, Pending, Failed)
   - Amount in status color

2. **Wallet Transactions** (bill payments):
   - Shows bill description
   - Credit (green with down arrow) or Debit (red with up arrow)
   - Shows +/- prefix on amount

### 8. Updated Wallet Screen
**File:** `lib/features/wallet/screens/wallet_screen.dart`

Changes:
- ✅ Added `PendingCheckoutsWidget` to Overview tab
- ✅ Added `PendingCheckoutsWidget` to History tab (top section)
- ✅ Replaced `TransactionListWidget` with `AllTransactionsWidget`
- ✅ Shows combined transaction history

Layout:
```
Overview Tab:
├── Balance Card
├── Fund Wallet Card
├── Pending Checkouts (if any)
├── Quick Actions
└── Recent Transactions (last 5)

History Tab:
├── Pending Checkouts (if any)
└── All Transactions (unlimited)
```

## User Flow

### New Payment Flow
1. User clicks "Fund Wallet"
2. Enters amount and clicks "Continue to Payment"
3. WebView screen opens with StroWallet checkout page
4. User completes payment within the app
5. On success, webview auto-closes and shows success message
6. Wallet is credited via webhook

### Resume Payment Flow
1. User initiates payment but doesn't complete it
2. Transaction saved as "pending" in Firestore
3. User closes app and reopens later
4. Pending transaction appears in wallet screen
5. User clicks "Resume Payment" button
6. WebView opens with the same checkout URL
7. User completes payment (if not expired)
8. Webhook updates transaction status to "success"
9. Wallet is credited

### Expiration Handling
- Checkout links expire after 30 days (StroWallet default)
- Pending transactions show countdown timer
- Transactions expiring in <10 minutes are highlighted orange
- If user pays after expiration, StroWallet automatically refunds
- Webhook updates status to "failed" for expired payments

## Database Structure

### Checkout Transactions Collection
```
checkout_transactions/{transactionId}
├── user_id: string
├── amount: number
├── email: string
├── reference: string (CKO-XXXXXXXXXX)
├── checkout_url: string
├── status: string (pending, success, failed, cancelled)
├── created_at: timestamp
├── expires_at: timestamp (created_at + 30 days)
├── updated_at: timestamp
├── payment_method: string (optional)
└── metadata: map (optional)
```

### Status Values
- `pending`: Payment not yet completed
- `success`: Payment successful, wallet credited
- `failed`: Payment failed or expired
- `cancelled`: User manually cancelled

## Benefits

1. **Better UX**: Users stay within the app, no external browser
2. **Resumable**: Users can complete payments later if interrupted
3. **Transaction History**: All checkout attempts are saved
4. **Status Tracking**: Real-time status updates via Firestore
5. **Expiration Handling**: Clear indication when links expire
6. **Auto-Refunds**: StroWallet automatically refunds expired payments

## Testing

### Test Scenarios

1. **New Payment - Success**
   - Fund wallet with ₦100
   - Complete payment in webview
   - Verify wallet credited
   - Check transaction status = "success"

2. **New Payment - Cancel**
   - Fund wallet with ₦100
   - Click close button in webview
   - Confirm cancellation
   - Check transaction status = "pending"

3. **Resume Payment**
   - Start payment but don't complete
   - Close app
   - Reopen app
   - Go to wallet screen
   - Click "Resume Payment"
   - Complete payment
   - Verify wallet credited

4. **Expired Payment**
   - Wait for transaction to expire (or manually set expires_at)
   - Try to resume payment
   - StroWallet should show expired message
   - Webhook should mark as "failed"

## Next Steps (Optional Enhancements)

1. **Push Notifications**: Notify users about pending payments
2. **Auto-Expire**: Background job to mark old pending transactions as expired
3. **Transaction Details**: Dedicated screen showing full transaction details
4. **Payment Methods**: Show which method was used (card, transfer, USSD)
5. **Receipt**: Generate PDF receipt for successful payments

## Installation

```bash
cd c:\Projects\zeal\zeal\ZealChat-main\zealchat_flutter
flutter pub get
flutter build web --release  # For web
flutter build apk --release  # For Android
```

## Notes

- WebView works on both web (iframe) and Android (WebViewController)
- iOS support requires `webview_flutter_wkwebview` package
- Checkout links expire after 30 days (StroWallet default)
- Webhook handles all status updates automatically
- Frontend only reads transaction status, doesn't update it
