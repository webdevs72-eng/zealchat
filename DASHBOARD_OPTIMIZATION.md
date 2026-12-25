# Dashboard Stats Optimization

## Problem
`getDashboardStats` was making **2,000-3,000+ Firestore reads per call** by querying ALL documents from multiple collections without limits.

## Solution: Multi-Tier Caching Strategy

Separated dashboard data into three categories with appropriate caching:

### 1. Real-Time Data (30-second cache)
**What:** Today's transactions, recent activity  
**Why:** Needs to be fresh for active monitoring  
**Queries:**
- Today's bill_payment_transactions (date-filtered)
- Today's wallet_transactions (date-filtered)
- Today's checkout_transactions (date-filtered)
- Last 10 recent transactions (limited)

**Reads per refresh:** ~50-100 reads  
**Refresh frequency:** Every 30 seconds if accessed  
**Daily reads:** ~2,880 reads (if accessed continuously)

### 2. Slow-Changing Data (1-hour cache)
**What:** Total users, active users, wallet balances  
**Why:** Changes slowly, doesn't need frequent updates  
**Queries:**
- User count (aggregation - 1 read)
- Active users in last 30 days (filtered + select user_id only)
- Total wallet balance (select balance field only)

**Reads per refresh:** ~20-50 reads  
**Refresh frequency:** Every 1 hour  
**Daily reads:** ~480-1,200 reads

### 3. Static Data (24-hour cache)
**What:** Provider balances (StroWallet, VTU.ng)  
**Why:** Updated manually/externally, rarely changes  
**Queries:**
- system_health/strowallet (1 read)
- system_health/vtu_naija (1 read)

**Reads per refresh:** 2 reads  
**Refresh frequency:** Every 24 hours  
**Daily reads:** 2 reads

## Impact Comparison

### Before Optimization
```
Per Call:
- ALL bill_payment_transactions: 1,000+ reads
- ALL wallet_transactions: 500+ reads
- ALL checkout_transactions: 200+ reads
- ALL users: 100+ reads
- Other queries: 200+ reads
= ~2,500 reads per call

Frequency: Every 1-2 minutes (30-60 calls/hour)

Daily Total: 30 calls/hour × 24 hours × 2,500 reads
= 1,800,000 reads/day 🔥
```

### After Optimization
```
Real-time (30s cache):
- Today's transactions: ~50-100 reads
- Fetched: 2 times/minute = 2,880 reads/day

Slow-change (1h cache):
- User stats: ~20-50 reads
- Fetched: 24 times/day = 480-1,200 reads/day

Static (24h cache):
- Provider balances: 2 reads
- Fetched: 1 time/day = 2 reads/day

Daily Total: 2,880 + 1,200 + 2
= 4,082 reads/day ✅

Reduction: 99.8% fewer reads!
```

## Key Optimizations

1. **Removed unbounded queries**
   - OLD: `.collection('bill_payment_transactions').get()` (reads EVERYTHING)
   - NEW: `.where('created_at', '>=', todayStart).get()` (reads only today)

2. **Removed all-time totals**
   - These required scanning ALL transactions ever
   - Can be added as separate on-demand endpoint if truly needed
   - Alternative: Use Firestore aggregation or pre-computed counters

3. **Used field selection**
   - OLD: Fetch entire document
   - NEW: `.select('user_id')` or `.select('balance')` (fetch only needed fields)

4. **Used aggregation queries**
   - OLD: Fetch all users, count in code
   - NEW: `.collection('users').count().get()` (server-side count, 1 read)

5. **Separated cache layers**
   - Frequently changing data: Short cache (30s)
   - Rarely changing data: Long cache (1-24 hours)
   - Prevents unnecessary queries for static data

## Flutter App Changes Needed

The optimized API no longer returns these fields:
- `total_transactions` (all-time)
- `total_revenue` (all-time)
- `total_profit` (all-time)
- `total_deposits` (all-time)
- `total_deposit_amount` (all-time)
- `total_withdrawals` (all-time)
- `total_withdrawal_amount` (all-time)
- `transactions_by_category` (all-time breakdown)

**Options:**
1. **Remove from UI** - Focus on today's stats only (most useful anyway)
2. **Create separate on-demand endpoint** - `/api/v1/admin/getAllTimeStats` that user explicitly requests
3. **Use pre-computed counters** - Update counters via Firestore triggers when transactions occur

## Deployment

**Status:** ✅ Code ready, not yet deployed

**To deploy:**
```bash
cd backend
git add -A
git commit -m "Optimize dashboard stats with multi-tier caching (99.8% read reduction)"
git push origin main
```

## Monitoring

After deployment, check:
1. **Firebase Console → Usage** - Firestore read count should drop dramatically
2. **Railway logs** - Look for cache hit messages:
   - `📦 Returning cached real-time data`
   - `📦 Returning cached slow-change data`
   - `📦 Returning cached static data`
3. **Dashboard functionality** - Verify all stats display correctly

## Future Enhancements

1. **Redis/Memcached** - Share cache across server instances
2. **Firestore triggers** - Update pre-computed stats when transactions occur
3. **Daily stats collection** - Store `daily_stats/{date}` documents for historical data
4. **Websocket updates** - Push real-time updates to dashboard instead of polling
