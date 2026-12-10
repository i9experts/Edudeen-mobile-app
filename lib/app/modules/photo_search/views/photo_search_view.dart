import 'package:book_store_app/app/components/custom_app_bar_two.dart';
import 'package:book_store_app/app/components/skeleton.dart';
import 'package:book_store_app/app/data/repositories/image_search_repository.dart';
import 'package:book_store_app/app/modules/home/widgets/product_card.dart';
import 'package:book_store_app/app/modules/photo_search/controllers/photo_search_controller.dart';
import 'package:book_store_app/app/modules/photo_search/widgets/photo_scan_card.dart';
import 'package:book_store_app/app/modules/photo_search/widgets/photo_search_sheet.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_commerce.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Products that look like the buyer's photo, best match first.
class PhotoSearchView extends GetView<PhotoSearchController> {
  const PhotoSearchView({super.key});

  static const _grid = SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 14, crossAxisSpacing: 14, childAspectRatio: 0.6);

  void _newPhoto() => PhotoSearchSheet.show(onPhoto: controller.search);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBarTwo(title: 'Search by photo'.tr),
      body: Obx(() {
        final photo = controller.photo.value;
        final loading = controller.loading.value;
        final error = controller.error.value;
        final result = controller.result.value;
        final products = result?.products ?? const [];

        if (photo == null) {
          return _Message(
            icon: Icons.photo_camera_outlined,
            title: 'Choose a photo to search'.tr,
            text: 'Take or pick a photo of a book or learning item and we will show the closest matches first.'.tr,
            actions: [LuxeButton(label: 'Choose a photo'.tr, icon: Icons.add_a_photo_rounded, onPressed: _newPhoto)],
          );
        }

        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 20, 0),
              sliver: SliverToBoxAdapter(
                child: AnimatedSize(
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: PhotoScanCard(photo: photo, scanning: loading, height: loading ? 320 : 200),
                ),
              ),
            ),
            if (loading) ...[
              SliverToBoxAdapter(child: _ScanningText()),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                sliver: SliverGrid(
                  gridDelegate: _grid,
                  delegate: SliverChildBuilderDelegate(
                    (_, __) => const Skeleton(height: 240, width: double.infinity, cornerRadius: 22),
                    childCount: 4,
                  ),
                ),
              ),
            ] else if (error != null)
              SliverToBoxAdapter(
                child: _Message(
                  icon: Icons.image_search_rounded,
                  title: 'Search by photo failed'.tr,
                  text: error.tr,
                  actions: [
                    if (controller.canRetry.value) LuxeButton(label: 'Try again'.tr, onPressed: controller.retry),
                    LuxeButton(label: 'Choose another photo'.tr, style: LuxeButtonStyle.ghost, onPressed: _newPhoto),
                  ],
                ),
              )
            else if (result != null) ...[
              if (!result.reading.isEmpty) SliverToBoxAdapter(child: PhotoReadingCard(reading: result.reading)),
              if (products.isEmpty)
                SliverToBoxAdapter(
                  child: _Message(
                    icon: Icons.search_off_rounded,
                    title: (result.available ? 'No similar products found' : 'Search by photo is not available right now').tr,
                    text: (result.message ?? 'Try a clearer photo, or search by name.').tr,
                    actions: [LuxeButton(label: 'Choose another photo'.tr, onPressed: _newPhoto)],
                  ),
                )
              else ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(20, 18, 20, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Closest matches'.tr, style: const TextStyle(fontFamily: Luxe.serif, fontSize: 20, fontWeight: FontWeight.w600)),
                              Text(
                                '${products.length} ${'matches, closest first'.tr}',
                                style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        LuxeChip(label: 'New photo'.tr, icon: Icons.refresh_rounded, selected: false, onTap: _newPhoto),
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(20, 0, 20, 24 + MediaQuery.of(context).padding.bottom),
                  sliver: SliverGrid(
                    gridDelegate: _grid,
                    delegate: SliverChildBuilderDelegate(
                      (_, i) => LuxeRise(order: i > 5 ? 5 : i, child: ProductCard(key: ValueKey(products[i].id), product: products[i], index: i)),
                      childCount: products.length,
                    ),
                  ),
                ),
              ],
            ],
          ],
        );
      }),
    );
  }
}

/// "What we saw": the server's reading of the photo.
class PhotoReadingCard extends StatelessWidget {
  const PhotoReadingCard({super.key, required this.reading});

  final PhotoReading reading;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 14, 20, 0),
      child: LuxeSurface(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.auto_awesome_rounded, size: 16, color: Luxe.goldDeep),
                const SizedBox(width: 6),
                Text('WHAT WE SAW'.tr, style: const TextStyle(fontSize: 12, letterSpacing: 1.4, fontWeight: FontWeight.w600, color: Luxe.goldDeep)),
              ],
            ),
            if (reading.title.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(reading.title, style: TextStyle(fontFamily: Luxe.serif, fontSize: 16, fontWeight: FontWeight.w600, color: cs.onSurface)),
            ],
            if (reading.subject.isNotEmpty || reading.classLevel.isNotEmpty || reading.keywords.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  if (reading.subject.isNotEmpty) LuxeBadge(reading.subject, tone: LuxeTone.blue),
                  if (reading.classLevel.isNotEmpty) LuxeBadge(reading.classLevel, tone: LuxeTone.gold),
                  for (final word in reading.keywords.take(6)) LuxeBadge(word, tone: LuxeTone.muted),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ScanningText extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      child: Column(
        children: [
          Text('Looking for similar items…'.tr, style: const TextStyle(fontFamily: Luxe.serif, fontSize: 18, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text('This takes a few seconds.'.tr, style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant)),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.title, required this.text, this.actions = const []});

  final IconData icon;
  final String title;
  final String text;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 32, 28, 32),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(color: Luxe.gold.withValues(alpha: .14), borderRadius: BorderRadius.circular(24)),
            child: Icon(icon, size: 34, color: Luxe.goldDeep),
          ),
          const SizedBox(height: 16),
          Text(title, textAlign: TextAlign.center, style: const TextStyle(fontFamily: Luxe.serif, fontSize: 18, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Text(text, textAlign: TextAlign.center, style: TextStyle(fontSize: 13, height: 1.45, color: cs.onSurfaceVariant)),
          for (final a in actions) ...[const SizedBox(height: 12), a],
        ],
      ),
    );
  }
}
