# 🧪 Payscribe API Testing - Quick Start

## 🎯 What's Ready

✅ **API Documentation** - Read from `payscribe_organized.txt`  
✅ **Correct Endpoints** - All paths updated to match Payscribe API  
✅ **Test Server** - Node.js proxy to bypass CORS  
✅ **Test UI** - Standalone HTML with phone/PIN login  
✅ **Real API Mode** - MOCK_MODE=false, using sandbox  

---

## 🚀 Start Testing (3 Simple Steps)

### **Option 1: One-Click Start (Windows)**

Double-click:
```
start-test-server.bat
```

### **Option 2: PowerShell**

```powershell
.\start-test-server.ps1
```

### **Option 3: Manual**

```powershell
cd test-server
npm install  # First time only
npm start
```

---

## 🌐 Open Test Page

Once server is running, open in browser:
```
http://localhost:3000
```

Or simply open `test_payscribe.html` directly.

---

## 🔐 Login

- **Phone:** `08012345678`
- **PIN:** `123456`

---

## 💳 Test Airtime

1. Select network: **MTN**
2. Enter phone: **08107760478**
3. Enter amount: **50** (minimum)
4. Click **"Purchase Airtime"**
5. Watch the response!

---

## 📊 Expected Response

### ✅ Success:
```json
{
  "status": true,
  "description": "Order received. Transaction in progress.",
  "message": {
    "details": {
      "transaction_status": "processing",
      "trans_id": "...",
      "amount": 50,
      "total_charge": 50,
      "discount": 1.5
    }
  },
  "status_code": 200
}
```

### ❌ Insufficient Balance:
```json
{
  "status": false,
  "description": "Insufficient money in your wallet",
  "status_code": 410
}
```

**Solution:** Top up at https://sandbox.payscribe.ng

---

## 📋 What to Test

- [ ] Airtime purchase
- [ ] Data lookup (`GET /data/lookup?network=mtn`)
- [ ] Data purchase
- [ ] Cable TV validation
- [ ] Cable TV purchase

---

## 📚 Documentation

| File | Purpose |
|------|---------|
| `TEST_PAYSCRIBE_NOW.md` | Detailed testing guide |
| `PAYSCRIBE_API_GUIDE.md` | Complete API reference |
| `PAYSCRIBE_INTEGRATION_STATUS.md` | Current status |
| `payscribe_organized.txt` | Official API docs |

---

## 🎯 Next After Testing

1. Document actual responses
2. Create response rules in admin dashboard
3. Update backend provider code
4. Test from Flutter app

---

## 🆘 Need Help?

**Server won't start?**
```powershell
cd test-server
rm -rf node_modules
npm install
npm start
```

**Wrong URL error?**
✅ Fixed! Using `https://sandbox.payscribe.ng/api/v1`

**CORS error?**
✅ Fixed! Using proxy server

**401 Unauthorized?**
Check API key in `test-server/server.js` line 11

---

## 🎉 You're Ready!

```powershell
start-test-server.bat
```

Then open: **http://localhost:3000**

**Happy testing!** 🚀
