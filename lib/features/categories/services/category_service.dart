import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/utils/logger.dart';
import '../models/category.dart';

class CategoryService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CategoryService();

  Future<List<Category>> fetchCategories({bool onlyActive = true}) async {
    appLogger.i('Fetching categories');
    try {
      Query query = _firestore.collection('categories');
      if (onlyActive) {
        query = query.where('is_active', isEqualTo: true);
      }
      query = query.orderBy('sort_order');

      final snapshot = await query.get();
      final categories = snapshot.docs
          .map(
            (doc) => Category.fromJson({
              ...doc.data() as Map<String, dynamic>,
              'id': doc.id,
            }),
          )
          .toList();
      appLogger.i('Fetched ${categories.length} categories');
      return categories;
    } catch (e) {
      appLogger.e('Error fetching categories', error: e);
      rethrow;
    }
  }

  Future<Category> fetchCategoryById(String id) async {
    appLogger.i('Fetching category by id: $id');
    try {
      final doc = await _firestore.collection('categories').doc(id).get();
      if (!doc.exists) {
        throw Exception('Category not found');
      }
      return Category.fromJson({
        ...doc.data() as Map<String, dynamic>,
        'id': doc.id,
      });
    } catch (e) {
      appLogger.e('Error fetching category', error: e);
      rethrow;
    }
  }

  Stream<List<Category>> listenToCategories({bool onlyActive = true}) {
    appLogger.i('Listening to categories');
    Query query = _firestore.collection('categories');
    if (onlyActive) {
      query = query.where('is_active', isEqualTo: true);
    }
    query = query.orderBy('sort_order');

    return query.snapshots().map(
      (snapshot) => snapshot.docs
          .map(
            (doc) => Category.fromJson({
              ...doc.data() as Map<String, dynamic>,
              'id': doc.id,
            }),
          )
          .toList(),
    );
  }

  // Admin CRUD operations
  Future<Category> createCategory({
    required String name,
    required String slug,
    String? iconUrl,
    String? description,
    int sortOrder = 0,
    bool isActive = true,
  }) async {
    appLogger.i('Creating category: $name');
    try {
      final data = <String, dynamic>{
        'name': name,
        'slug': slug,
        'icon_url': iconUrl,
        'description': description,
        'sort_order': sortOrder,
        'is_active': isActive,
        'created_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
      };

      final docRef = await _firestore.collection('categories').add(data);
      final doc = await docRef.get();
      return Category.fromJson({...doc.data()!, 'id': doc.id});
    } catch (e) {
      appLogger.e('Error creating category', error: e);
      rethrow;
    }
  }

  Future<Category> updateCategory({
    required String id,
    String? name,
    String? slug,
    String? iconUrl,
    String? description,
    int? sortOrder,
    bool? isActive,
  }) async {
    appLogger.i('Updating category: $id');
    try {
      final data = <String, dynamic>{
        'updated_at': FieldValue.serverTimestamp(),
      };
      if (name != null) data['name'] = name;
      if (slug != null) data['slug'] = slug;
      if (iconUrl != null) data['icon_url'] = iconUrl;
      if (description != null) data['description'] = description;
      if (sortOrder != null) data['sort_order'] = sortOrder;
      if (isActive != null) data['is_active'] = isActive;

      await _firestore.collection('categories').doc(id).update(data);
      final doc = await _firestore.collection('categories').doc(id).get();
      return Category.fromJson({...doc.data()!, 'id': doc.id});
    } catch (e) {
      appLogger.e('Error updating category', error: e);
      rethrow;
    }
  }

  Future<void> deleteCategory(String id) async {
    appLogger.i('Deleting category: $id');
    try {
      await _firestore.collection('categories').doc(id).delete();
    } catch (e) {
      appLogger.e('Error deleting category', error: e);
      rethrow;
    }
  }

  Future<List<Category>> fetchAllCategoriesForAdmin() async {
    appLogger.i('Fetching all categories for admin');
    try {
      final snapshot = await _firestore
          .collection('categories')
          .orderBy('sort_order')
          .get();
      final categories = snapshot.docs
          .map(
            (doc) => Category.fromJson({
              ...doc.data() as Map<String, dynamic>,
              'id': doc.id,
            }),
          )
          .toList();
      appLogger.i('Fetched ${categories.length} categories for admin');
      return categories;
    } catch (e) {
      appLogger.e('Error fetching categories for admin', error: e);
      rethrow;
    }
  }
}
