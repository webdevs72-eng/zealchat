# Payscribe API Research & Configuration

## 🔍 Finding the Correct API Endpoint

Since `api-test.payscribe.ng` doesn't resolve, we need to find the correct endpoint.

### **Steps to Find API Documentation:**

1. **Check Payscribe Dashboard**
   - Login to your Payscribe account
   - Look for "API Documentation" or "Developer" section
   - Check for "API Reference" link

2. **Common Payscribe URL Patterns to Try:**
   ```
   https://payscribe.ng/api/v1/...
   https://api.payscribe.ng/v1/...
   https://sandbox.payscribe.ng/api/v1/...
   https://test.payscribe.ng/api/v1/...
   https://api.payscribe.com/v1/...
   ```

3. **Contact Payscribe Support**
   - Email: support@payscribe.ng
   - Request API documentation
   - Ask for test endpoint URL

### **What You Need from Documentation:**

```
✅ Base URL (test/sandbox)
✅ Base URL (live/production)
✅ Authentication method (Bearer token? API key header?)
✅ Request format (JSON body fields)
✅ Response format (success/error structure)
✅ Available endpoints (/airtime, /data, /power, /tv)
```

---

## 📋 Alternative Testing Methods

Since we can't reach the API yet, here are alternatives:

### **Option 1: Postman Testing**

1. Download Postman: https://postman.com/downloads
2. Create new request:
   ```
   POST https://[CORRECT_URL]/airtime/purchase
   Headers:
     Authorization: Bearer pk_test_a7e068770a0e93d810d5197e6e615f3e
     Content-Type: application/json
   Body (JSON):
   {
     "phone": "08107760478",
     "network": "MTN",
     "amount": 100
   }
   ```
3. Send and document response

### **Option 2: cURL Command**

```bash
curl -X POST https://[CORRECT_URL]/airtime/purchase \
  -H "Authorization: Bearer pk_test_a7e068770a0e93d810d5197e6e615f3e" \
  -H "Content-Type: application/json" \
  -d '{
    "phone": "08107760478",
    "network": "MTN",
    "amount": 100
  }'
```

### **Option 3: Contact Payscribe**

Email them requesting:
```
Subject: API Documentation and Test Endpoint

Hi Payscribe Team,

I'm integrating your API into my application. Could you please provide:

1. API documentation (or link)
2. Test/sandbox API base URL
3. Sample request/response for airtime purchase
4. Authentication header format

My test API key: pk_test_a7e068770a0e93d810d5197e6e615f3e

Thank you!
```

---

## 🎯 Once You Have the Correct URL

Update `test-server/server.js`:

```javascript
// Line 14-15, replace with correct URLs
const PAYSCRIBE_TEST_URL = 'https://[CORRECT_TEST_URL]';
const PAYSCRIBE_LIVE_URL = 'https://[CORRECT_LIVE_URL]';
```

---

## 📝 Expected Response Format Documentation

Once you get a successful response, document it here:

### **Airtime Purchase Success:**
```json
{
  "status": "success",
  "statusCode": 200,
  "message": "Transaction successful",
  "data": {
    "reference": "PAY_ABC123",
    "transaction_id": "TXN_XYZ789"
  }
}
```

### **Airtime Purchase Failed:**
```json
{
  "status": "failed",
  "statusCode": 400,
  "message": "Insufficient balance"
}
```

### **Data Purchase Success:**
```json
{
  // Document here after testing
}
```

### **Electricity Payment Success:**
```json
{
  // Document here after testing
}
```

---

## 🔧 Temporary Workaround: Mock API

While waiting for correct endpoint, you can test the full system with a mock:

### **Update server.js to use mock responses:**

```javascript
// Add this mock handler
app.post('/api/payscribe/airtime/purchase', async (req, res) => {
    console.log('Mock Airtime Purchase:', req.body);
    
    // Simulate API delay
    await new Promise(resolve => setTimeout(resolve, 1000));
    
    // Mock success response
    res.json({
        success: true,
        httpStatus: 200,
        data: {
            status: 'success',
            statusCode: 200,
            message: 'Transaction successful (MOCK)',
            reference: 'MOCK_' + Date.now(),
            data: {
                transaction_id: 'TXN_MOCK_' + Date.now(),
                phone: req.body.phone,
                amount: req.body.amount,
                network: req.body.network
            }
        }
    });
});
```

This lets you test:
- Frontend UI flow
- Balance deduction
- Points earning
- Response rule creation
- Admin dashboard

Then swap in real API when ready!

---

## ✅ Action Items

- [ ] Find Payscribe API documentation
- [ ] Confirm correct test URL
- [ ] Test one endpoint in Postman
- [ ] Document response format
- [ ] Update server.js with correct URL
- [ ] Test all bill types
- [ ] Create response rules based on actual responses

---

## 📞 Payscribe Contact Info

**Website:** https://payscribe.ng  
**Support:** Check dashboard for support email/chat  
**Documentation:** Usually in dashboard under "API" or "Developers"

---

## 🎓 Learning From This

This is exactly what the **response engine** was built for!

Even if Payscribe changes their response format:
1. Transaction goes to review queue
2. Admin sees new format
3. Creates rule
4. Future transactions auto-classified

No code changes needed! 🎉
