import 'package:book_store_app/app/modules/photo_search/widgets/photo_search_sheet.dart';
import 'package:book_store_app/app/routes/app_pages.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Camera button inside the search bars: pick a photo, then open the results.
class PhotoSearchButton extends StatelessWidget {
  const PhotoSearchButton({super.key});

  static void open() {
    PhotoSearchSheet.show(onPhoto: (file) => Get.toNamed(Routes.photoSearch, arguments: {'photo': file}));
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Search by photo'.tr,
      child: GestureDetector(
        key: const Key('photoSearchButton'),
        onTap: () {
          FocusManager.instance.primaryFocus?.unfocus();
          open();
        },
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(gradient: Luxe.goldGradient, borderRadius: BorderRadius.circular(15)),
          child: const Icon(Icons.photo_camera_rounded, size: 21, color: Luxe.onGold),
        ),
      ),
    );
  }
}
