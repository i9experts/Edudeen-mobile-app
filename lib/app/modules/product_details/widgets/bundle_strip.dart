import 'package:book_store_app/app/data/repositories/collections_repository.dart';
import 'package:book_store_app/app/routes/app_pages.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_commerce.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:book_store_app/utils/money.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// "Buy together and save": live bundles that include this product (up to 3). Prices are the server's.
/// Shows nothing when there are none or the call fails.
class BundleStrip extends StatefulWidget {
  const BundleStrip({super.key, required this.productId, this.repository});
  final String productId;
  final CollectionsRepository? repository;

  @override
  State<BundleStrip> createState() => _BundleStripState();
}

class _BundleStripState extends State<BundleStrip> {
  List<Map> _bundles = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await (widget.repository ?? CollectionsRepository()).bundlesForProduct(widget.productId);
    if (mounted) setState(() => _bundles = list.where((b) => '${b['slug'] ?? ''}'.isNotEmpty).toList());
  }

  @override
  Widget build(BuildContext context) {
    if (_bundles.isEmpty) return const SizedBox.shrink();
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Buy together and save'.tr, style: TextStyle(fontFamily: Luxe.serif, fontSize: 16, fontWeight: FontWeight.w600, color: cs.onSurface)),
        const SizedBox(height: 8),
        for (final b in _bundles)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: LuxeSurface(
              key: Key('bundle_${b['slug']}'),
              child: ListTile(
                onTap: () => Get.toNamed(Routes.shelf, arguments: {'kind': 'bundle', 'slug': '${b['slug']}'}),
                leading: const Icon(Icons.inventory_2_outlined, color: Luxe.goldDeep),
                title: Text('${b['name'] ?? ''}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text('${(b['products'] as List? ?? const []).length} ${'items'.tr} · ${Money.format(b['bundlePrice'] as num?, b['currency'] as String?)} · ${'You save'.tr} ${Money.format(b['savings'] as num?, b['currency'] as String?)}'),
                trailing: LuxeBadge('-${b['discountPercent'] ?? 0}%', tone: LuxeTone.ok),
              ),
            ),
          ),
      ]),
    );
  }
}
