import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/utils/logger.dart';
import '../models/product.dart';

class ProductService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  ProductService();

  Future<List<Product>> fetchProducts({
    bool onlyActive = true,
    bool featured = false,
    String? merchantId,
    String? categoryId,
    String? searchQuery,
    int limit = 50,
    int offset = 0,
  }) async {
    appLogger.i('Fetching products');
    try {
      Query query = _firestore.collection('products');
      
      if (onlyActive) {
        query = query.where('is_active', isEqualTo: true);
      }
      if (featured) {
        query = query.where('is_featured', isEqualTo: true);
      }
      if (merchantId != null) {
        query = query.where('merchant_id', isEqualTo: merchantId);
      }
      if (categoryId != null) {
        query = query.where('category_id', isEqualTo: categoryId);
      }
      // Note: For full-text search functionality in Firestore, you may need to implement a separate search
      // or use a search library. For now, basic filtering is shown.
      
      query = query
          .orderBy('created_at', descending: true)
          .limit(limit);

      final snapshot = await query.get();
      final products = snapshot.docs
          .map((doc) => Product.fromJson({...doc.data() as Map<String, dynamic>, 'id': doc.id}))
          .toList();
      appLogger.i('Fetched ${products.length} products');
      return products;
    } catch (e) {
      appLogger.e('Error fetching products', error: e);
      rethrow;
    }
  }

  /// Search products by name or description (fallback implementation)
  Future<List<Product>> searchProducts(String query) async {
    try {
      // Firestore doesn't support full-text search natively
      // This is a basic implementation that fetches active products
      // For production, consider using Algolia or implementing a proper search service
      final snapshot = await _firestore
          .collection('products')
          .where('is_active', isEqualTo: true)
          .orderBy('created_at', descending: true)
          .limit(100)
          .get();

      final queryLower = query.toLowerCase();
      return snapshot.docs
          .map((doc) => Product.fromJson({...doc.data(), 'id': doc.id}))
          .where((product) =>
              product.name.toLowerCase().contains(queryLower) ||
              (product.description?.toLowerCase().contains(queryLower) ?? false))
          .toList();
    } catch (e) {
      appLogger.e('Error searching products', error: e);
      return [];
    }
  }

  Future<Product> fetchProductById(String id) async {
    appLogger.i('Fetching product by id: $id');
    try {
      final doc = await _firestore.collection('products').doc(id).get();
      if (!doc.exists) {
        throw Exception('Product not found');
      }
      return Product.fromJson({...doc.data() as Map<String, dynamic>, 'id': doc.id});
    } catch (e) {
      appLogger.e('Error fetching product', error: e);
      rethrow;
    }
  }

  Future<List<Product>> fetchFeaturedProducts() async {
    return await fetchProducts(featured: true, limit: 20);
  }

  Stream<List<Product>> listenToMerchantProducts(String merchantId) {
    appLogger.i('Listening to merchant products for merchant: $merchantId');
    return _firestore
        .collection('products')
        .where('merchant_id', isEqualTo: merchantId)
        .where('is_active', isEqualTo: true)
        .orderBy('created_at', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Product.fromJson({...doc.data(), 'id': doc.id}))
            .toList());
  }
}
