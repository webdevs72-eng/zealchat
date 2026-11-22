import '../models/category.dart';
import '../services/category_service.dart';

class CategoryRepository {
  final CategoryService _categoryService;

  CategoryRepository(this._categoryService);

  Future<List<Category>> getCategories() async {
    return await _categoryService.fetchCategories();
  }

  Future<Category> getCategoryById(String id) async {
    return await _categoryService.fetchCategoryById(id);
  }

  Stream<List<Category>> watchCategories() {
    return _categoryService.listenToCategories();
  }

  Stream<List<Category>> watchCategoriesForAdmin({bool onlyActive = false}) {
    return _categoryService.listenToCategories(onlyActive: onlyActive);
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
    return await _categoryService.createCategory(
      name: name,
      slug: slug,
      iconUrl: iconUrl,
      description: description,
      sortOrder: sortOrder,
      isActive: isActive,
    );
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
    return await _categoryService.updateCategory(
      id: id,
      name: name,
      slug: slug,
      iconUrl: iconUrl,
      description: description,
      sortOrder: sortOrder,
      isActive: isActive,
    );
  }

  Future<void> deleteCategory(String id) async {
    return await _categoryService.deleteCategory(id);
  }

  Future<List<Category>> getAllCategoriesForAdmin() async {
    return await _categoryService.fetchAllCategoriesForAdmin();
  }
}
