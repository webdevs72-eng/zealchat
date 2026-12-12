import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:cloud_functions/cloud_functions.dart';
import '../../../../core/constants/app_theme.dart';
import '../../../../core/utils/navigation_helper.dart';
import '../../../../core/utils/logger.dart';
import '../../authentication/providers/auth_providers.dart';
import '../../coupons/models/coupon.dart';
import '../../coupons/providers/coupon_providers.dart';
import '../../products/providers/product_providers.dart';
import '../../merchants/providers/merchant_providers.dart';
import '../../wallet/providers/wallet_providers.dart';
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
  bool _placingOrder = false;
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
    final balanceAsync = ref.watch(accountBalanceProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Checkout'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => NavigationHelper.goBack(context),
        ),
      ),
      body: productAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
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
        ),
        data: (product) {
          return _buildCheckoutForm(context, ref, product, balanceAsync);
        },
      ),
    );
  }

  Widget _buildCheckoutForm(
    BuildContext context,
    WidgetRef ref,
    dynamic product,
    AsyncValue<double> balanceAsync,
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
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stack) => const Text('Failed to load merchant'),
          data: (merchant) => _buildMerchantCard(merchant),
        ),
        const SizedBox(height: 24),

        _buildQuantitySelector(product),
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
                    setState(() =>
                        _selectedAddress = addressesAsync.value!.first);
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

        // Wallet balance display
        balanceAsync.when(
          loading: () => const SizedBox.shrink(),
          error: (_, __) => const SizedBox.shrink(),
          data: (balance) => _buildWalletBalance(balance, totalPrice),
        ),
        const SizedBox(height: 32),

        ElevatedButton(
          onPressed: _placingOrder || _verifyingCoupon
              ? null
              : () => _showPINDialog(context, ref, product, totalPrice,
                    deliveryFee, discount, balanceAsync),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primaryColor,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: _placingOrder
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
                  border: Border.all(
                      color: AppTheme.primaryColor.withValues(alpha: 0.3)),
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
                              style:
                                  TextStyle(color: Colors.white, fontSize: 10),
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
                      ]
                          .whereType<String>()
                          .where((s) => s.isNotEmpty)
                          .join(', '),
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
                  onPressed:
                      _verifyingCoupon ? null : () => _applyCoupon(subtotal),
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
    // For now, return 0 - can be customized per merchant later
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

  Widget _buildQuantitySelector(dynamic product) {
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
        children: [
          Row(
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
                      if (_quantity < product.stockQuantity) {
                        setState(() => _quantity++);
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                                'Only ${product.stockQuantity} items available'),
                            backgroundColor: Colors.orange,
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.add_circle_outline),
                    color: AppTheme.primaryColor,
                  ),
                ],
              ),
            ],
          ),
          if (product.stockQuantity <= 10) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.orange[50],
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.warning_amber_rounded,
                      size: 16, color: Colors.orange[700]),
                  const SizedBox(width: 6),
                  Text(
                    'Only ${product.stockQuantity} left in stock!',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.orange[700],
                      fontWeight: FontWeight.w500,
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

  Widget _buildWalletBalance(double balance, double totalPrice) {
    final hasSufficientBalance = balance >= totalPrice;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: hasSufficientBalance ? Colors.green[50] : Colors.red[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: hasSufficientBalance ? Colors.green[200]! : Colors.red[200]!,
        ),
      ),
      child: Row(
        children: [
          Icon(
            hasSufficientBalance ? Icons.account_balance_wallet_outlined : Icons.warning_amber_rounded,
            color: hasSufficientBalance ? Colors.green[700] : Colors.red[700],
            size: 32,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Wallet Balance',
                  style: TextStyle(
                    color: hasSufficientBalance
                        ? Colors.green[700]
                        : Colors.red[700],
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  NumberFormat.currency(
                    symbol: '₦',
                    decimalDigits: 2,
                  ).format(balance),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: hasSufficientBalance
                        ? Colors.green[700]
                        : Colors.red[700],
                    fontSize: 20,
                  ),
                ),
                if (hasSufficientBalance) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Balance after: ${NumberFormat.currency(symbol: '₦', decimalDigits: 2).format(balance - totalPrice)}',
                    style: TextStyle(
                      color: Colors.green[600],
                      fontSize: 11,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (!hasSufficientBalance)
            const Column(
              children: [
                Text(
                  'Insufficient',
                  style: TextStyle(
                    color: Color(0xFFC62828), // Colors.red[700]
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          if (!hasSufficientBalance)
            TextButton(
              onPressed: () => context.push('/wallet'),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Top Up',
                style: TextStyle(fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _showPINDialog(
    BuildContext context,
    WidgetRef ref,
    dynamic product,
    double totalPrice,
    double deliveryFee,
    double discountAmount,
    AsyncValue<double> balanceAsync,
  ) async {
    print('🔐 [CHECKOUT] ========== PIN DIALOG STARTED ==========');
    print('🔐 [CHECKOUT] Product: ${product.name}, Total: ₦$totalPrice');
    
    // Check wallet balance first
    final balance = balanceAsync.valueOrNull ?? 0.0;
    print('💰 [CHECKOUT] Wallet balance: ₦$balance, Required: ₦$totalPrice');
    
    if (balance < totalPrice) {
      print('❌ [CHECKOUT] Insufficient balance!');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Insufficient wallet balance. Please top up first.'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    if (!mounted) {
      print('⚠️ [CHECKOUT] Widget not mounted before showing dialog');
      return;
    }

    print('✅ [CHECKOUT] Balance sufficient, showing PIN modal...');
    
    // Show the PIN dialog and await result
    final pin = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (dialogContext) => _PINEntryScreen(totalAmount: totalPrice),
      ),
    );

    print('🔐 [CHECKOUT] PIN dialog closed, result: ${pin != null ? "PIN entered (${pin.length} digits)" : "Cancelled"}');

    // Check if widget is still mounted and PIN was entered
    if (!mounted) {
      print('⚠️ [CHECKOUT] Widget no longer mounted after PIN dialog');
      return;
    }

    if (pin != null && pin.length == 4) {
      print('✅ [CHECKOUT] Valid PIN received, starting order placement...');
      await _placeOrder(
        context,
        ref,
        product,
        totalPrice,
        deliveryFee,
        discountAmount,
        pin,
      );
    } else {
      print('❌ [CHECKOUT] Order cancelled or invalid PIN');
    }
    
    print('🔐 [CHECKOUT] ========== PIN DIALOG ENDED ==========');
  }

  Future<void> _placeOrder(
    BuildContext context,
    WidgetRef ref,
    dynamic product,
    double totalPrice,
    double deliveryFee,
    double discountAmount,
    String pin,
  ) async {
    print('📦 [CHECKOUT] ========== PLACE ORDER STARTED ==========');
    print('📦 [CHECKOUT] Product ID: ${widget.productId}');
    print('📦 [CHECKOUT] Merchant ID: ${product.merchantId}');
    print('📦 [CHECKOUT] Quantity: $_quantity');
    print('📦 [CHECKOUT] Total: ₦$totalPrice');
    
    if (!mounted) {
      print('⚠️ [CHECKOUT] Widget not mounted, aborting');
      return;
    }
    
    print('🔄 [CHECKOUT] Setting loading state...');
    // Set loading state (button shows spinner)
    setState(() => _placingOrder = true);
    print('✅ [CHECKOUT] Loading state set');

    try {
      print('☁️ [CHECKOUT] Calling placeOrder Cloud Function...');
      appLogger.i('📦 [Checkout] Calling placeOrder Cloud Function...');

      final functions = FirebaseFunctions.instanceFor(region: 'europe-west1');
      final callable = functions.httpsCallable('placeOrder');

      print('📤 [CHECKOUT] Sending data to Cloud Function...');
      final result = await callable.call({
        'productId': widget.productId,
        'merchantId': product.merchantId,
        'quantity': _quantity,
        'unitPrice': product.price,
        'totalAmount': totalPrice,
        'deliveryFee': deliveryFee,
        'discountAmount': discountAmount,
        'couponId': _appliedCoupon?.id,
        'customerNotes': _notesController.text.trim(),
        'shippingAddressId': _selectedAddress?.id,
        'pin': pin,
      });

      print('✅ [CHECKOUT] Cloud Function response received!');
      print('📄 [CHECKOUT] Response data: ${result.data}');
      appLogger.i('✅ [Checkout] Order placed successfully: ${result.data}');

      print('🔄 [CHECKOUT] Invalidating wallet balance provider...');
      // Refresh wallet balance
      ref.invalidate(accountBalanceProvider);
      print('✅ [CHECKOUT] Wallet balance provider invalidated');

      if (!mounted) {
        print('⚠️ [CHECKOUT] Widget not mounted after Cloud Function, aborting navigation');
        return;
      }

      // Get order ID
      final orderId = result.data['orderId'];
      print('🆔 [CHECKOUT] Order ID: $orderId');
      
      // Reset loading state BEFORE navigation to avoid setState after dispose
      print('🔄 [CHECKOUT] Resetting loading state before navigation...');
      if (mounted) {
        setState(() => _placingOrder = false);
        print('✅ [CHECKOUT] Loading state reset');
      }
      
      print('🧭 [CHECKOUT] Navigating to order details with pushReplacement...');
      // Navigate to order details using pushReplacement
      if (mounted) {
        context.pushReplacement('/order/$orderId');
        print('✅ [CHECKOUT] Navigation initiated');
      }
      
    } on FirebaseFunctionsException catch (e) {
      print('❌ [CHECKOUT] FirebaseFunctionsException caught!');
      print('❌ [CHECKOUT] Error code: ${e.code}');
      print('❌ [CHECKOUT] Error message: ${e.message}');
      print('❌ [CHECKOUT] Error details: ${e.details}');
      
      appLogger.e('❌ [Checkout] Cloud Function error: ${e.code} - ${e.message}');

      if (!mounted) {
        print('⚠️ [CHECKOUT] Widget not mounted in error handler');
        return;
      }

      String errorMessage = 'Failed to place order';

      switch (e.code) {
        case 'unauthenticated':
          errorMessage = 'Please sign in to place an order';
          print('🔐 [CHECKOUT] Error: User not authenticated');
          break;
        case 'permission-denied':
          errorMessage = 'Invalid PIN. Please try again.';
          print('🔐 [CHECKOUT] Error: Invalid PIN');
          break;
        case 'failed-precondition':
          errorMessage = e.message ?? 'Failed to place order';
          print('⚠️ [CHECKOUT] Error: Failed precondition - ${e.message}');
          break;
        case 'invalid-argument':
          errorMessage = e.message ?? 'Invalid order details';
          print('⚠️ [CHECKOUT] Error: Invalid argument - ${e.message}');
          break;
        default:
          errorMessage = e.message ?? 'An unexpected error occurred';
          print('⚠️ [CHECKOUT] Error: ${e.code} - ${e.message}');
      }

      print('📢 [CHECKOUT] Showing error message to user: $errorMessage');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMessage),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 4),
        ),
      );
      
      // Reset loading state after showing error
      if (mounted) {
        setState(() => _placingOrder = false);
        print('✅ [CHECKOUT] Loading state reset after error');
      }
    } catch (e) {
      print('❌ [CHECKOUT] Unexpected error caught!');
      print('❌ [CHECKOUT] Error type: ${e.runtimeType}');
      print('❌ [CHECKOUT] Error: $e');
      
      appLogger.e('❌ [Checkout] Unexpected error: $e');

      if (!mounted) {
        print('⚠️ [CHECKOUT] Widget not mounted in catch handler');
        return;
      }

      print('📢 [CHECKOUT] Showing generic error to user');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
      
      // Reset loading state after showing error
      if (mounted) {
        setState(() => _placingOrder = false);
        print('✅ [CHECKOUT] Loading state reset after unexpected error');
      }
    } finally {
      print('🔄 [CHECKOUT] Finally block: Checking if cleanup needed...');
      // No cleanup needed here anymore - loading state reset moved above
      print('📦 [CHECKOUT] ========== PLACE ORDER ENDED ==========');
    }
  }
}


// Separate PIN Entry Screen to avoid context disposal issues
class _PINEntryScreen extends StatefulWidget {
  final double totalAmount;

  const _PINEntryScreen({required this.totalAmount});

  @override
  State<_PINEntryScreen> createState() => _PINEntryScreenState();
}

class _PINEntryScreenState extends State<_PINEntryScreen> {
  final _pinController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  void _handleCancel() {
    print('🔐 [PIN ENTRY] User cancelled');
    Navigator.of(context).pop(null);
  }

  void _handleConfirm() {
    print('🔐 [PIN ENTRY] User clicked confirm');
    if (_formKey.currentState!.validate()) {
      final pin = _pinController.text;
      print('🔐 [PIN ENTRY] Valid PIN entered, returning: $pin');
      Navigator.of(context).pop(pin);
    } else {
      print('🔐 [PIN ENTRY] Validation failed');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black54,
      body: Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withValues(alpha: 0.1),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(20),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.lock_outline,
                          color: AppTheme.primaryColor,
                          size: 32,
                        ),
                      ),
                      const SizedBox(width: 16),
                      const Expanded(
                        child: Text(
                          'Enter PIN',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Content
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      // Amount Display
                      Text(
                        'Payment Amount',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        NumberFormat.currency(
                          symbol: '₦',
                          decimalDigits: 2,
                        ).format(widget.totalAmount),
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                      const SizedBox(height: 32),

                      // PIN Input
                      TextFormField(
                        controller: _pinController,
                        keyboardType: TextInputType.number,
                        obscureText: true,
                        maxLength: 4,
                        autofocus: true,
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 16,
                        ),
                        textAlign: TextAlign.center,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(4),
                        ],
                        decoration: InputDecoration(
                          hintText: '••••',
                          hintStyle: TextStyle(
                            color: Colors.grey[300],
                            letterSpacing: 16,
                          ),
                          counterText: '',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(color: Colors.grey[300]!),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(color: Colors.grey[300]!, width: 2),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: const BorderSide(
                              color: AppTheme.primaryColor,
                              width: 3,
                            ),
                          ),
                          errorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: const BorderSide(color: Colors.red, width: 2),
                          ),
                          focusedErrorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: const BorderSide(color: Colors.red, width: 3),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 24,
                            horizontal: 24,
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter your PIN';
                          }
                          if (value.length != 4) {
                            return 'PIN must be exactly 4 digits';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Enter your 4-digit PIN to authorize this payment',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 12,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),

                // Buttons
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _handleCancel,
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 18),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            side: BorderSide(color: Colors.grey[400]!, width: 2),
                          ),
                          child: const Text(
                            'Cancel',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton(
                          onPressed: _handleConfirm,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryColor,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 18),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 0,
                          ),
                          child: const Text(
                            'Confirm Payment',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
