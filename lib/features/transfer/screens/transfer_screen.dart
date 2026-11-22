/// Transfer Screen
/// 
/// Main screen for initiating bank transfers with bank selection and account validation

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' as riverpod;
import 'package:go_router/go_router.dart';
import '../providers/transfer_provider.dart';
import '../providers/beneficiary_provider.dart';
import '../models/bank.dart';
import '../../wallet/providers/wallet_providers.dart';
import '../../pin/services/pin_service.dart';

class TransferScreen extends StatefulWidget {
  const TransferScreen({super.key});

  @override
  State<TransferScreen> createState() => _TransferScreenState();
}

class _TransferScreenState extends State<TransferScreen> {
  final _formKey = GlobalKey<FormState>();
  final _accountNumberController = TextEditingController();
  final _amountController = TextEditingController();
  final _narrationController = TextEditingController();
  final _beneficiaryNicknameController = TextEditingController();

  bool _saveBeneficiary = false;
  bool? _hasPinSetup; // Cache PIN status

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final transferProvider = context.read<TransferProvider>();
      transferProvider.loadBanks();

      // Sync controllers with provider state (for beneficiary pre-fill)
      _accountNumberController.text = transferProvider.accountNumber;
      _saveBeneficiary = transferProvider.saveBeneficiary;
      
      // Check PIN status on init
      _checkPinStatus();
    });
  }
  
  Future<void> _checkPinStatus() async {
    try {
      final pinService = PinService();
      final pinStatus = await pinService.checkPINStatus();
      if (mounted) {
        setState(() {
          // Cloud Function returns 'has_pin' with underscore
          _hasPinSetup = pinStatus['has_pin'] == true || pinStatus['hasPin'] == true;
        });
      }
    } catch (e) {
      // If check fails, assume PIN needs to be verified during transaction
      if (mounted) {
        setState(() {
          _hasPinSetup = null;
        });
      }
    }
  }

  @override
  void dispose() {
    _accountNumberController.dispose();
    _amountController.dispose();
    _narrationController.dispose();
    _beneficiaryNicknameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Bank Transfer'),
        elevation: 0,
        actions: [
          // Saved beneficiaries button
          IconButton(
            icon: const Icon(Icons.people),
            tooltip: 'Saved Beneficiaries',
            onPressed: () {
              context.push('/transfer/beneficiaries');
            },
          ),
        ],
      ),
      body: Consumer<TransferProvider>(
        builder: (context, provider, child) {
          if (provider.loadingBanks) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Loading banks...'),
                ],
              ),
            );
          }

          if (provider.banksError != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
                  const SizedBox(height: 16),
                  Text(
                    provider.banksError!,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: provider.loadBanks,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16.0),
              children: [
                // Available Balance Card
                riverpod.Consumer(
                  builder: (context, ref, child) {
                    final balanceAsync = ref.watch(accountBalanceProvider);
                    final balance = balanceAsync.when(
                      data: (bal) => bal,
                      loading: () => 0.0,
                      error: (_, __) => 0.0,
                    );
                    
                    return Card(
                      color: Theme.of(context).primaryColor,
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Available Balance',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '₦${balance.toStringAsFixed(2)}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 24),

                // Bank Selection
                Text(
                  'Select Bank',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
                const SizedBox(height: 8),
                InkWell(
                  onTap: () => _showBankSelectionDialog(context, provider),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey),
                      borderRadius: BorderRadius.circular(12),
                      color: isDark ? Colors.grey[850] : Colors.grey[100],
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.account_balance),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            provider.selectedBank?.name ?? 'Choose a bank',
                            style: TextStyle(
                              fontSize: 16,
                              color: provider.selectedBank == null
                                  ? Colors.grey[600]
                                  : (isDark ? Colors.white : Colors.black87),
                            ),
                          ),
                        ),
                        const Icon(Icons.arrow_drop_down),
                      ],
                    ),
                  ),
                ),
                if (provider.selectedBank == null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Please select a bank',
                    style: TextStyle(
                      color: Colors.red[700],
                      fontSize: 12,
                    ),
                  ),
                ],
                const SizedBox(height: 16),

                // Account Number
                Text(
                  'Account Number',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _accountNumberController,
                  decoration: InputDecoration(
                    hintText: '0000000000',
                    prefixIcon: const Icon(Icons.credit_card),
                    suffixIcon: provider.resolvingAccount
                        ? const Padding(
                            padding: EdgeInsets.all(12.0),
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          )
                        : provider.resolvedAccountName != null
                            ? const Icon(Icons.check_circle, color: Colors.green)
                            : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: isDark ? Colors.grey[850] : Colors.grey[100],
                  ),
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(10),
                  ],
                  onChanged: (value) {
                    provider.setAccountNumber(value);
                    
                    // Auto-resolve when 10 digits are entered
                    if (value.length == 10 && provider.selectedBank != null) {
                      provider.resolveAccount();
                    }
                  },
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter account number';
                    }
                    if (value.length != 10) {
                      return 'Account number must be 10 digits';
                    }
                    return null;
                  },
                ),

                // Account Name Display
                if (provider.resolvedAccountName != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.person, color: Colors.green, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            provider.resolvedAccountName!,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: Colors.green,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // Account Resolution Error
                if (provider.accountResolutionError != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.error_outline, color: Colors.red, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            provider.accountResolutionError!,
                            style: const TextStyle(
                              color: Colors.red,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),

                // Amount
                Text(
                  'Amount',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _amountController,
                  decoration: InputDecoration(
                    hintText: '0.00',
                    prefixIcon: const Icon(Icons.money),
                    prefixText: '₦ ',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: isDark ? Colors.grey[850] : Colors.grey[100],
                  ),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
                  ],
                  onChanged: (value) {
                    final amount = double.tryParse(value) ?? 0.0;
                    provider.setAmount(amount);
                  },
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter amount';
                    }
                    final amount = double.tryParse(value);
                    if (amount == null || amount <= 0) {
                      return 'Please enter a valid amount';
                    }
                    
                    // Note: Balance validation happens on server-side
                    // to ensure accuracy at time of transaction
                    
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Narration (Optional)
                Text(
                  'Narration (Optional)',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _narrationController,
                  decoration: InputDecoration(
                    hintText: 'Payment description',
                    prefixIcon: const Icon(Icons.note),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: isDark ? Colors.grey[850] : Colors.grey[100],
                  ),
                  maxLength: 100,
                  onChanged: (value) {
                    provider.setNarration(value);
                  },
                ),
                const SizedBox(height: 8),

                // Save Beneficiary Option
                if (provider.resolvedAccountName != null) ...[
                  Consumer<BeneficiaryProvider>(
                    builder: (context, beneficiaryProvider, child) {
                      // Check if this account is already saved
                      final alreadySaved = provider.selectedBank != null &&
                          beneficiaryProvider.isAccountSaved(
                            provider.accountNumber,
                            provider.selectedBank!.code,
                          );

                      if (alreadySaved) {
                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.blue.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.info_outline, color: Colors.blue, size: 20),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'This beneficiary is already saved',
                                  style: TextStyle(
                                    color: Colors.blue,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CheckboxListTile(
                            title: const Text('Save as beneficiary'),
                            subtitle: const Text('Quick access for future transfers'),
                            value: _saveBeneficiary,
                            onChanged: (value) {
                              setState(() {
                                _saveBeneficiary = value ?? false;
                              });
                              provider.setSaveBeneficiary(_saveBeneficiary);
                            },
                            contentPadding: EdgeInsets.zero,
                            controlAffinity: ListTileControlAffinity.leading,
                          ),
                          
                          if (_saveBeneficiary) ...[
                            const SizedBox(height: 8),
                            TextFormField(
                              controller: _beneficiaryNicknameController,
                              decoration: InputDecoration(
                                labelText: 'Nickname (Optional)',
                                hintText: 'e.g., Mom, John, Landlord',
                                prefixIcon: const Icon(Icons.label),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                filled: true,
                                fillColor: isDark ? Colors.grey[850] : Colors.grey[100],
                              ),
                              maxLength: 30,
                              onChanged: (value) {
                                provider.setBeneficiaryNickname(value);
                              },
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                ],

                // Continue Button
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: provider.canProceedToSummary
                        ? () => _proceedToSummary()
                        : null,
                    style: ElevatedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Continue',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Info Card
                Card(
                  color: Colors.blue.withValues(alpha: 0.1),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: Colors.blue.withValues(alpha: 0.3)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.info_outline, color: Colors.blue[700], size: 20),
                            const SizedBox(width: 8),
                            Text(
                              'Transfer Information',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.blue[700],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '• Transfers are processed instantly\n'
                          '• You will be charged a transaction fee\n'
                          '• Please verify account details before proceeding\n'
                          '• PIN will be required to confirm transfer',
                          style: TextStyle(
                            color: Colors.blue[700],
                            fontSize: 13,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _proceedToSummary() async {
    if (!_formKey.currentState!.validate()) return;
    
    // If we already checked and know PIN status, use cached value
    if (_hasPinSetup == true) {
      context.push('/transfer/summary');
      return;
    }
    
    // Show loading indicator
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(),
      ),
    );
    
    try {
      // Check if user has PIN setup
      final pinService = PinService();
      final pinStatus = await pinService.checkPINStatus();
      
      // Close loading dialog
      if (mounted) Navigator.of(context).pop();
      
      // Cloud Function returns 'has_pin' with underscore
      final hasPin = pinStatus['has_pin'] == true || pinStatus['hasPin'] == true;
      
      // Update cached status
      if (mounted) {
        setState(() {
          _hasPinSetup = hasPin;
        });
      }
      
      if (!hasPin) {
        // User doesn't have PIN set up
        if (!mounted) return;
        
        final shouldSetupPin = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            title: const Text('PIN Required'),
            content: const Text(
              'You need to set up a 4-digit PIN to secure your transactions. '
              'This PIN will be required for all transfers and bill payments.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Set Up PIN'),
              ),
            ],
          ),
        );
        
        if (shouldSetupPin != true) {
          // User cancelled, don't proceed
          return;
        }
        
        if (!mounted) return;
        
        // Navigate to PIN setup
        final pinSetupResult = await context.push('/pin/setup');
        
        // If PIN was set successfully, update cache and proceed to summary
        if (pinSetupResult == true) {
          if (mounted) {
            setState(() {
              _hasPinSetup = true;
            });
            context.push('/transfer/summary');
          }
        }
        return;
      }
      
      // PIN exists, proceed to summary
      if (mounted) {
        context.push('/transfer/summary');
      }
    } catch (e) {
      // Close loading dialog if still open
      if (mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showBankSelectionDialog(BuildContext context, TransferProvider provider) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _BankSearchDialog(
        banks: provider.banks,
        onBankSelected: (bank) {
          provider.setSelectedBank(bank);
          // Clear account number when bank changes
          _accountNumberController.clear();
          Navigator.pop(context);
        },
      ),
    );
  }
}

class _BankSearchDialog extends StatefulWidget {
  final List<Bank> banks;
  final Function(Bank) onBankSelected;

  const _BankSearchDialog({
    required this.banks,
    required this.onBankSelected,
  });

  @override
  State<_BankSearchDialog> createState() => _BankSearchDialogState();
}

class _BankSearchDialogState extends State<_BankSearchDialog> {
  final TextEditingController _searchController = TextEditingController();
  List<Bank> _filteredBanks = [];

  @override
  void initState() {
    super.initState();
    _filteredBanks = widget.banks;
    _searchController.addListener(_filterBanks);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _filterBanks() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      if (query.isEmpty) {
        _filteredBanks = widget.banks;
      } else {
        _filteredBanks = widget.banks
            .where((bank) => bank.name.toLowerCase().contains(query))
            .toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          // Handle bar
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[400],
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Select Bank',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),

          // Search field
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: TextField(
              controller: _searchController,
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'Search banks...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: isDark ? Colors.grey[850] : Colors.grey[100],
              ),
            ),
          ),

          const SizedBox(height: 8),

          // Bank list
          Expanded(
            child: _filteredBanks.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.search_off,
                          size: 64,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No banks found',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: _filteredBanks.length,
                    itemBuilder: (context, index) {
                      final bank = _filteredBanks[index];
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                          child: Icon(
                            Icons.account_balance,
                            color: Theme.of(context).primaryColor,
                            size: 20,
                          ),
                        ),
                        title: Text(
                          bank.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        subtitle: Text(
                          'Code: ${bank.code}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                        onTap: () => widget.onBankSelected(bank),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
