# Payscribe API - Quick Reference Card

## 🔑 Authentication
```
Authorization: Bearer pk_test_a7e068770a0e93d810d5197e6e615f3e
Content-Type: application/json
```

## 🌐 Base URLs
```
Sandbox: https://sandbox.payscribe.ng/api/v1
Live:    https://api.payscribe.ng/api/v1
```

---

## 📡 Endpoints

### ✅ Airtime (TESTED & WORKING)
```http
POST /airtime
{
  "network": "mtn",           // mtn, airtel, glo, 9mobile
  "amount": 100,              // Min: 50
  "recipient": "08012345678",
  "ported": false,
  "ref": "unique-id"          // Optional
}

Response:
{
  "status": true,
  "status_code": 200,
  "message": {
    "details": {
      "transaction_status": "processing",
      "trans_id": "uuid",
      "amount": 100,
      "discount": 0
    }
  }
}
```

### 📊 Data Lookup
```http
GET /data/lookup?network=mtn&category=sme

Response: Array of plans with plan_code
```

### 📱 Data Purchase
```http
POST /data
{
  "plan_code": "PSPLAN_XXX",
  "phone": "08012345678",
  "ref": "unique-id"
}
```

### 📺 Cable TV - Validate
```http
POST /multichoice/validate
{
  "service": "dstv",          // dstv, gotv, startimes, dstvshowmax
  "account": "1234567890",    // Smart card number
  "plan_id": "PLAN_XXX",
  "month": 1
}

Response: customer_name + account details
```

### 📺 Cable TV - Purchase
```http
POST /multichoice/vend
{
  "service": "dstv",
  "account": "1234567890",
  "plan_id": "PLAN_XXX",
  "customer_name": "JOHN DOE", // From validation
  "month": 1,
  "ref": "unique-id",
  "phone": "08012345678",
  "email": "user@example.com"
}
```

---

## ✅ Success Response
```json
{
  "status": true,
  "status_code": 200,
  "description": "Order received. Transaction in progress.",
  "message": {
    "details": {
      "trans_id": "uuid",
      "ref": "your-ref",
      "transaction_status": "processing"
    }
  }
}
```

## ❌ Error Responses

| Code | Meaning | Action |
|------|---------|--------|
| 400 | Bad Request | Check payload |
| 401 | Unauthorized | Check API key |
| 405 | Duplicate | Use unique ref |
| 410 | Insufficient Balance | Top up wallet |
| 429 | Rate Limit (60/sec) | Slow down |

---

## 🧪 Test Commands

### Start Server:
```powershell
start-test-server.bat
```

### Test Page:
```
http://localhost:3000
```

### Login:
```
Phone: 08012345678
PIN:   123456
```

### Test Airtime:
```
Network: MTN
Phone:   08107760478
Amount:  100
```

---

## 📁 Important Files

| File | Purpose |
|------|---------|
| `test_payscribe.html` | Main test UI |
| `test_data_lookup.html` | Data plans lookup |
| `test-server/server.js` | Proxy server |
| `PAYSCRIBE_API_GUIDE.md` | Full API docs |
| `PAYSCRIBE_RESPONSE_FORMATS.md` | Response structures |
| `SUCCESS_SUMMARY.md` | What we achieved |

---

## 🎯 Backend Code

### Constants:
```typescript
// functions/src/providers/payscribe/payscribeConstants.ts
export const ENDPOINTS = {
  AIRTIME: '/airtime',
  DATA_LOOKUP: '/data/lookup',
  DATA_PURCHASE: '/data',
  TV_VALIDATE: '/multichoice/validate',
  TV_PURCHASE: '/multichoice/vend',
};
```

### Provider:
```typescript
// functions/src/providers/payscribe/payscribeProvider.ts
async purchaseAirtime(params) {
  return this.makeRequest('/airtime', {
    network: params.network.toLowerCase(),
    amount: params.amount,
    recipient: params.phone,
    ported: false,
    ref: params.transactionId,
  });
}
```

### Response Rules:
```typescript
{
  pattern: { status: true, status_code: 200 },
  outcome: 'success',
  points: 5
}
```

---

## 🚦 Testing Checklist

- [x] Server starts
- [x] Airtime purchase works
- [ ] Data lookup
- [ ] Data purchase
- [ ] TV validation
- [ ] TV purchase
- [ ] Error handling
- [ ] Backend updated
- [ ] App integrated

---

## 📞 Support

**Payscribe:** hello@payscribe.ng  
**Dashboard:** https://sandbox.payscribe.ng  
**Rate Limit:** 60 requests/second  

---

**Status:** ✅ Operational  
**Last Tested:** Dec 4, 2026  
**Result:** Airtime working perfectly!
