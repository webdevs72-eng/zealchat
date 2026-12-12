# FCM Not Sent - Root Cause Found

## 🔍 **Problem Identified**

The merchant order detail screen is still using **OLD CLIENT-SIDE LOGIC** instead of calling the new Cloud Functions.

### Current Flow (WRONG):
```
Merchant clicks "Accept" 
  → _updateStatus(OrderStatus.accepted)
  → orderRepositoryProvider.updateOrderStatus() ← CLIENT-SIDE Firestore write
  → notificationHelperProvider.notifyOrderAccepted() ← LOCAL notification
  → NO Cloud Function called
  → NO FCM sent from server
```

### Expected Flow (CORRECT):
```
Merchant clicks "Accept"
  → Call acceptOrder Cloud Function
  → Cloud Function updates Firestore
  → Cloud Function sends FCM to customer & merchant
  → Return success
```

---

## 📂 **Files That Need Updating**

### 1. `lib/features/orders/screens/merchant_order_detail_screen.dart`
**Current code (line 109-147):**
```dart
Future<void> _updateStatus(OrderStatus newStatus) async {
  setState(() => _actionLoading = true);
  try {
    await ref
        .read(orderRepositoryProvider)
        .updateOrderStatus(order.id, newStatus);  // ← CLIENT-SIDE

    // Status-specific notifications
    try {
      final helper = ref.read(notificationHelperProvider);
      final product = await ref.read(productByIdProvider(order.productId).future);
      if (newStatus == OrderStatus.accepted) {
        await helper.notifyOrderAccepted(order, product.name);  // ← LOCAL
      } else if (newStatus == OrderStatus.preparing) {
        await helper.notifyOrderPreparing(order, product.name);  // ← LOCAL
      }
    } catch (e) {
      appLogger.e('Failed to send status notification', error: e);
    }
    // ...
```

**Needs to be:**
```dart
Future<void> _acceptOrder() async {
  setState(() => _actionLoading = true);
  try {
    final functions = FirebaseFunctions.instanceFor(region: 'europe-west1');
    final callable = functions.httpsCallable('acceptOrder');
    
    final result = await callable.call({'orderId': order.id});
    
    // Show success
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Order accepted successfully'),
          backgroundColor: Colors.green,
        ),
      );
    }
  } catch (e) {
    // Handle error
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed: $e')),
      );
    }
  } finally {
    if (mounted) setState(() => _actionLoading = false);
  }
}
```

---

## ✅ **Quick Fix Steps**

1. **Update merchant order detail screen**
   - Replace `_updateStatus()` method
   - Add separate methods: `_acceptOrder()`, `_rejectOrder()`, `_updateToPrepar ing()`, `_shipOrder()`
   - Each calls appropriate Cloud Function

2. **Remove old code**
   - Delete `orderRepositoryProvider.updateOrderStatus()` calls
   - Delete `notificationHelperProvider.notifyOrderAccepted()` calls
   - Delete all local notification logic

3. **Test**
   - Accept order → check FCM received
   - Reject order → check FCM received + refund
   - Update to preparing → check FCM received
   - Ship order → check FCM received

---

## 🎯 **Solution**

Create new methods in merchant screen that call Cloud Functions directly:

```dart
Future<void> _acceptOrder() async {
  // Call acceptOrder Cloud Function
}

Future<void> _rejectOrder() async {
  // Show reason dialog
  // Call rejectOrder Cloud Function with reason
}

Future<void> _updateToP reparing() async {
  // Call updateOrderStatus Cloud Function with status='preparing'
}

Future<void> _shipOrder() async {
  // Show delivery timeframe dialog
  // Call updateOrderStatus Cloud Function with status='shipped' and timeframe
}
```

---

## 📋 **Status**

- ✅ Cloud Functions deployed
- ❌ Flutter UI not updated (still using old code)
- ❌ No FCM being sent (Cloud Functions not being called)

**Next Step:** Update Flutter merchant order detail screen to call Cloud Functions.

