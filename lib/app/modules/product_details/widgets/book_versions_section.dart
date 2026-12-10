import 'package:book_store_app/app/components/common_image_view.dart';
import 'package:book_store_app/app/data/models/book_version.dart';
import 'package:book_store_app/app/data/repositories/product_repository.dart';
import 'package:book_store_app/app/data/services/currency_controller.dart';
import 'package:book_store_app/app/modules/product_details/widgets/product_section_title.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// "Other versions of this book" on the product page: the original, its
/// translations, sharh and summaries. Hidden when there is only one edition.
class BookVersionsSection extends StatefulWidget {
  const BookVersionsSection({super.key, required this.productId, required this.onOpen, this.repository});

  final String productId;
  final void Function(String productId) onOpen;
  final ProductRepository? repository;

  @override
  State<BookVersionsSection> createState() => _BookVersionsSectionState();
}

class _BookVersionsSectionState extends State<BookVersionsSection> {
  late final ProductRepository _repository = widget.repository ?? ProductRepository();
  late Future<List<BookVersion>> _versions = _repository.getVersions(widget.productId);

  @override
  void didUpdateWidget(BookVersionsSection old) {
    super.didUpdateWidget(old);
    if (old.productId != widget.productId) {
      _versions = _repository.getVersions(widget.productId);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<BookVersion>>(
      future: _versions,
      builder: (context, snapshot) {
        final versions = snapshot.data ?? const <BookVersion>[];
        if (versions.length < 2) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 18),
            const ProductSectionTitle('Other versions of this book'),
            const SizedBox(height: 10),
            for (final v in versions)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _VersionTile(version: v, onTap: v.isCurrent ? null : () => widget.onOpen(v.product.id)),
              ),
          ],
        );
      },
    );
  }
}

String _languageName(String? code) => switch (code) {
  'ur' => 'Urdu'.tr,
  'en' => 'English'.tr,
  'ar' => 'Arabic'.tr,
  'mixed' => 'Mixed language'.tr,
  _ => '',
};

String _editionLabel(BookVersion v) {
  final language = _languageName(v.language);
  switch (v.bookType) {
    case 'translation':
      return language.isEmpty ? 'Translation'.tr : '@language translation'.trParams({'language': language});
    case 'commentary':
      final by = v.commentator;
      return by == null ? 'Sharh'.tr : 'Sharh by @name'.trParams({'name': by});
    case 'summary':
      return 'Summary'.tr;
    default:
      return 'Original'.tr;
  }
}

class _VersionTile extends StatelessWidget {
  const _VersionTile({required this.version, required this.onTap});

  final BookVersion version;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final product = version.product;
    final person = switch (version.bookType) {
      'translation' => version.translator == null ? null : 'Translated by @name'.trParams({'name': version.translator!}),
      _ => version.author == null ? null : 'by @name'.trParams({'name': version.author!}),
    };
    if (!Get.isRegistered<CurrencyController>()) {
      Get.put(CurrencyController(), permanent: true);
    }
    final currency = Get.find<CurrencyController>();

    return Semantics(
      button: onTap != null,
      selected: version.isCurrent,
      child: Material(
        color: cs.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: version.isCurrent ? Luxe.gold : cs.outlineVariant.withValues(alpha: .7),
            width: version.isCurrent ? 1.6 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: CommonImageView(
                    url: product.images.isNotEmpty ? product.images.first : null,
                    width: 52,
                    height: 70,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(spacing: 6, runSpacing: 4, children: [
                        LuxeBadge(_editionLabel(version)),
                        if (version.isCurrent) LuxeBadge('Viewing now'.tr, tone: LuxeTone.blue),
                      ]),
                      const SizedBox(height: 6),
                      Text(
                        product.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 13.5, height: 1.3, fontWeight: FontWeight.w600, color: cs.onSurface),
                      ),
                      if (person != null)
                        Text(person, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                      const SizedBox(height: 4),
                      Obx(() => Text(
                            product.price == 0 && !product.hasPriceRange
                                ? 'Free'.tr
                                : currency.format(product.price, product.currency),
                            style: TextStyle(fontFamily: Luxe.serif, fontSize: 15, fontWeight: FontWeight.w600, color: cs.onSurface),
                          )),
                    ],
                  ),
                ),
                if (onTap != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 24),
                    child: Icon(Icons.chevron_right_rounded, color: cs.onSurfaceVariant),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
