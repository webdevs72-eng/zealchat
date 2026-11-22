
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
          .map((doc) => Category.fromJson({...doc.data() as Map<String, dynamic>, 'id': doc.id}))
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
      return Category.fromJson({...doc.data() as Map<String, dynamic>, 'id': doc.id});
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
    
    return query.snapshots().map((snapshot) => snapshot.docs
        .map((doc) => Category.fromJson({...doc.data() as Map<String, dynamic>, 'id': doc.id}))
        .toList());
  }
}
