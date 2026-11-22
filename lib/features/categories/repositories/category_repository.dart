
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
}
