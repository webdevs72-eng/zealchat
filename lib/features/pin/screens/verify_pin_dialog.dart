import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../services/pin_service.dart';
import '../widgets/pin_input_widget.dart';

class VerifyPinDialog extends StatefulWidget {
  final String title;
  final String subtitle;

  const VerifyPinDialog({
    Key? key,
    this.title = 'Verify PIN',
    this.subtitle = 'Enter your 4-digit PIN to continue',
  }) : super(key: key);

  @override
  State<VerifyPinDialog> createState() => _VerifyPinDialogState();
}

class _VerifyPinDialogState extends State<VerifyPinDialog> {
  final PinService _pinService = PinService();
  final TextEditingController _pinController = TextEditingController();

  bool _isLoading = false;
  String? _errorMessage;
  int? _attemptsRemaining;

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _handlePinComplete(String pin) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await _pinService.verifyPIN(pin);

      if (!mounted) return;

      if (result['valid'] == true) {
        // PIN verified successfully
        context.pop(true);
      } else if (result['locked'] == true) {
        // PIN is locked
        setState(() {
          _errorMessage = 'PIN locked due to too many failed attempts.';
          _pinController.clear();
        });
      } else {
        // Invalid PIN
        final attemptsRemaining = result['attempts_remaining'] as int?;
        setState(() {
          _attemptsRemaining = attemptsRemaining;
          _errorMessage = attemptsRemaining != null
              ? 'Incorrect PIN. $attemptsRemaining attempts remaining.'
              : 'Incorrect PIN. Please try again.';
          _pinController.clear();
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = 'Failed to verify PIN. Please try again.';
        _pinController.clear();
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.subtitle,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.grey[600],
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          PinInputWidget(
            controller: _pinController,
            onCompleted: _handlePinComplete,
            enabled: !_isLoading,
          ),
          const SizedBox(height: 16),
          if (_isLoading)
            const CircularProgressIndicator()
          else if (_errorMessage != null)
            Text(
              _errorMessage!,
              style: const TextStyle(
                color: Colors.red,
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => context.pop(false),
          child: const Text('Cancel'),
        ),
      ],
    );
  }

  /// Static method to show the dialog
  static Future<bool> show(
    BuildContext context, {
    String title = 'Verify PIN',
    String subtitle = 'Enter your 4-digit PIN to continue',
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => VerifyPinDialog(
        title: title,
        subtitle: subtitle,
      ),
    );
    return result ?? false;
  }
}
