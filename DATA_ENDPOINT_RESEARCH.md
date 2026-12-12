# Data Purchase Endpoint - SOLVED! ✅

## ✅ Solution Found

**Endpoint:** `POST /data/vend`

**Required Fields:**
- `provider` - Network name (mtn, glo, airtel, 9mobile)
- `variation` - Plan code from lookup (e.g., PSPLAN_2794)
- `phone` - Phone number
- `ref` - Optional reference ID

## 🧪 Tested Successfully

**Request:**
```json
{
  "provider": "mtn",
  "variation": "PSPLAN_2794",
  "phone": "08107760478",
  "ref": "TEST_1796373169331_46ovn45r6"
}
```

**Response:**
```json
{
  "status": true,
  "description": "Order received. Transaction in progress.",
  "message": {
    "details": {
      "processed": [{
        "number": "08107760478",
        "amount": 100,
        "id": "cd9d8859-8d86-4e2c-a2fc-550f33afb0ba",
        "response": "Sandbox data vended successfully."
      }],
      "transaction_status": "success",
      "product": "mtn",
      "ref": "TEST_1796373169331_46ovn45r6",
      "amount": 100,
      "total_charge": 100,
      "discount": 0,
      "trans_id": "e23fbfbe-59e4-4e70-aee3-0fe6b191dff5",
      "created_at": "2026-12-04 09:33:03"
    }
  },
  "status_code": 200
}
```

**HTTP Status:** 200 ✅  
**Transaction Status:** success ✅  
**Response:** "Sandbox data vended successfully." ✅

## 📋 Field Mapping

| Our Name | Payscribe Name | Description |
|----------|---------------|-------------|
| `network` | `provider` | Network (mtn, glo, airtel, 9mobile) |
| `plan_code` | `variation` | Plan code from /data/lookup |
| `phone` | `phone` | Recipient phone number |
| `ref` | `ref` | Transaction reference |

## 🎯 Key Discovery

The API uses different field names:
- NOT `plan_code` → Use `variation`
- NOT `network` → Use `provider`

This was discovered through the error message:
```json
{
  "errors": {
    "provider": "The provider field is required.",
    "variation": "The variation field is required."
  }
}
```

## ✅ Working Endpoints Summary

| Service | Endpoint | Status |
|---------|----------|--------|
| Airtime | `POST /airtime` | ✅ Working |
| Data Lookup | `GET /data/lookup` | ✅ Working |
| Data Purchase | `POST /data/vend` | ✅ Working |
| Cable TV Validate | `POST /multichoice/validate` | ⏳ Ready to test |
| Cable TV Purchase | `POST /multichoice/vend` | ⏳ Ready to test |

---

**Status:** ✅ **SOLVED**  
**Tested:** Dec 4, 2026, 09:33:03  
**Result:** Data purchase successful!  

---

## 🔧 Backend Implementation

```typescript
// functions/src/providers/payscribe/payscribeProvider.ts
async purchaseData(params: DataPurchaseParams): Promise<ProviderResponse> {
  const payload = {
    provider: params.network.toLowerCase(), // mtn, airtel, glo, 9mobile
    variation: params.planCode,             // PSPLAN_XXX
    phone: params.phone,
    ref: params.transactionId,
  };

  const response = await this.makeRequest('/data/vend', payload);

  return {
    success: response.status === true && response.status_code === 200,
    providerTransactionId: response.message?.details?.trans_id,
    providerReference: response.message?.details?.ref,
    rawResponse: response,
  };
}
```
