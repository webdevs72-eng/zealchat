import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/utils/navigation_helper.dart';
import '../models/carousel_ad.dart';
import '../providers/carousel_provider.dart';

class AdminCarouselScreen extends ConsumerWidget {
  const AdminCarouselScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final adsAsync = ref.watch(carouselAdsNotifierProvider);

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      appBar: AppBar(
        backgroundColor: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        title: const Text('Carousel Ads Management'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => NavigationHelper.goBack(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded),
            onPressed: () => _showAddAdDialog(context, ref, isDark),
            tooltip: 'Add new ad',
          ),
        ],
      ),
      body: adsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error, size: 48, color: Colors.red),
              const SizedBox(height: 16),
              Text('Error loading ads: $e'),
            ],
          ),
        ),
        data: (ads) {
          if (ads.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.image_not_supported, size: 48, color: Colors.grey),
                  const SizedBox(height: 16),
                  Text(
                    'No carousel ads yet',
                    style: TextStyle(
                      fontSize: 16,
                      color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: () => _showAddAdDialog(context, ref, isDark),
                    icon: const Icon(Icons.add),
                    label: const Text('Create First Ad'),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: ads.length,
            itemBuilder: (context, index) {
              final ad = ads[index];
              return _AdListItem(
                ad: ad,
                isDark: isDark,
                onEdit: () => _showEditAdDialog(context, ref, ad, isDark),
                onDelete: () => _confirmDelete(context, ref, ad),
                onToggle: () => ref.read(carouselAdsNotifierProvider.notifier).toggleAdStatus(ad.id, !ad.isActive),
              );
            },
          );
        },
      ),
    );
  }

  void _showAddAdDialog(BuildContext context, WidgetRef ref, bool isDark) {
    showDialog(
      context: context,
      builder: (_) => _AddAdDialog(isDark: isDark),
    );
  }

  void _showEditAdDialog(BuildContext context, WidgetRef ref, CarouselAd ad, bool isDark) {
    showDialog(
      context: context,
      builder: (_) => _EditAdDialog(ad: ad, isDark: isDark),
    );
  }

  void _confirmDelete(BuildContext context, WidgetRef ref, CarouselAd ad) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Ad'),
        content: Text('Delete "${ad.title}"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              ref.read(carouselAdsNotifierProvider.notifier).deleteAd(ad.id);
              Navigator.pop(context);
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

class _AdListItem extends StatelessWidget {
  final CarouselAd ad;
  final bool isDark;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onToggle;

  const _AdListItem({
    required this.ad,
    required this.isDark,
    required this.onEdit,
    required this.onDelete,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: isDark ? AppColors.cardDark : AppColors.cardLight,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            // Thumbnail
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: 80,
                height: 80,
                color: isDark ? Colors.grey[800] : Colors.grey[200],
                child: Image.network(
                  ad.imageUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Center(
                    child: Icon(Icons.image, color: Colors.grey[400]),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            // Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          ad.title,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: ad.isActive ? Colors.green.withValues(alpha: 0.2) : Colors.grey.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          ad.isActive ? 'Active' : 'Inactive',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: ad.isActive ? Colors.green : Colors.grey[600],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  if (ad.promoText != null && ad.promoText!.isNotEmpty)
                    Text(
                      ad.promoText!,
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.visibility, size: 14, color: Colors.blue),
                      const SizedBox(width: 4),
                      Text('${ad.impressionCount}', style: const TextStyle(fontSize: 11)),
                      const SizedBox(width: 12),
                      const Icon(Icons.touch_app, size: 14, color: Colors.orange),
                      const SizedBox(width: 4),
                      Text('${ad.clickCount}', style: const TextStyle(fontSize: 11)),
                    ],
                  ),
                ],
              ),
            ),
            // Actions
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'edit') {
                  onEdit();
                } else if (value == 'toggle') {
                  onToggle();
                } else if (value == 'delete') {
                  onDelete();
                }
              },
              itemBuilder: (BuildContext context) => [
                const PopupMenuItem(value: 'edit', child: Text('Edit')),
                PopupMenuItem(
                  value: 'toggle',
                  child: Text(ad.isActive ? 'Deactivate' : 'Activate'),
                ),
                const PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AddAdDialog extends ConsumerStatefulWidget {
  final bool isDark;

  const _AddAdDialog({required this.isDark});

  @override
  ConsumerState<_AddAdDialog> createState() => _AddAdDialogState();
}

class _AddAdDialogState extends ConsumerState<_AddAdDialog> {
  final _titleCtrl = TextEditingController();
  final _promoCtrl = TextEditingController();
  final _urlCtrl = TextEditingController();
  String _imageUrl = '';
  int _displayOrder = 0;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _promoCtrl.dispose();
    _urlCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: widget.isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
      title: const Text('Add New Carousel Ad'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _titleCtrl,
              decoration: InputDecoration(
                labelText: 'Title',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _urlCtrl,
              decoration: InputDecoration(
                labelText: 'Image URL',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onChanged: (val) => setState(() => _imageUrl = val),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _promoCtrl,
              decoration: InputDecoration(
                labelText: 'Promo Text (optional)',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Text('Display Order:', style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    onChanged: (val) => setState(() => _displayOrder = int.tryParse(val) ?? 0),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _imageUrl.isEmpty || _titleCtrl.text.isEmpty
              ? null
              : () async {
                  await ref.read(carouselAdsNotifierProvider.notifier).createAd(
                    CarouselAd(
                      id: '', // Will be set by Firestore
                      title: _titleCtrl.text,
                      imageUrl: _imageUrl,
                      promoText: _promoCtrl.text.isEmpty ? null : _promoCtrl.text,
                      displayOrder: _displayOrder,
                    ),
                  );
                  if (mounted) {
                    Navigator.pop(context);
                  }
                },
          child: const Text('Create'),
        ),
      ],
    );
  }
}

class _EditAdDialog extends ConsumerStatefulWidget {
  final CarouselAd ad;
  final bool isDark;

  const _EditAdDialog({required this.ad, required this.isDark});

  @override
  ConsumerState<_EditAdDialog> createState() => _EditAdDialogState();
}

class _EditAdDialogState extends ConsumerState<_EditAdDialog> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _promoCtrl;
  late final TextEditingController _urlCtrl;
  late int _displayOrder;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.ad.title);
    _promoCtrl = TextEditingController(text: widget.ad.promoText ?? '');
    _urlCtrl = TextEditingController(text: widget.ad.imageUrl);
    _displayOrder = widget.ad.displayOrder;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _promoCtrl.dispose();
    _urlCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: widget.isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
      title: const Text('Edit Carousel Ad'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _titleCtrl,
              decoration: InputDecoration(
                labelText: 'Title',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _urlCtrl,
              decoration: InputDecoration(
                labelText: 'Image URL',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _promoCtrl,
              decoration: InputDecoration(
                labelText: 'Promo Text (optional)',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Text('Display Order:', style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    keyboardType: TextInputType.number,
                    controller: TextEditingController(text: _displayOrder.toString()),
                    decoration: InputDecoration(
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    onChanged: (val) => setState(() => _displayOrder = int.tryParse(val) ?? 0),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () async {
            await ref.read(carouselAdsNotifierProvider.notifier).updateAd(
              widget.ad.copyWith(
                title: _titleCtrl.text,
                imageUrl: _urlCtrl.text,
                promoText: _promoCtrl.text.isEmpty ? null : _promoCtrl.text,
                displayOrder: _displayOrder,
              ),
            );
            if (mounted) {
              Navigator.pop(context);
            }
          },
          child: const Text('Update'),
        ),
      ],
    );
  }
}
