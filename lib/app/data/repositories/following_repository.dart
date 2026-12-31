import 'package:book_store_app/app/network/api_constaints.dart';
import 'package:book_store_app/app/network/base_client.dart';

class FollowedStore {
  const FollowedStore({required this.storeId, required this.name, this.slug, this.logo, this.tagline, this.productCount = 0, this.latestProduct, this.latestProductAt});
  final String storeId;
  final String name;
  final String? slug;
  final String? logo;
  final String? tagline;
  final int productCount;
  final String? latestProduct;
  final DateTime? latestProductAt;

  factory FollowedStore.fromJson(Map j) {
    final latest = j['latestProduct'] is Map ? j['latestProduct'] as Map : null;
    return FollowedStore(
      storeId: '${j['storeId'] ?? ''}',
      name: '${j['name'] ?? ''}',
      slug: j['slug']?.toString(),
      logo: j['logo']?.toString(),
      tagline: j['tagline']?.toString(),
      productCount: j['productCount'] is num ? (j['productCount'] as num).toInt() : 0,
      latestProduct: latest?['name']?.toString(),
      latestProductAt: latest?['createdAt'] == null ? null : DateTime.tryParse('${latest!['createdAt']}')?.toLocal(),
    );
  }
}

class FollowingPage {
  const FollowingPage({required this.items, required this.page, required this.totalPages});
  final List<FollowedStore> items;
  final int page;
  final int totalPages;
  bool get hasMore => page < totalPages;
}

/// GET /api/store/following: stores the buyer follows, newest follow first.
class FollowingRepository {
  FollowingRepository({BaseClient? client}) : _client = client ?? BaseClient();
  final BaseClient _client;

  Future<FollowingPage> page(int page, {int limit = 20}) async {
    final r = await _client.get(ApiConstants.followingStores, queryParameters: {'page': page, 'limit': limit}, requiresAuth: true);
    final d = Map<String, dynamic>.from((r.data as Map)['data'] as Map);
    final p = d['pagination'] is Map ? d['pagination'] as Map : const {};
    return FollowingPage(
      items: [for (final e in (d['items'] as List? ?? const [])) if (e is Map) FollowedStore.fromJson(e)],
      page: p['page'] is num ? (p['page'] as num).toInt() : page,
      totalPages: p['totalPages'] is num ? (p['totalPages'] as num).toInt() : 1,
    );
  }
}
