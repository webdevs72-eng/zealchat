import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/utils/logger.dart';
import '../../../core/utils/navigation_helper.dart';
import '../providers/merchant_providers.dart';
import '../../categories/providers/category_providers.dart';

class MerchantApplicationScreen extends ConsumerStatefulWidget {
  const MerchantApplicationScreen({super.key});

  @override
  ConsumerState<MerchantApplicationScreen> createState() =>
      _MerchantApplicationScreenState();
}

class _MerchantApplicationScreenState
    extends ConsumerState<MerchantApplicationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _businessNameController = TextEditingController();
  final _businessDescriptionController = TextEditingController();
  final _businessAddressController = TextEditingController();
  final _businessEmailController = TextEditingController();
  final _businessPhoneController = TextEditingController();
  final _businessRegistrationController = TextEditingController();
  final _taxIdController = TextEditingController();

  String? _selectedCategoryId;
  XFile? _logoFile;
  XFile? _bannerFile;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _businessNameController.dispose();
    _businessDescriptionController.dispose();
    _businessAddressController.dispose();
    _businessEmailController.dispose();
    _businessPhoneController.dispose();
    _businessRegistrationController.dispose();
    _taxIdController.dispose();
    super.dispose();
  }

  Future<void> _pickImage({
    required Function(XFile?) onPick,
    required bool isLogo,
  }) async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: isLogo ? 500 : 1200,
        maxHeight: isLogo ? 500 : 800,
        imageQuality: 85,
      );

      if (pickedFile != null) {
        // Validate file size (max 5MB)
        final fileSize = await pickedFile.length();
        if (fileSize > 5 * 1024 * 1024) {
          _showErrorSnack('Image must be less than 5MB');
          return;
        }

        setState(() {
          onPick(pickedFile);
          _errorMessage = null;
        });
      }
    } catch (e) {
      appLogger.e('Error picking image', error: e);
      _showErrorSnack('Failed to pick image: $e');
    }
  }

  void _showErrorSnack(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  void _showSuccessSnack(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  Future<void> _submitApplication() async {
    // Clear previous error
    setState(() => _errorMessage = null);

    // Validate form
    if (!_formKey.currentState!.validate()) {
      setState(
        () => _errorMessage = 'Please fill in all required fields correctly',
      );
      return;
    }

    // Validate category
    if (_selectedCategoryId == null) {
      setState(() => _errorMessage = 'Please select a category');
      return;
    }

    // Validate email format
    final emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
    if (_businessEmailController.text.isNotEmpty &&
        !emailRegex.hasMatch(_businessEmailController.text)) {
      setState(() => _errorMessage = 'Please enter a valid email address');
      return;
    }

    // Validate phone format (basic validation)
    if (_businessPhoneController.text.isNotEmpty &&
        _businessPhoneController.text.replaceAll(RegExp(r'[^\d+]'), '').length <
            7) {
      setState(() => _errorMessage = 'Please enter a valid phone number');
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final merchantRepo = ref.read(merchantRepositoryProvider);

      // Step 1: Create/update merchant record
      appLogger.i('Creating merchant application...');
      final merchant = await merchantRepo.createOrUpdateMerchant(
        businessName: _businessNameController.text.trim(),
        businessDescription: _businessDescriptionController.text.trim(),
        businessAddress: _businessAddressController.text.trim(),
        businessEmail: _businessEmailController.text.trim(),
        businessPhone: _businessPhoneController.text.trim(),
        businessRegistration: _businessRegistrationController.text.trim(),
        taxId: _taxIdController.text.trim(),
        categoryId: _selectedCategoryId,
        submitForReview: true,
      );
      appLogger.i('Merchant created with ID: ${merchant.id}');

      // Step 2: Upload images if provided
      String? logoUrl;
      String? bannerUrl;

      if (_logoFile != null) {
        appLogger.i('Uploading business logo...');
        try {
          if (kIsWeb) {
            logoUrl = await merchantRepo.uploadBusinessLogoBytes(
              merchant.id,
              await _logoFile!.readAsBytes(),
              _logoFile!.name,
            );
          } else {
            logoUrl = await merchantRepo.uploadBusinessLogo(
              merchant.id,
              File(_logoFile!.path),
            );
          }
          appLogger.i('Logo uploaded: $logoUrl');
        } catch (e) {
          appLogger.e('Logo upload failed', error: e);
          _showErrorSnack('Logo upload failed: $e');
          // Continue - logo is optional
        }
      }

      if (_bannerFile != null) {
        appLogger.i('Uploading business banner...');
        try {
          if (kIsWeb) {
            bannerUrl = await merchantRepo.uploadBusinessBannerBytes(
              merchant.id,
              await _bannerFile!.readAsBytes(),
              _bannerFile!.name,
            );
          } else {
            bannerUrl = await merchantRepo.uploadBusinessBanner(
              merchant.id,
              File(_bannerFile!.path),
            );
          }
          appLogger.i('Banner uploaded: $bannerUrl');
        } catch (e) {
          appLogger.e('Banner upload failed', error: e);
          _showErrorSnack('Banner upload failed: $e');
          // Continue - banner is optional
        }
      }

      // Step 3: Update merchant with media URLs if any uploads succeeded
      if (logoUrl != null || bannerUrl != null) {
        appLogger.i('Updating merchant media URLs...');
        await merchantRepo.updateMerchantMedia(
          merchantId: merchant.id,
          businessLogoUrl: logoUrl,
          businessBannerUrl: bannerUrl,
        );
        appLogger.i('Media URLs updated');
      }

      // Success!
      if (mounted) {
        _showSuccessSnack('Application submitted successfully!');
        appLogger.i('Merchant application completed successfully');

        // Invalidate merchant cache so profile shows "Application Pending"
        ref.invalidate(currentMerchantProvider);

        // Navigate back to home after a short delay
        await Future.delayed(const Duration(milliseconds: 500));
        if (mounted) {
          context.go('/home');
        }
      }
    } on FormatException catch (e) {
      appLogger.e('Format error during submission', error: e);
      setState(() => _errorMessage = 'Invalid data format: ${e.message}');
    } on Exception catch (e) {
      appLogger.e('Error submitting application', error: e);
      setState(() => _errorMessage = 'Submission failed: ${e.toString()}');
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesAsyncProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Apply to be a Merchant'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => NavigationHelper.goBack(context),
        ),
      ),
      body: categoriesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) {
          appLogger.e('Error loading categories', error: error);
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.error_outline, size: 64, color: Colors.grey[400]),
                const SizedBox(height: 16),
                Text(
                  'Error loading categories',
                  style: TextStyle(color: Colors.grey[600]),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () => ref.invalidate(categoriesAsyncProvider),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
              ],
            ),
          );
        },
        data: (categories) => SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Error message display
                if (_errorMessage != null)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red[50],
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.red[200]!),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.error_outline, color: Colors.red[700]),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            style: TextStyle(
                              color: Colors.red[700],
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (_errorMessage != null) const SizedBox(height: 16),

                // Header
                Text(
                  'Tell us about your business',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Fill out all required fields (*) to submit your application',
                  style: TextStyle(color: Colors.grey[600], fontSize: 13),
                ),
                const SizedBox(height: 24),

                // Logo Section
                Text(
                  'Business Logo',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: () => _pickImage(
                    onPick: (f) => setState(() => _logoFile = f),
                    isLogo: true,
                  ),
                  child: Container(
                    height: 120,
                    width: 120,
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.grey[300]!, width: 2),
                    ),
                    child: _logoFile != null
                        ? ClipOval(
                            child: kIsWeb
                                ? Image.network(
                                    _logoFile!.path,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) =>
                                        const Icon(Icons.error),
                                  )
                                : Image.file(
                                    File(_logoFile!.path),
                                    fit: BoxFit.cover,
                                  ),
                          )
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.storefront,
                                size: 50,
                                color: Colors.grey[400],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Tap to add',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey[500],
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 24),

                // Banner Section
                Text(
                  'Business Banner',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: () => _pickImage(
                    onPick: (f) => setState(() => _bannerFile = f),
                    isLogo: false,
                  ),
                  child: Container(
                    height: 150,
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey[300]!, width: 2),
                    ),
                    child: _bannerFile != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: kIsWeb
                                ? Image.network(
                                    _bannerFile!.path,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) =>
                                        const Icon(Icons.error),
                                  )
                                : Image.file(
                                    File(_bannerFile!.path),
                                    fit: BoxFit.cover,
                                  ),
                          )
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.image,
                                size: 50,
                                color: Colors.grey[400],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Tap to add banner',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey[500],
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 24),

                // Divider
                const Divider(height: 1),
                const SizedBox(height: 24),

                // Business Name (Required)
                TextFormField(
                  controller: _businessNameController,
                  decoration: InputDecoration(
                    labelText: 'Business Name *',
                    hintText: 'e.g., Tech Store Ltd',
                    border: const OutlineInputBorder(),
                    filled: true,
                    fillColor: isDark ? Colors.grey[900] : Colors.grey[50],
                  ),
                  textInputAction: TextInputAction.next,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Business name is required';
                    }
                    if (value.trim().length < 3) {
                      return 'Business name must be at least 3 characters';
                    }
                    if (value.trim().length > 100) {
                      return 'Business name must not exceed 100 characters';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Business Description
                TextFormField(
                  controller: _businessDescriptionController,
                  decoration: InputDecoration(
                    labelText: 'Business Description',
                    hintText: 'Tell customers about your business...',
                    border: const OutlineInputBorder(),
                    filled: true,
                    fillColor: isDark ? Colors.grey[900] : Colors.grey[50],
                  ),
                  maxLines: 4,
                  textInputAction: TextInputAction.next,
                  validator: (value) {
                    if (value != null && value.isNotEmpty) {
                      if (value.length > 500) {
                        return 'Description must not exceed 500 characters';
                      }
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Business Address
                TextFormField(
                  controller: _businessAddressController,
                  decoration: InputDecoration(
                    labelText: 'Business Address',
                    hintText: '123 Main Street, City, State',
                    border: const OutlineInputBorder(),
                    filled: true,
                    fillColor: isDark ? Colors.grey[900] : Colors.grey[50],
                    prefixIcon: const Icon(Icons.location_on_outlined),
                  ),
                  textInputAction: TextInputAction.next,
                  validator: (value) {
                    if (value != null && value.isNotEmpty) {
                      if (value.length > 200) {
                        return 'Address must not exceed 200 characters';
                      }
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Business Email
                TextFormField(
                  controller: _businessEmailController,
                  decoration: InputDecoration(
                    labelText: 'Business Email',
                    hintText: 'business@example.com',
                    border: const OutlineInputBorder(),
                    filled: true,
                    fillColor: isDark ? Colors.grey[900] : Colors.grey[50],
                    prefixIcon: const Icon(Icons.email_outlined),
                  ),
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  validator: (value) {
                    if (value != null && value.isNotEmpty) {
                      final emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
                      if (!emailRegex.hasMatch(value)) {
                        return 'Please enter a valid email address';
                      }
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Business Phone
                TextFormField(
                  controller: _businessPhoneController,
                  decoration: InputDecoration(
                    labelText: 'Business Phone',
                    hintText: '+234 701 234 5678',
                    border: const OutlineInputBorder(),
                    filled: true,
                    fillColor: isDark ? Colors.grey[900] : Colors.grey[50],
                    prefixIcon: const Icon(Icons.phone_outlined),
                  ),
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  validator: (value) {
                    if (value != null && value.isNotEmpty) {
                      final digits = value.replaceAll(RegExp(r'[^\d+]'), '');
                      if (digits.length < 7) {
                        return 'Please enter a valid phone number';
                      }
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Business Registration Number (CAC)
                TextFormField(
                  controller: _businessRegistrationController,
                  decoration: InputDecoration(
                    labelText: 'Business Registration Number (CAC) *',
                    hintText: 'e.g., RC1234567',
                    border: const OutlineInputBorder(),
                    filled: true,
                    fillColor: isDark ? Colors.grey[900] : Colors.grey[50],
                    prefixIcon: const Icon(Icons.badge_outlined),
                  ),
                  textInputAction: TextInputAction.next,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Business registration number is required';
                    }
                    if (value.trim().length < 3) {
                      return 'Please enter a valid registration number';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Tax ID (NIN/TIN)
                TextFormField(
                  controller: _taxIdController,
                  decoration: InputDecoration(
                    labelText: 'Tax ID (NIN/TIN) *',
                    hintText: 'e.g., 12345678901',
                    border: const OutlineInputBorder(),
                    filled: true,
                    fillColor: isDark ? Colors.grey[900] : Colors.grey[50],
                    prefixIcon: const Icon(Icons.receipt_long_outlined),
                  ),
                  textInputAction: TextInputAction.next,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Tax ID is required';
                    }
                    if (value.trim().length < 8) {
                      return 'Please enter a valid Tax ID';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Category Dropdown (Required)
                DropdownButtonFormField<String>(
                  decoration: InputDecoration(
                    labelText: 'Business Category *',
                    border: const OutlineInputBorder(),
                    filled: true,
                    fillColor: isDark ? Colors.grey[900] : Colors.grey[50],
                    prefixIcon: const Icon(Icons.category_outlined),
                  ),
                  initialValue: _selectedCategoryId,
                  items: categories
                      .map(
                        (cat) => DropdownMenuItem<String>(
                          value: cat.id,
                          child: Text(cat.name),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedCategoryId = value;
                      _errorMessage = null;
                    });
                  },
                  validator: (value) {
                    if (value == null) {
                      return 'Please select a category';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 32),

                // Submit Button
                ElevatedButton(
                  onPressed: _isSubmitting ? null : _submitApplication,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        )
                      : const Text(
                          'Submit Application',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
                const SizedBox(height: 8),

                // Cancel Button
                OutlinedButton(
                  onPressed: _isSubmitting
                      ? null
                      : () => NavigationHelper.goBack(context),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text('Cancel'),
                ),
                const SizedBox(height: 24),

                // Info box
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue[50],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.blue[200]!),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline, color: Colors.blue[700]),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Your application will be reviewed by our team. You\'ll receive an email notification once it\'s approved or rejected.',
                          style: TextStyle(
                            color: Colors.blue[700],
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
