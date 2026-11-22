import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Mobile-specific webview implementation for Android/iOS
Widget buildCheckoutWebView({
  required BuildContext context,
  required String checkoutUrl,
  required String transactionId,
  required String reference,
}) {
  return _MobileCheckoutWebView(
    checkoutUrl: checkoutUrl,
    transactionId: transactionId,
    reference: reference,
  );
}

class _MobileCheckoutWebView extends StatefulWidget {
  final String checkoutUrl;
  final String transactionId;
  final String reference;

  const _MobileCheckoutWebView({
    required this.checkoutUrl,
    required this.transactionId,
    required this.reference,
  });

  @override
  State<_MobileCheckoutWebView> createState() => _MobileCheckoutWebViewState();
}

class _MobileCheckoutWebViewState extends State<_MobileCheckoutWebView> {
  late final WebViewController _controller;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    
    // Initialize WebViewController for mobile platforms
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel(
        'FlutterClose',
        onMessageReceived: (JavaScriptMessage message) {
          print('📱 [CheckoutWebView] Received message from JS: ${message.message}');
          // Close webview when requested from JavaScript
          if (mounted) {
            Navigator.pop(context, true);
          }
        },
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (String url) {
            setState(() => _isLoading = true);
            _checkUrlForSuccess(url);
          },
          onPageFinished: (String url) {
            setState(() => _isLoading = false);
            _checkUrlForSuccess(url);
            
            // Inject JavaScript to handle window.close() and postMessage
            _controller.runJavaScript('''
              (function() {
                // Override window.close to notify Flutter
                window.close = function() {
                  if (window.FlutterClose) {
                    window.FlutterClose.postMessage('close');
                    return true;
                  }
                  return false;
                };
                
                // Handle ReactNativeWebView postMessage (already in pages)
                // This will catch any postMessage calls
                const originalPostMessage = window.postMessage;
                window.postMessage = function(message, targetOrigin) {
                  try {
                    const data = typeof message === 'string' ? JSON.parse(message) : message;
                    if (data.type === 'close_webview' || data.type === 'payment_success' || data.type === 'payment_cancelled') {
                      if (window.FlutterClose) {
                        window.FlutterClose.postMessage('close');
                      }
                    }
                  } catch (e) {
                    console.log('Not a JSON message');
                  }
                  // Call original postMessage
                  originalPostMessage.call(window, message, targetOrigin);
                };
              })();
            ''');
          },
          onWebResourceError: (WebResourceError error) {
            print('🔴 [CheckoutWebView] Error loading page: ${error.description}');
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.checkoutUrl));
  }

  /// Check if the URL indicates payment success or cancellation
  void _checkUrlForSuccess(String url) {
    print('🔗 [CheckoutWebView] Navigation: $url');

    // Check for success URL patterns (including the new payment_success.html page)
    if (url.contains('payment/success') || 
        url.contains('payment_success.html') ||
        url.contains('status=success') ||
        url.contains('transaction_status=successful')) {
      _handlePaymentSuccess();
    }
    // Check for cancel URL patterns (including the new payment_cancelled.html page)
    else if (url.contains('payment/cancel') || 
             url.contains('payment_cancelled.html') ||
             url.contains('status=cancel') ||
             url.contains('status=cancelled')) {
      _handlePaymentCancelled();
    }
  }

  /// Handle successful payment
  void _handlePaymentSuccess() {
    print('✅ [CheckoutWebView] Payment appears successful, navigating back...');
    
    // Close immediately since we detected success URL
    if (mounted) {
      Navigator.pop(context, true);
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Payment successful! Your wallet will be credited shortly.'),
          backgroundColor: Color(0xFF10B981),
          duration: Duration(seconds: 4),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  /// Handle cancelled payment
  void _handlePaymentCancelled() {
    print('⚠️ [CheckoutWebView] Payment was cancelled');
    
    if (mounted) {
      Navigator.pop(context, false);
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Payment was cancelled'),
          backgroundColor: Colors.orange,
          duration: Duration(seconds: 3),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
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
          WebViewWidget(controller: _controller),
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
              Navigator.pop(context);
              Navigator.pop(context, false);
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
