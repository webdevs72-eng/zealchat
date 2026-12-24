# ZealChat Bill Payment System Architecture

## Table of Contents
1. [System Overview](#system-overview)
2. [Architecture Diagram](#architecture-diagram)
3. [Technology Stack](#technology-stack)
4. [Provider System](#provider-system)
5. [Transaction Flow](#transaction-flow)
6. [Backend API Integration](#backend-api-integration)
7. [Data Models](#data-models)
8. [State Management](#state-management)
9. [Security & Permissions](#security--permissions)
10. [File Structure](#file-structure)
11. [Admin Controls](#admin-controls)
12. [Error Handling](#error-handling)
13. [Testing Guide](#testing-guide)

---

## System Overview

ZealChat's bill payment system is a **dynamic, multi-provider payment platform** that allows users to purchase:
- Airtime (all Nigerian networks)
- Data bundles
- Cable TV subscriptions (DStv, GOtv, Startimes)
- Electricity tokens (prepaid/postpaid)
- Betting wallet top-ups

### Key Features
- **Dynamic Provider Switching**: Admin can switch between payment providers in real-time
- **Multi-Provider Support**: Currently supports Payscribe (production) and VTU.ng (draft)
- **Railway Backend**: All transactions processed through Railway Express API
- **Type-Safe Models**: Freezed models for immutability and type safety
- **Reactive State**: Riverpod for state management
- **Wallet Integration**: Auto-debit from user wallet with refund on failure
- **Transaction History**: Complete audit trail with status tracking

---

## Architecture Diagram

```
┌─────────────────────────────────────────────────────────────────┐
│                         FLUTTER APP                              │
├─────────────────────────────────────────────────────────────────┤
│                                                                   │
│  ┌────────────────┐  ┌────────────────┐  ┌────────────────┐    │
│  │   UI Screens   │  │    Riverpod    │  │  Freezed Models│    │
│  │   (9 screens)  │◄─┤   Providers    │◄─┤   (Type-Safe)  │    │
│  └────────┬───────┘  └────────┬───────┘  └────────────────┘    │
│           │                   │                                  │
│           └───────────┬───────┘                                  │
│                       ▼                                          │
│           ┌───────────────────────┐                             │
│           │   Service Layer       │                             │
│           ├───────────────────────┤                             │
│           │ BillPaymentService    │                             │
│           │ ProviderService       │                             │
│           │ TransactionService    │                             │
│           └───────────┬───────────┘                             │
│                       │                                          │
│                       ▼                                          │
│           ┌───────────────────────┐                             │
│           │  RailwayApiService    │                             │
│           │  (HTTP Client +       │                             │
│           │   Firebase Auth)      │                             │
│           └───────────┬───────────┘                             │
└───────────────────────┼─────────────────────────────────────────┘
                        │
                        │ HTTPS + Firebase Auth Token
                        │
┌───────────────────────▼─────────────────────────────────────────┐
│              RAILWAY EXPRESS BACKEND                             │
│       https://zealchat-production.up.railway.app                 │
├─────────────────────────────────────────────────────────────────┤
│                                                                   │
│  ┌────────────────────────────────────────────────────────┐    │
│  │            Bill Payment Router                          │    │
│  │          /api/v1/bills/*                                │    │
│  └────────┬──────────────────────────────────────┬────────┘    │
│           │                                       │              │
│           ▼                                       ▼              │
│  ┌─────────────────┐                   ┌──────────────────┐    │
│  │ Provider Manager│                   │  Wallet Service  │    │
│  │ (Dynamic Select)│                   │  (Debit/Refund)  │    │
│  └────────┬────────┘                   └──────────────────┘    │
│           │                                                      │
│    ┌──────┴──────┐                                              │
│    ▼             ▼                                               │
│ ┌──────────┐ ┌──────────┐                                      │
│ │Payscribe │ │ VTU.ng   │                                      │
│ │  (Prod)  │ │ (Draft)  │                                      │
│ └──────────┘ └──────────┘                                      │
│                                                                   │
└─────────────────────────────────────────────────────────────────┘
                        │
                        ▼
┌─────────────────────────────────────────────────────────────────┐
│                      FIRESTORE DATABASE                          │
├─────────────────────────────────────────────────────────────────┤
│                                                                   │
│  ┌────────────────────────────────────────────────────────┐    │
│  │  billPaymentConfig/                                     │    │
│  │    providers/                                           │    │
│  │      ├─ payscribe (enabled: true, priority: 1)         │    │
│  │      └─ vtung (enabled: false, priority: 2)            │    │
│  │                                                          │    │
│  │  billPaymentTransactions/                               │    │
│  │    └─ {transactionId}/                                  │    │
│  │         ├─ userId                                       │    │
│  │         ├─ type (airtime/data/cable/electricity/...)   │    │
│  │         ├─ amount                                       │    │
│  │         ├─ status (pending/completed/failed)           │    │
│  │         ├─ provider                                     │    │
│  │         ├─ timestamp                                    │    │
│  │         └─ metadata {...}                               │    │
│  └────────────────────────────────────────────────────────┘    │
│                                                                   │
└─────────────────────────────────────────────────────────────────┘
```

---

## Technology Stack

### Frontend (Flutter)
- **Framework**: Flutter 3.x
- **State Management**: Riverpod 2.x
- **Code Generation**: Freezed + json_serializable
- **HTTP Client**: Dio (via RailwayApiService)
- **Authentication**: Firebase Auth
- **Database**: Cloud Firestore

### Backend (Railway)
- **Framework**: Express.js
- **Runtime**: Node.js
- **Hosting**: Railway.app
- **Base URL**: `https://zealchat-production.up.railway.app`

### Payment Providers
- **Payscribe**: Production provider (priority 1)
- **VTU.ng**: Draft provider (priority 2, disabled by default)

---

## Provider System

### Dynamic Provider Selection

The system uses a **config-driven provider selection** mechanism:

```dart
// Firestore: billPaymentConfig/providers/{providerId}
{
  "id": "payscribe",
  "name": "Payscribe",
  "enabled": true,
  "priority": 1,
  "isDraft": false,
  "config": {
    "baseUrl": "https://api.payscribe.ng",
    "apiKey": "***",
    "features": ["airtime", "data", "cable", "electricity", "betting"]
  }
}
```

### Provider Enum
```dart
enum PaymentProvider {
  payscribe,  // Production
  vtung;      // Draft only
}
```

### Provider Switching Logic

1. **Admin Action**: Admin selects provider in Admin API Settings screen
2. **Firestore Update**: Provider config updated in `billPaymentConfig/providers`
3. **Backend Detection**: Railway backend reads active provider from Firestore
4. **Transaction Routing**: All new transactions use the active provider
5. **No App Restart**: Changes take effect immediately

### Adding New Providers

To add a new provider:

1. **Backend**: Create provider implementation file in `src/services/bill-payments/providers/{provider}.js`
2. **Frontend**: Add enum value to `PaymentProvider` in `lib/features/bill_payments/models/bill_payment_models.dart`
3. **Firestore**: Add provider config document to `billPaymentConfig/providers/{providerId}`
4. **Regenerate**: Run `dart run build_runner build --delete-conflicting-outputs`

---

## Transaction Flow

### Complete Purchase Flow (Airtime Example)

```
┌──────────┐
│   USER   │
└────┬─────┘
     │ 1. Enters phone + amount
     ▼
┌─────────────────────────┐
│  Airtime Purchase Screen│
└────┬────────────────────┘
     │ 2. Taps "Purchase"
     ▼
┌─────────────────────────┐
│  BillPaymentService     │
│  .purchaseAirtime()     │
└────┬────────────────────┘
     │ 3. POST /api/v1/bills/purchaseAirtime
     │    { phone, amount, network, userId }
     ▼
┌──────────────────────────────────────────┐
│         RAILWAY BACKEND                   │
├──────────────────────────────────────────┤
│ 4. Validate request                      │
│ 5. Check user wallet balance             │
│ 6. Debit wallet (pending transaction)    │
│ 7. Get active provider from Firestore    │
│ 8. Call provider API (Payscribe/VTU.ng)  │
│ 9. Process provider response             │
│                                           │
│    ┌──────────────┬──────────────┐       │
│    │   SUCCESS    │    FAILURE   │       │
│    ├──────────────┼──────────────┤       │
│    │ Update wallet│ Refund wallet│       │
│    │ Save txn     │ Save txn     │       │
│    │ Return data  │ Return error │       │
│    └──────┬───────┴──────┬───────┘       │
└───────────┼──────────────┼───────────────┘
            │              │
            ▼              ▼
┌───────────────────────────────────────┐
│      FIRESTORE UPDATE                 │
│  billPaymentTransactions/{txnId}      │
│    - status: completed/failed         │
│    - provider: payscribe              │
│    - providerReference: xxx           │
│    - timestamp: 2024-01-15T...        │
└───────────┬───────────────────────────┘
            │
            ▼
┌───────────────────────────────────────┐
│    FLUTTER APP RESPONSE               │
│  PurchaseResult(                      │
│    success: true/false,               │
│    message: "...",                    │
│    transaction: {...}                 │
│  )                                    │
└───────────┬───────────────────────────┘
            │
            ▼
┌───────────────────────────────────────┐
│    UI FEEDBACK                        │
│  - Success dialog with receipt        │
│  - Or error message                   │
│  - Navigate to transaction history    │
└───────────────────────────────────────┘
```

### Transaction States

| Status | Description | User Action |
|--------|-------------|-------------|
| `pending` | Transaction initiated, wallet debited | Wait |
| `processing` | Sent to provider, awaiting response | Wait |
| `completed` | Successfully processed by provider | View receipt |
| `failed` | Provider rejected, wallet refunded | Retry |
| `cancelled` | User cancelled before submission | - |

---

## Backend API Integration

### Base Configuration

```dart
// lib/core/config/api_config.dart
class ApiConfig {
  static const String baseUrl = 'https://zealchat-production.up.railway.app';
  static const String apiVersion = 'v1';
}
```

### RailwayApiService

Handles all HTTP requests with automatic Firebase Auth token injection:

```dart
// Auto-adds Authorization header
final token = await user.getIdToken();
options.headers['Authorization'] = 'Bearer $token';
```

### Bill Payment Endpoints

#### Purchase Endpoints

| Endpoint | Method | Purpose |
|----------|--------|---------|
| `/api/v1/bills/purchaseAirtime` | POST | Buy airtime |
| `/api/v1/bills/purchaseData` | POST | Buy data bundle |
| `/api/v1/bills/purchaseCable` | POST | Pay cable TV |
| `/api/v1/bills/purchaseElectricity` | POST | Buy electricity token |
| `/api/v1/bills/purchaseBetting` | POST | Fund betting wallet |

#### Query Endpoints

| Endpoint | Method | Purpose |
|----------|--------|---------|
| `/api/v1/bills/getDataPlans` | GET | List data plans by network |
| `/api/v1/bills/getCablePlans` | GET | List cable packages by provider |
| `/api/v1/bills/validateCustomer` | POST | Verify meter/smartcard number |
| `/api/v1/bills/verifyTransaction` | GET | Check transaction status |

### Request/Response Examples

#### Purchase Airtime Request
```json
POST /api/v1/bills/purchaseAirtime
{
  "userId": "user123",
  "phone": "08012345678",
  "amount": 1000,
  "network": "MTN"
}
```

#### Purchase Airtime Response (Success)
```json
{
  "success": true,
  "message": "Airtime purchase successful",
  "transaction": {
    "id": "txn_abc123",
    "status": "completed",
    "provider": "payscribe",
    "providerReference": "PSC123456789",
    "amount": 1000,
    "phone": "08012345678",
    "timestamp": "2024-01-15T10:30:00Z"
  }
}
```

#### Purchase Airtime Response (Failure)
```json
{
  "success": false,
  "message": "Transaction failed. Your wallet has been refunded.",
  "error": {
    "code": "PROVIDER_ERROR",
    "details": "Insufficient balance on provider"
  }
}
```

---

## Data Models

All models use Freezed for immutability and type safety.

### Core Models

#### BillPaymentTransaction
```dart
@freezed
class BillPaymentTransaction with _$BillPaymentTransaction {
  const factory BillPaymentTransaction({
    required String id,
    required String userId,
    required BillType type,
    required double amount,
    required TransactionStatus status,
    required PaymentProvider provider,
    required DateTime timestamp,
    String? providerReference,
    String? phone,              // For airtime/data
    String? meterNumber,        // For electricity
    String? smartcard,          // For cable
    String? customerId,         // Generic customer ID
    Map<String, dynamic>? metadata,
  }) = _BillPaymentTransaction;

  factory BillPaymentTransaction.fromJson(Map<String, dynamic> json) =>
      _$BillPaymentTransactionFromJson(json);
}
```

#### DataPlan
```dart
@freezed
class DataPlan with _$DataPlan {
  const factory DataPlan({
    required String planId,     // NOT 'id'
    required String name,
    required double amount,     // NOT 'price'
    required String validity,
    required NetworkProvider network,
    String? description,
  }) = _DataPlan;

  factory DataPlan.fromJson(Map<String, dynamic> json) =>
      _$DataPlanFromJson(json);
}
```

#### CablePackage
```dart
@freezed
class CablePackage with _$CablePackage {
  const factory CablePackage({
    required String packageId,  // NOT 'id'
    required String name,
    required double amount,     // NOT 'price'
    required CableProvider provider,
    String? description,
  }) = _CablePackage;

  factory CablePackage.fromJson(Map<String, dynamic> json) =>
      _$CablePackageFromJson(json);
}
```

#### CustomerValidation
```dart
@freezed
class CustomerValidation with _$CustomerValidation {
  const factory CustomerValidation({
    required bool valid,
    required String customerId,
    String? customerName,
    String? customerAddress,    // NOT 'address'
    Map<String, dynamic>? additionalInfo,
  }) = _CustomerValidation;

  factory CustomerValidation.fromJson(Map<String, dynamic> json) =>
      _$CustomerValidationFromJson(json);
}
```

#### PurchaseResult
```dart
@freezed
class PurchaseResult with _$PurchaseResult {
  const factory PurchaseResult({
    required bool success,
    required String message,
    BillPaymentTransaction? transaction,
    String? errorCode,
  }) = _PurchaseResult;

  factory PurchaseResult.fromJson(Map<String, dynamic> json) =>
      _$PurchaseResultFromJson(json);
}
```

### Enums

```dart
enum BillType {
  airtime,
  data,
  cable,
  electricity,
  betting,
}

enum TransactionStatus {
  pending,
  processing,
  completed,
  failed,
  cancelled,
}

enum PaymentProvider {
  payscribe,
  vtung,
}

enum NetworkProvider {
  mtn,
  glo,
  airtel,
  ninemobile,
}

enum CableProvider {
  dstv,
  gotv,
  startimes,
}

enum ElectricityProvider {
  ekedc,
  ikedc,
  aedc,
  phed,
  ibedc,
}
```

### Generating Models

After modifying any Freezed model:

```bash
dart run build_runner build --delete-conflicting-outputs
```

This generates:
- `.freezed.dart` files (immutable classes, copyWith, etc.)
- `.g.dart` files (JSON serialization)

---

## State Management

### Riverpod Providers

#### BillPaymentService Provider
```dart
final billPaymentServiceProvider = Provider<BillPaymentService>((ref) {
  final railwayApi = ref.watch(railwayApiServiceProvider);
  return BillPaymentService(railwayApi);
});
```

#### Provider Service Provider
```dart
final providerServiceProvider = Provider<ProviderService>((ref) {
  final railwayApi = ref.watch(railwayApiServiceProvider);
  return ProviderService(railwayApi);
});
```

#### Transaction Service Provider
```dart
final transactionServiceProvider = Provider<TransactionService>((ref) {
  final railwayApi = ref.watch(railwayApiServiceProvider);
  return TransactionService(railwayApi);
});
```

#### Data Plans Provider (AsyncNotifier)
```dart
final dataPlansProvider = FutureProvider.family<List<DataPlan>, NetworkProvider>(
  (ref, network) async {
    final service = ref.watch(providerServiceProvider);
    return service.getDataPlans(network);
  },
);
```

#### Transaction History Provider
```dart
final transactionHistoryProvider = StreamProvider.family<List<BillPaymentTransaction>, String>(
  (ref, userId) {
    final service = ref.watch(transactionServiceProvider);
    return service.getUserTransactions(userId);
  },
);
```

### Usage in Screens

```dart
class AirtimePurchaseScreen extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final billService = ref.watch(billPaymentServiceProvider);
    
    return ElevatedButton(
      onPressed: () async {
        final result = await billService.purchaseAirtime(
          phone: phoneController.text,
          amount: double.parse(amountController.text),
          network: selectedNetwork,
        );
        
        if (result.success) {
          // Show success dialog
        } else {
          // Show error
        }
      },
      child: Text('Purchase'),
    );
  }
}
```

---

## Security & Permissions

### Firestore Security Rules

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    
    // Helper functions
    function isAuthenticated() {
      return request.auth != null;
    }
    
    function isAdmin() {
      return isAuthenticated() && 
             get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role == 'admin';
    }
    
    function isOwner(userId) {
      return isAuthenticated() && request.auth.uid == userId;
    }
    
    // Bill payment configuration (admin-only write)
    match /billPaymentConfig/{document=**} {
      allow read: if isAuthenticated();
      allow write: if isAdmin();
    }
    
    // Bill payment transactions
    match /billPaymentTransactions/{transactionId} {
      allow read: if isAuthenticated() && 
                     (isOwner(resource.data.userId) || isAdmin());
      allow create: if isAuthenticated() && isOwner(request.resource.data.userId);
      allow update: if isAdmin(); // Only admin can update transaction status
      allow delete: if false; // Transactions cannot be deleted
    }
  }
}
```

### Deployment

```bash
# Authenticate
firebase login --reauth

# Deploy rules
firebase deploy --only firestore:rules

# Verify deployment
firebase firestore:rules
```

### Authentication Flow

1. User authenticates via Firebase Auth
2. Flutter app obtains ID token: `await user.getIdToken()`
3. RailwayApiService injects token in Authorization header
4. Railway backend verifies token with Firebase Admin SDK
5. Backend extracts `userId` from token for all operations

---

## File Structure

```
lib/
├── core/
│   ├── config/
│   │   └── api_config.dart                    # API base URLs
│   └── services/
│       └── railway_api_service.dart           # HTTP client + Auth
│
├── features/
│   ├── bill_payments/
│   │   ├── constants/
│   │   │   ├── bill_payment_constants.dart    # Static data, colors
│   │   │   ├── network_constants.dart         # Network provider info
│   │   │   ├── cable_constants.dart           # Cable provider info
│   │   │   └── electricity_constants.dart     # Electricity provider info
│   │   │
│   │   ├── models/
│   │   │   ├── bill_payment_models.dart       # Core models + enums
│   │   │   ├── bill_payment_models.freezed.dart
│   │   │   ├── bill_payment_models.g.dart
│   │   │   ├── transaction_models.dart        # Transaction models
│   │   │   ├── transaction_models.freezed.dart
│   │   │   ├── transaction_models.g.dart
│   │   │   ├── purchase_result.dart           # Result wrapper
│   │   │   ├── purchase_result.freezed.dart
│   │   │   ├── purchase_result.g.dart
│   │   │   ├── bill_provider_config.dart      # Provider config
│   │   │   ├── bill_provider_config.freezed.dart
│   │   │   └── bill_provider_config.g.dart
│   │   │
│   │   ├── services/
│   │   │   ├── bill_payment_service.dart      # Purchase operations
│   │   │   ├── provider_service.dart          # Provider queries
│   │   │   └── transaction_service.dart       # Transaction history
│   │   │
│   │   └── screens/
│   │       ├── bill_payment_screen.dart       # Main menu
│   │       ├── airtime_purchase_screen.dart   # Airtime UI
│   │       ├── data_purchase_screen.dart      # Data UI
│   │       ├── cable_purchase_screen.dart     # Cable UI
│   │       ├── electricity_purchase_screen.dart # Electricity UI
│   │       ├── betting_purchase_screen.dart   # Betting UI
│   │       ├── transaction_history_screen.dart # History list
│   │       ├── transaction_detail_screen.dart  # Detail view
│   │       └── transaction_receipt_screen.dart # Receipt/invoice
│   │
│   └── admin/
│       ├── models/
│       │   ├── carousel_ad.dart               # Carousel ad model
│       │   ├── carousel_ad.freezed.dart
│       │   └── carousel_ad.g.dart
│       ├── providers/
│       │   └── carousel_provider.dart         # Carousel state
│       └── screens/
│           └── admin_api_settings_screen.dart # Provider switcher
│
└── routes/
    └── router.dart                            # Route definitions
```

### Key Files by Responsibility

| Responsibility | File |
|----------------|------|
| HTTP requests | `railway_api_service.dart` |
| Purchase logic | `bill_payment_service.dart` |
| Provider queries | `provider_service.dart` |
| Transaction history | `transaction_service.dart` |
| Data models | `bill_payment_models.dart` |
| Provider switching | `admin_api_settings_screen.dart` |
| Airtime UI | `airtime_purchase_screen.dart` |
| Data UI | `data_purchase_screen.dart` |

---

## Admin Controls

### Admin API Settings Screen

**Location**: `lib/features/admin/screens/admin_api_settings_screen.dart`

**Features**:
- View all available payment providers
- Enable/disable providers
- Set provider priority
- Mark providers as draft (testing mode)
- Real-time updates via Firestore

**UI Components**:
```dart
// Provider selector dropdown
DropdownButton<PaymentProvider>(
  value: selectedProvider,
  items: PaymentProvider.values.map((provider) {
    return DropdownMenuItem(
      value: provider,
      child: Text(provider.displayName),
    );
  }).toList(),
  onChanged: (value) => _updateProvider(value),
)

// Provider status card
Card(
  child: ListTile(
    title: Text('Payscribe'),
    subtitle: Text('Production • Enabled'),
    trailing: Switch(
      value: providerConfig.enabled,
      onChanged: _toggleProvider,
    ),
  ),
)
```

**Provider Update Flow**:
1. Admin selects new provider from dropdown
2. App calls `providerService.updateActiveProvider(provider)`
3. Service updates `billPaymentConfig/providers/{providerId}`
4. Backend detects change on next transaction
5. All new transactions use the updated provider

### Admin Permissions

Admins are identified by `role: 'admin'` in their user document:

```javascript
// Firestore: users/{userId}
{
  "uid": "admin123",
  "email": "admin@zealchat.com",
  "role": "admin",  // Required for admin access
  "createdAt": "2024-01-01T00:00:00Z"
}
```

---

## Error Handling

### Error Types

#### Client-Side Errors
- **Validation Errors**: Invalid phone, amount, etc.
- **Network Errors**: No internet connection
- **Authentication Errors**: Token expired, not logged in

#### Server-Side Errors
- **Provider Errors**: Provider API down, insufficient balance
- **Business Logic Errors**: Insufficient wallet balance, invalid customer ID
- **System Errors**: Database errors, timeout

### Error Response Format

```json
{
  "success": false,
  "message": "Human-readable error message",
  "error": {
    "code": "ERROR_CODE",
    "details": "Technical details",
    "field": "fieldName" // Optional, for validation errors
  }
}
```

### Common Error Codes

| Code | Meaning | User Action |
|------|---------|-------------|
| `INSUFFICIENT_BALANCE` | User wallet balance too low | Fund wallet |
| `INVALID_CUSTOMER_ID` | Meter/smartcard not found | Check number |
| `PROVIDER_ERROR` | Provider API failed | Try again later |
| `NETWORK_ERROR` | No internet connection | Check connection |
| `VALIDATION_ERROR` | Invalid input | Correct input |
| `AUTH_ERROR` | Not authenticated | Log in again |

### Error Handling Example

```dart
Future<PurchaseResult> purchaseAirtime({
  required String phone,
  required double amount,
  required NetworkProvider network,
}) async {
  try {
    final response = await _railwayApi.post(
      '/bills/purchaseAirtime',
      data: {
        'phone': phone,
        'amount': amount,
        'network': network.name,
        'userId': _railwayApi.currentUserId,
      },
    );

    return PurchaseResult.fromJson(response.data);
    
  } on DioException catch (e) {
    if (e.response != null) {
      // Server returned error response
      return PurchaseResult(
        success: false,
        message: e.response!.data['message'] ?? 'Transaction failed',
        errorCode: e.response!.data['error']?['code'],
      );
    } else {
      // Network error
      return PurchaseResult(
        success: false,
        message: 'Network error. Please check your connection.',
        errorCode: 'NETWORK_ERROR',
      );
    }
  } catch (e) {
    // Unexpected error
    return PurchaseResult(
      success: false,
      message: 'An unexpected error occurred',
      errorCode: 'UNKNOWN_ERROR',
    );
  }
}
```

### Automatic Wallet Refund

When a transaction fails after wallet debit, the backend automatically refunds:

```javascript
// Railway backend logic
try {
  await debitWallet(userId, amount);
  const result = await provider.purchaseAirtime(phone, amount, network);
  await markTransactionComplete(transactionId);
  return result;
} catch (error) {
  await refundWallet(userId, amount);
  await markTransactionFailed(transactionId, error.message);
  throw new Error('Transaction failed. Your wallet has been refunded.');
}
```

---

## Testing Guide

### Manual Testing Checklist

#### 1. Airtime Purchase
- [ ] Select network (MTN, Glo, Airtel, 9mobile)
- [ ] Enter valid phone number
- [ ] Enter amount (₦50 - ₦5000)
- [ ] Verify wallet balance sufficient
- [ ] Purchase and verify success message
- [ ] Check transaction appears in history
- [ ] Verify wallet debited correctly

#### 2. Data Purchase
- [ ] Select network
- [ ] Load data plans successfully
- [ ] Select a data plan
- [ ] Enter phone number
- [ ] Purchase and verify success
- [ ] Check transaction history

#### 3. Cable TV Purchase
- [ ] Select provider (DStv, GOtv, Startimes)
- [ ] Load cable packages
- [ ] Enter smartcard number
- [ ] Validate customer (verify name appears)
- [ ] Select package
- [ ] Purchase and verify success

#### 4. Electricity Purchase
- [ ] Select provider (EKEDC, IKEDC, etc.)
- [ ] Enter meter number
- [ ] Validate customer
- [ ] Enter amount
- [ ] Purchase and verify token received

#### 5. Provider Switching (Admin)
- [ ] Log in as admin
- [ ] Navigate to Admin API Settings
- [ ] View current active provider
- [ ] Switch to different provider
- [ ] Perform test transaction
- [ ] Verify new provider used

#### 6. Error Scenarios
- [ ] Insufficient wallet balance → Shows error
- [ ] Invalid phone number → Validation error
- [ ] Invalid meter number → Customer not found
- [ ] Network error → Graceful error message
- [ ] Provider down → Wallet refunded

### Test Transactions

Use these test values (check with your providers):

**Payscribe Test Mode**:
- Test Phone: `08012345678`
- Test Meter: `1111111111111`
- Test Smartcard: `1234567890`

**Expected Results**:
- Airtime: Instant success
- Data: Success with delay
- Cable: Success after validation
- Electricity: Token returned immediately

### Automated Testing

```bash
# Run all tests
flutter test

# Run with coverage
flutter test --coverage

# Run specific test file
flutter test test/features/bill_payments/services/bill_payment_service_test.dart
```

### Performance Testing

Monitor these metrics:
- API response time: < 3 seconds
- UI responsiveness: 60fps
- Transaction success rate: > 95%
- Wallet refund time: < 10 seconds

---

## Maintenance & Operations

### Adding a New Bill Type

1. **Add enum value**:
```dart
enum BillType {
  airtime,
  data,
  cable,
  electricity,
  betting,
  insurance, // NEW
}
```

2. **Create model** (if needed):
```dart
@freezed
class InsurancePackage with _$InsurancePackage {
  // ... model definition
}
```

3. **Add service method**:
```dart
Future<PurchaseResult> purchaseInsurance({
  required String policyNumber,
  required double amount,
}) async {
  // ... implementation
}
```

4. **Create UI screen**:
```dart
class InsurancePurchaseScreen extends ConsumerWidget {
  // ... UI implementation
}
```

5. **Add route**:
```dart
GoRoute(
  path: '/bills/insurance',
  builder: (context, state) => InsurancePurchaseScreen(),
),
```

6. **Regenerate models**:
```bash
dart run build_runner build --delete-conflicting-outputs
```

### Monitoring

**Key Metrics to Monitor**:
- Transaction success rate by provider
- Average transaction time
- Wallet refund rate
- Provider uptime
- Error frequency by type

**Logging Points**:
```dart
// Log all transactions
logger.info('Transaction started', {
  'userId': userId,
  'type': billType,
  'amount': amount,
  'provider': provider,
});

// Log provider responses
logger.info('Provider response', {
  'provider': provider,
  'status': response.statusCode,
  'duration': duration,
});

// Log errors
logger.error('Transaction failed', {
  'error': error.message,
  'userId': userId,
  'provider': provider,
});
```

### Backup & Recovery

**Firestore Automatic Backups**:
- Daily backups enabled
- 30-day retention
- Point-in-time recovery available

**Manual Backup Command**:
```bash
gcloud firestore export gs://zealchat-backups/$(date +%Y%m%d)
```

---

## Troubleshooting

### Common Issues

#### 1. "Firestore permission denied"
**Cause**: User not authenticated or missing admin role  
**Solution**: 
- Verify user logged in
- Check user document has `role: 'admin'`
- Redeploy Firestore rules: `firebase deploy --only firestore:rules`

#### 2. "Provider not found"
**Cause**: Provider config missing in Firestore  
**Solution**: Add provider document to `billPaymentConfig/providers/`

#### 3. "Transaction failed, wallet refunded"
**Cause**: Provider API error (403, 500, timeout)  
**Solution**: 
- Check provider API status
- Verify API credentials in backend
- Try alternative provider

#### 4. "Cannot find module '@freezed_annotation'"
**Cause**: Missing dependencies or build artifacts  
**Solution**:
```bash
flutter pub get
dart run build_runner clean
dart run build_runner build --delete-conflicting-outputs
```

#### 5. "Railway API timeout"
**Cause**: Backend slow or down  
**Solution**:
- Check Railway dashboard: https://railway.app
- Review backend logs
- Restart Railway service if needed

### Debug Mode

Enable debug logging:
```dart
// lib/core/services/railway_api_service.dart
final dio = Dio(BaseOptions(
  baseUrl: ApiConfig.baseUrl,
  connectTimeout: Duration(seconds: 30),
  receiveTimeout: Duration(seconds: 30),
))..interceptors.add(LogInterceptor(
  requestBody: true,
  responseBody: true,
  logPrint: (log) => print('[DIO] $log'),
));
```

---

## Future Enhancements

### Planned Features
1. **Multi-beneficiary**: Save frequent phone numbers
2. **Scheduled payments**: Auto-renew subscriptions
3. **Promo codes**: Discount system for bill payments
4. **Loyalty points**: Earn points on transactions
5. **Receipt export**: PDF/image download
6. **Payment reminders**: Push notifications for upcoming bills
7. **Family accounts**: Share wallet for bill payments
8. **Transaction analytics**: Spending insights dashboard

### Technical Improvements
1. **Offline support**: Queue transactions for retry
2. **Caching**: Cache plans and packages locally
3. **Optimistic UI**: Show success immediately, sync later
4. **WebSocket**: Real-time transaction status updates
5. **A/B testing**: Test provider performance automatically
6. **Rate limiting**: Prevent abuse with request throttling

---

## Support & Contact

**Technical Issues**:
- Email: dev@zealchat.com
- GitHub: https://github.com/zealchat/zealchat-flutter

**Provider Support**:
- Payscribe: support@payscribe.ng
- VTU.ng: support@vtu.ng

**Documentation**:
- API Docs: https://docs.zealchat.com/api
- User Guide: https://docs.zealchat.com/users/bill-payments

---

## Changelog

### Version 2.0.0 (2024-01-15)
- ✨ Complete system rebuild with dynamic provider selection
- 🔥 Deleted 81 old files, created 32 new files
- 🚀 Migrated from Firebase Cloud Functions to Railway Express
- 🎯 Added Payscribe (production) and VTU.ng (draft) providers
- 🔒 Implemented Firestore security rules
- 🎨 Preserved exact UI/UX from previous version
- 📱 Added admin API settings screen for provider switching
- 🐛 Fixed 128 compilation errors
- 📦 Generated Freezed models for type safety
- ✅ Full transaction history with status tracking

### Version 1.0.0 (2023-12-01)
- Initial bill payment system (deprecated)

---

## License

Copyright © 2024 ZealChat. All rights reserved.

---

**Last Updated**: January 15, 2024  
**Author**: ZealChat Development Team  
**Version**: 2.0.0
