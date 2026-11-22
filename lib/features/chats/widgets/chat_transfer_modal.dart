import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import '../../authentication/providers/auth_providers.dart';
import '../../../core/utils/logger.dart';
import '../../../core/constants/app_theme.dart';

/// Chat Transfer Modal - Send money to chat recipient
/// Includes inline PIN input and navigates to transaction receipt on success
class ChatTransferModal extends ConsumerStatefulWidget {
  final String recipientId;
  final String recipientName;

  const ChatTransferModal({
    super.key,
    required this.recipientId,
    required this.recipientName,
  });

  @override
  ConsumerState<ChatTransferModal> createState() => _ChatTransferModalState();
}

class _ChatTransferModalState extends ConsumerState<ChatTransferModal> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  final List<TextEditingController> _pinControllers = List.generate(4, (_) => TextEditingController());
  final List<FocusNode> _pinFocusNodes = List.generate(4, (_) => FocusNode());
  
  bool _isLoading = false;
  bool _isLoadingBalance = true;
  bool _isPinComplete = false;
  double? _balance;
  String _enteredPin = '';
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadBalance();
    for (int i = 0; i < 4; i++) {
      _pinControllers[i].addListener(_onPinChanged);
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    for (var controller in _pinControllers) {
      controller.dispose();
    }
    for (var focusNode in _pinFocusNodes) {
      focusNode.dispose();
    }
    super.dispose();
  }

  void _onPinChanged() {
    _enteredPin = _pinControllers.map((c) => c.text).join();
    final complete = _enteredPin.length == 4;
    
    if (complete != _isPinComplete) {
      setState(() => _isPinComplete = complete);
    }

    // Auto-focus next field
    for (int i = 0; i < 4; i++) {
      if (_pinControllers[i].text.isNotEmpty && i < 3) {
        if (_pinControllers[i + 1].text.isEmpty) {
          _pinFocusNodes[i + 1].requestFocus();
          break;
        }
      }
    }
  }

  /// Load user's wallet balance
  Future<void> _loadBalance() async {
    try {
      setState(() {
        _isLoadingBalance = true;
        _errorMessage = null;
      });

      final currentUser = ref.read(currentUserProvider);
      if (currentUser == null) {
        throw Exception('User not logged in');
      }

      // Use wallet_balances collection (the correct one with Firestore rules)
      final accountDoc = await FirebaseFirestore.instance
          .collection('wallet_balances')
          .doc(currentUser.uid)
          .get();

      if (!mounted) return;

      setState(() {
        _balance = accountDoc.exists ? (accountDoc.data()?['balance'] ?? 0.0).toDouble() : 0.0;
        _isLoadingBalance = false;
      });
      
      appLogger.i('💵 Balance loaded: ₦$_balance');
    } catch (e) {
      appLogger.e('Error loading balance: $e');
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Failed to load balance';
        _isLoadingBalance = false;
      });
    }
  }

  /// Execute the transfer
  Future<void> _executeTransfer() async {
    if (_isLoading) return;
    
    if (!_formKey.currentState!.validate()) return;

    final amountText = _amountController.text.trim();
    if (amountText.isEmpty) {
      _showError('Please enter amount');
      return;
    }

    final amount = double.tryParse(amountText);
    if (amount == null || amount <= 0) {
      _showError('Please enter valid amount');
      return;
    }

    if (amount < 50) {
      _showError('Minimum transfer amount is ₦50');
      return;
    }

    if (_balance != null && amount > _balance!) {
      _showError('Insufficient balance');
      return;
    }

    if (_enteredPin.length != 4) {
      _showError('Please enter 4-digit PIN');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      appLogger.i('💸 Initiating chat transfer: ₦$amount to ${widget.recipientId}');

      // Call Cloud Function
      final callable = FirebaseFunctions.instanceFor(region: 'us-central1')
          .httpsCallable('chatTransfer');
      
      final result = await callable.call({
        'recipientId': widget.recipientId,
        'amount': amount,
        'note': _noteController.text.trim().isEmpty ? null : _noteController.text.trim(),
        'pin': _enteredPin,
      });

      appLogger.i('✅ Transfer successful: ${result.data}');

      if (!mounted) return;

      // Get transaction ID from response
      final transactionId = result.data['senderTransactionId'] as String?;
      
      if (transactionId != null) {
        appLogger.i('📄 Navigating to transaction receipt: $transactionId');
        // Close modal
        Navigator.of(context).pop();
        // Navigate to transaction receipt screen
        context.push('/wallet/transaction/$transactionId');
      } else {
        // Fallback: show success and close
        appLogger.w('⚠️ No transaction ID in response, showing snackbar');
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('₦${amount.toStringAsFixed(2)} sent successfully'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } on FirebaseFunctionsException catch (e) {
      appLogger.e('❌ Transfer failed: ${e.code} - ${e.message}');
      
      if (!mounted) return;

      // Show error and keep modal open for user to retry or fix
      setState(() {
        _isLoading = false;
        _errorMessage = e.message ?? 'Transfer failed';
      });
      
      _showError(e.message ?? 'Transfer failed. Please try again.');
    } catch (e) {
      appLogger.e('❌ Unexpected error: $e');
      
      if (!mounted) return;
      
      setState(() {
        _isLoading = false;
        _errorMessage = 'An unexpected error occurred';
      });
      
      _showError('An error occurred. Please try again.');
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.danger,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 24,
        right: 24,
        top: 24,
      ),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Send Money',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'To: ${widget.recipientName}',
                style: TextStyle(
                  fontSize: 16,
                  color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 24),

              // Balance Display
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.primary.withValues(alpha: 0.1),
                      AppColors.accent.withValues(alpha: 0.1),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.2),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Available Balance',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                      ),
                    ),
                    _isLoadingBalance
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(
                            '₦${(_balance ?? 0).toStringAsFixed(2)}',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Amount Input
              Text(
                'Amount',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  hintText: 'Enter amount',
                  prefixText: '₦ ',
                  filled: true,
                  fillColor: isDark ? AppColors.cardDark : Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: isDark ? AppColors.borderDark : AppColors.borderLight,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: isDark ? AppColors.borderDark : AppColors.borderLight,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: AppColors.primary, width: 2),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter amount';
                  }
                  final amount = double.tryParse(value);
                  if (amount == null || amount <= 0) {
                    return 'Invalid amount';
                  }
                  if (amount < 50) {
                    return 'Minimum is ₦50';
                  }
                  if (_balance != null && amount > _balance!) {
                    return 'Insufficient balance';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),

              // Note Input (Optional)
              Text(
                'Note (Optional)',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _noteController,
                maxLength: 100,
                decoration: InputDecoration(
                  hintText: 'Add a note',
                  filled: true,
                  fillColor: isDark ? AppColors.cardDark : Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: isDark ? AppColors.borderDark : AppColors.borderLight,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: isDark ? AppColors.borderDark : AppColors.borderLight,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: AppColors.primary, width: 2),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // PIN Input (Inline - 4 boxes)
              Text(
                'Transaction PIN',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: List.generate(4, (index) {
                  return SizedBox(
                    width: 60,
                    child: TextFormField(
                      controller: _pinControllers[index],
                      focusNode: _pinFocusNodes[index],
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      maxLength: 1,
                      obscureText: true,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: InputDecoration(
                        counterText: '',
                        filled: true,
                        fillColor: isDark ? AppColors.cardDark : Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: isDark ? AppColors.borderDark : AppColors.borderLight,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: isDark ? AppColors.borderDark : AppColors.borderLight,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: AppColors.primary, width: 2),
                        ),
                      ),
                      onChanged: (value) {
                        if (value.isNotEmpty && index < 3) {
                          _pinFocusNodes[index + 1].requestFocus();
                        } else if (value.isEmpty && index > 0) {
                          _pinFocusNodes[index - 1].requestFocus();
                        }
                      },
                    ),
                  );
                }),
              ),
              const SizedBox(height: 24),

              // Error Message
              if (_errorMessage != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.danger.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.danger.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline, color: AppColors.danger, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: TextStyle(
                            color: AppColors.danger,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Send Button
              SizedBox(
                height: 54,
                child: ElevatedButton(
                  onPressed: _isLoading || _isLoadingBalance ? null : _executeTransfer,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.5),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Send Money',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
