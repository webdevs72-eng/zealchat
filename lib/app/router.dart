import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../core/utils/logger.dart';
import '../core/utils/navigation_helper.dart';
import '../main.dart'; // For navigatorKey and CallKit functions
import '../features/authentication/screens/login_screen.dart';
import '../features/authentication/screens/password_reset_screen.dart';
import '../features/authentication/screens/register_screen.dart';
import '../features/authentication/screens/passcode_login_screen.dart';
import '../features/authentication/screens/permissions_screen.dart';
import '../features/authentication/screens/splash_screen.dart';
import '../features/profile/screens/edit_profile_screen.dart';
import '../features/profile/screens/user_profile_screen.dart';
import '../features/wallet/screens/wallet_screen.dart';
import '../features/wallet/screens/wallet_transaction_history_screen.dart';
import '../features/wallet/screens/wallet_transaction_detail_screen.dart';
import '../features/zealpoints/screens/zealpoint_balance_screen.dart';
import '../features/zealpoints/screens/zealpoint_history_screen.dart';
import '../features/wallet/screens/payment_success_screen.dart';
import '../features/transfer/screens/transfer_screen.dart';
import '../features/transfer/screens/transfer_summary_screen.dart';
import '../features/transfer/screens/transfer_receipt_screen.dart';
import '../features/transfer/screens/beneficiaries_screen.dart';
import '../features/merchants/screens/merchant_application_screen.dart';
import '../features/merchants/screens/merchant_dashboard_screen.dart';
import '../features/merchants/screens/merchant_store_management_screen.dart';
import '../features/merchants/screens/merchant_store_screen.dart';
import '../features/merchants/screens/merchant_products_management_screen.dart';
import '../features/merchants/screens/merchant_wallet_screen.dart';
import '../features/merchants/screens/merchant_transactions_screen.dart';
import '../features/merchants/screens/merchant_application_status_screen.dart';
import '../features/products/screens/product_details_screen.dart';
import '../features/products/screens/product_form_screen.dart';
import '../features/categories/screens/category_products_screen.dart';
import '../features/orders/screens/order_history_screen.dart';
import '../features/orders/screens/order_details_screen.dart';
import '../features/orders/screens/merchant_order_detail_screen.dart';
import '../features/orders/screens/checkout_screen.dart';
import '../features/home/screens/search_results_screen.dart';
import '../features/home/screens/search_screen.dart';
import '../features/bill_payments/screens/bill_detail_screens.dart';
import '../features/bill_payments/screens/purchase_summary_screen.dart';
import '../features/bill_payments/screens/betting_payment_summary_screen.dart';
import '../features/bill_payments/screens/transaction_receipt_screen.dart';
import '../features/bill_payments/models/bill_payment_models.dart';
import '../features/saved_addresses/screens/saved_addresses_screen.dart';
import '../features/saved_addresses/screens/address_form_screen.dart';
import '../features/wishlist/screens/wishlist_screen.dart';
import '../features/reviews/screens/review_screens.dart';
import '../features/notifications/screens/notifications_screen.dart';
import '../features/referral/screens/referral_screen.dart';
import '../features/chats/screens/chat_screens.dart';
import '../features/chats/screens/chat_search_screen.dart';
import '../features/chats/screens/user_details_screen.dart';
import '../features/chats/screens/group_info_screen.dart';
import '../features/chats/screens/join_group_screen.dart';
import '../features/chats/screens/new_chat_screen.dart';
import '../features/chats/screens/tag_management_screen.dart';
import '../features/chats/screens/share_to_chat_screen.dart';
import '../features/orders/screens/merchant_orders_screen.dart';
// Phase 4 Admin Dashboard imports
import '../features/admin/screens/admin_dashboard_home_screen.dart';
import '../features/admin/screens/strowallet_config_screen.dart';
import '../features/admin/screens/profit_settings_screen.dart';
import '../features/admin/screens/zealpoint_admin_screen.dart';
import '../features/admin/screens/pending_transactions_screen.dart';
import '../features/admin/screens/transaction_monitoring_screen.dart';
import '../features/admin/screens/transaction_reports_screen.dart';
import '../features/admin/screens/user_management_screen.dart';
import '../features/admin/screens/system_health_screen.dart';
import '../features/admin/screens/activity_logs_screen.dart';
import '../features/admin/screens/notification_settings_screen.dart';
import '../features/admin/screens/error_logging_settings_screen.dart';
import '../features/admin/screens/temp_errors_screen.dart';
import '../features/admin/screens/admin_announcement_screen.dart';
import '../features/admin/screens/admin_announcements_list_screen.dart';
// Test screens
import '../test_betting_api_screen.dart';
// Marketplace Admin imports
import '../features/admin/screens/admin_access_screen.dart';
import '../features/admin/screens/admin_merchants_screen.dart';
import '../features/admin/screens/admin_merchant_detail_screen.dart';
import '../features/admin/screens/admin_user_management_screen.dart';
import '../features/admin/screens/admin_order_management_screen.dart';
import '../features/admin/screens/admin_frozen_orders_screen.dart';
import '../features/admin/screens/admin_dispute_resolution_screen.dart';
import '../features/admin/screens/admin_withdrawal_processing_screen.dart';
import '../features/admin/screens/admin_product_moderation_screen.dart';
import '../features/admin/screens/admin_settings_screen.dart';
import '../features/admin/screens/admin_api_settings_screen.dart';
import '../features/admin/screens/admin_category_management_screen.dart';
import '../features/settings/screens/settings_screen.dart';
import 'main_screen.dart';
import '../features/merchants/screens/merchant_products_management_screen.dart';
import '../features/onboarding/screens/onboarding_screen.dart';
import '../features/onboarding/screens/kyc_step1_screen.dart';
import '../features/onboarding/screens/tier1_upgrade_flow_screen.dart';
import '../features/onboarding/screens/onboarding_check_screen.dart';
import '../features/pin/screens/set_pin_screen.dart';
import '../core/services/share_handler_service.dart';

const _publicRoutes = [
  '/',
  '/login',
  '/register',
  '/password-reset',
  '/passcode-login',
  '/onboarding',
  '/kyc-step1',
];

String? _guardRedirect(GoRouterState state) {
  final user = FirebaseAuth.instance.currentUser;
  final path = state.uri.path;
  final isPublic = _publicRoutes.contains(path);

  // CRITICAL: If app was opened via CallKit Accept, bypass splash and go to /chats
  if (path == '/' && isOpenedViaCallKitAccept() && user != null) {
    appLogger.i(
      '[ROUTER] 🎯 App opened via CallKit Accept, bypassing splash → /chats',
    );
    print(
      '[ROUTER] 🎯 App opened via CallKit Accept, bypassing splash → /chats',
    );
    return '/chats';
  }

  // Splash screen always allowed
  if (path == '/') {
    return null;
  }

  if (user == null) {
    // User not logged in - redirect to login unless already on public route
    if (isPublic) {
      return null;
    }
    appLogger.d('[ROUTER] No user, redirecting to /login from $path');
    return '/login';
  }

  // Check for pending share - redirect to share screen if logged in
  final pendingShare = ShareHandlerService.getPendingShare();
  if (pendingShare != null && path != '/chats/share') {
    appLogger.i(
      '[ROUTER] Pending share detected, will redirect to /chats/share',
    );
    // Note: The actual navigation happens in the share screen route handler
  }

  // User logged in - redirect away from public pages except KYC
  if (isPublic) {
    if (path == '/kyc-step1') {
      return null;
    }
    appLogger.d('[ROUTER] User logged in, redirecting to /chats from $path');
    return '/chats';
  }

  return null;
}

const _branches = [
  (path: '/chats', index: 0),
  (path: '/status', index: 1),
  (path: '/bills', index: 2),
  (path: '/home', index: 3),
  (path: '/profile', index: 4),
];

int _indexForPath(String path) {
  for (final b in _branches) {
    if (path.startsWith(b.path)) return b.index;
  }
  return 0;
}

final router = GoRouter(
  navigatorKey:
      navigatorKey, // Add global navigator key for background navigation
  initialLocation: '/',
  redirect: (context, state) {
    final redirectPath = _guardRedirect(state);
    if (redirectPath != null) {
      appLogger.d(
        '[DEBUG ROUTER] Redirect from ${state.uri.path} to $redirectPath',
      );
    }
    return redirectPath;
  },
  refreshListenable: _AuthChangeNotifier(),
  errorPageBuilder: (context, state) {
    return MaterialPage(
      child: Scaffold(
        appBar: AppBar(title: const Text('Error')),
        body: Center(child: Text('Route error: ${state.error}')),
      ),
    );
  },
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) {
        appLogger.d('[DEBUG ROUTER] Building SplashScreen');
        return const SplashScreen();
      },
    ),
    GoRoute(
      path: '/login',
      builder: (context, state) {
        appLogger.d('[DEBUG ROUTER] Building LoginScreen');
        return const LoginScreen();
      },
    ),
    GoRoute(
      path: '/register',
      builder: (context, state) => const RegisterScreen(),
    ),
    GoRoute(
      path: '/passcode-login',
      builder: (context, state) => const PasscodeLoginScreen(),
    ),
    GoRoute(
      path: '/password-reset',
      builder: (context, state) => const PasswordResetScreen(),
    ),
    GoRoute(
      path: '/onboarding',
      builder: (context, state) => const OnboardingScreen(),
    ),
    GoRoute(
      path: '/kyc-step1',
      builder: (context, state) => const KYCStep1Screen(),
    ),
    GoRoute(
      path: '/tier1-upgrade',
      builder: (context, state) => const Tier1UpgradeFlowScreen(),
    ),
    GoRoute(
      path: '/permissions',
      builder: (context, state) => const PermissionsScreen(),
    ),
    GoRoute(
      path: '/suspended',
      builder: (context, state) => const _SuspendedScreen(),
    ),
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        // Wrap with onboarding check
        return OnboardingCheckScreen(
          mainApp: MainScreen(
            navigationShell: navigationShell,
            initialIndex: _indexForPath(state.uri.path),
          ),
        );
      },
      branches: [
        // Index 0: Chats
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/chats',
              builder: (context, state) => const MainScreenTab(index: 0),
              routes: [
                GoRoute(
                  path: 'search',
                  builder: (context, state) => const ChatSearchScreen(),
                ),
                GoRoute(
                  path: 'new',
                  builder: (context, state) {
                    final tabIndex =
                        int.tryParse(state.uri.queryParameters['tab'] ?? '0') ??
                        0;
                    return NewChatScreen(initialTabIndex: tabIndex);
                  },
                ),
                GoRoute(
                  path: 'tags',
                  builder: (context, state) => const TagManagementScreen(),
                ),
                GoRoute(
                  path: 'share',
                  builder: (context, state) {
                    final extra = state.extra as Map<String, dynamic>?;
                    if (extra == null) {
                      return const Scaffold(
                        body: Center(child: Text('Invalid share data')),
                      );
                    }
                    final uris = List<String>.from(extra['uris'] as List);
                    final contentType = extra['contentType'] as String;
                    return ShareToChatScreen(
                      uris: uris,
                      contentType: contentType,
                    );
                  },
                ),
                GoRoute(
                  path: 'user/:userId',
                  builder: (context, state) {
                    final userId = state.pathParameters['userId']!;
                    return UserDetailsScreen(userId: userId);
                  },
                ),
                GoRoute(
                  path: 'group/:conversationId',
                  builder: (context, state) {
                    final conversationId =
                        state.pathParameters['conversationId']!;
                    print(
                      '🔍 [Router] Building GroupInfoScreen with conversationId: $conversationId',
                    );
                    return GroupInfoScreen(conversationId: conversationId);
                  },
                ),
                GoRoute(
                  path: 'join-group',
                  builder: (context, state) => const JoinGroupScreen(),
                ),
                GoRoute(
                  path: ':conversationId',
                  builder: (context, state) {
                    final conversationId =
                        state.pathParameters['conversationId']!;
                    return ChatDetailScreen(conversationId: conversationId);
                  },
                ),
              ],
            ),
          ],
        ),
        // Index 1: Status
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/status',
              builder: (context, state) => const MainScreenTab(index: 1),
            ),
          ],
        ),
        // Index 2: Bills
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/bills',
              builder: (context, state) => const MainScreenTab(index: 2),
              routes: [
                GoRoute(
                  path: 'airtime',
                  builder: (context, state) => const AirtimeBillScreen(),
                ),
                GoRoute(
                  path: 'data',
                  builder: (context, state) => const DataBillScreen(),
                ),
                GoRoute(
                  path: 'electricity',
                  builder: (context, state) => const ElectricityBillScreen(),
                ),
                GoRoute(
                  path: 'cable',
                  builder: (context, state) => const CableBillScreen(),
                ),
                GoRoute(
                  path: 'summary',
                  builder: (context, state) {
                    final extra = state.extra as Map<String, dynamic>?;
                    if (extra == null) {
                      return const Scaffold(
                        body: Center(child: Text('Invalid parameters')),
                      );
                    }
                    return PurchaseSummaryScreen(
                      type: extra['type'] as String,
                      network: extra['network'] as MobileNetwork?,
                      phone: extra['phone'] as String?,
                      amount: extra['amount'] as double,
                      planId: extra['planId'] as String?,
                      planName: extra['planName'] as String?,
                      provider: extra['provider'] as String?,
                      meterNumber: extra['meterNumber'] as String?,
                      meterType: extra['meterType'] as String?,
                      customerName: extra['customerName'] as String?,
                      smartcard: extra['smartcard'] as String?,
                      quantity: extra['quantity'] as int?,
                      displayName: extra['displayName'] as String?,
                      serviceId: extra['serviceId'] as String?,
                    );
                  },
                ),
                GoRoute(
                  path: 'receipt/:transactionId',
                  builder: (context, state) {
                    final transactionId =
                        state.pathParameters['transactionId']!;
                    return TransactionReceiptScreen(
                      transactionId: transactionId,
                    );
                  },
                ),
                GoRoute(
                  path: 'water',
                  builder: (context, state) => const WaterBillScreen(),
                ),
                GoRoute(
                  path: 'betting',
                  builder: (context, state) => const BettingBillScreen(),
                  routes: [
                    GoRoute(
                      path: 'summary',
                      builder: (context, state) {
                        final extra = state.extra as Map<String, dynamic>?;
                        if (extra == null) {
                          return const Scaffold(
                            body: Center(
                              child: Text('Invalid betting payment data'),
                            ),
                          );
                        }
                        return BettingPaymentSummaryScreen(
                          provider: extra['provider'] as String,
                          providerName: extra['providerName'] as String,
                          customerId: extra['customerId'] as String,
                          customerName: extra['customerName'] as String,
                          amount: extra['amount'] as double,
                        );
                      },
                    ),
                  ],
                ),
                GoRoute(
                  path: 'recharge-pins',
                  builder: (context, state) => const RechargePinsBillScreen(),
                ),
                GoRoute(
                  path: 'airtime-to-cash',
                  builder: (context, state) => const AirtimeToCashBillScreen(),
                ),
              ],
            ),
          ],
        ),
        // Index 3: Shop (formerly Home)
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/home',
              builder: (context, state) => const MainScreenTab(index: 3),
            ),
          ],
        ),
        // Index 4: Profile
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/profile',
              builder: (context, state) => const MainScreenTab(index: 4),
              routes: [
                GoRoute(
                  path: 'edit',
                  builder: (context, state) => const EditProfileScreen(),
                ),
                GoRoute(
                  path: 'settings',
                  builder: (context, state) => const SettingsScreen(),
                ),
                GoRoute(
                  path: 'help',
                  builder: (context, state) => const _HelpScreen(),
                ),
                GoRoute(
                  path: 'about',
                  builder: (context, state) => const _AboutScreen(),
                ),
                // Merchant routes
                GoRoute(
                  path: 'merchant/apply',
                  builder: (context, state) =>
                      const MerchantApplicationScreen(),
                ),
                GoRoute(
                  path: 'merchant/dashboard',
                  builder: (context, state) => const MerchantDashboardScreen(),
                ),
                GoRoute(
                  path: 'merchant/store',
                  builder: (context, state) =>
                      const MerchantStoreManagementScreen(),
                ),
                GoRoute(
                  path: 'merchants/:merchantId/store',
                  builder: (context, state) {
                    final merchantId = state.pathParameters['merchantId']!;
                    return MerchantStoreScreenWrapper(merchantId: merchantId);
                  },
                ),
                GoRoute(
                  path: 'merchant/orders',
                  builder: (context, state) => const MerchantOrdersScreen(),
                ),
                GoRoute(
                  path: 'merchant/product',
                  builder: (context, state) => const ProductFormScreen(),
                ),
                GoRoute(
                  path: 'merchant/product/:productId',
                  builder: (context, state) {
                    final productId = state.pathParameters['productId'];
                    return ProductFormScreen(productId: productId);
                  },
                ),
                GoRoute(
                  path: 'merchant/products',
                  builder: (context, state) =>
                      const MerchantProductsManagementScreen(),
                ),
                GoRoute(
                  path: 'merchant/wallet',
                  builder: (context, state) => const MerchantWalletScreen(),
                ),
                GoRoute(
                  path: 'merchant/transactions',
                  builder: (context, state) => const MerchantTransactionsScreen(),
                ),
                GoRoute(
                  path: 'merchant/reviews',
                  builder: (context, state) => const MerchantStoreReviewsScreen(),
                ),
                GoRoute(
                  path: 'merchant/application-status',
                  builder: (context, state) =>
                      const MerchantApplicationStatusScreen(),
                ),
              ],
            ),
          ],
        ),
      ],
    ),
    GoRoute(path: '/wallet', builder: (context, state) => const WalletScreen()),
    GoRoute(
      path: '/wallet/transactions',
      builder: (context, state) => const WalletTransactionHistoryScreen(),
    ),
    GoRoute(
      path: '/wallet/transaction/:transactionId',
      builder: (context, state) {
        final transactionId = state.pathParameters['transactionId']!;
        return WalletTransactionDetailScreen(transactionId: transactionId);
      },
    ),
    GoRoute(
      path: '/zealpoints',
      builder: (context, state) => const ZealPointBalanceScreen(),
    ),
    GoRoute(
      path: '/zealpoints/history',
      builder: (context, state) => const ZealPointHistoryScreen(),
    ),
    GoRoute(
      path: '/wallet/payment/:transactionId',
      builder: (context, state) {
        final transactionId = state.pathParameters['transactionId']!;
        return PaymentSuccessScreen(transactionId: transactionId);
      },
    ),

    // Transfer Routes
    GoRoute(
      path: '/transfer',
      builder: (context, state) => const TransferScreen(),
    ),
    GoRoute(
      path: '/transfer/summary',
      builder: (context, state) => const TransferSummaryScreen(),
    ),
    GoRoute(
      path: '/transfer/receipt',
      builder: (context, state) => const TransferReceiptScreen(),
    ),
    GoRoute(
      path: '/transfer/beneficiaries',
      builder: (context, state) => const BeneficiariesScreen(),
    ),

    GoRoute(
      path: '/product/:productId',
      builder: (context, state) {
        final productId = state.pathParameters['productId']!;
        return ProductDetailsScreen(productId: productId);
      },
    ),
    GoRoute(
      path: '/product/:productId/reviews',
      builder: (context, state) {
        final productId = state.pathParameters['productId']!;
        return ProductReviewsScreen(productId: productId);
      },
    ),
    GoRoute(
      path: '/store/:merchantId',
      builder: (context, state) {
        final merchantId = state.pathParameters['merchantId']!;
        return MerchantStoreScreenWrapper(merchantId: merchantId);
      },
    ),
    GoRoute(
      path: '/user/:userId',
      builder: (context, state) {
        final userId = state.pathParameters['userId']!;
        return UserProfileScreen(userId: userId);
      },
    ),
    GoRoute(
      path: '/category/:categoryId',
      builder: (context, state) {
        final categoryId = state.pathParameters['categoryId']!;
        return CategoryProductsScreen(categoryId: categoryId);
      },
    ),
    GoRoute(
      path: '/search',
      builder: (context, state) {
        final query = state.uri.queryParameters['q'] ?? '';
        // If no query, show search input screen
        if (query.isEmpty) {
          return const SearchScreen();
        }
        // If query provided, show search results
        return SearchResultsScreen(query: query);
      },
    ),
    GoRoute(
      path: '/orders',
      builder: (context, state) => const OrderHistoryScreen(),
    ),
    GoRoute(
      path: '/order/:orderId',
      builder: (context, state) {
        final orderId = state.pathParameters['orderId']!;
        return OrderDetailsScreen(orderId: orderId);
      },
    ),
    GoRoute(
      path: '/merchant/order/:orderId',
      builder: (context, state) {
        final orderId = state.pathParameters['orderId']!;
        return MerchantOrderDetailScreen(orderId: orderId);
      },
    ),
    GoRoute(
      path: '/review/new',
      builder: (context, state) {
        final orderId = state.uri.queryParameters['orderId'] ?? '';
        final productId = state.uri.queryParameters['productId'] ?? '';
        final merchantId = state.uri.queryParameters['merchantId'];
        return ReviewFormScreen(
          orderId: orderId,
          productId: productId,
          merchantId: merchantId,
        );
      },
    ),
    GoRoute(
      path: '/checkout/:productId',
      builder: (context, state) {
        final productId = state.pathParameters['productId']!;
        return CheckoutScreen(productId: productId);
      },
    ),
    GoRoute(
      path: '/addresses',
      builder: (context, state) {
        final isSelectMode = state.uri.queryParameters['select'] == 'true';
        return SavedAddressesScreen(isSelectMode: isSelectMode);
      },
    ),
    GoRoute(
      path: '/address/new',
      builder: (context, state) => const AddressFormScreen(),
    ),
    GoRoute(
      path: '/address/:addressId',
      builder: (context, state) {
        final addressId = state.pathParameters['addressId']!;
        return AddressFormScreen(addressId: addressId);
      },
    ),
    GoRoute(
      path: '/wishlist',
      builder: (context, state) => const WishlistScreen(),
    ),
    GoRoute(
      path: '/notifications',
      builder: (context, state) => const NotificationsScreen(),
    ),
    GoRoute(
      path: '/referral',
      builder: (context, state) => const ReferralScreen(),
    ),
    GoRoute(
      path: '/settings',
      builder: (context, state) => const SettingsScreen(),
    ),
    GoRoute(path: '/help', builder: (context, state) => const _HelpScreen()),
    GoRoute(path: '/about', builder: (context, state) => const _AboutScreen()),
    // Marketplace Admin Routes
    GoRoute(
      path: '/admin/access',
      builder: (context, state) => const AdminAccessScreen(),
    ),
    // Note: AdminDashboardEnhanced was deleted, using AdminDashboardHomeScreen for bill payment admin
    GoRoute(
      path: '/admin/merchants',
      builder: (context, state) => const AdminMerchantsScreen(),
    ),
    GoRoute(
      path: '/admin/merchants/:merchantId',
      builder: (context, state) {
        final merchantId = state.pathParameters['merchantId']!;
        return AdminMerchantDetailScreen(merchantId: merchantId);
      },
    ),
    GoRoute(
      path: '/admin/users',
      builder: (context, state) => const AdminUserManagementScreen(),
    ),
    GoRoute(
      path: '/admin/orders',
      builder: (context, state) => const AdminOrderManagementScreen(),
    ),
    GoRoute(
      path: '/admin/frozen-orders',
      builder: (context, state) => const AdminFrozenOrdersScreen(),
    ),
    GoRoute(
      path: '/admin/disputes',
      builder: (context, state) => const AdminDisputeResolutionScreen(),
    ),
    GoRoute(
      path: '/admin/withdrawals',
      builder: (context, state) => const AdminWithdrawalProcessingScreen(),
    ),
    GoRoute(
      path: '/admin/products',
      builder: (context, state) => const AdminProductModerationScreen(),
    ),
    GoRoute(
      path: '/admin/announcements',
      builder: (context, state) => const AdminAnnouncementsListScreen(),
    ),
    GoRoute(
      path: '/admin/settings',
      builder: (context, state) => const AdminSettingsScreen(),
    ),
    GoRoute(
      path: '/admin/api-settings',
      builder: (context, state) => const AdminApiSettingsScreen(),
    ),

    // NEW Bill Payment Admin Routes (Phase 4)
    GoRoute(
      path: '/admin/bill-dashboard',
      builder: (context, state) => const AdminDashboardHomeScreen(),
    ),
    GoRoute(
      path: '/admin/strowallet-config',
      builder: (context, state) => const StroWalletConfigScreen(),
    ),
    GoRoute(
      path: '/admin/profit-settings',
      builder: (context, state) => const ProfitSettingsScreen(),
    ),
    GoRoute(
      path: '/admin/transactions',
      builder: (context, state) => const TransactionMonitoringScreen(),
    ),
    GoRoute(
      path: '/admin/reports',
      builder: (context, state) => const TransactionReportsScreen(),
    ),
    GoRoute(
      path: '/admin/bill-users',
      builder: (context, state) => const UserManagementScreen(),
    ),
    GoRoute(
      path: '/admin/health',
      builder: (context, state) => const SystemHealthScreen(),
    ),
    GoRoute(
      path: '/admin/logs',
      builder: (context, state) => const ActivityLogsScreen(),
    ),
    GoRoute(
      path: '/admin/notification-settings',
      builder: (context, state) => const NotificationSettingsScreen(),
    ),
    GoRoute(
      path: '/admin/zealpoints',
      builder: (context, state) => const ZealPointAdminScreen(),
    ),
    GoRoute(
      path: '/admin/categories',
      builder: (context, state) => const AdminCategoryManagementScreen(),
    ),
    GoRoute(
      path: '/admin/pending-transactions',
      builder: (context, state) => const PendingTransactionsScreen(),
    ),
    GoRoute(
      path: '/admin/error-logging',
      builder: (context, state) => const ErrorLoggingSettingsScreen(),
    ),
    GoRoute(
      path: '/admin/temp-errors',
      builder: (context, state) => const TempErrorsScreen(),
    ),
    // Announcement Routes (New)
    GoRoute(
      path: '/admin/announcements/new',
      builder: (context, state) => const AdminAnnouncementScreen(),
    ),
    GoRoute(
      path: '/admin/announcements/list',
      builder: (context, state) => const AdminAnnouncementsListScreen(),
    ),
    GoRoute(
      path: '/test-betting-api',
      builder: (context, state) => const TestBettingAPIScreen(),
    ),
    // PIN Routes
    GoRoute(
      path: '/pin/setup',
      builder: (context, state) => const SetPinScreen(),
    ),
  ],
);

class _AuthChangeNotifier extends ChangeNotifier {
  _AuthChangeNotifier() {
    FirebaseAuth.instance.authStateChanges().listen((_) {
      notifyListeners();
    });
  }
}

class _SuspendedScreen extends StatelessWidget {
  const _SuspendedScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1F2937),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.block, color: Colors.redAccent, size: 72),
              const SizedBox(height: 24),
              const Text(
                'Account Suspended',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Your account has been suspended. Please contact support for assistance.',
                style: TextStyle(color: Colors.white60, fontSize: 14),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              OutlinedButton.icon(
                onPressed: () async {
                  await FirebaseAuth.instance.signOut();
                },
                icon: const Icon(Icons.logout, color: Colors.white70),
                label: const Text(
                  'Sign Out',
                  style: TextStyle(color: Colors.white70),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.white30),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 14,
                  ),
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.all(Radius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HelpScreen extends StatelessWidget {
  const _HelpScreen();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark
          ? const Color(0xFF111827)
          : const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: isDark ? const Color(0xFF1F2937) : Colors.white,
        title: const Text('Help & Support'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => NavigationHelper.goBack(context),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _HelpCard(
            icon: Icons.email_outlined,
            title: 'Email Support',
            subtitle: 'support@zealchat.ng',
            isDark: isDark,
          ),
          const SizedBox(height: 12),
          _HelpCard(
            icon: Icons.phone_outlined,
            title: 'Call Support',
            subtitle: '+234 800 ZEALCHAT',
            isDark: isDark,
          ),
          const SizedBox(height: 12),
          _HelpCard(
            icon: Icons.help_outline_rounded,
            title: 'FAQ',
            subtitle: 'Answers to common questions',
            isDark: isDark,
          ),
          const SizedBox(height: 12),
          _HelpCard(
            icon: Icons.article_outlined,
            title: 'Community Guidelines',
            subtitle: 'Read our usage policies',
            isDark: isDark,
          ),
        ],
      ),
    );
  }
}

class _HelpCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool isDark;
  const _HelpCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1F2937) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF374151) : const Color(0xFFE5E7EB),
        ),
      ),
      child: ListTile(
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF374151) : const Color(0xFFEEF2FF),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            icon,
            color: isDark ? const Color(0xFF818CF8) : const Color(0xFF6366F1),
            size: 22,
          ),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: isDark ? Colors.white : const Color(0xFF111827),
          ),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(
            color: isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280),
          ),
        ),
        trailing: Icon(
          Icons.chevron_right_rounded,
          color: isDark ? const Color(0xFF6B7280) : const Color(0xFF9CA3AF),
        ),
      ),
    );
  }
}

class _AboutScreen extends StatelessWidget {
  const _AboutScreen();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark
          ? const Color(0xFF111827)
          : const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: isDark ? const Color(0xFF1F2937) : Colors.white,
        title: const Text('About'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => NavigationHelper.goBack(context),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Center(
            child: Column(
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.2),
                      width: 1.5,
                    ),
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.chat_bubble_rounded,
                      color: Colors.white,
                      size: 40,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'ZealChat',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  'Version 1.0.0',
                  style: TextStyle(
                    color: isDark
                        ? const Color(0xFF9CA3AF)
                        : const Color(0xFF6B7280),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1F2937) : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark
                    ? const Color(0xFF374151)
                    : const Color(0xFFE5E7EB),
              ),
            ),
            child: const Text(
              'ZealChat is an all-in-one messaging, commerce, and payments platform. Connect with friends, discover merchants, shop products, and pay bills — all in one app.',
              style: TextStyle(height: 1.5),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'LEGAL',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: isDark ? const Color(0xFF6B7280) : const Color(0xFF9CA3AF),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            color: isDark ? const Color(0xFF1F2937) : Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                color: isDark
                    ? const Color(0xFF374151)
                    : const Color(0xFFE5E7EB),
              ),
            ),
            child: Column(
              children: [
                ListTile(
                  title: const Text('Terms of Service'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {},
                ),
                const Divider(height: 1, indent: 16),
                ListTile(
                  title: const Text('Privacy Policy'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {},
                ),
                const Divider(height: 1, indent: 16),
                ListTile(
                  title: const Text('Open Source Licenses'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {},
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          Center(
            child: Text(
              'Made with ❤️ in Nigeria',
              style: TextStyle(
                color: isDark
                    ? const Color(0xFF6B7280)
                    : const Color(0xFF9CA3AF),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
