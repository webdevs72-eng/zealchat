import 'dart:io';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../../core/services/fcm_service.dart';
import '../../../../core/utils/logger.dart';
import '../../../../core/constants/firebase_constants.dart';
import '../../../../core/services/firebase_storage_service.dart';
import '../../../../core/config/firebase_storage_config.dart';
import '../models/merchant.dart';
import '../../products/models/product.dart';

class MerchantService {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final FCMService _fcmService = FCMService();

  MerchantService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  Future<List<Merchant>> fetchMerchants({
    bool onlyApproved = true,
    bool featured = false,
    String? categoryId,
    int limit = 50,
    int offset = 0,
  }) async {
    appLogger.i('Fetching merchants');
    Query query = _firestore.collection(FirebaseConstants.merchantsCollection);

    if (onlyApproved) {
      query = query.where(
        FirebaseConstants.fieldApprovalStatus,
        isEqualTo: FirebaseConstants.approvalStatusApproved,
      );
    }
    if (featured) {
      query = query.where('is_featured', isEqualTo: true);
    }

    query = query.orderBy(FirebaseConstants.fieldRating, descending: true);
    query = query.limit(limit);

    final snapshot = await query.get();
    appLogger.i('Fetched ${snapshot.docs.length} merchants');
    return snapshot.docs
        .map(
          (doc) => Merchant.fromJson({
            ...doc.data() as Map<String, dynamic>,
            'id': doc.id,
          }),
        )
        .toList();
  }

  Future<Merchant> fetchMerchantById(String id) async {
    appLogger.i('Fetching merchant by id: $id');
    final doc = await _firestore
        .collection(FirebaseConstants.merchantsCollection)
        .doc(id)
        .get();
    if (!doc.exists) throw Exception('Merchant not found');
    final data = doc.data();
    if (data == null)
      throw Exception('Merchant document exists but has no data');
    return Merchant.fromJson({...data, 'id': doc.id});
  }

  Future<Merchant> fetchCurrentMerchant() async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not authenticated');
    appLogger.i('Fetching current merchant for user: ${user.uid}');

    final doc = await _firestore
        .collection(FirebaseConstants.merchantsCollection)
        .doc(user.uid)
        .get();
    if (!doc.exists) throw Exception('Merchant not found');
    final data = doc.data();
    if (data == null)
      throw Exception('Merchant document exists but has no data');
    return Merchant.fromJson({...data, 'id': doc.id});
  }

  Future<Merchant?> fetchMerchantByUserId(String userId) async {
    appLogger.i('Fetching merchant for user: $userId');
    try {
      final doc = await _firestore
          .collection(FirebaseConstants.merchantsCollection)
          .doc(userId)
          .get();
      if (doc.exists) {
        final data = doc.data();
        if (data != null) {
          return Merchant.fromJson({...data, 'id': doc.id});
        }
      }
      return null;
    } catch (e) {
      appLogger.i('No merchant found for user: $userId');
      return null;
    }
  }

  Stream<List<Merchant>> listenToFeaturedMerchants() {
    appLogger.i('Listening to featured merchants');
    return _firestore
        .collection(FirebaseConstants.merchantsCollection)
        .where('is_featured', isEqualTo: true)
        .where(
          FirebaseConstants.fieldApprovalStatus,
          isEqualTo: FirebaseConstants.approvalStatusApproved,
        )
        .orderBy(FirebaseConstants.fieldRating, descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => Merchant.fromJson({...doc.data(), 'id': doc.id}))
              .toList(),
        );
  }

  Stream<Merchant?> listenToCurrentMerchant() {
    final user = _auth.currentUser;
    if (user == null) return Stream.value(null);
    appLogger.i('Listening to current merchant for user: ${user.uid}');

    return _firestore
        .collection(FirebaseConstants.merchantsCollection)
        .doc(user.uid)
        .snapshots()
        .map((doc) {
          if (doc.exists) {
            final data = doc.data();
            if (data != null) {
              return Merchant.fromJson({...data, 'id': doc.id});
            }
          }
          return null;
        });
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
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not authenticated');
    appLogger.i('Creating/Updating merchant for user: ${user.uid}');

    // Check if merchant already exists to determine if we need created_at
    final existingDoc = await _firestore
        .collection(FirebaseConstants.merchantsCollection)
        .doc(user.uid)
        .get();
    final isNewMerchant = !existingDoc.exists;

    final data = <String, dynamic>{
      'user_id': user.uid,
      'store_name': businessName,
      'store_description': businessDescription,
      'store_logo_url': null,
      'business_address': businessAddress,
      'business_email': businessEmail,
      'business_phone': businessPhone,
      'business_registration': businessRegistration,
      'tax_id': taxId,
      'category_id': categoryId,
      'operating_hours': operatingHours,
      'delivery_locations': deliveryLocations,
      'updated_at': FieldValue.serverTimestamp(),
    };

    // Set created_at only for new merchants
    if (isNewMerchant) {
      data['created_at'] = FieldValue.serverTimestamp();
      // Set default values for new merchants
      data['rating'] = 0.0;
      data['total_products'] = 0;
      data['total_orders'] = 0;
      data['response_rate'] = 0.0;
      data['is_featured'] = false;
      data['is_vacation_mode'] = false;
    }

    if (isVacationMode != null) data['is_vacation_mode'] = isVacationMode;
    if (vacationMessage != null) data['vacation_message'] = vacationMessage;

    // Only change approval status if explicitly submitting for review
    if (submitForReview) {
      data['approval_status'] = FirebaseConstants.approvalStatusPending;
      data['submitted_at'] = FieldValue.serverTimestamp();
    }

    // Set with merge to preserve existing data
    await _firestore
        .collection(FirebaseConstants.merchantsCollection)
        .doc(user.uid)
        .set(data, SetOptions(merge: true));

    final doc = await _firestore
        .collection(FirebaseConstants.merchantsCollection)
        .doc(user.uid)
        .get();
    appLogger.i('Merchant created/updated');
    final retrievedData = doc.data();
    if (retrievedData == null)
      throw Exception('Failed to retrieve merchant after creation/update');
    return Merchant.fromJson({...retrievedData, 'id': doc.id});
  }

  // Upload Media
  Future<String> uploadBusinessLogo(String merchantId, File file) async {
    appLogger.i(
      '📤 [MERCHANT] Uploading business logo for merchant: $merchantId',
    );
    final fileExt = file.path.split('.').last;
    final filePath = FirebaseStorageConfig.getMerchantLogoPath(
      merchantId,
      fileExt,
    );
    appLogger.d('📤 [MERCHANT] Logo storage path: $filePath');

    final url = await FirebaseStorageService.uploadFile(
      filePath: file.path,
      remoteFilePath: filePath,
    );

    await _firestore
        .collection(FirebaseConstants.merchantsCollection)
        .doc(merchantId)
        .update({'store_logo_url': url});

    appLogger.i('✅ [MERCHANT] Uploaded logo: $url');
    return url;
  }

  Future<String> uploadBusinessLogoBytes(
    String merchantId,
    Uint8List bytes,
    String fileName,
  ) async {
    appLogger.i(
      '📤 [MERCHANT] Uploading business logo (bytes) for merchant: $merchantId',
    );
    final fileExt = fileName.split('.').last;
    final filePath = FirebaseStorageConfig.getMerchantLogoPath(
      merchantId,
      fileExt,
    );
    appLogger.d(
      '📤 [MERCHANT] Logo storage path: $filePath, bytes: ${bytes.length}',
    );

    final url = await FirebaseStorageService.uploadBytes(
      bytes: bytes,
      remoteFilePath: filePath,
      contentType: 'image/${fileExt.toLowerCase()}',
    );

    await _firestore
        .collection(FirebaseConstants.merchantsCollection)
        .doc(merchantId)
        .update({'store_logo_url': url});

    appLogger.i('✅ [MERCHANT] Uploaded logo: $url');
    return url;
  }

  Future<String> uploadBusinessBanner(String merchantId, File file) async {
    appLogger.i(
      '📤 [MERCHANT] Uploading business banner for merchant: $merchantId',
    );
    final fileExt = file.path.split('.').last;
    final filePath = FirebaseStorageConfig.getMerchantBannerPath(
      merchantId,
      fileExt,
    );
    appLogger.d('📤 [MERCHANT] Banner storage path: $filePath');

    final url = await FirebaseStorageService.uploadFile(
      filePath: file.path,
      remoteFilePath: filePath,
    );

    await _firestore
        .collection(FirebaseConstants.merchantsCollection)
        .doc(merchantId)
        .update({'business_banner_url': url});

    appLogger.i('Uploaded banner: $url');
    return url;
  }

  Future<String> uploadBusinessBannerBytes(
    String merchantId,
    Uint8List bytes,
    String fileName,
  ) async {
    appLogger.i(
      '📤 [MERCHANT] Uploading business banner (bytes) for merchant: $merchantId',
    );
    final fileExt = fileName.split('.').last;
    final filePath = FirebaseStorageConfig.getMerchantBannerPath(
      merchantId,
      fileExt,
    );
    appLogger.d(
      '📤 [MERCHANT] Banner storage path: $filePath, bytes: ${bytes.length}',
    );

    final url = await FirebaseStorageService.uploadBytes(
      bytes: bytes,
      remoteFilePath: filePath,
      contentType: 'image/${fileExt.toLowerCase()}',
    );

    await _firestore
        .collection(FirebaseConstants.merchantsCollection)
        .doc(merchantId)
        .update({'business_banner_url': url});

    appLogger.i('✅ [MERCHANT] Uploaded banner: $url');
    return url;
  }

  // Update merchant with media
  Future<Merchant> updateMerchantMedia({
    required String merchantId,
    String? businessLogoUrl,
    String? businessBannerUrl,
  }) async {
    final data = <String, dynamic>{'updated_at': FieldValue.serverTimestamp()};
    if (businessLogoUrl != null) data['store_logo_url'] = businessLogoUrl;
    if (businessBannerUrl != null)
      data['business_banner_url'] = businessBannerUrl;

    await _firestore
        .collection(FirebaseConstants.merchantsCollection)
        .doc(merchantId)
        .update(data);

    final doc = await _firestore
        .collection(FirebaseConstants.merchantsCollection)
        .doc(merchantId)
        .get();
    final approvalData = doc.data();
    if (approvalData == null)
      throw Exception('Failed to retrieve merchant after approval');
    return Merchant.fromJson({...approvalData, 'id': doc.id});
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
    final data = <String, dynamic>{
      'merchant_id': merchantId,
      'category_id': categoryId,
      'name': name,
      'slug': slug,
      'description': description,
      'price': price,
      'stock_quantity': stockQuantity,
      'product_type': productType.toJson(),
      'is_active': true,
      'rating': 0.0,
      'total_reviews': 0,
      'images': images,
      'tags': tags,
      'created_at': FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
    };

    final doc = await _firestore
        .collection(FirebaseConstants.productsCollection)
        .add(data);

    appLogger.i('Created product');
    final snapshot = await doc.get();
    final product = Product.fromJson({...snapshot.data()!, 'id': doc.id});

    // Send FCM notification to merchant's followers
    await _sendNewProductNotification(merchantId, product);

    return product;
  }

  Future<void> _sendNewProductNotification(
    String merchantId,
    Product product,
  ) async {
    try {
      final topic = 'merchant_$merchantId';
      final merchantDoc = await _firestore
          .collection(FirebaseConstants.merchantsCollection)
          .doc(merchantId)
          .get();
      final merchantName =
          merchantDoc.data()?['store_name'] as String? ?? 'A store you follow';

      // Send via FCM topic
      await _fcmService.sendToTopic(
        topic: topic,
        title: '🛍️ New Product from $merchantName',
        body: '${product.name} - ₦${product.price.toStringAsFixed(2)}',
        data: {
          'type': 'new_product',
          'product_id': product.id,
          'merchant_id': merchantId,
          'click_action': 'OPEN_PRODUCT',
        },
      );

      appLogger.i('Sent new product notification to topic: $topic');
    } catch (e) {
      appLogger.e('Error sending new product notification', error: e);
    }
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
    final data = <String, dynamic>{'updated_at': FieldValue.serverTimestamp()};
    if (categoryId != null) data['category_id'] = categoryId;
    if (name != null) data['name'] = name;
    if (slug != null) data['slug'] = slug;
    if (description != null) data['description'] = description;
    if (price != null) data['price'] = price;
    if (stockQuantity != null) data['stock_quantity'] = stockQuantity;
    if (productType != null) data['product_type'] = productType.toJson();
    if (images != null) data['images'] = images;
    if (tags != null) data['tags'] = tags;
    if (isActive != null) data['is_active'] = isActive;

    await _firestore
        .collection(FirebaseConstants.productsCollection)
        .doc(productId)
        .update(data);

    final snapshot = await _firestore
        .collection(FirebaseConstants.productsCollection)
        .doc(productId)
        .get();

    return Product.fromJson({...snapshot.data()!, 'id': productId});
  }

  Future<void> deleteProduct(String productId) async {
    await _firestore
        .collection(FirebaseConstants.productsCollection)
        .doc(productId)
        .delete();
    appLogger.i('Deleted product: $productId');
  }

  Future<String> uploadProductImage({
    required String merchantId,
    required File file,
  }) async {
    final fileExt = file.path.split('.').last;
    final fileName = '${DateTime.now().millisecondsSinceEpoch}.$fileExt';
    final filePath = FirebaseStorageConfig.getProductPath(merchantId, fileName);

    final url = await FirebaseStorageService.uploadFile(
      filePath: file.path,
      remoteFilePath: filePath,
    );

    appLogger.i('Uploaded product image: $url');
    return url;
  }

  Future<String> uploadProductImageBytes({
    required String merchantId,
    required Uint8List bytes,
    required String fileName,
  }) async {
    final fileExt = fileName.split('.').last;
    final uniqueFileName = '${DateTime.now().millisecondsSinceEpoch}.$fileExt';
    final filePath = FirebaseStorageConfig.getProductPath(
      merchantId,
      uniqueFileName,
    );

    final url = await FirebaseStorageService.uploadBytes(
      bytes: bytes,
      remoteFilePath: filePath,
      contentType: 'image/${fileExt.toLowerCase()}',
    );

    appLogger.i('Uploaded product image (bytes): $url');
    return url;
  }
}
