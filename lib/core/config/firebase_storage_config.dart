/// Firebase Storage Configuration
/// 
/// Defines storage paths for different types of files in Firebase Storage.
/// This replaces the R2Config paths with Firebase Storage structure.

class FirebaseStorageConfig {
  // Root storage paths
  static const String avatarsPath = 'avatars';
  static const String merchantLogosPath = 'merchants/logos';
  static const String merchantBannersPath = 'merchants/banners';
  static const String productsPath = 'products';
  static const String statusPath = 'status';
  static const String chatPath = 'chat';
  static const String documentsPath = 'documents';

  /// Get path for user avatar
  static String getAvatarPath(String userId, String extension) {
    return '$avatarsPath/$userId.$extension';
  }

  /// Get path for merchant logo
  static String getMerchantLogoPath(String merchantId, String extension) {
    return '$merchantLogosPath/$merchantId.$extension';
  }

  /// Get path for merchant banner
  static String getMerchantBannerPath(String merchantId, String extension) {
    return '$merchantBannersPath/$merchantId.$extension';
  }

  /// Get path for product image
  static String getProductPath(String merchantId, String filename) {
    return '$productsPath/$merchantId/$filename';
  }

  /// Get path for status media
  static String getStatusPath(String userId, String filename) {
    return '$statusPath/$userId/$filename';
  }

  /// Get path for chat media
  static String getChatPath(String userId, String filename) {
    return '$chatPath/$userId/$filename';
  }

  /// Get path for document/file
  static String getDocumentPath(String userId, String filename) {
    return '$documentsPath/$userId/$filename';
  }
}
