import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../constants/bill_types.dart';
import '../constants/transaction_status.dart';
import '../services/bill_payment_service_v2.dart';

/// V2 Bill Payment Screen
/// 
/// Modern UI with ZealPoints integration
class BillPaymentScreenV2 extends StatefulWidget {
  final BillType billType;

  const BillPaymentScreenV2({
    Key? key,
    required this.billType,
  }) : super(key: key);

  @override
  State<BillPaymentScreenV2> createState() => _BillPaymentScreenV2State();
}

class _BillPaymentScreenV2State extends State<BillPaymentScreenV2> {
  final _formKey = GlobalKey<FormState>();
  final _service = BillPaymentServiceV2();
  
  final _recipientController = TextEditingController();
  final _amountController = TextEditingController();
  final _pinController = TextEditingController();
  
  String? _variationCode;
  int _pointsToRedeem = 0;
  
  double _walletBalance = 0.0;
  int _zealPointsBalance = 0;
  
  bool _isValidating = false;
  bool _isProcessing = false;
  String? _customerName;
  
  @override
  void initState() {
    super.initState();
    _loadBalances();
  }

  Future<void> _loadBalances() async {
    final wallet = await _service.getWalletBalance();
    final points = await _service.getZealPointsBalance();
    
    setState(() {
      _walletBalance = wallet;
      _zealPointsBalance = points;
    });
  }

  Future<void> _validateRecipient() async {
    if (_recipientController.text.isEmpty) return;
    
    setState(() {
      _isValidating = true;
      _customerName = null;
    });

    try {
      final result = await _service.validateRecipient(
        billType: widget.billType,
        recipient: _recipientController.text,
        variationCode: _variationCode,
      );

      setState(() {
        _customerName = result.customerName;
      });

      if (!result.valid) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result.message)),
        );
      }
    } finally {
      setState(() {
        _isValidating = false;
      });
    }
  }

  Future<void> _processBillPayment() async {
    if (!_formKey.currentState!.validate()) return;
    if (_pinController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your PIN')),
      );
      return;
    }

    setState(() {
      _isProcessing = true;
    });

    try {
      final amount = double.parse(_amountController.text);
      
      // Validate points if redeeming
      if (_pointsToRedeem > 0) {
        final validation = _service.validatePointsRedemption(
          pointsToRedeem: _pointsToRedeem,
          availablePoints: _zealPointsBalance,
          billAmount: amount,
        );

        if (!validation.valid) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(validation.error!)),
          );
          setState(() {
            _isProcessing = false;
          });
          return;
        }
      }

      final result = await _service.processBillPayment(
        billType: widget.billType,
        recipient: _recipientController.text,
        amount: amount,
        variationCode: _variationCode,
        pointsToRedeem: _pointsToRedeem,
        pin: _pinController.text,
      );

      // Clear PIN for security
      _pinController.clear();

      if (result.success || result.status == TransactionStatus.pending) {
        // Navigate to success/pending screen
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => TransactionResultScreen(
              result: result,
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result.message),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        _isProcessing = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final discount = _service.calculateDiscountFromPoints(_pointsToRedeem);
    final amount = double.tryParse(_amountController.text) ?? 0.0;
    final total = amount > 0 ? amount - discount : 0.0;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.billType.displayName),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Balance Cards
            Row(
              children: [
                Expanded(
                  child: _BalanceCard(
                    title: 'Wallet Balance',
                    amount: '₦${_walletBalance.toStringAsFixed(2)}',
                    icon: Icons.account_balance_wallet,
                    color: Colors.green,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _BalanceCard(
                    title: 'ZealPoints',
                    amount: _zealPointsBalance.toString(),
                    icon: Icons.stars,
                    color: Colors.orange,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Recipient Field
            TextFormField(
              controller: _recipientController,
              decoration: InputDecoration(
                labelText: _getRecipientLabel(),
                hintText: _getRecipientHint(),
                prefixIcon: Icon(widget.billType.icon),
                suffixIcon: _isValidating
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: Center(
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : (_customerName != null
                        ? const Icon(Icons.check_circle, color: Colors.green)
                        : null),
                border: const OutlineInputBorder(),
              ),
              keyboardType: TextInputType.phone,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter ${_getRecipientLabel().toLowerCase()}';
                }
                return null;
              },
              onChanged: (value) {
                if (value.length >= 10) {
                  _validateRecipient();
                }
              },
            ),
            if (_customerName != null) ...[
              const SizedBox(height: 8),
              Text(
                'Customer: $_customerName',
                style: const TextStyle(
                  color: Colors.green,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
            const SizedBox(height: 16),

            // Amount Field
            TextFormField(
              controller: _amountController,
              decoration: const InputDecoration(
                labelText: 'Amount',
                hintText: '1000',
                prefixText: '₦',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter amount';
                }
                final amount = double.tryParse(value);
                if (amount == null || amount <= 0) {
                  return 'Invalid amount';
                }
                return null;
              },
              onChanged: (value) {
                setState(() {}); // Update total calculation
              },
            ),
            const SizedBox(height: 16),

            // ZealPoints Redemption
            if (_zealPointsBalance >= 100) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.stars, color: Colors.orange),
                          const SizedBox(width: 8),
                          const Text(
                            'Use ZealPoints',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Available: $_zealPointsBalance points (₦${(_zealPointsBalance * 0.10).toStringAsFixed(2)} value)',
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                      const SizedBox(height: 12),
                      Slider(
                        value: _pointsToRedeem.toDouble(),
                        min: 0,
                        max: _zealPointsBalance.toDouble(),
                        divisions: _zealPointsBalance,
                        label: '$_pointsToRedeem points',
                        onChanged: (value) {
                          setState(() {
                            _pointsToRedeem = value.toInt();
                          });
                        },
                      ),
                      if (_pointsToRedeem > 0) ...[
                        Text(
                          'Discount: ₦${discount.toStringAsFixed(2)}',
                          style: const TextStyle(
                            color: Colors.green,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Amount Breakdown
            if (amount > 0) ...[
              Card(
                color: Colors.blue[50],
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _AmountRow('Bill Amount', amount),
                      if (discount > 0) _AmountRow('Discount', -discount),
                      const Divider(),
                      _AmountRow(
                        'Total',
                        total,
                        isBold: true,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'You will earn ${_service.calculatePointsEarned(amount)} ZealPoints',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],

            // PIN Field
            TextFormField(
              controller: _pinController,
              decoration: const InputDecoration(
                labelText: 'Transaction PIN',
                hintText: 'Enter 4-digit PIN',
                prefixIcon: Icon(Icons.lock),
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 6,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter your PIN';
                }
                if (value.length < 4) {
                  return 'PIN must be at least 4 digits';
                }
                return null;
              },
            ),
            const SizedBox(height: 24),

            // Submit Button
            ElevatedButton(
              onPressed: _isProcessing ? null : _processBillPayment,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.all(16),
                textStyle: const TextStyle(fontSize: 18),
              ),
              child: _isProcessing
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text('Pay Now'),
            ),
          ],
        ),
      ),
    );
  }

  String _getRecipientLabel() {
    switch (widget.billType) {
      case BillType.airtime:
      case BillType.data:
        return 'Phone Number';
      case BillType.power:
        return 'Meter Number';
      case BillType.tv:
        return 'Smartcard Number';
      case BillType.rechargePin:
        return 'Quantity';
    }
  }

  String _getRecipientHint() {
    switch (widget.billType) {
      case BillType.airtime:
      case BillType.data:
        return '08012345678';
      case BillType.power:
        return '1234567890';
      case BillType.tv:
        return '1234567890';
      case BillType.rechargePin:
        return '1';
    }
  }

  @override
  void dispose() {
    _recipientController.dispose();
    _amountController.dispose();
    _pinController.dispose();
    super.dispose();
  }
}

class _BalanceCard extends StatelessWidget {
  final String title;
  final String amount;
  final IconData icon;
  final Color color;

  const _BalanceCard({
    required this.title,
    required this.amount,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              amount,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AmountRow extends StatelessWidget {
  final String label;
  final double amount;
  final bool isBold;

  const _AmountRow(this.label, this.amount, {this.isBold = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          Text(
            '₦${amount.abs().toStringAsFixed(2)}',
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              color: amount < 0 ? Colors.green : null,
            ),
          ),
        ],
      ),
    );
  }
}

/// Transaction Result Screen
class TransactionResultScreen extends StatelessWidget {
  final BillPaymentResult result;

  const TransactionResultScreen({
    Key? key,
    required this.result,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Transaction Result'),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                result.status.icon,
                size: 80,
                color: result.status.color,
              ),
              const SizedBox(height: 24),
              Text(
                result.status.displayName,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                result.message,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 8),
              Text(
                'Transaction ID: ${result.transactionId}',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
              ),
              if (result.needsReview) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.orange[50],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.info, color: Colors.orange),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Your transaction is being reviewed. You will be notified once it\'s confirmed.',
                          style: TextStyle(color: Colors.orange[900]),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: () {
                  Navigator.of(context).popUntil((route) => route.isFirst);
                },
                child: const Text('Done'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
