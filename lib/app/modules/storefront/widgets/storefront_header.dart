import 'package:book_store_app/app/components/common_image_view.dart';
import 'package:book_store_app/app/data/models/storefront/storefront_model.dart';
import 'package:book_store_app/app/modules/storefront/controllers/seller_storefront_controller.dart';
import 'package:book_store_app/core/design/edudeen_logo.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_commerce.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Storefront hero: cover, overlapping logo tile, name + badges, a trust
/// strip (rating only with reviews, products, followers) and the follow /
/// message actions. Only data the API sends is shown.
class StorefrontHeader extends StatelessWidget {
  final StorefrontModel store;
  final SellerStorefrontController c;

  const StorefrontHeader({super.key, required this.store, required this.c});

  static const double _coverHeight = 190;
  static const double _logoSize = 92;

  bool get _isVerified => store.badges.any((b) => b.toLowerCase().contains('verified'));

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final top = MediaQuery.of(context).padding.top;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: _coverHeight + _logoSize / 2,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              _Cover(store: store),
              PositionedDirectional(
                top: top + 8,
                start: 16,
                child: _GlassButton(label: 'Back'.tr, icon: Icons.arrow_back_rounded, onTap: () => Get.back()),
              ),
              PositionedDirectional(
                top: top + 8,
                end: 16,
                child: _GlassButton(label: 'Share'.tr, icon: Icons.ios_share_rounded, onTap: c.shareStore),
              ),
              PositionedDirectional(
                top: top + 8,
                end: 68,
                child: _GlassButton(label: 'More options'.tr, icon: Icons.more_horiz_rounded, onTap: c.openMoreMenu),
              ),
              PositionedDirectional(
                bottom: 0,
                start: 20,
                child: Container(
                  width: _logoSize,
                  height: _logoSize,
                  decoration: BoxDecoration(
                    color: cs.surface,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: cs.surface, width: 4),
                    boxShadow: Luxe.shadowSoft(false),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: store.logo != null && store.logo!.isNotEmpty
                        ? CommonImageView(url: store.logo!, fit: BoxFit.cover, width: double.infinity, height: double.infinity)
                        : const Center(child: EdudeenLogo(size: 52)),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsetsDirectional.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LuxeRise(
                child: Text(
                  store.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontFamily: Luxe.serif, fontSize: 22, height: 1.15, fontWeight: FontWeight.w600, color: cs.onSurface),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  if (store.sellerType != null && store.sellerType!.isNotEmpty) LuxeBadge(_prettify(store.sellerType!), tone: LuxeTone.blue, icon: Icons.storefront_rounded),
                  if (_isVerified) LuxeBadge('Verified'.tr, tone: LuxeTone.ok, icon: Icons.verified_rounded),
                  for (final b in store.badges.where((b) => !b.toLowerCase().contains('verified'))) LuxeBadge(_prettify(b), tone: LuxeTone.gold),
                ],
              ),
              const SizedBox(height: 16),

              // Trust strip: real numbers only.
              LuxeRise(
                order: 1,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: cs.surface,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: cs.outlineVariant.withValues(alpha: .7)),
                  ),
                  child: IntrinsicHeight(
                    child: Row(
                      children: [
                        if (store.reviewCount >= 1) ...[
                          Expanded(child: _Stat(value: Text(store.averageRating.toStringAsFixed(1), style: _statStyle(cs)), label: '${store.reviewCount} ${'reviews'.tr}')),
                          VerticalDivider(color: cs.outlineVariant, width: 1),
                        ],
                        Expanded(
                          child: Obx(() => _Stat(value: LuxeCountUp(c.totalProducts.value, style: _statStyle(cs)), label: 'Products'.tr)),
                        ),
                        VerticalDivider(color: cs.outlineVariant, width: 1),
                        Expanded(child: _Stat(value: LuxeCountUp(store.followersCount, style: _statStyle(cs)), label: 'Followers'.tr)),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Actions
              LuxeRise(
                order: 2,
                child: Row(
                  children: [
                    Expanded(
                      child: Obx(() {
                        final following = c.isFollowing.value;
                        final loading = c.isFollowLoading.value;
                        return LuxeButton(
                          label: (following ? 'Following' : 'Follow Store').tr,
                          icon: following ? Icons.check_rounded : Icons.add_rounded,
                          style: following ? LuxeButtonStyle.ghost : LuxeButtonStyle.gold,
                          loading: loading,
                          height: 50,
                          onPressed: loading ? null : c.toggleFollow,
                        );
                      }),
                    ),
                    const SizedBox(width: 10),
                    Obx(() => SizedBox(
                          width: 50,
                          child: LuxeButton(
                            label: '',
                            icon: Icons.chat_bubble_outline_rounded,
                            style: LuxeButtonStyle.ghost,
                            height: 50,
                            loading: c.isStartingChat.value,
                            onPressed: c.isStartingChat.value ? null : c.messageStore,
                          ),
                        )),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  static TextStyle _statStyle(ColorScheme cs) => TextStyle(fontFamily: Luxe.serif, fontSize: 22, fontWeight: FontWeight.w600, color: cs.onSurface);

  String _prettify(String raw) => raw
      .split(RegExp(r'[_\s]+'))
      .where((w) => w.isNotEmpty)
      .map((w) => w[0].toUpperCase() + w.substring(1).toLowerCase())
      .join(' ');
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});
  final Widget value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        value,
        const SizedBox(height: 2),
        Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
      ],
    );
  }
}

class _Cover extends StatelessWidget {
  final StorefrontModel store;
  const _Cover({required this.store});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
      child: SizedBox(
        height: StorefrontHeader._coverHeight,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            store.coverImage != null && store.coverImage!.isNotEmpty
                ? CommonImageView(url: store.coverImage!, fit: BoxFit.cover)
                : const DecoratedBox(decoration: BoxDecoration(gradient: Luxe.heroGradient)),
            // Top scrim keeps the glass buttons legible on bright photos.
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.black.withValues(alpha: .35), Colors.transparent],
                  stops: const [0, .5],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GlassButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final String label;
  const _GlassButton({required this.icon, required this.onTap, required this.label});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: .35),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: Colors.white.withValues(alpha: .25)),
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 22, color: Colors.white),
        ),
      ),
    );
  }
}
