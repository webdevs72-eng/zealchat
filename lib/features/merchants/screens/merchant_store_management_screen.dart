import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/utils/navigation_helper.dart';
import '../providers/merchant_providers.dart';
import '../../categories/providers/category_providers.dart';

class MerchantStoreManagementScreen extends ConsumerStatefulWidget {
  const MerchantStoreManagementScreen({super.key});

  @override
  ConsumerState<MerchantStoreManagementScreen> createState() =>
      _MerchantStoreManagementScreenState();
}

class _MerchantStoreManagementScreenState
    extends ConsumerState<MerchantStoreManagementScreen> {
  final _formKey = GlobalKey<FormState>();
  final _businessNameController = TextEditingController();
  final _businessDescriptionController = TextEditingController();
  final _businessAddressController = TextEditingController();
  final _businessEmailController = TextEditingController();
  final _businessPhoneController = TextEditingController();
  String? _selectedCategoryId;
  XFile? _logoFile;
  XFile? _bannerFile;
  bool _isSaving = false;
  bool _isVacationMode = false;
  final _vacationMessageController = TextEditingController();
  final List<Map<String, dynamic>> _deliveryLocations = [];

  @override
  void dispose() {
    _businessNameController.dispose();
    _businessDescriptionController.dispose();
    _businessAddressController.dispose();
    _businessEmailController.dispose();
    _businessPhoneController.dispose();
    _vacationMessageController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(Function(XFile?) onPick) async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      onPick(pickedFile);
    }
  }

  Future<void> _saveStore() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      final merchantRepo = ref.read(merchantRepositoryProvider);
      final merchant = ref.read(currentMerchantProvider).valueOrNull;
      if (merchant == null) throw Exception('Merchant not found');
      final updatedMerchant = await merchantRepo.createOrUpdateMerchant(
        businessName: _businessNameController.text.trim(),
        businessDescription: _businessDescriptionController.text.trim(),
        businessAddress: _businessAddressController.text.trim(),
        businessEmail: _businessEmailController.text.trim(),
        businessPhone: _businessPhoneController.text.trim(),
        categoryId: _selectedCategoryId,
        deliveryLocations: _deliveryLocations.isEmpty ? null : _deliveryLocations,
        isVacationMode: _isVacationMode,
        vacationMessage: _vacationMessageController.text.trim().isEmpty
            ? null
            : _vacationMessageController.text.trim(),
      );
      String? logoUrl;
      String? bannerUrl;
      if (_logoFile != null) {
        if (kIsWeb) {
          logoUrl = await merchantRepo.uploadBusinessLogoBytes(updatedMerchant.id, await _logoFile!.readAsBytes(), _logoFile!.name);
        } else {
          logoUrl = await merchantRepo.uploadBusinessLogo(updatedMerchant.id, File(_logoFile!.path));
        }
      }
      if (_bannerFile != null) {
        if (kIsWeb) {
          bannerUrl = await merchantRepo.uploadBusinessBannerBytes(updatedMerchant.id, await _bannerFile!.readAsBytes(), _bannerFile!.name);
        } else {
          bannerUrl = await merchantRepo.uploadBusinessBanner(updatedMerchant.id, File(_bannerFile!.path));
        }
      }
      if (logoUrl != null || bannerUrl != null) {
        await merchantRepo.updateMerchantMedia(
          merchantId: updatedMerchant.id,
          businessLogoUrl: logoUrl,
          businessBannerUrl: bannerUrl,
        );
      }
      
      // Invalidate provider to clear state and stop listeners
      if (mounted) {
        ref.invalidate(currentMerchantProvider);
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Store updated successfully')),
        );
        // Add small delay to allow invalidation to complete
        await Future.delayed(const Duration(milliseconds: 500));
        if (mounted) {
          context.pop();
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving store: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  void _addDeliveryLocation() {
    setState(() {
      _deliveryLocations.add({
        'name': '',
        'fee': 0,
      });
    });
  }

  void _removeDeliveryLocation(int index) {
    setState(() {
      _deliveryLocations.removeAt(index);
    });
  }

  void _updateDeliveryLocationName(int index, String value) {
    setState(() {
      _deliveryLocations[index]['name'] = value;
    });
  }

  void _updateDeliveryLocationFee(int index, String value) {
    setState(() {
      _deliveryLocations[index]['fee'] = int.tryParse(value) ?? 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final merchantAsync = ref.watch(currentMerchantProvider);
    final categoriesAsync = ref.watch(categoriesAsyncProvider);

    return merchantAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (e, s) => Scaffold(
        body: Center(child: Text('Error: $e')),
      ),
      data: (merchant) {
        if (merchant == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Manage Store')),
            body: const Center(child: Text('No merchant data found')),
          );
        }
        if (_businessNameController.text.isEmpty) {
          _businessNameController.text = merchant.businessName;
          _businessDescriptionController.text = merchant.businessDescription ?? '';
          _businessAddressController.text = merchant.businessAddress ?? '';
          _businessEmailController.text = merchant.businessEmail ?? '';
          _businessPhoneController.text = merchant.businessPhone ?? '';
          _selectedCategoryId = merchant.categoryId;
          _isVacationMode = merchant.isVacationMode;
          _vacationMessageController.text = merchant.vacationMessage ?? '';
          // Load existing delivery locations
          _deliveryLocations.clear();
          if (merchant.deliveryLocations != null) {
            for (final loc in merchant.deliveryLocations!) {
              if (loc is Map<String, dynamic>) {
                _deliveryLocations.add(Map<String, dynamic>.from(loc));
              }
            }
          }
        }
        return Scaffold(
          appBar: AppBar(
            title: const Text('Manage Store'),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded),
              onPressed: () => NavigationHelper.goBack(context),
            ),
          ),
          body: categoriesAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, s) => Center(child: Text('Error loading categories: $e')),
            data: (categories) => SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('Store Logo',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: () => _pickImage((f) => setState(() => _logoFile = f)),
                      child: Container(
                        height: 120,
                        width: 120,
                        decoration: BoxDecoration(
                          color: Colors.grey[200],
                          shape: BoxShape.circle,
                        ),
                        child: _logoFile != null
                            ? ClipOval(
                                child: kIsWeb
                                    ? Image.network(_logoFile!.path, fit: BoxFit.cover)
                                    : Image.file(File(_logoFile!.path), fit: BoxFit.cover),
                              )
                            : merchant.businessLogoUrl != null
                                ? ClipOval(
                                    child: CachedNetworkImage(
                                      imageUrl: merchant.businessLogoUrl!,
                                      fit: BoxFit.cover,
                                    ),
                                  )
                                : const Icon(Icons.storefront, size: 50, color: Colors.grey),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text('Store Banner',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: () => _pickImage((f) => setState(() => _bannerFile = f)),
                      child: Container(
                        height: 150,
                        decoration: BoxDecoration(
                          color: Colors.grey[200],
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: _bannerFile != null
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: kIsWeb
                                    ? Image.network(_bannerFile!.path, fit: BoxFit.cover)
                                    : Image.file(File(_bannerFile!.path), fit: BoxFit.cover),
                              )
                            : merchant.businessBannerUrl != null
                                ? ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: CachedNetworkImage(
                                      imageUrl: merchant.businessBannerUrl!,
                                      fit: BoxFit.cover,
                                    ),
                                  )
                                : const Icon(Icons.image, size: 50, color: Colors.grey),
                      ),
                    ),
                    const SizedBox(height: 24),
                    TextFormField(
                      controller: _businessNameController,
                      decoration: const InputDecoration(
                        labelText: 'Business Name *',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) =>
                          value?.isEmpty ?? true ? 'Please enter business name' : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _businessDescriptionController,
                      decoration: const InputDecoration(
                        labelText: 'Business Description',
                        border: OutlineInputBorder(),
                      ),
                      maxLines: 3,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _businessAddressController,
                      decoration: const InputDecoration(
                        labelText: 'Business Address',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _businessEmailController,
                      decoration: const InputDecoration(
                        labelText: 'Business Email',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _businessPhoneController,
                      decoration: const InputDecoration(
                        labelText: 'Business Phone',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      decoration: const InputDecoration(
                        labelText: 'Category',
                        border: OutlineInputBorder(),
                      ),
                      initialValue: _selectedCategoryId,
                      items: categories
                          .map((cat) => DropdownMenuItem<String>(
                                value: cat.id,
                                child: Text(cat.name),
                              ))
                          .toList(),
                      onChanged: (value) {
                        setState(() => _selectedCategoryId = value);
                      },
                    ),
                    const SizedBox(height: 24),
                    // Vacation Mode
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: _isVacationMode
                            ? Colors.orange[50]
                            : Colors.grey[50],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _isVacationMode
                              ? Colors.orange[200]!
                              : Colors.grey[200]!,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.beach_access_outlined,
                                color: _isVacationMode
                                    ? Colors.orange[700]
                                    : Colors.grey[600],
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Vacation Mode',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: _isVacationMode
                                            ? Colors.orange[800]
                                            : null,
                                      ),
                                    ),
                                    Text(
                                      'Customers will see a vacation notice on your store',
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey[600]),
                                    ),
                                  ],
                                ),
                              ),
                              Switch(
                                value: _isVacationMode,
                                onChanged: (v) =>
                                    setState(() => _isVacationMode = v),
                                activeThumbColor: Colors.orange,
                              ),
                            ],
                          ),
                          if (_isVacationMode) ...[
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _vacationMessageController,
                              maxLines: 2,
                              decoration: InputDecoration(
                                labelText: 'Vacation Message (optional)',
                                hintText:
                                    'e.g. Back on Jan 10. Orders placed now will be fulfilled then.',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    // Delivery Locations
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Delivery Locations',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        IconButton(
                          icon: const Icon(Icons.add),
                          onPressed: _addDeliveryLocation,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ..._deliveryLocations.asMap().entries.map((entry) {
                      final index = entry.key;
                      final location = entry.value;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                initialValue: location['name'] as String,
                                decoration: const InputDecoration(
                                  labelText: 'Location Name',
                                  border: OutlineInputBorder(),
                                ),
                                onChanged: (value) => _updateDeliveryLocationName(index, value),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                initialValue: location['fee']?.toString() ?? '0',
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Fee (₦)',
                                  prefixText: '₦',
                                  border: OutlineInputBorder(),
                                ),
                                onChanged: (value) => _updateDeliveryLocationFee(index, value),
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () => _removeDeliveryLocation(index),
                            ),
                          ],
                        ),
                      );
                    }),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: _isSaving ? null : _saveStore,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: _isSaving
                          ? const CircularProgressIndicator()
                          : const Text('Save Store'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
