import 'package:book_store_app/app/components/buyer_states.dart';
import 'package:book_store_app/app/components/custom_app_bar_two.dart';
import 'package:book_store_app/app/data/repositories/following_repository.dart';
import 'package:book_store_app/app/routes/app_pages.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_commerce.dart';
import 'package:book_store_app/utils/app_format.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Stores the buyer follows (GET /api/store/following), with each store's newest listing.
class FollowingView extends StatefulWidget {
  const FollowingView({super.key, this.repository});
  final FollowingRepository? repository;

  @override
  State<FollowingView> createState() => _FollowingViewState();
}

class _FollowingViewState extends State<FollowingView> {
  late final FollowingRepository _repo = widget.repository ?? FollowingRepository();
  final _items = <FollowedStore>[];
  final _scroll = ScrollController();
  int _page = 0;
  bool _hasMore = true;
  bool _loading = true;
  bool _loadingMore = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.extentAfter < 300) _more();
    });
    _first();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _first() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final p = await _repo.page(1);
      if (!mounted) return;
      setState(() {
        _items
          ..clear()
          ..addAll(p.items);
        _page = p.page;
        _hasMore = p.hasMore;
        _loading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _failed = true;
        });
      }
    }
  }

  Future<void> _more() async {
    if (_loading || _loadingMore || !_hasMore) return;
    setState(() => _loadingMore = true);
    try {
      final p = await _repo.page(_page + 1);
      if (!mounted) return;
      setState(() {
        _items.addAll(p.items);
        _page = p.page;
        _hasMore = p.hasMore;
      });
    } catch (_) {
      // The next scroll tries again.
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: CustomAppBarTwo(title: 'Stores I follow'.tr),
      body: _loading
          ? const BuyerSkeleton(rows: 4, rowHeight: 90)
          : _failed
              ? BuyerError(message: 'Could not load your stores.'.tr, onRetry: _first)
              : _items.isEmpty
                  ? BuyerEmpty(icon: Icons.storefront_outlined, title: 'You are not following any store yet'.tr, body: 'Follow a store to hear when it adds something new.'.tr)
                  : RefreshIndicator(
                      onRefresh: _first,
                      child: ListView.separated(
                        key: const Key('followingList'),
                        controller: _scroll,
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        itemCount: _items.length + (_loadingMore ? 1 : 0),
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (_, i) {
                          if (i >= _items.length) return const Center(child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator(strokeWidth: 2)));
                          final s = _items[i];
                          return LuxeSurface(
                            child: ListTile(
                              key: Key('followed_${s.storeId}'),
                              onTap: s.slug == null ? null : () => Get.toNamed(Routes.sellerStorefront, arguments: {'slug': s.slug}),
                              leading: CircleAvatar(
                                backgroundColor: cs.surfaceContainerHighest,
                                backgroundImage: (s.logo ?? '').isEmpty ? null : CachedNetworkImageProvider(s.logo!),
                                child: (s.logo ?? '').isEmpty ? const Icon(Icons.storefront_outlined, color: Luxe.goldDeep) : null,
                              ),
                              title: Text(s.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                              subtitle: Text(
                                [
                                  '${s.productCount} ${'listings'.tr}',
                                  if (s.latestProduct != null) '${'Newest'.tr}: ${s.latestProduct}${s.latestProductAt == null ? '' : ' (${AppFormat.date('d MMM', s.latestProductAt!)})'}',
                                ].join(' · '),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: const Icon(Icons.chevron_right_rounded),
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}
