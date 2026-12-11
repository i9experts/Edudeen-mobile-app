import 'package:book_store_app/app/data/repositories/product_repository.dart';
import 'package:book_store_app/app/modules/category/models/product_model.dart';
import 'package:book_store_app/app/modules/home/widgets/home_section_header.dart';
import 'package:book_store_app/app/modules/storefront/widgets/product_horizontal_section.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Home "Recommended for you" rail (/api/products/recommended). Hidden while
/// loading, on failure and when the server returns nothing.
class RecommendedRail extends StatefulWidget {
  const RecommendedRail({super.key, this.repository});
  final ProductRepository? repository;

  @override
  State<RecommendedRail> createState() => _RecommendedRailState();
}

class _RecommendedRailState extends State<RecommendedRail> {
  List<ProductModel> _products = const [];
  String? _reason;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final result = await (widget.repository ?? ProductRepository()).getRecommended();
    if (mounted) {
      setState(() {
        _products = result.products;
        _reason = result.reason;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_products.isEmpty) return const SizedBox.shrink();
    final reason = _reason;
    return Column(
      key: const Key('recommendedRail'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const HomeSectionHeader(title: 'Recommended for you'),
        if (reason != null && reason.isNotEmpty)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 20, 8),
            child: Text(reason.tr, style: TextStyle(fontSize: 12.5, color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ),
        ProductHorizontalSection(title: '', products: _products),
      ],
    );
  }
}
