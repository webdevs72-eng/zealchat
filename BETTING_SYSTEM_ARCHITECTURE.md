# Betting System Architecture - Complete Study Guide

This document serves as a comprehensive template for implementing bill payment features using the VTU.ng API.

## Table of Contents
1. [System Overview](#system-overview)
2. [Frontend Architecture](#frontend-architecture)
3. [Cloud Function Architecture](#cloud-function-architecture)
4. [3-Way Security & Verification](#3-way-security--verification)
5. [Admin Alert System](#admin-alert-system)
6. [Dynamic UI Components](#dynamic-ui-components)
7. [Error Handling & User Experience](#error-handling--user-experience)
8. [Data Flow Diagram](#data-flow-diagram)

---

## 1. System Overview

### Components
```
User (Flutter App)
    ↓
Router (Dynamic Routing)
    ↓
Validation Screen (Customer Verification)
    ↓
Summary Screen (PIN Entry & Confirmation)
    ↓
Cloud Function (Business Logic)
    ↓
VTU.ng API (External Service)
    ↓
Webhook Handler (Async Status Updates)
    ↓
Receipt Screen (Transaction Complete)
```

### Key Features
- **Real-time validation** before payment
- **PIN authentication** for security
- **3-way verification** system for transaction safety
- **Admin alerts** for API issues
- **Automatic refunds** on failures
- **ZealPoints integration** for discounts
- **Dynamic UI** components reused across bill types

---

## 2. Frontend Architecture

### 2.1 File Structure
```
lib/features/bill_payments/
├── screens/
│   ├── bill_detail_screens.dart (BettingBillScreen)
│   ├── betting_payment_summary_screen.dart
│   └── purchase_summary_screen.dart (Reusable)
├── services/
│   └── bill_payment_service.dart
└── models/
    └── bill_payment_models.dart
```

### 2.2 Betting Bill Screen (`BettingBillScreen`)

**Purpose**: Customer ID validation and amount entry

**Key Components**:
```dart
class BettingBillScreen {
  // State Management
  String? _selectedProvider;           // Selected betting provider
  bool _isValidating = false;          // Validation loading state
  bool _isValidated = false;           // Validation success flag
  Map<String, dynamic>? _customerData; // Validated customer info
  
  // Provider List (VTU.ng supported providers)
  static const List<Map<String, String>> _bettingProviders = [
    {'id': 'Bet9ja', 'name': 'Bet9ja'},
    {'id': 'BangBet', 'name': 'BangBet'},
    // ... PascalCase IDs matching VTU.ng exactly
  ];
}
```

**Validation Flow**:
```dart
Future<void> _validateCustomer() async {
  // 1. Call service layer
  final result = await service.validateBettingCustomer(
    _customerIdController.text.trim(),
    _selectedProvider!,
  );
  
  // 2. Store customer data from response
  if (result.success) {
    setState(() {
      _isValidated = true;
      _customerData = result.customerDetails; // ✅ Store full details
    });
    
    // 3. Extract and show customer name
    final customerName = result.customerDetails?['customer_name'];
    showSnackbar('Customer validated: $customerName');
  }
}
```

**Navigation to Summary**:
```dart
void _proceedToSummary() {
  // Extract customer name from stored data
  final customerName = _customerData?['customer_name'] ?? 
                       _customerData?['customer_username'] ?? 
                       'Customer';
  
  context.push('/bills/betting/summary', extra: {
    'provider': _selectedProvider!,
    'providerName': _bettingProviders.firstWhere(...)['name']!,
    'customerId': _customerIdController.text.trim(),
    'customerName': customerName,  // ✅ Pass actual name
    'amount': amount,
  });
}
```

### 2.3 Service Layer (`bill_payment_service.dart`)

**BillPaymentResult Model**:
```dart
class BillPaymentResult {
  final bool success;
  final String? transactionId;
  final String? reference;
  final String? error;
  final Map<String, dynamic>? customerDetails; // ✅ Added for validation
}
```

**Validation Method**:
```dart
Future<BillPaymentResult> validateBettingCustomer(
  String customerId,
  String serviceId,
) async {
  final callable = FirebaseFunctions.instance.httpsCallable('validateBillCustomer');
  
  // ✅ Correct parameter names for Cloud Function
  final result = await callable.call({
    'customer_id': customerId,
    'provider': serviceId,      // NOT 'service_id'
    'category': 'betting',      // NOT 'bill_category'
  });
  
  final data = result.data as Map<String, dynamic>;
  
  if (data['success'] == true) {
    // ✅ Safely convert Map<Object?, Object?> to Map<String, dynamic>
    final customerDetailsRaw = data['customer_details'];
    Map<String, dynamic>? customerDetails;
    
    if (customerDetailsRaw != null && customerDetailsRaw is Map) {
      customerDetails = Map<String, dynamic>.from(customerDetailsRaw as Map);
    }
    
    return BillPaymentResult(
      success: true,
      customerDetails: customerDetails,
    );
  }
}
```

**Payment Method**:
```dart
Future<BillPaymentResult> fundBettingWallet({
  required String serviceId,
  required String customerId,
  required double amount,
  required String pin,
  double? zealPointsToUse,
}) async {
  final callable = FirebaseFunctions.instance.httpsCallable('fundBettingWallet');
  
  final result = await callable.call({
    'service_id': serviceId,
    'customer_id': customerId,
    'amount': amount.toInt(),
    'pin': pin,
    if (zealPointsToUse != null && zealPointsToUse > 0) 
      'zealpoints_to_use': zealPointsToUse,
  });
  
  final data = result.data as Map<String, dynamic>;
  
  if (data['success'] == true) {
    return BillPaymentResult(
      success: true,
      transactionId: data['transaction_id'],
      reference: data['reference'],
    );
  }
}
```

### 2.4 Router Configuration

**Route Structure**:
```dart
GoRoute(
  path: 'betting',
  builder: (context, state) => const BettingBillScreen(),
  routes: [
    GoRoute(
      path: 'summary',
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>?;
        if (extra == null) {
          return const Scaffold(
            body: Center(child: Text('Invalid betting payment data')),
          );
        }
        return BettingPaymentSummaryScreen(
          provider: extra['provider'] as String,
          providerName: extra['providerName'] as String,
          customerId: extra['customerId'] as String,
          customerName: extra['customerName'] as String,
          amount: extra['amount'] as double,
        );
      },
    ),
  ],
),
```

---

## 3. Cloud Function Architecture

### 3.1 File Structure
```
functions/src/
├── billPayment/
│   ├── fundBettingWallet.ts
│   └── validateBillCustomer.ts
├── helpers/
│   ├── vtuNgClient.ts
│   ├── transactionHelpers.ts
│   ├── pinHelper.ts
│   └── adminAlerts.ts
└── webhooks/
    └── vtuNgWebhook.ts
```

### 3.2 VTU.ng Client (`vtuNgClient.ts`)

**Token Management**:
```typescript
export async function getVTUToken(): Promise<string> {
  const config = await getVTUConfig(); // From Firestore
  
  // Check if cached token is still valid (>1 day remaining)
  if (config.token && config.token_expiry) {
    const now = admin.firestore.Timestamp.now();
    const expiryDate = config.token_expiry.toDate();
    const oneDayInMs = 24 * 60 * 60 * 1000;
    
    if (expiryDate.getTime() - now.toDate().getTime() > oneDayInMs) {
      return config.token; // ✅ Use cached
    }
  }
  
  // Generate new token (expires in 7 days, refresh at 6)
  const response = await axios.post(
    `${VTU_BASE_URL}/jwt-auth/v1/token`,
    { username: config.username, password: config.password }
  );
  
  // Cache for 6 days
  await admin.firestore().collection('admin_settings').doc('vtu_ng').update({
    token: response.data.token,
    token_expiry: admin.firestore.Timestamp.fromDate(
      new Date(Date.now() + 6 * 24 * 60 * 60 * 1000)
    ),
  });
  
  return response.data.token;
}
```

**Customer Verification**:
```typescript
export async function verifyCustomer(
  customerId: string,
  serviceId: string,
  variationId?: string
): Promise<any> {
  const token = await getVTUToken();
  
  const response = await axios.post(
    `${VTU_BASE_URL}/api/v2/verify-customer`,
    {
      customer_id: customerId,
      service_id: serviceId,
      ...(variationId && { variation_id: variationId }),
    },
    { headers: { 'Authorization': `Bearer ${token}` } }
  );
  
  return response.data;
}
```

**Betting Fund**:
```typescript
export async function fundBettingAccount(
  requestId: string,
  customerId: string,
  serviceId: string,
  amount: number
): Promise<any> {
  const token = await getVTUToken();
  
  const response = await axios.post(
    `${VTU_BASE_URL}/api/v2/betting`,
    {
      request_id: requestId,  // ✅ Transaction ID from Firestore
      customer_id: customerId,
      service_id: serviceId,
      amount,
    },
    { headers: { 'Authorization': `Bearer ${token}` } }
  );
  
  return response.data;
}
```

### 3.3 Fund Betting Wallet Function

**Complete Flow**:
```typescript
export const fundBettingWallet = functions.https.onCall(
  async (data, context) => {
    // ========== STEP 1: AUTHENTICATION ==========
    if (!context.auth) {
      throw new functions.https.HttpsError('unauthenticated', '...');
    }
    const userId = context.auth.uid;
    
    // ========== STEP 2: INPUT VALIDATION ==========
    const { service_id, customer_id, amount, pin } = data;
    
    if (!service_id || !customer_id || !amount) {
      throw new functions.https.HttpsError('invalid-argument', '...');
    }
    
    if (amount < 100 || amount > 100000) {
      throw new functions.https.HttpsError('invalid-argument', 'Amount must be ₦100-₦100,000');
    }
    
    // ========== STEP 3: PIN VERIFICATION ==========
    const pinData = await getUserPINData(db, userId);
    
    if (!pinData) {
      throw new functions.https.HttpsError('failed-precondition', 'No PIN set');
    }
    
    if (isPINLocked(pinData)) {
      throw new functions.https.HttpsError('failed-precondition', 'PIN locked');
    }
    
    const isPINValid = await verifyPINHash(pin, pinData.pin_hash);
    
    if (!isPINValid) {
      await incrementFailedAttempts(db, userId);
      throw new functions.https.HttpsError('permission-denied', 'Incorrect PIN');
    }
    
    await resetFailedAttempts(db, userId);
    
    // ========== STEP 4: CUSTOMER VERIFICATION (Optional) ==========
    let customerName: string | undefined;
    
    try {
      const verifyResponse = await vtuVerifyCustomer(customer_id, service_id);
      
      if (verifyResponse.code === 'success' && verifyResponse.data) {
        customerName = verifyResponse.data.customer_name;
        
        // Check amount limits from verification
        const minAmount = verifyResponse.data.minimum_amount;
        const maxAmount = verifyResponse.data.maximum_amount;
        
        if (minAmount && amount < minAmount) {
          throw new functions.https.HttpsError('invalid-argument', 
            `Amount below minimum (₦${minAmount})`);
        }
      }
    } catch (verifyError) {
      console.warn('⚠️ Customer verification failed (continuing)');
    }
    
    // ========== STEP 5: PROFIT CALCULATION ==========
    const profit = await calculateProfit({
      bill_amount: amount,
      category: BillCategory.BETTING,
      provider: service_id,
    });
    
    // ========== STEP 6: BALANCE CHECK ==========
    const balanceCheck = await hasSufficientBalance(userId, profit.total_charged);
    
    if (!balanceCheck.sufficient) {
      throw new functions.https.HttpsError('failed-precondition',
        `Insufficient balance. Required: ₦${profit.total_charged}`);
    }
    
    // ========== STEP 7: CREATE TRANSACTION RECORD ==========
    const metadata: any = {
      service_id,
      customer_id,
      customer_name: customerName,
    };
    
    // ✅ Only include optional fields if they exist
    if (formattedPhone) {
      metadata.phone = formattedPhone;
    }
    
    const request: ProcessBillPaymentRequest = {
      user_id: userId,
      category: BillCategory.BETTING,
      provider: service_id,
      recipient: customer_id,
      amount,
      variation_code: service_id,
      metadata,
    };
    
    const transactionId = await createBillPaymentTransaction(
      request, 
      profit, 
      TransactionStatus.PROCESSING
    );
    
    // ========== STEP 8: DEBIT WALLET ==========
    const debitResult = await debitWallet({
      user_id: userId,
      amount: profit.total_charged,
      reference: transactionId,
      description: `Betting: ${service_id} - ${customer_id} ₦${amount}`,
    });
    
    // ========== STEP 9: CALL VTU.NG API ==========
    try {
      const vtuResponse = await vtuFundBetting(
        transactionId,  // ✅ Use as request_id
        customer_id,
        service_id,
        amount
      );
      
      const vtuOrderId = extractOrderId(vtuResponse);
      const vtuStatus = extractStatus(vtuResponse);
      
      // ========== 3-WAY VERIFICATION ==========
      // See Section 4 for details
      
    } catch (vtuError: any) {
      // ========== ERROR HANDLING ==========
      
      // Check if insufficient API balance
      if (isInsufficientBalanceError('VTU.ng', vtuError)) {
        const userPhone = await extractUserPhone(userId, {...});
        
        // ✅ Alert all admins
        sendInsufficientBalanceAlert({
          api_provider: 'VTU.ng',
          user_id: userId,
          user_phone: userPhone,
          transaction_type: `Betting - ${service_id}`,
          amount,
          error_code: vtuError.response?.data?.code || 'api_error',
          error_message: vtuError.message,
          transaction_id: transactionId,
        }).catch(console.error);
      }
      
      // Update transaction
      await updateBillPaymentTransaction(transactionId, {
        status: TransactionStatus.FAILED,
        error_message: vtuError.message,
      });
      
      // Refund wallet
      await refundWallet(userId, profit.total_charged, transactionId, '...');
      
      throw new functions.https.HttpsError('internal', 
        'Transaction failed. Your wallet has been refunded.');
    }
  }
);
```

---

## 4. 3-Way Security & Verification

### Purpose
Handles uncertain API responses to protect users and business from:
- Unrecognized response formats
- Network timeouts
- Ambiguous statuses

### Implementation

```typescript
// CASE 1: Recognized Success (completed-api)
if (isRecognizedSuccess(vtuResponse)) {
  await updateBillPaymentTransaction(transactionId, {
    status: TransactionStatus.COMPLETED,
    payscribe_reference: vtuOrderId,
    completed_at: admin.firestore.Timestamp.now(),
    metadata: {
      ...request.metadata,
      vtu_order_id: vtuOrderId,
      vtu_status: vtuStatus,
      awaiting_webhook_confirmation: true,  // ✅ Still waiting for webhook
    },
  });
  
  // Record profit
  await recordLedgerEntry(...);
  
  // Send success notification
  sendUserNotification(userId, 'Betting Wallet Funded', '...');
  
  return {
    success: true,
    transaction_id: transactionId,
    status: TransactionStatus.COMPLETED,
    requires_review: true,  // ✅ Webhook will finalize
  };
}

// CASE 2: Recognized Failure (refunded, insufficient_funds)
if (isRecognizedFailure(vtuResponse)) {
  const errorMsg = extractErrorMessage(vtuResponse);
  
  await updateBillPaymentTransaction(transactionId, {
    status: TransactionStatus.FAILED,
    error_message: errorMsg,
  });
  
  // Refund user immediately
  await refundWallet(userId, profit.total_charged, transactionId, errorMsg);
  
  throw new functions.https.HttpsError('internal', `Transaction failed: ${errorMsg}`);
}

// CASE 3: Processing Status (processing-api, queued-api)
if (isProcessingStatus(vtuResponse)) {
  await updateBillPaymentTransaction(transactionId, {
    status: TransactionStatus.PENDING,
    metadata: {
      awaiting_webhook_confirmation: true,
      requires_review: true,
    },
  });
  
  return {
    success: false,
    transaction_id: transactionId,
    status: TransactionStatus.PENDING,
    requires_review: true,
    error: 'Transaction is being processed. You will be notified.',
  };
}

// CASE 4: Unrecognized Response - Log for admin review
console.warn('⚠️ UNRECOGNIZED response format');

await logUnsupportedAPIResponse({
  bill_category: 'BETTING',
  provider: service_id,
  api_endpoint: '/api/v2/betting',
  request_payload: { request_id, customer_id, service_id, amount },
  response_payload: vtuResponse,
  transaction_id: transactionId,
  user_id: userId,
  amount,
  reason: 'unrecognized_response_format',
});

await updateBillPaymentTransaction(transactionId, {
  status: TransactionStatus.PENDING,
  metadata: {
    requires_review: true,
    review_reason: 'unrecognized_api_response',
    awaiting_admin_action: true,
  },
});

return {
  success: false,
  transaction_id: transactionId,
  status: TransactionStatus.PENDING,
  requires_review: true,
  error: 'Transaction is under review. You will be notified once verified.',
};
```

### Response Checkers

```typescript
export function isRecognizedSuccess(response: any): boolean {
  const successCodes = ['success'];
  const successMessages = ['ORDER COMPLETED', 'Customer Details Retrieved'];
  const successStatuses = ['completed-api'];
  
  return response?.code === 'success' && (
    successMessages.some(msg => response.message?.includes(msg)) ||
    successStatuses.includes(response.data?.status)
  );
}

export function isRecognizedFailure(response: any): boolean {
  const failureCodes = [
    'insufficient_funds', 'missing_fields', 'invalid_field',
    'order_failed', 'failure', ...
  ];
  const failureMessages = ['ORDER REFUNDED', 'ORDER FAILED', 'ORDER CANCELLED'];
  const failureStatuses = ['refunded', 'failed', 'cancelled'];
  
  return failureCodes.includes(response?.code) ||
         failureMessages.some(msg => response.message?.includes(msg)) ||
         failureStatuses.includes(response.data?.status);
}

export function isProcessingStatus(response: any): boolean {
  const processingMessages = ['ORDER PROCESSING', 'ORDER QUEUED', ...];
  const processingStatuses = ['processing-api', 'queued-api', 'initiated-api', ...];
  
  return processingMessages.some(msg => response.message?.includes(msg)) ||
         processingStatuses.includes(response.data?.status);
}
```

---

## 5. Admin Alert System

### Purpose
Immediately notify all admins when API balance is insufficient.

### Components

#### 5.1 Alert Detection (`adminAlerts.ts`)

```typescript
export function isInsufficientBalanceError(
  apiProvider: 'VTU.ng' | 'Payscribe',
  error: any
): boolean {
  if (apiProvider === 'VTU.ng') {
    // ✅ Check response.data.code FIRST (axios error structure)
    const code = error.response?.data?.code || error.data?.code || error.code;
    const message = error.response?.data?.message || error.message || '';
    
    return code === 'insufficient_funds' || 
           code === 'wallet_error' ||
           message.toLowerCase().includes('insufficient');
  } else {
    // Payscribe checks status code 410
    const statusCode = error.response?.status || error.status_code;
    return statusCode === 410 ||
           error.message?.toLowerCase().includes('insufficient');
  }
}
```

#### 5.2 Alert Sending

```typescript
export async function sendInsufficientBalanceAlert(
  alert: InsufficientBalanceAlert
): Promise<void> {
  // Get all admins
  const adminsSnapshot = await db.collection('users')
    .where('role', '==', 'admin')
    .get();
  
  const adminIds = adminsSnapshot.docs.map(doc => doc.id);
  
  // Create Firestore record
  const alertData: any = {
    type: 'api_insufficient_balance',
    severity: 'critical',
    api_provider: alert.api_provider,
    user_id: alert.user_id,
    transaction_type: alert.transaction_type,
    amount: alert.amount,
    error_code: alert.error_code,
    error_message: alert.error_message,
    created_at: admin.firestore.Timestamp.now(),
    resolved: false,
    notified_admins: adminIds,
  };
  
  // ✅ Only add optional fields if they exist
  if (alert.user_phone) alertData.user_phone = alert.user_phone;
  if (alert.transaction_id) alertData.transaction_id = alert.transaction_id;
  
  await db.collection('admin_alerts').add(alertData);
  
  // Send FCM to all admins
  const notificationPromises = adminsSnapshot.docs.map(async (adminDoc) => {
    const fcmToken = adminDoc.data().fcm_token || adminDoc.data().fcmToken;
    
    if (!fcmToken) return;
    
    await admin.messaging().send({
      token: fcmToken,
      notification: {
        title: `🚨 ${alert.api_provider} Balance Low!`,
        body: `User ${alert.user_phone || alert.user_id} failed to purchase ₦${alert.amount.toLocaleString()} - ${alert.error_code}`,
      },
      data: {
        type: 'api_insufficient_balance',
        api_provider: alert.api_provider,
        user_id: alert.user_id,
        amount: alert.amount.toString(),
      },
      android: {
        priority: 'high',
        notification: {
          channelId: 'critical_alerts',
          priority: 'max',
        },
      },
    });
  });
  
  await Promise.allSettled(notificationPromises);
}
```

#### 5.3 User Info Extraction

```typescript
export async function extractUserPhone(
  userId: string,
  transactionData?: any
): Promise<string | undefined> {
  try {
    const doc = await db.collection('users').doc(userId).get();
    if (doc.exists) {
      const userData = doc.data();
      // ✅ Fallback: phone → email → transaction data
      return userData?.phone || userData?.phoneNumber || userData?.email || 
             transactionData?.phone || transactionData?.recipient;
    }
    return transactionData?.phone || transactionData?.recipient;
  } catch (error) {
    return transactionData?.phone || transactionData?.recipient;
  }
}
```

---

## 6. Dynamic UI Components

### 6.1 Reusable Summary Screen

All bill payment types (airtime, data, electricity, cable, betting) use the **same** `PurchaseSummaryScreen` component with different parameters.

**Betting Implementation**:
```dart
BettingPaymentSummaryScreen extends PurchaseSummaryScreen {
  // Just passes betting-specific data to parent
  BettingPaymentSummaryScreen({
    required String provider,
    required String providerName,
    required String customerId,
    required String customerName,
    required double amount,
  }) : super(
    type: 'betting',
    provider: provider,
    amount: amount,
    customerName: customerName,
    // ... betting-specific fields
  );
}
```

**Key UI Features**:
1. **Service Type Header**: Icon + Title (dynamic based on type)
2. **Amount Display**: Large, centered, formatted
3. **Detail Rows**: Icon + Label + Value (dynamic list)
4. **ZealPoints Widget**: Discount calculation
5. **PIN Entry**: 4-digit secure input
6. **Confirm Button**: Disabled until PIN complete

### 6.2 Detail Rows (Dynamic)

```dart
List<Widget> _buildDynamicDetailRows(bool isDark) {
  final List<Widget> rows = [];
  
  // Provider (for most bill types)
  if (widget.provider != null) {
    rows.add(_DetailRow(
      icon: Icons.business,
      label: 'Provider',
      value: _formatProviderName(widget.provider!),
      isDark: isDark,
    ));
  }
  
  // Network (for airtime/data)
  if (widget.network != null) {
    rows.add(_DetailRow(
      icon: Icons.network_cell,
      label: 'Network',
      value: widget.network!.displayName,
      isDark: isDark,
    ));
  }
  
  // Customer ID (for betting)
  if (widget.type == 'betting') {
    rows.add(_DetailRow(
      icon: Icons.person,
      label: 'Customer ID',
      value: widget.customerId,
      isDark: isDark,
    ));
  }
  
  // Always show wallet balance
  rows.add(_DetailRow(
    icon: Icons.account_balance_wallet,
    label: 'Wallet Balance',
    value: ref.watch(accountBalanceProvider).when(...),
    isDark: isDark,
  ));
  
  return rows;
}
```

---

## 7. Error Handling & User Experience

### 7.1 Error Types & Responses

| Error Type | Action | User Message |
|------------|--------|--------------|
| Invalid Customer ID | Show error, stay on screen | "Customer not found" |
| Insufficient User Balance | Block transaction | "Insufficient balance. Required: ₦X" |
| Insufficient API Balance | Refund + Alert admins | "Transaction failed. Wallet refunded" |
| PIN Incorrect | Increment attempts, clear PIN | "Incorrect PIN. X attempts remaining" |
| PIN Locked | Block transaction | "PIN locked. Try again later" |
| Network Error | Retry or fail | "Connection error. Try again" |
| Unrecognized Response | Mark PENDING, log | "Under review. You'll be notified" |

### 7.2 Refund Process

```typescript
export async function refundWallet(
  userId: string,
  amount: number,
  reference: string,
  description: string
): Promise<void> {
  // Credit user wallet
  const walletRef = db.collection('wallets').doc(userId);
  
  await db.runTransaction(async (transaction) => {
    const walletDoc = await transaction.get(walletRef);
    const currentBalance = walletDoc.data()?.balance || 0;
    
    transaction.update(walletRef, {
      balance: currentBalance + amount,
      updated_at: admin.firestore.Timestamp.now(),
    });
    
    // Record transaction
    const transactionRef = db.collection('wallet_transactions').doc();
    transaction.set(transactionRef, {
      user_id: userId,
      type: WalletTransactionType.CREDIT,
      amount,
      reference,
      description,
      status: TransactionStatus.COMPLETED,
      created_at: admin.firestore.Timestamp.now(),
    });
  });
  
  console.log(`Wallet credited: ${userId} +${amount}`);
}
```

---

## 8. Data Flow Diagram

```
┌─────────────────────────────────────────────────────────────────┐
│                         USER JOURNEY                             │
└─────────────────────────────────────────────────────────────────┘

1. Select Provider
   BettingBillScreen → Dropdown (Bet9ja, SportyBet, etc.)
   
2. Enter Customer ID
   TextField → "08107760478"
   
3. Validate Customer
   ↓ Flutter Service
   ↓ validateBillCustomer Cloud Function
   ↓ VTU.ng API: POST /api/v2/verify-customer
   ↓ Response: { customer_name, min_amount, max_amount }
   ↓ Display: "Customer validated: John Doe"
   
4. Enter Amount
   TextField → ₦1000 (validated against min/max)
   
5. Navigate to Summary
   Router → BettingPaymentSummaryScreen
   Display: Provider, Customer ID, Name, Amount, Balance
   
6. Enter PIN
   4-digit input → "1234"
   Button enabled → Tap "Confirm Purchase"
   
7. Process Payment
   ↓ fundBettingWallet Cloud Function
   ├─ Verify PIN (bcrypt hash)
   ├─ Calculate profit (platform markup + API discount)
   ├─ Check user balance (₦1010 required for ₦1000 bill)
   ├─ Create transaction record (Firestore)
   ├─ Debit wallet (₦1010)
   ├─ Call VTU.ng API: POST /api/v2/betting
   │  Request: { request_id, customer_id, service_id, amount: 1000 }
   │  
   ├─ 3-WAY VERIFICATION:
   │  ├─ Success? → Mark COMPLETED, record profit, notify user
   │  ├─ Failure? → Mark FAILED, refund ₦1010, check if API error → alert admins
   │  ├─ Processing? → Mark PENDING, await webhook
   │  └─ Unknown? → Mark PENDING, log for admin review
   │
   └─ Return response to Flutter
   
8. Show Result
   Success: Navigate to Receipt → /bills/receipt/{transactionId}
   Failure: Show error → "Transaction failed. Wallet refunded."
   
9. Webhook (Async)
   VTU.ng → POST /vtuNgWebhook
   Verify HMAC signature
   Update transaction: PENDING → COMPLETED/REFUNDED
   Send notification if status changed
```

---

## Key Takeaways for Template

1. ✅ **Parameter Names Matter**: VTU.ng expects exact names (`service_id` not `serviceId`)
2. ✅ **Case Sensitivity**: Provider IDs must match exactly (`Bet9ja` not `bet9ja`)
3. ✅ **Firestore Undefined**: Never set `undefined` values, check before adding
4. ✅ **Error Structure**: Axios errors have `response.data.code`, not `error.code`
5. ✅ **3-Way Security**: Always handle success, failure, processing, and unknown
6. ✅ **Admin Alerts**: Detect API issues and notify immediately
7. ✅ **Dynamic UI**: Reuse components, pass type-specific data
8. ✅ **Refunds**: Always refund on failure, protect user funds
9. ✅ **Webhooks**: Use for final confirmation, handle async updates
10. ✅ **Transaction ID**: Use Firestore doc ID as `request_id` for tracking

---

This architecture is now the **template** for all VTU.ng integrations (airtime, data, electricity, cable, etc.)
