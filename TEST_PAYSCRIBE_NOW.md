# 🧪 Test Payscribe API Now!

## ✅ Setup Complete!

Your test environment is ready with:
- ✅ Correct Payscribe API URLs from official documentation
- ✅ Proper endpoint paths (`/airtime`, `/data`, `/multichoice/vend`, etc.)
- ✅ Correct payload structures matching Payscribe API
- ✅ MOCK_MODE disabled (using real API)
- ✅ Node.js proxy server configured

---

## 🚀 Start Testing in 3 Steps

### **Step 1: Start the Proxy Server**

```powershell
cd test-server
npm start
```

You should see:
```
╔════════════════════════════════════════════════╗
║   🧪 Payscribe API Test Server Started        ║
╚════════════════════════════════════════════════╝

📡 Server: http://localhost:3000
🌐 Test Page: http://localhost:3000/
✅ REAL API MODE: ON
```

---

### **Step 2: Open Test Page**

Open in your browser:
```
http://localhost:3000
```

Or simply open `test_payscribe.html` in browser (uses localhost:3000 proxy).

---

### **Step 3: Login & Test**

1. **Login:**
   - Phone: `08012345678`
   - PIN: `123456`
   - Click "Login"

2. **Test Airtime Purchase:**
   - Network: `mtn`
   - Phone: `08107760478` (or your test number)
   - Amount: `50` (minimum)
   - Click "Purchase Airtime"

3. **Watch the terminal:**
   - You'll see the request details
   - And the actual Payscribe response

---

## 📋 What to Expect

### **Success Response:**
```json
{
  "status": true,
  "description": "Order received. Transaction in progress.",
  "message": {
    "details": {
      "processed": [{
        "number": "08107760478",
        "amount": 50,
        "id": "b4363c05-a067-42b1-bfe7-deb895e162f0"
      }],
      "transaction_status": "processing",
      "trans_id": "b4363c05-a067-42b1-bfe7-deb895e162f0",
      "created_at": "2024-06-24 20:27:13"
    }
  },
  "status_code": 200
}
```

### **Possible Errors:**

#### **410 - Insufficient Balance:**
```json
{
  "status": false,
  "description": "Insufficient money in your wallet",
  "status_code": 410
}
```
**Solution:** Top up your Payscribe test account balance.

#### **405 - Duplicate Transaction:**
```json
{
  "status": false,
  "description": "Duplicate transaction",
  "status_code": 405
}
```
**Solution:** Wait a few seconds and try again (new ref is generated automatically).

#### **401 - Unauthorized:**
```json
{
  "status": false,
  "description": "Unauthorized",
  "status_code": 401
}
```
**Solution:** Verify your API key in `test-server/server.js` line 11.

---

## 🧪 Test All Services

### **1. Airtime ✅**
- Endpoint: `/airtime`
- Min amount: NGN 50
- Networks: mtn, airtel, glo, 9mobile

### **2. Data Bundle**
- First lookup plans: Check `/data/lookup?network=mtn`
- Then purchase: `/data` with `plan_code` from lookup
- Get plan codes from https://sandbox.payscribe.ng/api/v1/data/lookup?network=mtn

### **3. Cable TV**
- Validate: `/multichoice/validate`
- Purchase: `/multichoice/vend`
- Services: dstv, gotv, startimes, dstvshowmax

### **4. Electricity**
- Validate: `/electricity/validate` (need docs)
- Purchase: `/electricity/vend` (need docs)

---

## 📝 Document Responses

After each successful test:

1. **Copy the response**
2. **Go to Admin Dashboard** (when implemented)
3. **Create Response Rule:**
   - Pattern: `"status": true`
   - Outcome: `success`
   - Points: `5`

4. **Update Backend Constants:**
   - `functions/src/providers/payscribe/payscribeConstants.ts`
   - Add correct endpoint paths
   - Update payload structures

---

## 🎯 Testing Checklist

- [ ] Proxy server running
- [ ] Test page opens
- [ ] Login works
- [ ] Airtime purchase (success)
- [ ] Airtime purchase (insufficient balance)
- [ ] Data lookup (get plans)
- [ ] Data purchase
- [ ] Cable TV validation
- [ ] Cable TV purchase
- [ ] Response rules created
- [ ] Backend updated

---

## 🔧 Troubleshooting

### Server Won't Start

```powershell
cd test-server
npm install
npm start
```

### CORS Error

Make sure you're using the proxy:
- URL should be: `http://localhost:3000/api/payscribe/...`
- NOT: `https://sandbox.payscribe.ng/api/v1/...`

### "Module not found"

```powershell
cd test-server
rm -rf node_modules
rm package-lock.json
npm install
```

---

## 📚 Documentation

- **Payscribe Official Docs:** `payscribe_organized.txt`
- **API Guide:** `PAYSCRIBE_API_GUIDE.md`
- **Integration Plan:** `BILL_PAYMENT_REFACTORING_PLAN.md`

---

## 🎉 Once Testing is Complete

1. Document all response formats
2. Create response rules in admin dashboard
3. Update backend provider:
   - `functions/src/providers/payscribe/payscribeProvider.ts`
   - `functions/src/providers/payscribe/payscribeConstants.ts`
4. Test from Flutter app
5. Deploy to production

---

## 💡 Tips

- **Use Sandbox:** Always test with sandbox URL first
- **Check Balance:** Top up test account if needed
- **Unique Refs:** System generates unique refs automatically
- **Rate Limit:** 60 requests/second max
- **Idempotency:** Payscribe prevents duplicate refs

---

## 🚦 Ready?

```powershell
cd test-server
npm start
```

Then open: http://localhost:3000

**Let's test!** 🚀
