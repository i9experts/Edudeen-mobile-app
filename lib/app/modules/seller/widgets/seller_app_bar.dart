import 'package:book_store_app/app/components/common_image_view.dart';
import 'package:book_store_app/app/modules/home/widgets/icon_badge.dart';
import 'package:book_store_app/app/modules/profile/controllers/profile_controller.dart';
import 'package:book_store_app/app/modules/seller/controllers/seller_bottom_nav_controller.dart';
import 'package:book_store_app/app/modules/notifications/controllers/notifications_badge_controller.dart';
import 'package:book_store_app/app/modules/seller_messages/controllers/seller_messaging_badge_controller.dart';
import 'package:book_store_app/app/routes/app_pages.dart';
import 'package:book_store_app/config/resources/app_icons.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

class SellerAppBar extends StatelessWidget {
  final String title;

  SellerAppBar({super.key, this.title = 'Dashboard'});
  final SellerBottomNavController controller = Get.put(
    SellerBottomNavController(),
  );
  final SellerMessagingBadgeController messagingBadge = Get.put(
    SellerMessagingBadgeController(),
  );
  final NotificationsBadgeController notificationsBadge = Get.put(
    NotificationsBadgeController(),
  );
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Status-bar icons must contrast with the surface-coloured bar.
      value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Container(
        decoration: BoxDecoration(
          color: cs.surface,
          border: Border(
            bottom: BorderSide(color: cs.outlineVariant.withValues(alpha: .6)),
          ),
        ),
        padding: EdgeInsets.only(
          top: MediaQuery.of(context).padding.top + 8,
          left: 20,
          right: 12,
          bottom: 10,
        ),
        child: Row(
          children: [
            Expanded(
              child: Obx(
                () => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (controller.storeName.value.isNotEmpty)
                      Text(
                        controller.storeName.value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Luxe.goldDeep,
                          letterSpacing: .3,
                        ),
                      ),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: Luxe.serif,
                        fontSize: 24,
                        fontWeight: FontWeight.w600,
                        color: cs.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            _BarButton(
              label: 'Messages',
              onTap: () => Get.toNamed(Routes.sellerMessages),
              child: Obx(
                () => IconBadge(
                  size: 36,
                  icon: AppIcons.messageIcon,
                  count: messagingBadge.unreadCount.value,
                ),
              ),
            ),
            _BarButton(
              label: 'Notifications',
              onTap: () => Get.toNamed(Routes.notifications),
              child: Obx(
                () => IconBadge(
                  size: 36,
                  icon: AppIcons.notificationIcon,
                  count: notificationsBadge.unreadCount.value,
                ),
              ),
            ),
            Obx(() {
              if (!Get.isRegistered<ProfileController>()) {
                Get.put(ProfileController(), permanent: true);
              }
              final user = Get.find<ProfileController>().user.value;
              final imageUrl = user?.profileImage ?? '';
              final name = user?.name ?? '';
              final initials = name.trim().isNotEmpty
                  ? name
                        .trim()
                        .split(' ')
                        .map((w) => w[0])
                        .take(2)
                        .join()
                        .toUpperCase()
                  : 'Me';
              return _BarButton(
                label: 'Profile',
                onTap: () => Get.toNamed(Routes.sellerEditProfile),
                child: Container(
                  width: 36,
                  height: 36,
                  padding: const EdgeInsets.all(2),
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: Luxe.goldGradient,
                  ),
                  child: imageUrl.isNotEmpty
                      ? ClipOval(
                          child: CommonImageView(
                            url: imageUrl,
                            width: 32,
                            height: 32,
                            fit: BoxFit.cover,
                          ),
                        )
                      : Container(
                          decoration: const BoxDecoration(
                            color: Luxe.ink,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            initials,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

/// 44x44 tap target around a 36 px face, which leaves 8 px between neighbours.
class _BarButton extends StatelessWidget {
  const _BarButton({
    required this.label,
    required this.onTap,
    required this.child,
  });
  final String label;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(width: 44, height: 44, child: Center(child: child)),
    ),
  );
}
