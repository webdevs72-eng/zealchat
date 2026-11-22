import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../categories/models/category.dart';
import '../providers/admin_providers.dart';
import '../../../core/constants/app_theme.dart';

class AdminCategoryManagementScreen extends ConsumerStatefulWidget {
  const AdminCategoryManagementScreen({super.key});

  @override
  ConsumerState<AdminCategoryManagementScreen> createState() =>
      _AdminCategoryManagementScreenState();
}

class _AdminCategoryManagementScreenState
    extends ConsumerState<AdminCategoryManagementScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(adminAllCategoriesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Category Management'),
        backgroundColor: Colors.indigo[900],
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _showCategoryDialog(context, ref),
            tooltip: 'Add Category',
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search categories...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.grey[100],
              ),
              onChanged: (value) =>
                  setState(() => _searchQuery = value.toLowerCase()),
            ),
          ),
          // Categories List
          Expanded(
            child: categoriesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, st) => Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.error, size: 48, color: Colors.red[300]),
                    const SizedBox(height: 16),
                    Text('Error: $e'),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () =>
                          ref.invalidate(adminAllCategoriesProvider),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
              data: (categories) {
                final filteredCategories = _searchQuery.isEmpty
                    ? categories
                    : categories.where((cat) {
                        return cat.name.toLowerCase().contains(_searchQuery) ||
                            cat.slug.toLowerCase().contains(_searchQuery);
                      }).toList();

                if (filteredCategories.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.category_outlined,
                          size: 48,
                          color: Colors.grey[300],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _searchQuery.isEmpty
                              ? 'No categories yet'
                              : 'No matching categories',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                        if (_searchQuery.isEmpty) ...[
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: () => _showCategoryDialog(context, ref),
                            icon: const Icon(Icons.add),
                            label: const Text('Create First Category'),
                          ),
                        ],
                      ],
                    ),
                  );
                }

                return ReorderableListView.builder(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  itemCount: filteredCategories.length,
                  onReorder: (oldIndex, newIndex) => _reorderCategories(
                    ref,
                    categories,
                    filteredCategories,
                    oldIndex,
                    newIndex,
                  ),
                  itemBuilder: (context, index) {
                    final category = filteredCategories[index];
                    return _buildCategoryCard(category, index);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryCard(Category category, int index) {
    return Card(
      key: ValueKey(category.id),
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: category.isActive ? Colors.indigo[100] : Colors.grey[200],
            borderRadius: BorderRadius.circular(8),
          ),
          child: category.iconUrl != null
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    category.iconUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Icon(
                      Icons.category,
                      color: category.isActive ? Colors.indigo : Colors.grey,
                    ),
                  ),
                )
              : Icon(
                  Icons.category,
                  color: category.isActive ? Colors.indigo : Colors.grey,
                ),
        ),
        title: Text(
          category.name,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: category.isActive ? Colors.black : Colors.grey,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Slug: ${category.slug}'),
            if (category.description != null &&
                category.description!.isNotEmpty)
              Text(
                category.description!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
            const SizedBox(height: 4),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: category.isActive
                        ? Colors.green[100]
                        : Colors.orange[100],
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    category.isActive ? 'Active' : 'Inactive',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: category.isActive
                          ? Colors.green[900]
                          : Colors.orange[900],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Order: ${category.sortOrder}',
                  style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                ),
              ],
            ),
          ],
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (value) => _handleMenuAction(value, category),
          itemBuilder: (context) => [
            const PopupMenuItem(
              value: 'edit',
              child: Row(
                children: [
                  Icon(Icons.edit, size: 20),
                  SizedBox(width: 8),
                  Text('Edit'),
                ],
              ),
            ),
            PopupMenuItem(
              value: category.isActive ? 'deactivate' : 'activate',
              child: Row(
                children: [
                  Icon(
                    category.isActive ? Icons.visibility_off : Icons.visibility,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(category.isActive ? 'Deactivate' : 'Activate'),
                ],
              ),
            ),
            const PopupMenuItem(
              value: 'delete',
              child: Row(
                children: [
                  Icon(Icons.delete, size: 20, color: Colors.red),
                  SizedBox(width: 8),
                  Text('Delete', style: TextStyle(color: Colors.red)),
                ],
              ),
            ),
          ],
        ),
        onTap: () => _showCategoryDialog(context, ref, category: category),
      ),
    );
  }

  Future<void> _handleMenuAction(String action, Category category) async {
    switch (action) {
      case 'edit':
        if (mounted) _showCategoryDialog(context, ref, category: category);
        break;
      case 'activate':
        await _toggleCategoryStatus(ref, category.id, true);
        break;
      case 'deactivate':
        await _toggleCategoryStatus(ref, category.id, false);
        break;
      case 'delete':
        await _confirmDeleteCategory(context, ref, category);
        break;
    }
  }

  Future<void> _toggleCategoryStatus(
    WidgetRef ref,
    String id,
    bool isActive,
  ) async {
    try {
      await ref.read(
        updateCategoryProvider({'id': id, 'isActive': isActive}).future,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isActive ? 'Category activated' : 'Category deactivated',
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _confirmDeleteCategory(
    BuildContext context,
    WidgetRef ref,
    Category category,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Category'),
        content: Text(
          'Are you sure you want to delete "${category.name}"? '
          'This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await ref.read(deleteCategoryProvider(category.id).future);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Category deleted'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  Future<void> _reorderCategories(
    WidgetRef ref,
    List<Category> allCategories,
    List<Category> filteredCategories,
    int oldIndex,
    int newIndex,
  ) async {
    if (newIndex > oldIndex) newIndex--;

    final movedCategory = filteredCategories.removeAt(oldIndex);
    filteredCategories.insert(newIndex, movedCategory);

    // Create updated list with new sort orders
    final updates = <Map<String, dynamic>>[];
    for (int i = 0; i < filteredCategories.length; i++) {
      updates.add({'id': filteredCategories[i].id, 'sortOrder': i});
    }

    try {
      await ref.read(reorderCategoriesProvider(updates).future);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error reordering: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
      // Invalidate to reset UI
      ref.invalidate(adminAllCategoriesProvider);
    }
  }

  void _showCategoryDialog(
    BuildContext context,
    WidgetRef ref, {
    Category? category,
  }) {
    final isEditing = category != null;
    final nameController = TextEditingController(text: category?.name ?? '');
    final slugController = TextEditingController(text: category?.slug ?? '');
    final iconUrlController = TextEditingController(
      text: category?.iconUrl ?? '',
    );
    final descriptionController = TextEditingController(
      text: category?.description ?? '',
    );
    int sortOrder = category?.sortOrder ?? 0;
    bool isActive = category?.isActive ?? true;
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text(isEditing ? 'Edit Category' : 'Create Category'),
              content: SizedBox(
                width: 400,
                child: Form(
                  key: formKey,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextFormField(
                          controller: nameController,
                          decoration: const InputDecoration(
                            labelText: 'Name *',
                            hintText: 'e.g., Electronics',
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Name is required';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: slugController,
                          decoration: const InputDecoration(
                            labelText: 'Slug *',
                            hintText: 'e.g., electronics',
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Slug is required';
                            }
                            if (!RegExp(
                              r'^[a-z0-9-]+$',
                            ).hasMatch(value.trim())) {
                              return 'Slug must be lowercase alphanumeric with hyphens only';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: iconUrlController,
                          decoration: const InputDecoration(
                            labelText: 'Icon URL (optional)',
                            hintText: 'https://example.com/icon.png',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: descriptionController,
                          decoration: const InputDecoration(
                            labelText: 'Description (optional)',
                            hintText: 'Category description...',
                            border: OutlineInputBorder(),
                          ),
                          maxLines: 3,
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                initialValue: sortOrder.toString(),
                                decoration: const InputDecoration(
                                  labelText: 'Sort Order',
                                  border: OutlineInputBorder(),
                                ),
                                keyboardType: TextInputType.number,
                                onChanged: (value) {
                                  sortOrder = int.tryParse(value) ?? 0;
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: DropdownButtonFormField<bool>(
                                value: isActive,
                                decoration: const InputDecoration(
                                  labelText: 'Status',
                                  border: OutlineInputBorder(),
                                ),
                                items: const [
                                  DropdownMenuItem(
                                    value: true,
                                    child: Text('Active'),
                                  ),
                                  DropdownMenuItem(
                                    value: false,
                                    child: Text('Inactive'),
                                  ),
                                ],
                                onChanged: (value) {
                                  if (value != null)
                                    setState(() => isActive = value);
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;

                    try {
                      if (isEditing) {
                        await ref.read(
                          updateCategoryProvider({
                            'id': category.id,
                            'name': nameController.text.trim(),
                            'slug': slugController.text.trim(),
                            'iconUrl': iconUrlController.text.trim().isEmpty
                                ? null
                                : iconUrlController.text.trim(),
                            'description':
                                descriptionController.text.trim().isEmpty
                                ? null
                                : descriptionController.text.trim(),
                            'sortOrder': sortOrder,
                            'isActive': isActive,
                          }).future,
                        );
                      } else {
                        await ref.read(
                          createCategoryProvider({
                            'name': nameController.text.trim(),
                            'slug': slugController.text.trim(),
                            'iconUrl': iconUrlController.text.trim().isEmpty
                                ? null
                                : iconUrlController.text.trim(),
                            'description':
                                descriptionController.text.trim().isEmpty
                                ? null
                                : descriptionController.text.trim(),
                            'sortOrder': sortOrder,
                            'isActive': isActive,
                          }).future,
                        );
                      }

                      if (mounted) {
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              isEditing
                                  ? 'Category updated'
                                  : 'Category created',
                            ),
                            backgroundColor: Colors.green,
                          ),
                        );
                      }
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Error: $e'),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                  ),
                  child: Text(isEditing ? 'Update' : 'Create'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
