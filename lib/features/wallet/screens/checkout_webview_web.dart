import 'package:flutter/material.dart';
import 'dart:ui_web' as ui_web;
import 'dart:html' as html;

/// Web-specific webview implementation using iframe
Widget buildCheckoutWebView({
  required BuildContext context,
  required String checkoutUrl,
  required String transactionId,
  required String reference,
}) {
  return _WebCheckoutWebView(
    checkoutUrl: checkoutUrl,
    transactionId: transactionId,
    reference: reference,
  );
}

class _WebCheckoutWebView extends StatefulWidget {
  final String checkoutUrl;
  final String transactionId;
  final String reference;

  const _WebCheckoutWebView({
    required this.checkoutUrl,
    required this.transactionId,
    required this.reference,
  });

  @override
  State<_WebCheckoutWebView> createState() => _WebCheckoutWebViewState();
}

class _WebCheckoutWebViewState extends State<_WebCheckoutWebView> {
  bool _isLoading = true;
  late String _viewType;

  @override
  void initState() {
    super.initState();
    _viewType = 'checkout-iframe-${widget.transactionId}';
    _registerIframe();
  }

  void _registerIframe() {
    // Register the iframe view
    // ignore: undefined_prefixed_name
    ui_web.platformViewRegistry.registerViewFactory(
      _viewType,
      (int viewId) {
        final iframe = html.IFrameElement()
          ..src = widget.checkoutUrl
          ..style.border = 'none'
          ..style.height = '100%'
          ..style.width = '100%'
          ..allowFullscreen = true;
        
        // Listen for iframe load events
        iframe.onLoad.listen((event) {
          if (mounted) {
            setState(() => _isLoading = false);
          }
        });
        
        return iframe;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Complete Payment'),
        elevation: 0,
        backgroundColor: isDark ? const Color(0xFF1F2937) : Colors.white,
        foregroundColor: isDark ? Colors.white : Colors.black,
        actions: [
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.only(right: 16.0),
              child: Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
          IconButton(
            icon: const Icon(Icons.close),
            tooltip: 'Cancel Payment',
            onPressed: _showCancelConfirmation,
          ),
        ],
      ),
      body: Stack(
        children: [
          HtmlElementView(viewType: _viewType),
          if (_isLoading)
            Container(
              color: isDark ? const Color(0xFF111827) : Colors.white,
              child: const Center(
                child: CircularProgressIndicator(),
              ),
            ),
        ],
      ),
    );
  }

  void _showCancelConfirmation() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel Payment?'),
        content: const Text(
          'Are you sure you want to cancel this payment? '
          'Your wallet will not be credited.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Continue Payment'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context); // Close dialog
              Navigator.pop(context, false); // Close webview
            },
            style: TextButton.styleFrom(
              foregroundColor: Colors.red,
            ),
            child: const Text('Yes, Cancel'),
          ),
        ],
      ),
    );
  }
}
