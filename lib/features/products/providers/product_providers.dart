
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/product.dart';
import '../repositories/product_repository.dart';
import '../services/product_service.dart';

final firestoreProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instance;
});

final productServiceProvider = Provider<ProductService>((ref) {
  return ProductService();
});

final productRepositoryProvider = Provider<ProductRepository>((ref) {
  final service = ref.watch(productServiceProvider);
  return ProductRepository(service);
});

final featuredProductsProvider = FutureProvider<List<Product>>((ref) async {
  final repository = ref.watch(productRepositoryProvider);
  return await repository.getFeaturedProducts();
});

final merchantProductsProvider = StreamProvider.family<List<Product>, String>((ref, merchantId) {
  final repository = ref.watch(productRepositoryProvider);
  return repository.watchMerchantProducts(merchantId);
});

final productByIdProvider = FutureProvider.family<Product, String>((ref, id) async {
  final repository = ref.watch(productRepositoryProvider);
  return await repository.getProductById(id);
});

final productsByCategoryProvider = FutureProvider.family<List<Product>, String>((ref, categoryId) async {
  final repository = ref.watch(productRepositoryProvider);
  return await repository.getProductsByCategory(categoryId);
});

final allActiveProductsProvider = FutureProvider<List<Product>>((ref) async {
  final repository = ref.watch(productRepositoryProvider);
  // Let's add getActiveProducts to product_repository first! Wait let's check product_repository and product_service!
  // Oh product_service.fetchProducts has onlyActive true by default! So let's add getActiveProducts to product_repository!
  return await repository.getActiveProducts();
});
