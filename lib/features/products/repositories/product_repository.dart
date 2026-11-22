
import '../models/product.dart';
import '../services/product_service.dart';

class ProductRepository {
  final ProductService _productService;

  ProductRepository(this._productService);

  Future<List<Product>> getFeaturedProducts() async {
    return await _productService.fetchFeaturedProducts();
  }

  Future<List<Product>> getMerchantProducts(String merchantId) async {
    return await _productService.fetchProducts(merchantId: merchantId);
  }

  Future<List<Product>> searchProducts(String query) async {
    return await _productService.fetchProducts(searchQuery: query);
  }

  Future<Product> getProductById(String id) async {
    return await _productService.fetchProductById(id);
  }

  Stream<List<Product>> watchMerchantProducts(String merchantId) {
    return _productService.listenToMerchantProducts(merchantId);
  }

  Future<List<Product>> getProductsByCategory(String categoryId) async {
    return await _productService.fetchProducts(categoryId: categoryId);
  }

  Future<List<Product>> getActiveProducts() async {
    return await _productService.fetchProducts();
  }
}
