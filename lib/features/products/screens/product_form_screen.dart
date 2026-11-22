import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/utils/navigation_helper.dart';
import '../../merchants/providers/merchant_providers.dart';
import '../../categories/providers/category_providers.dart';
import '../models/product.dart';
import '../providers/product_providers.dart';

class ProductFormScreen extends ConsumerStatefulWidget {
  final String? productId;

  const ProductFormScreen({super.key, this.productId});

  @override
  ConsumerState<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends ConsumerState<ProductFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _slugController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  final _stockController = TextEditingController();
  final _tagsController = TextEditingController();
  String? _selectedCategoryId;
  ProductType _selectedType = ProductType.physical;
  final List<XFile> _newImages = [];
  final List<String> _existingImageUrls = [];
  bool _isActive = true;
  bool _isSubmitting = false;
  bool _isLoadingProduct = true;

  @override
  void initState() {
    super.initState();
    _loadProductData();
  }

  Future<void> _loadProductData() async {
    if (widget.productId != null) {
      try {
        final productRepo = ref.read(productRepositoryProvider);
        final product = await productRepo.getProductById(widget.productId!);
        setState(() {
          _nameController.text = product.name;
          _slugController.text = product.slug;
          _descriptionController.text = product.description ?? '';
          _priceController.text = product.price.toString();
          _stockController.text = product.stockQuantity.toString();
          _tagsController.text = product.tags.join(', ');
          _selectedCategoryId = product.categoryId;
          _selectedType = product.productType;
          _isActive = product.isActive;
          _existingImageUrls.clear();
          _existingImageUrls.addAll(product.images);
        });
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error loading product: $e')),
          );
        }
      } finally {
        setState(() {
          _isLoadingProduct = false;
        });
      }
    } else {
      setState(() {
        _isLoadingProduct = false;
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _slugController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    _tagsController.dispose();
    super.dispose();
  }

  void _autoGenerateSlug(String name) {
    final slug = name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-');
    _slugController.text = slug;
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFiles = await picker.pickMultiImage();
    setState(() {
      _newImages.addAll(pickedFiles);
    });
  }

  void _removeNewImage(int index) {
    setState(() => _newImages.removeAt(index));
  }

  void _removeExistingImage(int index) {
    setState(() => _existingImageUrls.removeAt(index));
  }

  Future<void> _saveProduct() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);
    try {
      final merchantRepo = ref.read(merchantRepositoryProvider);
      final merchant = ref.read(currentMerchantProvider).valueOrNull;
      if (merchant == null) throw Exception('Merchant not found');
      // Upload new images
      final List<String> imageUrls = [];
      imageUrls.addAll(_existingImageUrls);
      for (final xFile in _newImages) {
        final String url;
        if (kIsWeb) {
          url = await merchantRepo.uploadProductImageBytes(
            merchantId: merchant.id,
            bytes: await xFile.readAsBytes(),
            fileName: xFile.name,
          );
        } else {
          url = await merchantRepo.uploadProductImage(
            merchantId: merchant.id,
            file: File(xFile.path),
          );
        }
        imageUrls.add(url);
      }
      // Process tags
      final tags = _tagsController.text
          .split(',')
          .map((t) => t.trim())
          .where((t) => t.isNotEmpty)
          .toList();
      // Save product
      if (widget.productId != null) {
        // Update existing product
        await merchantRepo.updateProduct(
          productId: widget.productId!,
          categoryId: _selectedCategoryId,
          name: _nameController.text.trim(),
          slug: _slugController.text.trim(),
          description: _descriptionController.text.trim(),
          price: double.tryParse(_priceController.text) ?? 0,
          stockQuantity: int.tryParse(_stockController.text) ?? 0,
          productType: _selectedType,
          images: imageUrls,
          tags: tags,
          isActive: _isActive,
        );
      } else {
        // Create new product
        await merchantRepo.createProduct(
          merchantId: merchant.id,
          categoryId: _selectedCategoryId,
          name: _nameController.text.trim(),
          slug: _slugController.text.trim(),
          description: _descriptionController.text.trim(),
          price: double.tryParse(_priceController.text) ?? 0,
          stockQuantity: int.tryParse(_stockController.text) ?? 0,
          productType: _selectedType,
          images: imageUrls,
          tags: tags,
        );
      }
      if (mounted) {
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _deleteProduct() async {
    if (widget.productId == null) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Product'),
        content: const Text('Are you sure you want to delete this product?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      try {
        final merchantRepo = ref.read(merchantRepositoryProvider);
        await merchantRepo.deleteProduct(widget.productId!);
        if (mounted) {
          context.pop();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesAsyncProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.productId != null ? 'Edit Product' : 'Add Product'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => NavigationHelper.goBack(context),
        ),
        actions: [
          if (widget.productId != null)
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              onPressed: _deleteProduct,
            ),
        ],
      ),
      body: _isLoadingProduct
          ? const Center(child: CircularProgressIndicator())
          : categoriesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, s) => Center(child: Text('Error loading categories: $e')),
              data: (categories) => SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Product Images
                      const Text('Product Images',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          // Existing Images
                          ..._existingImageUrls.asMap().entries.map((entry) {
                            return Stack(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: CachedNetworkImage(
                                    imageUrl: entry.value,
                                    width: 100,
                                    height: 100,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                Positioned(
                                  top: 4,
                                  right: 4,
                                  child: GestureDetector(
                                    onTap: () => _removeExistingImage(entry.key),
                                    child: const Icon(Icons.close, color: Colors.red),
                                  ),
                                ),
                              ],
                            );
                          }),
                          // New Images
                          ..._newImages.asMap().entries.map((entry) {
                            return Stack(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: kIsWeb
                                      ? Image.network(
                                          entry.value.path,
                                          width: 100,
                                          height: 100,
                                          fit: BoxFit.cover,
                                        )
                                      : Image.file(
                                          File(entry.value.path),
                                          width: 100,
                                          height: 100,
                                          fit: BoxFit.cover,
                                        ),
                                ),
                                Positioned(
                                  top: 4,
                                  right: 4,
                                  child: GestureDetector(
                                    onTap: () => _removeNewImage(entry.key),
                                    child: const Icon(Icons.close, color: Colors.red),
                                  ),
                                ),
                              ],
                            );
                          }),
                          // Add Image Button
                          GestureDetector(
                            onTap: _pickImage,
                            child: Container(
                              width: 100,
                              height: 100,
                              decoration: BoxDecoration(
                                color: Colors.grey[200],
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(Icons.add_a_photo, size: 40, color: Colors.grey),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      // Product Name
                      TextFormField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                          labelText: 'Product Name *',
                          border: OutlineInputBorder(),
                        ),
                        onChanged: _autoGenerateSlug,
                        validator: (value) =>
                            value?.isEmpty ?? true ? 'Please enter product name' : null,
                      ),
                      const SizedBox(height: 16),
                      // Slug
                      TextFormField(
                        controller: _slugController,
                        decoration: const InputDecoration(
                          labelText: 'Slug *',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) =>
                            value?.isEmpty ?? true ? 'Please enter slug' : null,
                      ),
                      const SizedBox(height: 16),
                      // Description
                      TextFormField(
                        controller: _descriptionController,
                        decoration: const InputDecoration(
                          labelText: 'Description',
                          border: OutlineInputBorder(),
                        ),
                        maxLines: 5,
                      ),
                      const SizedBox(height: 16),
                      // Price & Stock Row
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _priceController,
                              decoration: const InputDecoration(
                                labelText: 'Price *',
                                prefixText: '₦',
                                border: OutlineInputBorder(),
                              ),
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              validator: (value) =>
                                  value?.isEmpty ?? true ? 'Please enter price' : null,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: TextFormField(
                              controller: _stockController,
                              decoration: const InputDecoration(
                                labelText: 'Stock Quantity',
                                border: OutlineInputBorder(),
                              ),
                              keyboardType: TextInputType.number,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Category Dropdown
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
                      const SizedBox(height: 16),
                      // Product Type
                      const Text('Product Type',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: RadioListTile<ProductType>(
                              title: const Text('Physical'),
                              value: ProductType.physical,
                              groupValue: _selectedType,
                              onChanged: (value) {
                                setState(() => _selectedType = value!);
                              },
                            ),
                          ),
                          Expanded(
                            child: RadioListTile<ProductType>(
                              title: const Text('Digital'),
                              value: ProductType.digital,
                              groupValue: _selectedType,
                              onChanged: (value) {
                                setState(() => _selectedType = value!);
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Tags
                      TextFormField(
                        controller: _tagsController,
                        decoration: const InputDecoration(
                          labelText: 'Tags (comma separated)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Active Toggle
                      SwitchListTile(
                        title: const Text('Active'),
                        value: _isActive,
                        onChanged: (value) => setState(() => _isActive = value),
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: _isSubmitting ? null : _saveProduct,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryColor,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: _isSubmitting
                            ? const CircularProgressIndicator()
                            : const Text('Save Product'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
