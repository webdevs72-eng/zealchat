# StroWallet Airtime API - Implementation Analysis

## ✅ Fixed Issues

### **1. API Field Name Mismatch**
**Problem:** Implementation used `network` field, but StroWallet API requires `service_name`

**StroWallet API Spec:**
```json
{
  "public_key": "string",
  "amount": "string",
  "phone": "string",
  "service_name": "string" // ← Required: "mtn", "glo", "airtel", "etisalat"
}
```

**Before (Incorrect):**
```typescript
export interface BuyAirtimeRequest {
  public_key: string;
  phone: string;
  amount: string;
  network: MobileNetwork; // ❌ Wrong field name
}
```

**After (Fixed):**
```typescript
export interface BuyAirtimeRequest {
  public_key: string;
  phone: string;
  amount: string;
  service_name: string; // ✅ Correct field name
}
```

---

### **2. Network Name for 9mobile**
**Problem:** Enum used `'9mobile'` but StroWallet expects `'etisalat'`

**StroWallet API Values:**
- `"mtn"` ✅
- `"glo"` ✅
- `"airtel"` ✅
- `"etisalat"` ⚠️ (not "9mobile")

**Before (Incorrect):**
```typescript
export enum MobileNetwork {
  MTN = 'mtn',
  AIRTEL = 'airtel',
  GLO = 'glo',
  NINE_MOBILE = '9mobile', // ❌ Wrong value
}
```

**After (Fixed):**
```typescript
export enum MobileNetwork {
  MTN = 'mtn',
  AIRTEL = 'airtel',
  GLO = 'glo',
  NINE_MOBILE = 'etisalat', // ✅ Correct value for StroWallet
}
```

---

### **3. Function Call Updated**
**Updated `buyAirtime()` function:**
```typescript
export async function buyAirtime(
  phone: string,
  amount: number,
  network: MobileNetwork
): Promise<BuyAirtimeResponse> {
  const publicKey = await getPublicKey();

  // Map network enum to StroWallet service_name
  const serviceName = network.toLowerCase(); // mtn, glo, airtel, etisalat

  const requestData: BuyAirtimeRequest = {
    public_key: publicKey,
    phone,
    amount: amount.toString(),
    service_name: serviceName, // ✅ Now uses correct field
  };

  const response = await makeRequest<BuyAirtimeResponse>(
    'POST',
    '/buyairtime/request/',
    requestData
  );

  return response;
}
```

---

## 📋 Current Implementation Status

### **API Endpoint:** ✅ Correct
```
POST https://strowallet.com/api/buyairtime/request
```

### **Request Body:** ✅ Now Correct
```json
{
  "public_key": "your_public_key",
  "phone": "08012345678",
  "amount": "100",
  "service_name": "mtn"
}
```

### **Response Handling:** ✅ Correct
```typescript
export interface BuyAirtimeResponse {
  status: 'success' | 'failed';
  reference?: string;
  message?: string;
  error?: string;
}
```

---

## 🔄 Complete Purchase Flow

```
User initiates airtime purchase
↓
Flutter app calls: purchaseAirtime Cloud Function
  Input: { phone, amount, network: "MTN" }
↓
Cloud Function (purchaseAirtime.ts):
  1. Validates user authentication
  2. Validates phone number format
  3. Maps network to enum (MTN → 'mtn')
  4. Calculates profit margin
  5. Checks wallet balance (amount + profit)
  6. Creates transaction record (status: PROCESSING)
  7. Debits user's wallet
↓
Calls stroWalletClient.buyAirtime():
  8. Gets public_key from admin settings
  9. Maps network enum to lowercase ('mtn')
  10. Sends POST to StroWallet API:
      {
        "public_key": "pk_...",
        "phone": "08012345678",
        "amount": "100",
        "service_name": "mtn" // ✅ Fixed
      }
↓
StroWallet API Response:
  Success: { status: 'success', reference: 'REF123' }
  Failed: { status: 'failed', message: 'Error reason' }
↓
Cloud Function handles response:
  If success:
    - Updates transaction (status: COMPLETED)
    - Records ledger entry (for profit tracking)
    - Returns success to Flutter app
  If failed:
    - Updates transaction (status: FAILED)
    - Refunds wallet
    - Returns error to Flutter app
↓
Flutter app shows result to user
```

---

## 🧪 Testing Checklist

### Before Testing:
- [x] Fixed `service_name` field name
- [x] Fixed `etisalat` value for 9mobile
- [x] TypeScript compilation successful (no errors)
- [ ] Deploy updated functions
- [ ] Configure StroWallet API keys in Firebase

### Test Cases:
1. **MTN Airtime** - ₦50 to your MTN number
2. **Airtel Airtime** - ₦100 to Airtel number
3. **Glo Airtime** - ₦50 to Glo number
4. **9mobile Airtime** - ₦100 to 9mobile number
5. **Insufficient Balance** - Try amount > wallet balance
6. **Invalid Phone** - Try invalid phone number
7. **Invalid Amount** - Try negative or zero amount

### Expected Behaviors:
✅ **Success Flow:**
- Wallet debited immediately
- Transaction status: PROCESSING → COMPLETED
- User receives airtime on phone
- Transaction appears in history
- Balance updated correctly

❌ **Failure Flow:**
- Transaction status: PROCESSING → FAILED
- Wallet refunded automatically
- Error message shown to user
- No airtime delivered

---

## 📊 Network Mapping

| User Selects | Flutter Enum | API Value Sent |
|-------------|--------------|----------------|
| MTN         | MTN          | `"mtn"`        |
| Airtel      | AIRTEL       | `"airtel"`     |
| Glo         | GLO          | `"glo"`        |
| 9mobile     | NINE_MOBILE  | `"etisalat"`   |

---

## 🔐 Required Configuration

### Firebase Admin Settings:
```
admin_settings/default {
  strowallet_public_key: "pk_live_xxxxx" or "pk_test_xxxxx"
  strowallet_secret_key: "sk_live_xxxxx" or "sk_test_xxxxx"
  
  // Profit settings
  airtime_profit_mode: "percentage" // or "fixed"
  airtime_profit_value: 2.5 // 2.5% or ₦2.5
  
  // Feature toggle
  bill_payment_enabled: true
}
```

---

## 🚀 Deployment Commands

```bash
# Build TypeScript
cd functions
npm run build

# Deploy only airtime function
firebase deploy --only functions:purchaseAirtime

# Or deploy all bill payment functions
firebase deploy --only functions:purchaseAirtime,functions:purchaseData,functions:purchaseElectricity,functions:purchaseCableTV

# Test in Firebase Console
# Go to: https://console.firebase.google.com/project/YOUR_PROJECT/functions
# Find: purchaseAirtime
# Run test with:
{
  "phone": "08012345678",
  "amount": 50,
  "network": "MTN"
}
```

---

## ⚠️ Important Notes

1. **Phone Number Format:**
   - Accepts: `08012345678` or `8012345678` or `+2348012345678`
   - Normalized automatically by `validatePhoneNumber()` helper

2. **Amount:**
   - Minimum: ₦50 (recommend setting in admin)
   - Maximum: ₦5,000 (StroWallet limit may vary)
   - Sent as string to API: `"100"` not `100`

3. **Profit Calculation:**
   - Happens BEFORE wallet debit
   - User pays: Bill Amount + Profit
   - Example: ₦100 airtime + 2.5% = ₦102.50 charged

4. **Transaction Recording:**
   - Every transaction logged to Firestore
   - Admin can view all transactions
   - Used for analytics and reconciliation

5. **Error Handling:**
   - Network errors → Wallet refunded
   - API errors → Wallet refunded
   - Validation errors → No wallet debit

---

## 📝 Files Changed

1. ✅ `functions/src/types/stroWallet.types.ts`
   - Fixed `BuyAirtimeRequest` interface (network → service_name)
   - Fixed `MobileNetwork` enum (9mobile → etisalat)

2. ✅ `functions/src/helpers/stroWalletClient.ts`
   - Updated `buyAirtime()` function to use service_name

3. ⚠️ No changes needed in:
   - `purchaseAirtime.ts` (already correct, just calls helper)
   - Flutter app (already sends correct network names)

---

## ✅ Ready to Deploy

All fixes applied and TypeScript compilation successful. Ready for deployment and testing!

**Next Steps:**
1. Deploy updated functions: `firebase deploy --only functions:purchaseAirtime`
2. Configure StroWallet API keys in Firebase Console
3. Test with ₦50 airtime purchase
4. Monitor Cloud Function logs during test
5. Verify transaction appears in history

---

**Last Updated:** December 2024
**Status:** ✅ Fixed and Ready for Deployment
