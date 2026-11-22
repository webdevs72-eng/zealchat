import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../services/pin_service.dart';
import '../widgets/pin_input_widget.dart';

class SetPinScreen extends StatefulWidget {
  final bool isRequired;
  final VoidCallback? onSuccess;

  const SetPinScreen({
    Key? key,
    this.isRequired = false,
    this.onSuccess,
  }) : super(key: key);

  @override
  State<SetPinScreen> createState() => _SetPinScreenState();
}

class _SetPinScreenState extends State<SetPinScreen> {
  final PinService _pinService = PinService();
  final TextEditingController _pinController = TextEditingController();
  final TextEditingController _confirmPinController = TextEditingController();

  bool _isLoading = false;
  bool _isConfirmStep = false;

  @override
  void dispose() {
    _pinController.dispose();
    _confirmPinController.dispose();
    super.dispose();
  }

  Future<void> _handlePinComplete(String pin) async {
    if (!_isConfirmStep) {
      // First step: Set PIN
      setState(() {
        _isConfirmStep = true;
      });
    } else {
      // Second step: Confirm PIN
      if (_pinController.text != _confirmPinController.text) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('PINs do not match. Please try again.'),
            backgroundColor: Colors.red,
          ),
        );
        setState(() {
          _pinController.clear();
          _confirmPinController.clear();
          _isConfirmStep = false;
        });
        return;
      }

      // Submit PIN
      await _submitPIN();
    }
  }

  Future<void> _submitPIN() async {
    setState(() => _isLoading = true);

    try {
      await _pinService.setPIN(
        _pinController.text,
        confirmPin: _confirmPinController.text,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ PIN set successfully!'),
          backgroundColor: Colors.green,
        ),
      );

      // Call success callback or navigate back
      if (widget.onSuccess != null) {
        widget.onSuccess!();
      } else {
        context.pop(true);
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to set PIN: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );

      setState(() {
        _pinController.clear();
        _confirmPinController.clear();
        _isConfirmStep = false;
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Set Transaction PIN'),
        automaticallyImplyLeading: !widget.isRequired,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.lock_outline,
                size: 80,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 32),
              Text(
                _isConfirmStep ? 'Confirm Your PIN' : 'Create a 4-Digit PIN',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Text(
                _isConfirmStep
                    ? 'Re-enter your PIN to confirm'
                    : 'This PIN will be required for bill payment transactions',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.grey[600],
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 48),
              Center(
                child: PinInputWidget(
                  controller:
                      _isConfirmStep ? _confirmPinController : _pinController,
                  onCompleted: _handlePinComplete,
                  enabled: !_isLoading,
                ),
              ),
              const SizedBox(height: 24),
              if (_isLoading)
                const CircularProgressIndicator()
              else if (_isConfirmStep)
                TextButton(
                  onPressed: () {
                    setState(() {
                      _pinController.clear();
                      _confirmPinController.clear();
                      _isConfirmStep = false;
                    });
                  },
                  child: const Text('Start Over'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
