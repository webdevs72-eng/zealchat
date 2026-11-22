import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_theme.dart';
import '../../../../core/utils/navigation_helper.dart';
import '../../authentication/providers/auth_providers.dart';
import '../../coupons/models/coupon.dart';
import '../../coupons/providers/coupon_providers.dart';
import '../../products/providers/product_providers.dart';
import '../../merchants/providers/merchant_providers.dart';
import '../../wallet/providers/wallet_providers.dart';
import '../providers/order_providers.dart';
import '../../saved_addresses/models/saved_address.dart';
import '../../saved_addresses/providers/address_providers.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  final String productId;

  const CheckoutScreen({super.key, required this.productId});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  int _quantity = 1;
  final _notesController = TextEditingController();
  final _couponController = TextEditingController();
  Coupon? _appliedCoupon;
  String? _couponError;
  bool _verifyingCoupon = false;
  SavedAddress? _selectedAddress;

  @override
  void dispose() {
    _notesController.dispose();
    _couponController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final productAsync = ref.watch(productByIdProvider(widget.productId));
    final userAsync = ref.watch(currentUserProvider);
    final paymentState = ref.watch(orderPaymentNotifierProvider);
    final isLoading = paymentState is AsyncLoading || _verifyingCoupon;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Checkout'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () {
            NavigationHelper.goBack(context);
          },
        ),
      ),
      body: productAsync.when(
        loading: () => _buildLoadingState(),
        error: (error, stack) => _buildErrorState(context),
        data: (product) {
          return _buildCheckoutForm(context, ref, product, userAsync, isLoading);
        },
      ),
    );
  }

  Widget _buildLoadingState() {
    return const Center(child: CircularProgressIndicator());
  }

  Widget _buildErrorState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('Failed to load product'),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => context.pop(),
            child: const Text('Go Back'),
          ),
        ],
      ),
    );
  }

  Widget _buildCheckoutForm(
    BuildContext context,
    WidgetRef ref,
    dynamic product,
    dynamic userAsync,
    bool isLoading,
  ) {
    final merchantAsync = ref.watch(merchantByIdProvider(product.merchantId));
    final subtotal = product.price * _quantity;
    final discount = _appliedCoupon != null
        ? _calculateDiscount(_appliedCoupon!, subtotal)
        : 0.0;
    final deliveryFee = _calculateDeliveryFee(product, subtotal);
    final totalPrice = subtotal - discount + deliveryFee;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildProductCard(product),
        const SizedBox(height: 24),

        merchantAsync.when(
          loading: () => const CircularProgressIndicator(),
          error: (error, stack) => const Text('Failed to load merchant'),
          data: (merchant) {
            return _buildMerchantCard(merchant);
          },
        ),
        const SizedBox(height: 24),

        _buildQuantitySelector(),
        const SizedBox(height: 24),

        _buildCouponSection(subtotal),
        const SizedBox(height: 24),

        _buildNotesField(),
        const SizedBox(height: 24),

        Consumer(
          builder: (context, ref, child) {
            final addressesAsync = ref.watch(currentUserAddressesProvider);

            if (_selectedAddress == null) {
              final defaultAddr = ref.read(currentDefaultAddressProvider);
              if (defaultAddr != null) {
                Future.microtask(() {
                  if (mounted) setState(() => _selectedAddress = defaultAddr);
                });
              } else if (addressesAsync.valueOrNull?.isNotEmpty == true) {
                Future.microtask(() {
                  if (mounted) {
                    setState(() => _selectedAddress = addressesAsync.value!.first);
                  }
                });
              }
            }

            return _buildShippingAddressSection(
              context,
              ref,
              addressesAsync,
            );
          },
        ),
        const SizedBox(height: 24),

        _buildOrderSummary(subtotal, deliveryFee, discount, totalPrice),
        const SizedBox(height: 24),

        // Wallet balance display removed
        const SizedBox(height: 32),

        ElevatedButton(
          onPressed: isLoading
              ? null
              : () => _placeOrder(context, ref, product, subtotal, totalPrice,
                    userAsync, deliveryFee, discount),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primaryColor,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: isLoading
              ? const CircularProgressIndicator(color: Colors.white)
              : Text(
                  'Place Order - ${NumberFormat.currency(
                    symbol: '₦',
                    decimalDigits: 2,
                  ).format(totalPrice)}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
        ),
        const SizedBox(height: 16),
        // Wallet balance warning removed - payment gateway handles validation
      ],
    );
  }

  Widget _buildShippingAddressSection(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<List<SavedAddress>> addressesAsync,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Shipping Address',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () async {
                  final result = await context.push('/addresses?select=true');
                  if (result is SavedAddress && mounted) {
                    setState(() => _selectedAddress = result);
                  }
                },
                icon: const Icon(Icons.edit_location_outlined, size: 18),
                label: const Text('Change'),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          addressesAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, __) => Text('Error loading addresses: $e'),
            data: (addresses) {
              if (_selectedAddress == null && addresses.isEmpty) {
                return InkWell(
                  onTap: () => context.push('/address/new'),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 20),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey[300]!),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Column(
                      children: [
                        Icon(Icons.add_location_outlined,
                            color: AppTheme.primaryColor),
                        SizedBox(height: 8),
                        Text(
                          'Add Shipping Address',
                          style: TextStyle(
                            color: AppTheme.primaryColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }
              final addr = _selectedAddress;
              if (addr == null) return const SizedBox.shrink();
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(8),
                  border:
                      Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          addr.label.icon,
                          size: 18,
                          color: AppTheme.primaryColor,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          addr.label.name.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primaryColor,
                          ),
                        ),
                        if (addr.isDefault) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 1),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryColor,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'Default',
                              style: TextStyle(
                                  color: Colors.white, fontSize: 10),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      addr.fullName,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      addr.phoneNumber,
                      style: TextStyle(color: Colors.grey[600], fontSize: 13),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      [
                        addr.addressLine1,
                        if ((addr.addressLine2?.isNotEmpty) == true)
                          addr.addressLine2!,
                        addr.city,
                        addr.state,
                        addr.postalCode,
                        addr.country,
                      ].whereType<String>().where((s) => s.isNotEmpty).join(', '),
                      style: TextStyle(
                          color: Colors.grey[600], fontSize: 12, height: 1.3),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCouponSection(double subtotal) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Coupon Code',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _couponController,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _applyCoupon(subtotal),
                  enabled: _appliedCoupon == null && !_verifyingCoupon,
                  decoration: InputDecoration(
                    hintText: 'Enter coupon code',
                    prefixIcon: const Icon(
                      Icons.local_offer_outlined,
                      color: AppTheme.primaryColor,
                    ),
                    errorText: _couponError,
                    suffix: _appliedCoupon != null
                        ? const Icon(Icons.check_circle, color: Colors.green)
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Colors.grey[300]!),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Colors.grey[300]!),
                    ),
                    focusedBorder: const OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(8)),
                      borderSide: BorderSide(color: AppTheme.primaryColor),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (_appliedCoupon == null)
                FilledButton(
                  onPressed: _verifyingCoupon
                      ? null
                      : () => _applyCoupon(subtotal),
                  child: _verifyingCoupon
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Apply'),
                )
              else
                TextButton.icon(
                  onPressed: () => setState(() {
                    _appliedCoupon = null;
                    _couponError = null;
                    _couponController.clear();
                  }),
                  icon: const Icon(Icons.close, size: 16),
                  label: const Text('Remove'),
                ),
            ],
          ),
          if (_appliedCoupon != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.green[50],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.verified, color: Colors.green, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Coupon "${_appliedCoupon!.code.toUpperCase()}" applied - ${_appliedCoupon!.displaySummary}',
                      style: TextStyle(
                        color: Colors.green[800],
                        fontWeight: FontWeight.w500,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _applyCoupon(double subtotal) async {
    final code = _couponController.text.trim();
    if (code.isEmpty) return;

    setState(() {
      _verifyingCoupon = true;
      _couponError = null;
    });

    try {
      final coupon = await ref
          .read(couponRepositoryProvider)
          .validateCouponByCode(code, subtotal: subtotal);
      if (!mounted) return;
      setState(() {
        _appliedCoupon = coupon;
        _verifyingCoupon = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _couponError = e.toString().replaceAll('Exception: ', '');
          _verifyingCoupon = false;
        });
      }
    }
  }

  double _calculateDiscount(Coupon coupon, double subtotal) {
    double discount;
    if (coupon.discountType == DiscountType.percentage) {
      discount = subtotal * (coupon.discountValue / 100);
      if (coupon.maxDiscountAmount > 0) {
        discount = discount > coupon.maxDiscountAmount
            ? coupon.maxDiscountAmount
            : discount;
      }
    } else {
      discount = coupon.discountValue;
    }
    if (discount > subtotal) discount = subtotal;
    return discount;
  }

  double _calculateDeliveryFee(dynamic product, double subtotal) {
    try {
      if (product.productType?.toJson() == 'digital') return 0.0;
    } catch (_) {}
    return 0.0;
  }

  Widget _buildProductCard(dynamic product) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          if (product.images.isNotEmpty)
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                image: DecorationImage(
                  image: NetworkImage(product.images.first),
                  fit: BoxFit.cover,
                ),
              ),
            ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  NumberFormat.currency(
                    symbol: '₦',
                    decimalDigits: 2,
                  ).format(product.price),
                  style: const TextStyle(
                    color: AppTheme.primaryColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMerchantCard(dynamic merchant) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundImage: merchant.businessLogoUrl != null
                ? NetworkImage(merchant.businessLogoUrl!)
                : null,
            child: merchant.businessLogoUrl == null
                ? Icon(
                    Icons.store,
                    size: 24,
                    color: Colors.grey[400],
                  )
                : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  merchant.businessName,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  'Verified Merchant',
                  style: TextStyle(
                    color: Colors.green[600],
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuantitySelector() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Quantity',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          Row(
            children: [
              IconButton(
                onPressed: () {
                  if (_quantity > 1) {
                    setState(() => _quantity--);
                  }
                },
                icon: const Icon(Icons.remove_circle_outline),
                color: AppTheme.primaryColor,
              ),
              const SizedBox(width: 16),
              Text(
                _quantity.toString(),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 16),
              IconButton(
                onPressed: () {
                  setState(() => _quantity++);
                },
                icon: const Icon(Icons.add_circle_outline),
                color: AppTheme.primaryColor,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNotesField() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Notes (Optional)',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _notesController,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: 'Add any special instructions...',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: Colors.grey[300]!),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: Colors.grey[300]!),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: AppTheme.primaryColor),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderSummary(
    double subtotal,
    double deliveryFee,
    double discount,
    double total,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Order Summary',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 16),
          _buildSummaryRow('Subtotal ($_quantity items)', subtotal),
          const SizedBox(height: 8),
          _buildSummaryRow('Delivery Fee', deliveryFee),
          if (discount > 0) ...[
            const SizedBox(height: 8),
            _buildSummaryRow('Discount', -discount, isDiscount: true),
          ],
          const Divider(height: 24),
          _buildSummaryRow('Total', total, isTotal: true),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, double amount,
      {bool isTotal = false, bool isDiscount = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
            fontSize: isTotal ? 16 : 14,
            color: isDiscount ? AppTheme.successColor : null,
          ),
        ),
        Text(
          NumberFormat.currency(
            symbol: '₦',
            decimalDigits: 2,
          ).format(amount),
          style: TextStyle(
            fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
            fontSize: isTotal ? 16 : 14,
            color: isTotal
                ? AppTheme.primaryColor
                : isDiscount
                    ? AppTheme.successColor
                    : null,
          ),
        ),
      ],
    );
  }

  Widget _buildWalletBalance(dynamic wallet, double totalPrice) {
    final hasSufficientBalance = wallet.balance >= totalPrice;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: hasSufficientBalance ? Colors.green[50] : Colors.red[50],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Wallet Balance',
                style: TextStyle(
                  color: hasSufficientBalance ? Colors.green[700] : Colors.red[700],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                NumberFormat.currency(
                  symbol: '₦',
                  decimalDigits: 2,
                ).format(wallet.balance),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: hasSufficientBalance ? Colors.green[700] : Colors.red[700],
                  fontSize: 18,
                ),
              ),
              if (hasSufficientBalance) ...[
                const SizedBox(height: 4),
                Text(
                  'After payment: ${NumberFormat.currency(symbol: '₦', decimalDigits: 2).format(wallet.balance - totalPrice)}',
                  style: TextStyle(
                    color: Colors.green[600],
                    fontSize: 11,
                  ),
                ),
              ],
            ],
          ),
          if (!hasSufficientBalance)
            Text(
              'Insufficient balance',
              style: TextStyle(
                color: Colors.red[700],
                fontWeight: FontWeight.bold,
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _placeOrder(
    BuildContext context,
    WidgetRef ref,
    dynamic product,
    double subtotal,
    double totalPrice,
    dynamic userAsync,
    double deliveryFee,
    double discountAmount,
  ) async {
    if (userAsync == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please sign in first')),
        );
      }
      return;
    }

    // Wallet balance check removed - payments handled by payment gateway
    

    try {
      final paidOrder = await ref
          .read(orderPaymentNotifierProvider.notifier)
          .placeOrderAndPay(
            PlaceOrderPayload(
              userId: userAsync.uid,
              merchantId: product.merchantId,
              productId: product.id,
              quantity: _quantity,
              unitPrice: product.price,
              totalAmount: totalPrice,
              deliveryFee: deliveryFee,
              customerNotes: _notesController.text.trim().isEmpty
                  ? ''
                  : _notesController.text.trim(),
              couponId: _appliedCoupon?.id,
              discountAmount: discountAmount,
              shippingAddressId: _selectedAddress?.id ?? '',
            ),
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Order placed & payment successful!'),
            backgroundColor: Colors.green,
          ),
        );
        context.push('/order/${paidOrder.id}');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to place order: $e')),
        );
      }
    }
  }
}
