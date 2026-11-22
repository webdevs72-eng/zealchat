import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/checkout_providers.dart';

// Conditional imports - only available on web
import 'checkout_webview_web.dart' if (dart.library.io) 'checkout_webview_mobile.dart' as platform_webview;

/// Screen to display checkout payment page in webview
class CheckoutWebViewScreen extends ConsumerStatefulWidget {
  final String checkoutUrl;
  final String transactionId;
  final String reference;

  const CheckoutWebViewScreen({
    super.key,
    required this.checkoutUrl,
    required this.transactionId,
    required this.reference,
  });

  @override
  ConsumerState<CheckoutWebViewScreen> createState() => _CheckoutWebViewScreenState();
}

class _CheckoutWebViewScreenState extends ConsumerState<CheckoutWebViewScreen> {
  @override
  Widget build(BuildContext context) {
    return platform_webview.buildCheckoutWebView(
      context: context,
      checkoutUrl: widget.checkoutUrl,
      transactionId: widget.transactionId,
      reference: widget.reference,
    );
  }
}
