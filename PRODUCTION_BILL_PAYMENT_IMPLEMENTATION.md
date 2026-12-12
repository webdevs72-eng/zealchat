# Production Bill Payment System Implementation Guide

## Overview
This document outlines the implementation of a production-ready bill payment system with:
- Dynamic API provider selection (Payscribe, VTung, etc.)
- Admin-configurable API keys and environments (sandbox/production)
- Unified UI screens for all bill types
- Consistent user experience across airtime, data, cable, electricity, betting, etc.

## ✅ Completed Tasks

### 1. API Configuration Model & Service
**Files Created:**
- `lib/features/bill_payments/models/payment_api_config.dart`
  - `PaymentApiConfig` model
  - `PaymentProvider` enum (payscribe, vtung)
  - `ApiEnvironment` enum (sandbox, production)
  - `PaymentApiConfigService` for Firestore operations

**Features:**
- Store API keys, secret keys, base URLs
- Track active provider and environment
- Test connection results
- Enable/disable providers

**Firestore Collection:** `payment_api_config/{provider_name}`

### 2. Admin API Settings Screen
**Files Created:**
- `lib/features/admin/screens/admin_api_settings_screen.dart`
- `lib/features/bill_payments/providers/payment_api_provider.dart`

**Features:**
- Select active payment provider
- Configure API keys/secrets per provider
- Toggle sandbox/production environment
- Test API connections
- Enable/disable providers
- Visual feedback for configuration status

**Navigation:** 
- Route: `/admin/api-settings`
- Quick Action added to Admin Dashboard

### 3. Firestore Configuration
**Files Modified:**
- `firestore.rules` - Added payment_api_config rules (admin-only write)
- `firestore.indexes.json` - Added indexes for is_active + is_enabled queries

---

## 🚧 Remaining Tasks

### Task 3: Update Backend Functions to Use Dynamic API Config

#### Files to Modify:
1. `functions/src/billPayment/purchaseAirtime.ts`
2. `functions/src/billPayment/purchaseData.ts`
3. `functions/src/billPayment/purchaseCable.ts`
4. `functions/src/billPayment/purchaseElectricity.ts`
5. `functions/src/billPayment/purchaseBetting.ts`
6. `functions/src/billPayment/payscribeProvider.ts` (if exists)

#### Implementation Steps:

**Step 1: Create API Config Helper (functions/src/billPayment/apiConfigHelper.ts)**
```typescript
import * as admin from 'firebase-admin';

export interface PaymentApiConfig {
  provider: 'payscribe' | 'vtung';
  isEnabled: boolean;
  isActive: boolean;
  environment: 'sandbox' | 'production';
  apiKey: string;
  secretKey: string;
  sandboxBaseUrl: string;
  productionBaseUrl: string;
}

/**
 * Get the active payment API configuration from Firestore
 */
export async function getActiveApiConfig(): Promise<PaymentApiConfig | null> {
  try {
    const snapshot = await admin.firestore()
      .collection('payment_api_config')
      .where('is_active', '==', true)
      .where('is_enabled', '==', true)
      .limit(1)
      .get();

    if (snapshot.empty) {
      console.error('❌ No active payment API configured');
      return null;
    }

    const doc = snapshot.docs[0];
    const data = doc.data();

    return {
      provider: data.provider,
      isEnabled: data.is_enabled,
      isActive: data.is_active,
      environment: data.environment,
      apiKey: data.api_key,
      secretKey: data.secret_key,
      sandboxBaseUrl: data.sandbox_base_url,
      productionBaseUrl: data.production_base_url,
    };
  } catch (error) {
    console.error('❌ Error fetching API config:', error);
    return null;
  }
}

/**
 * Get the base URL for the active API
 */
export async function getActiveApiBaseUrl(): Promise<string | null> {
  const config = await getActiveApiConfig();
  if (!config) return null;

  return config.environment === 'production'
    ? config.productionBaseUrl
    : config.sandboxBaseUrl;
}

/**
 * Get API credentials for the active provider
 */
export async function getApiCredentials(): Promise<{
  apiKey: string;
  secretKey: string;
  baseUrl: string;
} | null> {
  const config = await getActiveApiConfig();
  if (!config) return null;

  const baseUrl = config.environment === 'production'
    ? config.productionBaseUrl
    : config.sandboxBaseUrl;

  return {
    apiKey: config.apiKey,
    secretKey: config.secretKey,
    baseUrl,
  };
}
```

**Step 2: Update Each Purchase Function**

Replace hardcoded Payscribe credentials with dynamic config:

```typescript
// BEFORE (hardcoded)
const PAYSCRIBE_API_KEY = functions.config().payscribe?.api_key;
const PAYSCRIBE_BASE_URL = 'https://api.payscribe.ng/api/v1';

// AFTER (dynamic)
import { getApiCredentials } from './apiConfigHelper';

const credentials = await getApiCredentials();
if (!credentials) {
  throw new Error('No active payment API configured');
}

const { apiKey, secretKey, baseUrl } = credentials;
```

**Step 3: Update Payscribe Provider (if centralized)**

If there's a `payscribeProvider.ts` that handles all API calls:

```typescript
import { getApiCredentials } from './apiConfigHelper';

export class PayscribeProvider {
  private apiKey: string;
  private secretKey: string;
  private baseUrl: string;

  private constructor(apiKey: string, secretKey: string, baseUrl: string) {
    this.apiKey = apiKey;
    this.secretKey = secretKey;
    this.baseUrl = baseUrl;
  }

  /**
   * Create provider instance with active API config
   */
  static async create(): Promise<PayscribeProvider> {
    const credentials = await getApiCredentials();
    if (!credentials) {
      throw new Error('No active payment API configured');
    }

    return new PayscribeProvider(
      credentials.apiKey,
      credentials.secretKey,
      credentials.baseUrl
    );
  }

  async purchaseAirtime(params: AirtimeParams): Promise<AirtimeResult> {
    // Use this.apiKey, this.secretKey, this.baseUrl
    // ...
  }

  // Other methods...
}

// Usage in functions:
const provider = await PayscribeProvider.create();
const result = await provider.purchaseAirtime({ ... });
```

---

### Task 4-7: Create Unified Bill Payment Screens

#### Philosophy:
Instead of separate screens for each bill type, create **dynamic** screens that adapt based on bill type.

#### Screens to Create:

### 4. Unified Bill Detail Screen

**File:** `lib/features/bill_payments/screens/unified_bill_detail_screen.dart`

**Features:**
- Single screen for all bill types
- Dynamic fields based on bill type
- Form validation
- Provider selection
- Amount/plan selection
- Beneficiary selection

**Example Structure:**
```dart
class UnifiedBillDetailScreen extends StatefulWidget {
  final BillType billType; // airtime, data, cable, electricity, betting

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_getBillTitle())),
      body: Form(
        child: Column(
          children: [
            // Dynamic fields based on bill type
            ..._buildDynamicFields(),
            
            // Amount/Plan selector
            _buildAmountSelector(),
            
            // Beneficiaries
            _buildBeneficiariesSection(),
            
            // Continue button
            _buildContinueButton(),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildDynamicFields() {
    switch (billType) {
      case BillType.airtime:
      case BillType.data:
        return [
          _buildPhoneNumberField(),
          _buildNetworkSelector(),
          if (billType == BillType.data) _buildDataPlanSelector(),
        ];
        
      case BillType.cable:
        return [
          _buildSmartCardNumberField(),
          _buildCableProviderSelector(),
          _buildCablePackageSelector(),
        ];
        
      case BillType.electricity:
        return [
          _buildMeterNumberField(),
          _buildDiscoSelector(),
          _buildMeterTypeSelector(),
        ];
        
      case BillType.betting:
        return [
          _buildAccountIdField(),
          _buildBettingProviderSelector(),
          _buildAmountField(),
        ];
    }
  }
}
```

### 5. Unified Purchase Summary Screen

**File:** `lib/features/bill_payments/screens/unified_purchase_summary_screen.dart`

**Features:**
- Consistent layout for all bill types
- Dynamic field display
- Wallet balance check
- ZealPoints calculator
- Charges breakdown
- PIN verification

**Example Structure:**
```dart
class UnifiedPurchaseSummaryScreen extends StatelessWidget {
  final BillType billType;
  final Map<String, dynamic> billDetails;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Payment Summary')),
      body: Column(
        children: [
          // Bill Icon & Type
          _buildBillTypeHeader(),
          
          // Dynamic details based on bill type
          _buildDetailsList(),
          
          // Charges breakdown
          _buildChargesSection(),
          
          // Wallet balance
          _buildWalletSection(),
          
          // ZealPoints
          _buildZealPointsSection(),
          
          // Pay button -> PIN screen
          _buildPayButton(),
        ],
      ),
    );
  }

  Widget _buildDetailsList() {
    final fields = _getFieldsForBillType();
    
    return Column(
      children: fields.map((field) {
        return ListTile(
          title: Text(field.label),
          trailing: Text(
            field.value,
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        );
      }).toList(),
    );
  }

  List<DetailField> _getFieldsForBillType() {
    switch (billType) {
      case BillType.airtime:
        return [
          DetailField('Phone Number', billDetails['phone']),
          DetailField('Network', billDetails['network']),
          DetailField('Amount', '₦${billDetails['amount']}'),
        ];
        
      case BillType.cable:
        return [
          DetailField('Smart Card', billDetails['smartcard']),
          DetailField('Provider', billDetails['provider']),
          DetailField('Package', billDetails['package']),
          DetailField('Duration', billDetails['duration']),
          if (billDetails['customer_name'] != null)
            DetailField('Account Name', billDetails['customer_name']),
        ];
        
      // ... other types
    }
  }
}
```

### 6. Unified PIN Verification Screen

**File:** `lib/features/bill_payments/screens/unified_pin_screen.dart`

**Features:**
- Single PIN screen for all bill types
- Biometric option
- PIN validation
- Error handling
- Payment processing

**Example:**
```dart
class UnifiedPinScreen extends StatefulWidget {
  final BillType billType;
  final Map<String, dynamic> paymentData;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Enter PIN')),
      body: Column(
        children: [
          // Bill summary
          _buildPaymentSummary(),
          
          // PIN input
          PinCodeTextField(
            length: 4,
            onCompleted: (pin) => _processPayment(pin),
          ),
          
          // Biometric option
          _buildBiometricOption(),
        ],
      ),
    );
  }

  Future<void> _processPayment(String pin) async {
    // Call appropriate service based on bill type
    final result = await _billPaymentService.processPayment(
      billType: billType,
      paymentData: paymentData,
      pin: pin,
    );

    if (result.success) {
      // Navigate to receipt
      context.pushReplacement(
        '/bill-receipt',
        extra: {
          'billType': billType,
          'transaction': result.transaction,
        },
      );
    }
  }
}
```

### 7. Unified Receipt Screen

**File:** `lib/features/bill_payments/screens/unified_receipt_screen.dart`

**Features:**
- Consistent UI across all bill types
- Dynamic field display
- Share receipt
- Download receipt
- View details

**Example:**
```dart
class UnifiedReceiptScreen extends StatelessWidget {
  final BillType billType;
  final BillTransaction transaction;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Payment Receipt')),
      body: Column(
        children: [
          // Success animation
          _buildSuccessAnimation(),
          
          // Status badge
          _buildStatusBadge(),
          
          // Transaction details
          Card(
            child: Column(
              children: [
                _buildReceiptHeader(),
                Divider(),
                ..._buildDynamicFields(),
                Divider(),
                _buildChargesBreakdown(),
              ],
            ),
          ),
          
          // Actions
          _buildActionButtons(),
        ],
      ),
    );
  }

  List<Widget> _buildDynamicFields() {
    final fields = <Widget>[];

    // Common fields
    fields.addAll([
      _buildField('Reference', transaction.reference),
      _buildField('Date', _formatDate(transaction.createdAt)),
      _buildField('Amount', '₦${transaction.amount}'),
    ]);

    // Bill-specific fields
    switch (billType) {
      case BillType.airtime:
        fields.addAll([
          _buildField('Phone', transaction.recipient),
          _buildField('Network', transaction.provider),
        ]);
        break;

      case BillType.electricity:
        fields.addAll([
          _buildField('Meter Number', transaction.meterNumber),
          _buildField('DISCO', transaction.provider),
          _buildField('Token', transaction.token, copyable: true),
          _buildField('Units', transaction.units),
        ]);
        break;

      // ... other types
    }

    return fields;
  }
}
```

---

### Task 8: Update Navigation & Integration

#### Files to Modify:
1. `lib/app/router.dart` - Add unified screen routes
2. `lib/features/home/screens/home_screen.dart` - Update bill payment navigation
3. `lib/features/bill_payments/services/bill_payment_service.dart` - Add unified payment method

#### Router Updates:
```dart
// Add unified routes
GoRoute(
  path: '/bill-detail/:type',
  builder: (context, state) {
    final typeStr = state.pathParameters['type']!;
    final billType = BillType.values.firstWhere(
      (t) => t.name == typeStr,
    );
    return UnifiedBillDetailScreen(billType: billType);
  },
),
GoRoute(
  path: '/bill-summary',
  builder: (context, state) {
    final extra = state.extra as Map<String, dynamic>;
    return UnifiedPurchaseSummaryScreen(
      billType: extra['billType'],
      billDetails: extra['details'],
    );
  },
),
GoRoute(
  path: '/bill-pin',
  builder: (context, state) {
    final extra = state.extra as Map<String, dynamic>;
    return UnifiedPinScreen(
      billType: extra['billType'],
      paymentData: extra['paymentData'],
    );
  },
),
GoRoute(
  path: '/bill-receipt',
  builder: (context, state) {
    final extra = state.extra as Map<String, dynamic>;
    return UnifiedReceiptScreen(
      billType: extra['billType'],
      transaction: extra['transaction'],
    );
  },
),
```

#### Home Screen Updates:
```dart
// Replace individual bill navigation with unified approach
GridView(
  children: [
    _buildBillOption(
      'Airtime',
      Icons.phone_android,
      () => context.push('/bill-detail/airtime'),
    ),
    _buildBillOption(
      'Data',
      Icons.wifi,
      () => context.push('/bill-detail/data'),
    ),
    _buildBillOption(
      'Cable TV',
      Icons.tv,
      () => context.push('/bill-detail/cable'),
    ),
    _buildBillOption(
      'Electricity',
      Icons.bolt,
      () => context.push('/bill-detail/electricity'),
    ),
    _buildBillOption(
      'Betting',
      Icons.sports_soccer,
      () => context.push('/bill-detail/betting'),
    ),
  ],
)
```

---

## Testing Checklist

### Admin Configuration:
- [ ] Admin can access API Settings from dashboard
- [ ] Admin can select active provider (Payscribe/VTung)
- [ ] Admin can toggle sandbox/production environment
- [ ] Admin can enter/update API keys
- [ ] Admin can test API connection
- [ ] Admin can enable/disable providers
- [ ] Configuration persists in Firestore
- [ ] Only admins can access/modify settings

### Backend Integration:
- [ ] Cloud Functions read active API config from Firestore
- [ ] Functions use correct base URL (sandbox vs production)
- [ ] Functions use correct API keys
- [ ] Error handling for missing config
- [ ] All bill types work with dynamic config

### Unified Screens:
- [ ] Airtime purchase flow works
- [ ] Data purchase flow works
- [ ] Cable TV purchase flow works
- [ ] Electricity purchase flow works
- [ ] Betting purchase flow works
- [ ] All screens have consistent UI
- [ ] Form validation works for each type
- [ ] Beneficiaries work for all types
- [ ] ZealPoints calculation works
- [ ] PIN verification works
- [ ] Receipt displays correctly for each type

### End-to-End Flow:
1. Admin sets Payscribe as active provider (sandbox mode)
2. Admin enters sandbox API keys
3. Admin tests connection → Success
4. User purchases airtime → Success
5. User purchases data → Success
6. Admin switches to production mode
7. Admin enters production API keys
8. User purchases cable TV → Success
9. Receipt shows correct details

---

## Migration Strategy

### Phase 1: Backend (Low Risk)
1. Deploy API config helper
2. Update one function (e.g., purchaseAirtime)
3. Test thoroughly in sandbox
4. Roll out to other functions

### Phase 2: Admin UI (Low Risk)
1. Deploy admin API settings screen
2. Initialize default configs in Firestore
3. Test admin configuration
4. Document for admin team

### Phase 3: Unified Screens (High Risk - Test Extensively)
1. Create unified screens alongside old screens
2. Add feature flag to toggle between old/new
3. Test all bill types in sandbox
4. Beta test with limited users
5. Monitor for issues
6. Full rollout after 1 week of stability
7. Remove old screens

---

## Rollback Plan

If issues arise:
1. **Backend**: Functions automatically fall back to hardcoded config if Firestore config is missing
2. **Frontend**: Feature flag allows instant switch back to old screens
3. **Database**: API config is additive - doesn't break existing data

---

## Benefits Summary

### For Admins:
- ✅ No code deployment needed to change API provider
- ✅ Easy testing with sandbox mode
- ✅ Switch providers in seconds
- ✅ Test connection before going live
- ✅ Clear visibility of active configuration

### For Developers:
- ✅ Single codebase for all bill types
- ✅ Consistent UI/UX
- ✅ Easier to maintain
- ✅ Faster to add new bill types
- ✅ Better testing coverage

### For Users:
- ✅ Consistent experience across all bill types
- ✅ Familiar UI patterns
- ✅ Faster payment flow
- ✅ Clear receipts
- ✅ Reliable service

---

## Next Steps

1. **Review this document** - Ensure the approach aligns with your vision
2. **Prioritize tasks** - Which should be done first?
3. **Backend or Frontend first?** - Backend is safer to start with
4. **Testing environment** - Ensure sandbox mode is properly configured
5. **Timeline** - Estimate realistic completion dates

---

## Support & Questions

For implementation questions or issues:
- Review the code examples in this document
- Check Firestore rules are deployed
- Verify API config collection exists
- Test with sandbox environment first
- Monitor Cloud Function logs for errors

---

**Status:** 3/10 tasks completed
**Risk Level:** Medium (backend changes are low risk, UI changes need careful testing)
**Estimated Completion:** 2-3 days with focused work
