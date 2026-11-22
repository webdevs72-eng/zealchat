import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_theme.dart';
import '../../pin/services/pin_service.dart';

// Create a provider for the PIN service
final pinServiceProvider = Provider<PinService>((ref) => PinService());

/// PIN Bottom Sheet
/// Shows a modal bottom sheet for entering 4-digit PIN
/// If user doesn't have PIN, navigates to PIN setup
class PINBottomSheet extends ConsumerStatefulWidget {
  final String title;
  final String? subtitle;
  final VoidCallback? onPINVerified;

  const PINBottomSheet({
    super.key,
    this.title = 'Enter PIN',
    this.subtitle,
    this.onPINVerified,
  });

  /// Show PIN bottom sheet
  static Future<String?> show(
    BuildContext context, {
    String title = 'Enter PIN',
    String? subtitle,
  }) async {
    return await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => PINBottomSheet(
        title: title,
        subtitle: subtitle,
      ),
    );
  }

  @override
  ConsumerState<PINBottomSheet> createState() => _PINBottomSheetState();
}

class _PINBottomSheetState extends ConsumerState<PINBottomSheet> {
  final List<TextEditingController> _controllers = List.generate(
    4,
    (_) => TextEditingController(),
  );
  final List<FocusNode> _focusNodes = List.generate(4, (_) => FocusNode());
  
  bool _isVerifying = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    // Focus first PIN field when bottom sheet opens
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNodes[0].requestFocus();
    });
  }

  @override
  void dispose() {
    for (var controller in _controllers) {
      controller.dispose();
    }
    for (var node in _focusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  String get _pin => _controllers.map((c) => c.text).join();

  Future<void> _verifyPIN() async {
    if (_pin.length != 4) return;

    setState(() {
      _isVerifying = true;
      _error = null;
    });

    try {
      final pinService = ref.read(pinServiceProvider);
      final result = await pinService.verifyPIN(_pin);
      final isValid = result['valid'] as bool? ?? false;

      if (isValid) {
        if (mounted) {
          widget.onPINVerified?.call();
          Navigator.pop(context, _pin);
        }
      } else {
        setState(() {
          _error = 'Invalid PIN. Please try again.';
          _isVerifying = false;
        });
        _clearPIN();
      }
    } catch (e) {
      setState(() {
        _error = e.toString().replaceAll('Exception: ', '');
        _isVerifying = false;
      });
      _clearPIN();
    }
  }

  void _clearPIN() {
    for (var controller in _controllers) {
      controller.clear();
    }
    _focusNodes[0].requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle bar
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[400],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 24),

              // Title
              Text(
                widget.title,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),

              if (widget.subtitle != null) ...[
                const SizedBox(height: 8),
                Text(
                  widget.subtitle!,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                  textAlign: TextAlign.center,
                ),
              ],

              const SizedBox(height: 32),

              // PIN Input
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: List.generate(4, (index) {
                  return SizedBox(
                    width: 60,
                    height: 60,
                    child: TextFormField(
                      controller: _controllers[index],
                      focusNode: _focusNodes[index],
                      textAlign: TextAlign.center,
                      keyboardType: TextInputType.number,
                      maxLength: 1,
                      obscureText: true,
                      obscuringCharacter: '●',
                      enabled: !_isVerifying,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                      decoration: InputDecoration(
                        counterText: '',
                        contentPadding: EdgeInsets.zero,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: AppColors.primary,
                            width: 2,
                          ),
                        ),
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                      onChanged: (value) {
                        if (value.isNotEmpty) {
                          if (index < 3) {
                            _focusNodes[index + 1].requestFocus();
                          } else {
                            // Last digit entered, verify PIN
                            _focusNodes[index].unfocus();
                            _verifyPIN();
                          }
                        }
                      },
                      onTap: () {
                        // Clear field on tap
                        _controllers[index].clear();
                      },
                    ),
                  );
                }),
              ),

              const SizedBox(height: 16),

              // Error message
              if (_error != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.danger.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.error_outline,
                        color: AppColors.danger,
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _error!,
                          style: TextStyle(
                            color: AppColors.danger,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 24),

              // Verify Button
              if (_isVerifying)
                const CircularProgressIndicator()
              else
                Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: (_pin.length == 4 && !_isVerifying) ? _verifyPIN : null,
                        child: const Text(
                          'Verify PIN',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: () => context.push('/pin/forgot'),
                      child: const Text('Forgot PIN?'),
                    ),
                  ],
                ),

              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}
