import 'dart:io';
import 'dart:typed_data';
import '../models/merchant.dart';
import '../services/merchant_service.dart';
import '../../products/models/product.dart';

class MerchantRepository {
  final MerchantService _merchantService;

  MerchantRepository(this._merchantService);

  Future<List<Merchant>> getFeaturedMerchants() async {
    return await _merchantService.fetchMerchants(featured: true);
  }

  Future<List<Merchant>> getApprovedMerchants() async {
    return await _merchantService.fetchMerchants();
  }

  Future<List<Merchant>> getMerchantsByCategory(String categoryId) async {
    return await _merchantService.fetchMerchants(categoryId: categoryId);
  }

  Future<Merchant> getMerchantById(String id) async {
    return await _merchantService.fetchMerchantById(id);
  }

  Future<Merchant> getCurrentMerchant() async {
    return await _merchantService.fetchCurrentMerchant();
  }

  Future<Merchant?> getMerchantByUserId(String userId) async {
    return await _merchantService.fetchMerchantByUserId(userId);
  }

  Stream<List<Merchant>> watchFeaturedMerchants() {
    return _merchantService.listenToFeaturedMerchants();
  }

  Stream<Merchant?> watchCurrentMerchant() {
    return _merchantService.listenToCurrentMerchant();
  }

  // Merchant Application & Update
  Future<Merchant> createOrUpdateMerchant({
    required String businessName,
    String? businessDescription,
    String? businessAddress,
    String? businessEmail,
    String? businessPhone,
    String? businessRegistration,
    String? taxId,
    String? categoryId,
    Map<String, dynamic>? operatingHours,
    List<dynamic>? deliveryLocations,
    bool? isVacationMode,
    String? vacationMessage,
    bool submitForReview = false,
  }) async {
    return await _merchantService.createOrUpdateMerchant(
      businessName: businessName,
      businessDescription: businessDescription,
      businessAddress: businessAddress,
      businessEmail: businessEmail,
      businessPhone: businessPhone,
      businessRegistration: businessRegistration,
      taxId: taxId,
      categoryId: categoryId,
      operatingHours: operatingHours,
      deliveryLocations: deliveryLocations,
      isVacationMode: isVacationMode,
      vacationMessage: vacationMessage,
      submitForReview: submitForReview,
    );
  }

  // Upload Media
  Future<String> uploadBusinessLogo(String merchantId, File file) async {
    return await _merchantService.uploadBusinessLogo(merchantId, file);
  }

  Future<String> uploadBusinessLogoBytes(
    String merchantId,
    Uint8List bytes,
    String fileName,
  ) async {
    return await _merchantService.uploadBusinessLogoBytes(
      merchantId,
      bytes,
      fileName,
    );
  }

  Future<String> uploadBusinessBanner(String merchantId, File file) async {
    return await _merchantService.uploadBusinessBanner(merchantId, file);
  }

  Future<String> uploadBusinessBannerBytes(
    String merchantId,
    Uint8List bytes,
    String fileName,
  ) async {
    return await _merchantService.uploadBusinessBannerBytes(
      merchantId,
      bytes,
      fileName,
    );
  }

  Future<Merchant> updateMerchantMedia({
    required String merchantId,
    String? businessLogoUrl,
    String? businessBannerUrl,
  }) async {
    return await _merchantService.updateMerchantMedia(
      merchantId: merchantId,
      businessLogoUrl: businessLogoUrl,
      businessBannerUrl: businessBannerUrl,
    );
  }

  // Product Methods
  Future<Product> createProduct({
    required String merchantId,
    String? categoryId,
    required String name,
    required String slug,
    String? description,
    required double price,
    int stockQuantity = 0,
    ProductType productType = ProductType.physical,
    List<String> images = const [],
    List<String> tags = const [],
  }) async {
    return await _merchantService.createProduct(
      merchantId: merchantId,
      categoryId: categoryId,
      name: name,
      slug: slug,
      description: description,
      price: price,
      stockQuantity: stockQuantity,
      productType: productType,
      images: images,
      tags: tags,
    );
  }

  Future<Product> updateProduct({
    required String productId,
    String? categoryId,
    String? name,
    String? slug,
    String? description,
    double? price,
    int? stockQuantity,
    ProductType? productType,
    List<String>? images,
    List<String>? tags,
    bool? isActive,
  }) async {
    return await _merchantService.updateProduct(
      productId: productId,
      categoryId: categoryId,
      name: name,
      slug: slug,
      description: description,
      price: price,
      stockQuantity: stockQuantity,
      productType: productType,
      images: images,
      tags: tags,
      isActive: isActive,
    );
  }

  Future<void> deleteProduct(String productId) async {
    return await _merchantService.deleteProduct(productId);
  }

  Future<String> uploadProductImage({
    required String merchantId,
    required File file,
  }) async {
    return await _merchantService.uploadProductImage(
      merchantId: merchantId,
      file: file,
    );
  }

  Future<String> uploadProductImageBytes({
    required String merchantId,
    required Uint8List bytes,
    required String fileName,
  }) async {
    return await _merchantService.uploadProductImageBytes(
      merchantId: merchantId,
      bytes: bytes,
      fileName: fileName,
    );
  }
}
