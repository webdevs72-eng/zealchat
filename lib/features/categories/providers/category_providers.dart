
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/category.dart';
import '../repositories/category_repository.dart';
import '../services/category_service.dart';

final firestoreProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instance;
});

final categoryServiceProvider = Provider<CategoryService>((ref) {
  return CategoryService();
});

final categoryRepositoryProvider = Provider<CategoryRepository>((ref) {
  final service = ref.watch(categoryServiceProvider);
  return CategoryRepository(service);
});

final categoriesProvider = StreamProvider<List<Category>>((ref) {
  final repository = ref.watch(categoryRepositoryProvider);
  return repository.watchCategories();
});

final categoriesAsyncProvider = FutureProvider<List<Category>>((ref) async {
  final repository = ref.watch(categoryRepositoryProvider);
  return await repository.getCategories();
});

final categoryByIdProvider = FutureProvider.family<Category, String>((ref, id) async {
  final repository = ref.watch(categoryRepositoryProvider);
  return await repository.getCategoryById(id);
});
