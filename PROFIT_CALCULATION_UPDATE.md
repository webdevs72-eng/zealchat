# Profit Calculation System - Updated with API Discounts

## ✅ What Was Changed

### Before (Old System):
```
Profit = Only Platform Markup

Example:
₦100 bill + 5% markup = ₦5 profit
Customer pays: ₦105
Total Profit: ₦5 ❌ (Missing API discount!)
```

### After (New System):
```
Total Profit = Platform Markup + API Discount

Example:
₦100 bill
Platform Markup (5%): ₦5
API Discount (2%): ₦2
---
Customer pays: ₦105
Cost to us: ₦98
Total Profit: ₦7 ✅ (Complete calculation!)
```

---

## 📊 How It Works Now

### 1. Configuration Structure
**In Firestore:** `admin_settings/default`

```javascript
{
  airtime_profit_config: {
    // What we charge customers (markup)
    profit_mode: 'percentage',
    profit_value: 5.0,  // 5% markup
    
    // What StroWallet gives us (discount)
    api_discount_mode: 'percentage',
    api_discount_value: 2.0  // 2% discount
  },
  
  data_profit_config: {
    profit_mode: 'fixed',
    profit_value: 10,  // ₦10 markup per transaction
    
    api_discount_mode: 'percentage',
    api_discount_value: 3.0  // 3% API discount
  },
  
  // Same structure for:
  electricity_profit_config: { ... },
  cable_tv_profit_config: { ... }
}
```

### 2. Profit Calculation Logic

```typescript
// calculateProfit() now computes:

// Step 1: Platform Markup
if (profit_mode === 'percentage') {
  platform_profit = (bill_amount × profit_value) / 100
} else {
  platform_profit = profit_value
}

// Step 2: API Discount
if (api_discount_mode === 'percentage') {
  api_discount = (bill_amount × api_discount_value) / 100
} else {
  api_discount = api_discount_value
}

// Step 3: Total Profit
total_profit = platform_profit + api_discount
```

### 3. Real Example

**Airtime Purchase: ₦100**

```
Configuration:
- Platform: 5% markup
- API: 2% discount

Calculation:
- Bill amount: ₦100
- Platform profit: ₦100 × 5% = ₦5
- API discount: ₦100 × 2% = ₦2
- Total profit: ₦5 + ₦2 = ₦7

Customer View:
- Bill cost: ₦100
- Platform fee: ₦5
- Pays: ₦105

Business View:
- Customer pays: ₦105
- StroWallet charges us: ₦98 (₦100 - ₦2 discount)
- Total profit: ₦105 - ₦98 = ₦7 ✓
```

---

## 🗂️ Updated Data Structures

### ProfitCalculationResponse
```typescript
{
  profit_amount: number,        // Platform markup (₦5)
  api_discount_amount: number,  // API discount (₦2)
  total_profit: number,         // Total profit (₦7)
  total_charged: number,        // Customer pays (₦105)
  profit_mode: 'percentage',
  profit_value: 5.0,
  api_discount_mode: 'percentage',
  api_discount_value: 2.0
}
```

### SystemLedgerEntry (Updated)
```typescript
{
  id: string,
  transaction_id: string,
  category: 'airtime',
  provider: 'MTN',
  bill_amount: 100,            // Original bill
  user_charged: 105,           // What customer paid
  profit_amount: 5,            // Platform markup
  api_discount_amount: 2,      // API discount (NEW)
  total_profit: 7,             // Total profit (NEW)
  profit_mode: 'percentage',
  profit_value: 5.0,
  api_discount_mode: 'percentage',  // NEW
  api_discount_value: 2.0,          // NEW
  created_at: Timestamp
}
```

---

## 🎯 Admin Dashboard Impact

### Before:
```
Today's Profit: ₦5,000
(Only showing platform markup)
```

### After:
```
Today's Profit: ₦7,000

Breakdown:
- Platform Markup: ₦5,000
- API Discounts: ₦2,000
- Total Profit: ₦7,000
```

---

## 📈 Statistics Updates

### Dashboard Stats (getDashboardStats.ts)
**Will now show:**
- Total Revenue (customer payments)
- Platform Profit (markup)
- API Discounts (from provider)
- **Total Profit (markup + discounts)**
- Profit margin %

### Ledger Reports
**Now track:**
- All transactions with both profit sources
- Daily/monthly profit breakdowns
- Per-category profit analysis
- API discount trends

---

## ⚙️ Configuration Guide

### Setting Up Profit Config (First Time)

**Create/Update:** `admin_settings/default`

```javascript
{
  // ... existing fields ...
  
  airtime_profit_config: {
    profit_mode: 'percentage',
    profit_value: 5.0,
    api_discount_mode: 'percentage',
    api_discount_value: 2.0
  },
  
  data_profit_config: {
    profit_mode: 'percentage',
    profit_value: 6.0,
    api_discount_mode: 'percentage',
    api_discount_value: 3.0
  },
  
  electricity_profit_config: {
    profit_mode: 'percentage',
    profit_value: 3.0,
    api_discount_mode: 'percentage',
    api_discount_value: 1.5
  },
  
  cable_tv_profit_config: {
    profit_mode: 'percentage',
    profit_value: 4.0,
    api_discount_mode: 'percentage',
    api_discount_value: 2.0
  }
}
```

### Adjusting Profit Rates

**Scenario 1: Increase Platform Markup**
```javascript
airtime_profit_config: {
  profit_value: 7.0,  // Changed from 5% to 7%
  // ... keep other fields same
}
```

**Scenario 2: StroWallet Changes API Discount**
```javascript
data_profit_config: {
  api_discount_value: 4.0,  // Changed from 3% to 4%
  // ... keep other fields same
}
```

**Scenario 3: Use Fixed Amounts**
```javascript
electricity_profit_config: {
  profit_mode: 'fixed',
  profit_value: 50,  // Always ₦50 markup
  api_discount_mode: 'fixed',
  api_discount_value: 20  // Always ₦20 discount
}
```

---

## 🧪 Testing the Update

### Test 1: Verify Calculation
```bash
# Buy ₦100 airtime
# Expected profit calculation:
# - Platform: ₦100 × 5% = ₦5
# - API: ₦100 × 2% = ₦2
# - Total: ₦7

# Check system_ledger collection:
{
  bill_amount: 100,
  user_charged: 105,
  profit_amount: 5,
  api_discount_amount: 2,
  total_profit: 7  ← Should be 7, not 5!
}
```

### Test 2: Dashboard Stats
```bash
# After several transactions
# Go to admin dashboard
# Check profit display:
# - Should show total profit (markup + API discount)
# - Not just markup alone
```

### Test 3: Different Bill Types
```bash
# Test each bill category:
- Airtime: Check airtime_profit_config used
- Data: Check data_profit_config used
- Electricity: Check electricity_profit_config used
- Cable TV: Check cable_tv_profit_config used
```

---

## 🔍 Monitoring & Debugging

### Check Profit Calculation
```typescript
// Cloud Function logs will show:
Profit Calculation for airtime:
  Bill Amount: ₦100
  Platform Profit: ₦5 (percentage: 5)
  API Discount: ₦2 (percentage: 2)
  Total Profit: ₦7
  Customer Pays: ₦105
  Cost to Us: ₦98
```

### Verify Ledger Entries
```bash
# Firestore → system_ledger
# Check recent entries:
# - profit_amount (platform)
# - api_discount_amount (API)
# - total_profit (sum)
```

### Audit Profit Reports
```bash
# Query ledger for date range:
db.collection('system_ledger')
  .where('created_at', '>=', startDate)
  .where('created_at', '<=', endDate)
  .get()

# Sum up:
# - Total platform_profit
# - Total api_discount
# - Total total_profit
```

---

## 🚨 Important Notes

### 1. Backward Compatibility
- Old ledger entries (before update) only have `profit_amount`
- New entries have `profit_amount` + `api_discount_amount` + `total_profit`
- Dashboard stats should handle both formats

### 2. Customer Pricing
- Customer NEVER sees API discount
- Customer only pays: Bill + Platform Markup
- API discount is internal business metric

### 3. StroWallet Charges
- They charge us: Bill Amount - API Discount
- Example: ₦100 bill with 2% discount = we pay ₦98
- API discount must match their actual rates!

### 4. Profit Margins
```
Gross Revenue = Sum of (user_charged)
Cost = Sum of (bill_amount - api_discount_amount)
Total Profit = Gross Revenue - Cost
Profit Margin % = (Total Profit / Gross Revenue) × 100
```

---

## 📋 Next Steps

### Immediate:
1. ✅ Profit calculation updated (DONE)
2. ⚠️ Deploy updated functions
3. ⚠️ Configure profit config in Firestore
4. ⚠️ Update getDashboardStats to show new metrics

### Soon:
1. Update admin UI to set both markup and API discount
2. Add profit breakdown chart (markup vs API discount)
3. Create profit trend analysis
4. Export profit reports with breakdown

---

## 🎉 Benefits of This Update

### For Business:
✅ **Accurate profit tracking** - Know true profit including API discounts  
✅ **Better pricing decisions** - See impact of both markup and discounts  
✅ **Profit optimization** - Identify best-performing categories  
✅ **Vendor negotiations** - Track API discount trends

### For Analytics:
✅ **Complete financial picture** - All profit sources tracked  
✅ **Granular reports** - Breakdown by profit type  
✅ **Historical trends** - See how discounts change over time  
✅ **Category comparison** - Which bills are most profitable?

### For Admins:
✅ **Clear dashboard** - See real total profit  
✅ **Easy configuration** - Set both values in one place  
✅ **Transparent accounting** - No hidden profit sources  
✅ **Audit trail** - Full ledger with all profit details

---

**Status:** ✅ Complete and Ready for Deployment  
**Breaking Changes:** None (backward compatible)  
**Requires:** Admin settings configuration with API discount values  
**Next:** Deploy functions and update admin dashboard UI
