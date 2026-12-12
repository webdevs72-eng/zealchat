# Order System Complete Redesign - Specification

## 🎯 Overview
Complete server-side order management with Cloud Functions, FCM topics, merchant stats, customer ratings, and automated timeouts.

---

## 📊 Order Flow & Stages

### Stage 1: ORDER PLACED → PAID (Existing ✅)
- Customer places order
- Payment held in escrow
- Status: `paid`
- Notifications: Buyer, Merchant, Admin topic

### Stage 2: MERCHANT RESPONSE (5 hour deadline)
**Accept:**
- Status: `paid` → `accepted`
- FCM: Customer, Merchant
- Stats: `orders_accepted++`, `avg_response_time` updated
- Escrow: Still held

**Reject:**
- Status: `paid` → `cancelled`
- Escrow: Refunded to customer
- FCM: Customer, Merchant, Admin topic
- Stats: `orders_rejected++`, `rejection_rate` updated
- Reason: Stored in order

**Auto-Reject (5 hour timeout):**
- Status: `paid` → `cancelled`
- Escrow: Refunded
- FCM: Customer, Merchant (ranking reduced alert), Admin topic
- Stats: `orders_rejected++`, `responsiveness_score--`, `auto_rejections++`
- Reason: "Unresponsive merchant"
- Countdown fcm alerts: 2h, 1h, 30m, 5m left

### Stage 3: PREPARING
- Merchant changes status
- Status: `accepted` → `preparing`
- FCM: Customer, Merchant
- **Customer can NO LONGER cancel** (2h cancel window closed)

### Stage 4: SHIPPED
- Merchant marks as shipped
- Merchant selects delivery timeframe range (e.g., "3-5 hours", "1-2 days")
- Status: `preparing` → `shipped`
- FCM: Customer, Merchant
- Tracking: Delivery countdown starts

### Stage 5: DELIVERY CONFIRMATION (Customer action required)
**Customer confirms (within expected timeframe):**
- Status: `shipped` → `delivered` → `completed`
- Escrow: Released to merchant
- FCM: Customer, Merchant, Admin topic
- Stats: `orders_completed++`, merchant `total_revenue` updated
- Customer can review/rate store

**Customer doesn't confirm (after expected delivery + buffer):**
- Reminder FCMs every 6 hours
- After 24 hours → Status: `frozen`
- FCM: Admin topic (requires manual review)
- Admin dashboard: Frozen orders screen
- Support button appears for customer

**Frozen Order Resolution (Admin):**
- Admin reviews case
- Messages both parties
- Decides outcome:
  - Complete order (release escrow)
  - Cancel/Refund order
  - Partial refund
- FCM: Customer, Merchant, Admin topic

---

## 👤 Merchant Stats System

### Core Metrics (stored in `merchants/{merchantId}`)
```typescript
{
  // Order Stats
  total_orders: number,
  orders_accepted: number,
  orders_rejected: number,
  orders_completed: number,
  auto_rejections: number,
  
  // Performance Metrics
  acceptance_rate: number, // orders_accepted / total_orders
  rejection_rate: number, // orders_rejected / total_orders
  completion_rate: number, // orders_completed / orders_accepted
  avg_response_time: number, // seconds to accept/reject
  responsiveness_score: number, // 0-100, factors in auto-rejections
  
  // Financial
  total_revenue: number,
  avg_order_value: number,
  
  // Rating
  rating: number, // 1-5 stars
  total_reviews: number,
  
  // Ranking (calculated)
  rank_score: number, // composite score for listing order
  
  // Timestamps
  last_order_at: timestamp,
  stats_updated_at: timestamp
}
```

### Rank Score Calculation
```typescript
rank_score = (
  acceptance_rate * 30 +
  responsiveness_score * 25 +
  completion_rate * 20 +
  rating * 20 +
  (1 - rejection_rate) * 5
)
```

---

## 👥 Customer Stats System

### Core Metrics (stored in `users/{userId}`)
```typescript
{
  // Order Stats
  total_orders: number,
  completed_orders: number,
  cancelled_orders: number,
  disputed_orders: number,
  
  // Reliability
  confirmation_rate: number, // % of orders confirmed on time
  avg_confirmation_time: number, // hours after delivery
  late_confirmations: number,
  frozen_orders: number,
  
  // Rating
  customer_rating: number, // 0-100 reliability score
  
  // Behavior flags
  is_problematic: boolean, // true if rating < 50
  warnings_count: number,
  
  // Timestamps
  last_order_at: timestamp,
  stats_updated_at: timestamp
}
```

### Customer Rating Calculation
```typescript
customer_rating = (
  confirmation_rate * 40 +
  (1 - (frozen_orders / total_orders)) * 30 +
  (1 - (disputed_orders / total_orders)) * 20 +
  (1 - (cancelled_orders / total_orders)) * 10
)
```

---

## ⏰ Timeframes & Deadlines

### Merchant Response: 5 hours
- Countdown starts when order is placed
- Alerts at: 2h left, 1h left, 30m left, 5m left
- Auto-reject + penalty if deadline passed

### Customer Cancellation: 2 hours
- Can cancel within 2h of placing order
- ONLY if status is `paid` or `accepted` (not `preparing` or beyond)
- Full refund from escrow

### Delivery Confirmation: Delivery time + 24h grace period
- Expected delivery: Merchant sets range (e.g., 3-5 hours)
- Grace period: 24h after upper bound
- Example: "3-5 hours" = 5 hours + 24h = 29 hours total
- Reminders every 6h after expected delivery
- Frozen after 24h grace period

### Frozen Order Resolution: No deadline
- Admin manually reviews
- Customer sees "Support" button
- Both parties can be contacted

---

## 📢 FCM Notification Strategy

### Topics
- `admin_order_notifications` - All order events for subscribed admins

### Direct Notifications
- Customer token (from `users/{userId}.fcm_token`)
- Merchant token (from `users/{merchantUserId}.fcm_token`)

### Notification Matrix

| Event | Customer | Merchant | Admin Topic |
|-------|----------|----------|-------------|
| Order Placed | ✅ | ✅ | ✅ |
| Order Accepted | ✅ | ✅ | ❌ |
| Order Rejected | ✅ | ✅ | ✅ |
| Order Auto-Rejected | ✅ | ✅ (penalty) | ✅ |
| Preparing | ✅ | ✅ | ❌ |
| Shipped | ✅ | ✅ | ❌ |
| Delivery Reminder (6h) | ✅ | ❌ | ❌ |
| Order Frozen | ❌ | ❌ | ✅ |
| Order Completed | ✅ | ✅ | ✅ |
| Response Countdown (2h, 1h, 30m, 5m) | ❌ | ✅ | ❌ |

---

## 🔧 Cloud Functions Required

### 1. `acceptOrder` (HTTPS Callable)
- Input: `{ orderId }`
- Auth: Merchant only
- Actions:
  - Verify merchant owns order
  - Update status: `paid` → `accepted`
  - Calculate response time
  - Update merchant stats
  - Send FCM to customer, merchant
  - Set `accepted_at` timestamp

### 2. `rejectOrder` (HTTPS Callable)
- Input: `{ orderId, reason }`
- Auth: Merchant only
- Actions:
  - Verify merchant owns order
  - Update status: `paid` → `cancelled`
  - Refund escrow to customer
  - Calculate response time
  - Update merchant stats (rejection)
  - Send FCM to customer, merchant, admin topic
  - Set `cancelled_at` timestamp

### 3. `cancelOrder` (HTTPS Callable)
- Input: `{ orderId, reason }`
- Auth: Customer only
- Actions:
  - Verify customer owns order
  - Verify status is `paid` or `accepted`
  - Verify within 2h window
  - Refund escrow to customer
  - Update customer stats
  - Send FCM to merchant, admin topic
  - Set `cancelled_at` timestamp

### 4. `updateOrderStatus` (HTTPS Callable)
- Input: `{ orderId, status, deliveryTimeframe? }`
- Auth: Merchant only
- Statuses: `preparing`, `shipped`
- Actions:
  - Verify merchant owns order
  - Update status
  - If `shipped`: Store delivery timeframe, start countdown
  - Send FCM to customer, merchant
  - Update timestamps

### 5. `confirmDelivery` (HTTPS Callable)
- Input: `{ orderId }`
- Auth: Customer only
- Actions:
  - Verify customer owns order
  - **Check if already confirmed** (prevent double-click)
  - Update status: `shipped` → `delivered` → `completed`
  - Release escrow to merchant
  - Calculate confirmation time
  - Update merchant stats (completion, revenue)
  - Update customer stats (confirmation rate)
  - Send FCM to customer, merchant, admin topic
  - Set `completed_at` timestamp
  - **Return: success + prevent duplicate calls**

### 6. `processOrderTimeouts` (Scheduled Function - runs every 1 minute)
- Checks all orders with pending deadlines
- **Merchant Response (5h):**
  - Find orders where `created_at + 5h < now` and status is `paid`
  - Auto-reject orders
  - Refund escrow
  - Update merchant stats (penalty)
  - Send FCM (auto-reject notifications)
- **Merchant Response Alerts:**
  - Find orders with 2h, 1h, 30m, 5m left
  - Send countdown FCM to merchant
- **Delivery Confirmation (expected + 24h):**
  - Find shipped orders past deadline
  - Change status to `frozen`
  - Send FCM to admin topic
- **Delivery Reminders (every 6h):**
  - Find orders past expected delivery
  - Send reminder FCM to customer

### 7. `resolveF rozenOrder` (HTTPS Callable)
- Input: `{ orderId, resolution, notes }`
- Auth: Admin only
- Resolutions: `complete`, `refund`, `partial_refund`
- Actions:
  - Update order status and resolution
  - Handle escrow accordingly
  - Update stats for both parties
  - Send FCM to customer, merchant, admin topic

### 8. `updateMerchantStats` (Firestore Trigger)
- Trigger: `orders/{orderId}` on update/create
- Recalculates merchant stats
- Updates rank score

### 9. `updateCustomerStats` (Firestore Trigger)
- Trigger: `orders/{orderId}` on update/create
- Recalculates customer stats
- Updates customer rating

---

## 🗄️ Firestore Schema Updates

### `orders/{orderId}` (New Fields)
```typescript
{
  // Response tracking
  merchant_response_deadline: timestamp, // created_at + 5h
  responded_at: timestamp | null,
  response_time: number | null, // seconds
  
  // Delivery tracking
  delivery_timeframe: string | null, // "3-5 hours", "1-2 days"
  expected_delivery_min: timestamp | null,
  expected_delivery_max: timestamp | null,
  delivery_confirmation_deadline: timestamp | null,
  confirmation_reminders_sent: number,
  
  // Frozen order
  frozen_at: timestamp | null,
  frozen_reason: string | null,
  resolution: string | null, // 'complete', 'refund', 'partial_refund'
  admin_notes: string | null,
  
  // Stats context
  customer_rating_at_order: number, // Customer's rating when order was placed
  merchant_rank_at_order: number, // Merchant's rank when order was placed
}
```

### `merchants/{merchantId}.stats` (New Sub-collection)
Stores historical stats snapshots for analytics

### `users/{userId}.order_stats` (New Fields)
Customer reliability metrics

---

## 🖥️ Admin Screens

### 1. Frozen Orders Management
**Route:** `/admin/orders/frozen`
**Features:**
- List all orders with status `frozen`
- Filter by: age, merchant, customer
- View full order details
- Message customer/merchant (placeholder for now)
- Resolve order (complete, refund, partial)
- FCM notification on resolution

### 2. Admin Dashboard Updates
**Quick Actions Section:**
- "Frozen Orders" badge (count)
- Direct navigation button

---

## 📱 Flutter UI Updates

### Merchant Order Detail Screen
**Show:**
- Customer rating/stats badge
- Delivery address (from `shipping_address_id`)
- Response countdown timer (if pending)
- Accept/Reject buttons (if status = `paid`)
- Status update buttons (Preparing, Shipped)
- Delivery timeframe selector (custom ranges)
- Disclaimer: "Keep proof of shipment documented"

### Customer Order Detail Screen
**Show:**
- Merchant stats badge (rating, responsiveness)
- Cancel button (if within 2h AND status not `preparing`+)
- Delivery timeframe range (not exact time)
- Confirm Received button (if status = `shipped`)
  - **One-time click protection**
  - Disabled after first click
- Support button (if status = `frozen`)
- Order timeline with estimated ranges

---

## 🗑️ Code to Remove

### Flutter (Client-side)
1. All local notification systems for orders
2. `updateOrderStatus()` direct Firestore writes
3. `completePayment()` client-side logic
4. Any direct wallet transaction writes

### Identify Files:
- `lib/features/orders/services/*` - Check for client-side updates
- `lib/features/orders/repositories/*` - Remove direct Firestore writes
- `lib/features/orders/providers/*` - Remove local notification logic

---

## 🚀 Implementation Phases

### Phase 1: Cloud Functions (Core Logic) ✅ PRIORITY
1. Create `acceptOrder.ts`
2. Create `rejectOrder.ts`
3. Create `cancelOrder.ts`
4. Create `updateOrderStatus.ts`
5. Create `confirmDelivery.ts` (double-click protection)
6. Create `processOrderTimeouts.ts` (scheduled)
7. Create `resolveF rozenOrder.ts`
8. Update `updateMerchantStats.ts` trigger
9. Create `updateCustomerStats.ts` trigger
10. Deploy all functions

###w
### Phase 3: Flutter UI - Merchant
1. Update merchant order detail screen
2. Add Accept/Reject buttons + Cloud Function calls
3. Add response countdown timer
4. Add delivery timeframe selector (custom)
5. Add status update buttons
6. Remove all client-side order update logic

### Phase 4: Flutter UI - Customer
1. Update customer order detail screen
2. Add cancel button (with 2h check)
3. Update delivery info display (ranges)
4. Add confirm received button (one-click protection)
5. Add support button (for frozen orders)
6. Remove all client-side payment/confirmation logic

### Phase 5: Admin UI
1. Create frozen orders screen
2. Add navigation to admin dashboard
3. Implement resolution UI
4. Test admin workflows

### Phase 6: Testing & Cleanup
1. Test full order flows
2. Test timeout scenarios
3. Test FCM delivery
4. Remove all old local notification code
5. Update Firestore rules
6. Update security rules for new functions
7. Add Firestore indexes

---

## 🔐 Security Rules Updates

```javascript
// orders collection
match /orders/{orderId} {
  // No client writes allowed (except through Cloud Functions)
  allow write: if false;
  
  // Read permissions
  allow read: if 
    request.auth != null && (
      resource.data.user_id == request.auth.uid ||
      isAdmin() ||
      isMerchantOwner(resource.data.merchant_id)
    );
}
```

---

## 📊 Firestore Indexes Required

```json
{
  "collectionGroup": "orders",
  "fields": [
    {"fieldPath": "status", "order": "ASCENDING"},
    {"fieldPath": "merchant_response_deadline", "order": "ASCENDING"}
  ]
},
{
  "collectionGroup": "orders",
  "fields": [
    {"fieldPath": "status", "order": "ASCENDING"},
    {"fieldPath": "delivery_confirmation_deadline", "order": "ASCENDING"}
  ]
},
{
  "collectionGroup": "orders",
  "fields": [
    {"fieldPath": "status", "order": "ASCENDING"},
    {"fieldPath": "created_at", "order": "DESCENDING"}
  ]
}
```

---

## ✅ Success Criteria

- [ ] Zero client-side order updates
- [ ] All logic in Cloud Functions
- [ ] FCM topics working for admins
- [ ] Merchant stats updating correctly
- [ ] Customer ratings calculating properly
- [ ] Timeouts firing on schedule
- [ ] Escrow refunds working
- [ ] Double-click protection on confirm
- [ ] Admin can resolve frozen orders
- [ ] All old local notifications removed

