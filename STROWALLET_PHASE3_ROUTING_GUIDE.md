# StroWallet Phase 3: Routing & Integration Guide

This document provides the navigation routes and integration steps needed to wire up the Phase 3 bill payment screens in your app.

---

## 📍 Route Definitions

Add these routes to your GoRouter configuration (typically in `lib/core/routing/app_router.dart` or similar):

```dart
import 'package:go_router/go_router.dart';
import '../features/bill_payments/screens/bill_categories_screen.dart';
import '../features/bill_payments/screens/airtime_purchase_screen.dart';
import '../features/bill_payments/screens/data_purchase_screen.dart';
import '../features/bill_payments/screens/cable_tv_purchase_screen.dart';
import '../features/bill_payments/screens/electricity_purchase_screen.dart';
import '../features/bill_payments/screens/transaction_history_screen.dart';
import '../features/bill_payments/screens/transaction_receipt_screen.dart';

final goRouter = GoRouter(
  routes: [
    // ... existing routes ...
    
    // Bill Payment Routes
    GoRoute(
      path: '/bills',
      builder: (context, state) => const BillCategoriesScreen(),
    ),
    GoRoute(
      path: '/bills/airtime-purchase',
      builder: (context, state) => const AirtimePurchaseScreen(),
    ),
    GoRoute(
      path: '/bills/data-purchase',
      builder: (context, state) => const DataPurchaseScreen(),
    ),
    GoRoute(
      path: '/bills/cable-purchase',
      builder: (context, state) => const CableTVPurchaseScreen(),
    ),
    GoRoute(
      path: '/bills/electricity-purchase',
      builder: (context, state) => const ElectricityPurchaseScreen(),
    ),
    GoRoute(
      path: '/bills/history',
      builder: (context, state) {
        final categoryFilter = state.uri.queryParameters['category'];
        return TransactionHistoryScreen(categoryFilter: categoryFilter);
      },
    ),
    GoRoute(
      path: '/bills/receipt/:transactionId',
      builder: (context, state) {
        final transactionId = state.pathParameters['transactionId']!;
        return TransactionReceiptScreen(transactionId: transactionId);
      },
    ),
  ],
);
```

---

## 🔗 Navigation Examples

### From Main App Navigation

```dart
// Navigate to bill payment categories (main entry point)
context.push('/bills');

// Or using GoRouter.of(context)
GoRouter.of(context).push('/bills');
```

### From Wallet Screen

```dart
// Add a "Pay Bills" button in your wallet screen
ElevatedButton.icon(
  onPressed: () => context.push('/bills'),
  icon: const Icon(Icons.receipt_long),
  label: const Text('Pay Bills'),
)
```

### From Home Screen / Dashboard

```dart
// Quick action card
Card(
  child: ListTile(
    leading: const Icon(Icons.payment),
    title: const Text('Bill Payments'),
    subtitle: const Text('Airtime, Data, TV, Electricity'),
    trailing: const Icon(Icons.chevron_right),
    onTap: () => context.push('/bills'),
  ),
)
```

---

## 🎨 Integration with Existing UI

### Option 1: Bottom Navigation Bar

```dart
BottomNavigationBar(
  items: const [
    BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
    BottomNavigationBarItem(icon: Icon(Icons.account_balance_wallet), label: 'Wallet'),
    BottomNavigationBarItem(icon: Icon(Icons.receipt_long), label: 'Bills'), // NEW
    BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
  ],
  onTap: (index) {
    switch (index) {
      case 0: context.go('/home'); break;
      case 1: context.go('/wallet'); break;
      case 2: context.go('/bills'); break; // Navigate to bills
      case 3: context.go('/profile'); break;
    }
  },
)
```

### Option 2: Drawer Menu

```dart
Drawer(
  child: ListView(
    children: [
      // ... existing items ...
      ListTile(
        leading: const Icon(Icons.receipt_long),
        title: const Text('Bill Payments'),
        onTap: () {
          Navigator.pop(context); // Close drawer
          context.push('/bills');
        },
      ),
    ],
  ),
)
```

### Option 3: Home Screen Quick Actions

```dart
GridView.count(
  crossAxisCount: 2,
  children: [
    _QuickActionCard(
      icon: Icons.send_to_mobile,
      label: 'Send Money',
      onTap: () => context.push('/transfer'),
    ),
    _QuickActionCard(
      icon: Icons.receipt_long,
      label: 'Pay Bills', // NEW
      onTap: () => context.push('/bills'),
    ),
    // ... more actions
  ],
)
```

---

## 📱 Deep Linking Support

### Configure Deep Links

```dart
// android/app/src/main/AndroidManifest.xml
<intent-filter>
  <action android:name="android.intent.action.VIEW" />
  <category android:name="android.intent.category.DEFAULT" />
  <category android:name="android.intent.category.BROWSABLE" />
  <data
    android:scheme="yourapp"
    android:host="bills" />
</intent-filter>

// Examples:
// yourapp://bills
// yourapp://bills/airtime-purchase
// yourapp://bills/receipt/txn_123456
```

### Handle Deep Link Parameters

```dart
// Direct link to specific category with pre-filled data
GoRoute(
  path: '/bills/airtime-purchase',
  builder: (context, state) {
    final phone = state.uri.queryParameters['phone'];
    final amount = state.uri.queryParameters['amount'];
    return AirtimePurchaseScreen(
      initialPhone: phone,
      initialAmount: amount != null ? double.tryParse(amount) : null,
    );
  },
),

// Usage: yourapp://bills/airtime-purchase?phone=08012345678&amount=1000
```

---

## 🔔 Push Notification Navigation

### Handle Notification Tap

```dart
// When user taps notification for completed transaction
void handleNotificationTap(RemoteMessage message) {
  final transactionId = message.data['transactionId'];
  if (transactionId != null) {
    // Navigate to receipt
    navigatorKey.currentContext?.push('/bills/receipt/$transactionId');
  }
}
```

---

## 🧩 Widget Integration Snippets

### Recent Bills Widget (for Home Screen)

```dart
class RecentBillsWidget extends ConsumerWidget {
  const RecentBillsWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recentTransactions = ref.watch(recentTransactionsProvider);

    return Card(
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.receipt_long),
            title: const Text('Recent Bill Payments'),
            trailing: TextButton(
              onPressed: () => context.push('/bills/history'),
              child: const Text('See All'),
            ),
          ),
          recentTransactions.when(
            loading: () => const CircularProgressIndicator(),
            error: (_, __) => const Text('Failed to load'),
            data: (transactions) {
              if (transactions.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No recent transactions'),
                );
              }
              return Column(
                children: transactions.take(3).map((tx) {
                  return ListTile(
                    leading: Icon(_getCategoryIcon(tx.category)),
                    title: Text(tx.category.displayName),
                    subtitle: Text(tx.recipient),
                    trailing: Text('₦${tx.totalCharged.toStringAsFixed(2)}'),
                    onTap: () => context.push('/bills/receipt/${tx.id}'),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}
```

### Quick Bill Payment Buttons

```dart
class QuickBillActions extends StatelessWidget {
  const QuickBillActions({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _QuickBillButton(
          icon: Icons.phone_android,
          label: 'Airtime',
          onTap: () => context.push('/bills/airtime-purchase'),
        ),
        _QuickBillButton(
          icon: Icons.wifi,
          label: 'Data',
          onTap: () => context.push('/bills/data-purchase'),
        ),
        _QuickBillButton(
          icon: Icons.tv,
          label: 'Cable',
          onTap: () => context.push('/bills/cable-purchase'),
        ),
        _QuickBillButton(
          icon: Icons.bolt,
          label: 'Power',
          onTap: () => context.push('/bills/electricity-purchase'),
        ),
      ],
    );
  }
}
```

---

## 🔐 Protected Routes (Optional)

### Require Authentication

```dart
GoRoute(
  path: '/bills',
  redirect: (context, state) {
    final isLoggedIn = /* check auth state */;
    if (!isLoggedIn) {
      return '/login?redirect=/bills';
    }
    return null;
  },
  builder: (context, state) => const BillCategoriesScreen(),
)
```

### Require Wallet Setup

```dart
GoRoute(
  path: '/bills',
  redirect: (context, state) async {
    final hasWallet = /* check if user has wallet */;
    if (!hasWallet) {
      return '/wallet/setup?redirect=/bills';
    }
    return null;
  },
  builder: (context, state) => const BillCategoriesScreen(),
)
```

---

## 📋 Checklist for Integration

### ✅ Required Steps
- [ ] Add routes to GoRouter configuration
- [ ] Import all 7 screen files
- [ ] Add navigation entry point (BottomNav, Drawer, or Home screen)
- [ ] Test navigation to all screens
- [ ] Verify back button behavior
- [ ] Test deep links (if implemented)

### ✅ Optional Enhancements
- [ ] Add quick action widgets on home screen
- [ ] Create recent bills widget
- [ ] Implement push notification navigation
- [ ] Add bill payment shortcut in wallet screen
- [ ] Create bill payment history summary widget
- [ ] Add spending analytics widget

---

## 🧪 Test Navigation Flow

### Manual Test Checklist

1. **Main Entry Point**
   - [ ] Navigate to `/bills` from app
   - [ ] Verify categories screen loads
   - [ ] Check wallet balance displays correctly

2. **Purchase Flows**
   - [ ] Tap Airtime → Navigate to airtime screen
   - [ ] Tap Data → Navigate to data screen
   - [ ] Tap Cable TV → Navigate to cable screen
   - [ ] Tap Electricity → Navigate to electricity screen

3. **Transaction History**
   - [ ] Tap history icon → Navigate to history screen
   - [ ] Filter by category
   - [ ] Tap transaction → Navigate to receipt
   - [ ] Tap back button → Return to history

4. **Receipt Screen**
   - [ ] Tap "Repeat Transaction" → Navigate to appropriate purchase screen
   - [ ] Tap back button → Return to previous screen
   - [ ] Share button (placeholder)
   - [ ] Download button (placeholder)

5. **Deep Links** (if implemented)
   - [ ] Test `yourapp://bills`
   - [ ] Test `yourapp://bills/airtime-purchase`
   - [ ] Test `yourapp://bills/receipt/txn_123`

---

## 🚨 Common Issues & Solutions

### Issue: Routes not found
**Solution:** Ensure all screen imports are correct and routes are added to GoRouter

### Issue: Navigation state lost after purchase
**Solution:** Use `context.push()` instead of `context.go()` to preserve back stack

### Issue: Receipt screen shows "not found"
**Solution:** Verify transactionId is passed correctly via path parameter

### Issue: History screen doesn't show transactions
**Solution:** Check Riverpod providers are properly initialized and Firestore permissions allow reads

### Issue: Back button doesn't work as expected
**Solution:** Use `context.push()` for forward navigation and `context.pop()` for back navigation

---

## 📚 Additional Resources

- **GoRouter Documentation:** https://pub.dev/packages/go_router
- **Riverpod Navigation:** https://riverpod.dev/docs/concepts/reading/#using-ref-to-interact-with-providers
- **Flutter Deep Linking:** https://docs.flutter.dev/ui/navigation/deep-linking

---

**Ready to integrate! All screens are self-contained and ready for routing.** 🚀
