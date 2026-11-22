// ZealPoints Redemption Widget
// Widget for redeeming ZealPoints during bill payment

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../services/zealpoint_service.dart';
import '../../../core/models/zealpoint_balance.dart';
import '../../../core/models/zealpoint_settings.dart';

class ZealPointRedemptionWidget extends StatefulWidget {
  final double billAmount;
  final Function(double pointsToUse, double discountAmount) onPointsChanged;
  final VoidCallback? onViewBalance;

  const ZealPointRedemptionWidget({
    super.key,
    required this.billAmount,
    required this.onPointsChanged,
    this.onViewBalance,
  });

  @override
  State<ZealPointRedemptionWidget> createState() => _ZealPointRedemptionWidgetState();
}

class _ZealPointRedemptionWidgetState extends State<ZealPointRedemptionWidget> {
  final _zealPointService = ZealPointService();
  final _pointsController = TextEditingController();
  
  bool _isLoading = true;
  bool _isCalculating = false;
  double _availablePoints = 0;
  double _maxRedeemablePoints = 0;
  double _discountAmount = 0;
  String? _error;
  bool _usePoints = false;

  // Settings (loaded from admin_settings/zealpoint_settings)
  double _redemptionRate = 10; // Default: 10 points = ₦1
  double _maxDiscountPercentage = 50; // Default: Max 50% of bill
  double _minRedemptionPoints = 100; // Default: Min 100 points to redeem

  @override
  void initState() {
    super.initState();
    _loadBalance();
    _pointsController.addListener(_onPointsChanged);
  }

  @override
  void dispose() {
    _pointsController.dispose();
    super.dispose();
  }

  Future<void> _loadBalance() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      // Load settings and balance in parallel
      final results = await Future.wait([
        _zealPointService.getSettings(),
        _zealPointService.getBalance(),
      ]);
      
      final settings = results[0];
      final balance = results[1];
      
      // Update settings from admin configuration (if available)
      if (settings != null && settings is ZealPointSettings) {
        // Convert to double to handle both int and double from Firestore
        _redemptionRate = (settings.redemptionRate as num).toDouble();
        _maxDiscountPercentage = (settings.maxRedemptionPercentage as num).toDouble();
        _minRedemptionPoints = (settings.minRedemptionPoints as num).toDouble();
      }
      // Otherwise, use the default values already set
      
      // Calculate max redeemable points
      final maxDiscount = widget.billAmount * (_maxDiscountPercentage / 100);
      final maxPointsForDiscount = maxDiscount * _redemptionRate;
      
      final userBalance = balance is ZealPointBalance ? balance.balance : 0.0;
      final maxRedeemable = userBalance < maxPointsForDiscount 
          ? userBalance 
          : maxPointsForDiscount;

      if (mounted) {
        setState(() {
          _availablePoints = userBalance;
          _maxRedeemablePoints = maxRedeemable;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _onPointsChanged() async {
    final pointsText = _pointsController.text.trim();
    if (pointsText.isEmpty) {
      setState(() {
        _discountAmount = 0;
      });
      widget.onPointsChanged(0, 0);
      return;
    }

    final points = double.tryParse(pointsText);
    if (points == null || points <= 0) {
      setState(() {
        _discountAmount = 0;
      });
      widget.onPointsChanged(0, 0);
      return;
    }

    setState(() => _isCalculating = true);

    try {
      final result = await _zealPointService.calculateDiscount(
        billAmount: widget.billAmount,
        pointsToUse: points,
      );

      if (mounted) {
        // Convert to double to handle both int and double from Cloud Function
        final discount = (result['discount_amount'] as num).toDouble();
        setState(() {
          _discountAmount = discount;
          _isCalculating = false;
        });
        widget.onPointsChanged(points, discount);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _discountAmount = 0;
          _isCalculating = false;
        });
        widget.onPointsChanged(0, 0);
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error calculating discount: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _useMaxPoints() {
    if (_maxRedeemablePoints < _minRedemptionPoints) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Minimum $_minRedemptionPoints points required to redeem'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    _pointsController.text = _maxRedeemablePoints.toStringAsFixed(0);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(width: 12),
              Text(
                'Loading ZealPoints...',
                style: TextStyle(color: Colors.grey[600]),
              ),
            ],
          ),
        ),
      );
    }

    if (_error != null || _availablePoints == 0) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(Icons.stars, color: Colors.grey[600]),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _error != null 
                      ? 'Unable to load ZealPoints' 
                      : 'No ZealPoints available',
                  style: TextStyle(color: Colors.grey[600]),
                ),
              ),
              if (widget.onViewBalance != null)
                TextButton(
                  onPressed: widget.onViewBalance,
                  child: const Text('View Balance'),
                ),
            ],
          ),
        ),
      );
    }

    return Card(
      color: Colors.purple[900]?.withOpacity(0.2),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          leading: const Icon(Icons.stars, color: Colors.amber),
          title: const Text(
            'Use ZealPoints',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          subtitle: Text(
            'Available: ${NumberFormat('#,##0').format(_availablePoints)} points',
            style: const TextStyle(fontSize: 12),
          ),
          trailing: Switch(
            value: _usePoints,
            onChanged: (value) {
              setState(() {
                _usePoints = value;
                if (!value) {
                  // User turned OFF ZealPoints - clear everything
                  _pointsController.clear();
                  _discountAmount = 0;
                  widget.onPointsChanged(0, 0);
                } else {
                  // User turned ON ZealPoints - auto-fill max redeemable points
                  if (_maxRedeemablePoints >= _minRedemptionPoints) {
                    _pointsController.text = _maxRedeemablePoints.toStringAsFixed(0);
                    // The _onPointsChanged listener will handle calculation automatically
                  }
                }
              });
            },
          ),
          initiallyExpanded: false,
          children: [
            if (_usePoints)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Slider for points selection
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Points to use:',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '${_pointsController.text.isEmpty ? "0" : _pointsController.text} pts',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.amber,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        
                        // Slider
                        SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            activeTrackColor: Colors.amber,
                            inactiveTrackColor: Colors.grey[700],
                            thumbColor: Colors.amber,
                            overlayColor: Colors.amber.withOpacity(0.2),
                            valueIndicatorColor: Colors.amber,
                            valueIndicatorTextStyle: const TextStyle(
                              color: Colors.black,
                              fontWeight: FontWeight.bold,
                            ),
                            trackHeight: 3.0,
                          ),
                          child: Slider(
                            value: _pointsController.text.isEmpty 
                                ? 0 
                                : double.parse(_pointsController.text).clamp(0, _maxRedeemablePoints),
                            min: 0,
                            max: _maxRedeemablePoints > 0 ? _maxRedeemablePoints : 100,
                            divisions: _maxRedeemablePoints > 10 
                                ? (_maxRedeemablePoints / 10).round() 
                                : _maxRedeemablePoints.toInt(),
                            label: _pointsController.text.isEmpty 
                                ? "0" 
                                : _pointsController.text,
                            onChanged: (value) {
                              setState(() {
                                _pointsController.text = value.toStringAsFixed(0);
                              });
                              // Trigger calculation
                              _onPointsChanged();
                            },
                          ),
                        ),
                        
                        // Min and Max labels
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '0',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey[600],
                              ),
                            ),
                            Text(
                              '${_maxRedeemablePoints.toStringAsFixed(0)} max',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Info Row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Max: ${NumberFormat('#,##0').format(_maxRedeemablePoints)} pts',
                          style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                        ),
                        Text(
                          '$_redemptionRate pts = ₦1',
                          style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Discount Display
                    if (_isCalculating)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(8),
                          child: SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                      )
                    else if (_discountAmount > 0)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.green[900]?.withOpacity(0.3),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.green.withOpacity(0.5)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.check_circle, color: Colors.green, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Discount Applied',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.green,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    'Save ₦${_discountAmount.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.green,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  'New Total',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: Colors.grey[400],
                                  ),
                                ),
                                Text(
                                  '₦${(widget.billAmount - _discountAmount).toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                    // Help Text
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.blue[900]?.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.info_outline, size: 14, color: Colors.blue[300]),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Min $_minRedemptionPoints pts • Max ${_maxDiscountPercentage.toStringAsFixed(0)}% discount',
                              style: TextStyle(fontSize: 10, color: Colors.grey[400]),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
