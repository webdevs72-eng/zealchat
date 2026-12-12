# Payscribe API Integration Guide

## ✅ Correct API Configuration

Based on official Payscribe documentation (`payscribe_organized.txt`):

```javascript
// Correct URLs
const PAYSCRIBE_TEST_URL = 'https://sandbox.payscribe.ng/api/v1';
const PAYSCRIBE_LIVE_URL = 'https://api.payscribe.ng/api/v1';

// Authentication
Authorization: Bearer pk_test_a7e068770a0e93d810d5197e6e615f3e
Content-Type: application/json
```

---

## 📡 API Endpoints

### **1. Airtime Purchase**

**Endpoint:** `POST /airtime`

**Request:**
```json
{
  "network": "mtn",           // mtn, airtel, glo, 9mobile
  "amount": 50,               // Minimum NGN 50
  "recipient": "08169254598", // Phone number
  "ported": false,
  "ref": "your-unique-ref"    // Optional
}
```

**Response (Success):**
```json
{
  "status": true,
  "description": "Order received. Transaction in progress.",
  "message": {
    "details": {
      "processed": [{
        "number": "08169254598",
        "amount": 50,
        "id": "b4363c05-a067-42b1-bfe7-deb895e162f0",
        "response": ""
      }],
      "transaction_status": "processing",
      "amount": 50,
      "total_charge": 50,
      "discount": 1.5,
      "trans_id": "b4363c05-a067-42b1-bfe7-deb895e162f0",
      "created_at": "2024-06-24 20:27:13"
    }
  },
  "status_code": 200
}
```

---

### **2. Data Bundle Lookup**

**Endpoint:** `GET /data/lookup?network=mtn`

**Parameters:**
- `network`: mtn, airtel, glo, 9mobile, smile
- `category` (optional): gifting, awoof, corporate, sme

**Response:**
```json
{
  "status": true,
  "description": "MTN data plan lookup successfully.",
  "message": {
    "details": [{
      "network_name": "mtn",
      "title": "MTN Nigeria",
      "network_code": "PSDATA_1",
      "plans": [{
        "plan_code": "PSPLAN_123",
        "name": "1GB - 30 days",
        "alias": "1gb_30d",
        "amount": "300.00"
      }]
    }]
  },
  "status_code": 200
}
```

---

### **3. Data Bundle Purchase**

**Endpoint:** `POST /data` _(inferred from pattern, verify during testing)_

**Request:**
```json
{
  "plan_code": "PSPLAN_123",  // From lookup response
  "phone": "08169254598",
  "ref": "your-unique-ref"     // Optional
}
```

**Expected Response:**
```json
{
  "status": true,
  "description": "Data purchase successful",
  "message": {
    "details": {
      "trans_id": "...",
      "ref": "...",
      "phone": "08169254598",
      "plan": "...",
      "amount": 300,
      "total_charge": 295,
      "discount": 5,
      "created_at": "..."
    }
  },
  "status_code": 200
}
```

---

### **4. Cable TV Validation**

**Endpoint:** `POST /multichoice/validate`

**Request:**
```json
{
  "service": "dstv",           // dstv, gotv, startimes, dstvshowmax
  "account": "8062415043",     // Smart card number
  "month": 1,
  "plan_id": "RDJhb0x..."      // From bouquets lookup
}
```

**Response:**
```json
{
  "status": true,
  "description": "Validation successful",
  "message": {
    "details": {
      "customer_name": "ADEBAYO MOSUNMOLA",
      "info": {
        "outstandingBalance": 4850,
        "accountNumber": "2009594253",
        "currentBouquet": "GOtv Jolli Bouquet"
      }
    }
  },
  "status_code": 200
}
```

---

### **5. Cable TV Purchase**

**Endpoint:** `POST /multichoice/vend`

**Request:**
```json
{
  "plan_id": "RDJhb0x...",
  "customer_name": "ADEBAYO MOSUNMOLA",  // From validation
  "account": "2009594253",
  "service": "gotv",
  "ref": "your-unique-ref",
  "phone": "08199228811",                 // Optional
  "email": "user@gmail.com",              // Optional
  "month": 1
}
```

**Response:**
```json
{
  "status": true,
  "description": "GOTV payment successful.",
  "message": {
    "details": {
      "trans_id": "3e99b959-0302-439b-b5d9-5992cc3c0d91",
      "account": "2009594253",
      "service": "gotv",
      "plan": "GOLTANL",
      "ref": "...",
      "amount": 12300,
      "discount": 110.7,
      "total_charge": 12189.3,
      "created_at": "2024-08-12 13:03:24"
    }
  },
  "status_code": 200
}
```

---

## 🔐 Authentication

All requests must include:
```
Authorization: Bearer pk_test_a7e068770a0e93d810d5197e6e615f3e
Content-Type: application/json
```

---

## 📋 Response Codes

| Code | Meaning |
|------|---------|
| 200 | Success |
| 201 | Transaction Pending - Reverify |
| 400 | Bad Request - Missing parameters |
| 401 | Unauthorized - Invalid API key |
| 405 | Duplicate Transaction |
| 410 | Insufficient wallet balance |
| 429 | Rate limit exceeded (60 req/sec) |
| 434 | Operator error |
| 5xx | Server error |

---

## ✅ Response Format

All Payscribe responses follow this structure:

```json
{
  "status": true|false,
  "description": "Human-readable message",
  "message": {
    "details": {
      // Actual response data here
    }
  },
  "status_code": 200
}
```

---

## 🧪 Testing Steps

1. **Start the proxy server:**
   ```bash
   cd test-server
   npm start
   ```

2. **Open test page:**
   ```
   http://localhost:3000
   ```

3. **Login with test credentials:**
   - Phone: `08012345678`
   - PIN: `123456`

4. **Test Airtime Purchase:**
   - Network: MTN
   - Phone: 08107760478
   - Amount: 100
   - Click "Purchase Airtime"

5. **Document the response:**
   - Copy the actual response
   - Create response rules in admin dashboard
   - Update backend constants if needed

---

## 🎯 Next Steps

1. ✅ Test airtime purchase with real API
2. ⏳ Test data lookup
3. ⏳ Test data purchase
4. ⏳ Test cable TV validation & purchase
5. ⏳ Document actual response formats
6. ⏳ Create response rules
7. ⏳ Update backend provider

---

## 📝 Notes

- **Rate Limit:** 60 requests/second
- **Minimum Airtime:** NGN 50
- **Transaction ID:** Use UUID format for `ref` parameter
- **Duplicate Check:** Payscribe tracks `ref` to prevent duplicates
- **Webhook:** Configure at https://sandbox.payscribe.ng for real-time updates

---

## 🔧 Troubleshooting

### "ENOTFOUND" Error
- ✅ **Fixed:** Using correct URL `https://sandbox.payscribe.ng/api/v1`

### "Failed to fetch" Error  
- ✅ **Fixed:** Using Node.js proxy server to bypass CORS

### "401 Unauthorized"
- Check API key is correct
- Verify `Authorization: Bearer {key}` header format

### "405 Duplicate Transaction"
- Use unique `ref` for each transaction
- Or omit `ref` to let Payscribe generate one

---

## 📞 Support

- **Email:** hello@payscribe.ng
- **Dashboard:** https://sandbox.payscribe.ng
- **Documentation:** Available in dashboard under "API" section
