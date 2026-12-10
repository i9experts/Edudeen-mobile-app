import 'dart:io';

import 'package:book_store_app/app/components/app_image_picker.dart';
import 'package:book_store_app/app/services/device_camera.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_overlays.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

/// "Search by photo": take a picture or pick one. [onPhoto] gets a small
/// resized copy (the server only needs enough to read a cover).
class PhotoSearchSheet {
  PhotoSearchSheet._();

  static const double maxSide = 768;

  static void show({required ValueChanged<File> onPhoto}) {
    Future<void> pick(ImageSource source) async {
      Get.back();
      final file = await AppImagePicker.pick(source, maxSide: maxSide);
      if (file != null) onPhoto(file);
    }

    LuxeSheet.show(
      title: 'Search by photo',
      maxHeightFactor: .7,
      child: PhotoSearchChoices(
        showCamera: DeviceCamera.available,
        onCamera: () => pick(ImageSource.camera),
        onGallery: () => pick(ImageSource.gallery),
      ),
    );
  }
}

class PhotoSearchChoices extends StatelessWidget {
  const PhotoSearchChoices({super.key, required this.onCamera, required this.onGallery, this.showCamera = true});

  final VoidCallback onCamera;
  final VoidCallback onGallery;
  final bool showCamera;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Snap a book, worksheet or learning toy and we will show the closest matches first.'.tr,
          style: TextStyle(fontSize: 13, height: 1.45, color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            if (showCamera) ...[
              Expanded(
                child: _Tile(key: const Key('photoSearchCamera'), icon: Icons.photo_camera_rounded, label: 'Take Photo'.tr, primary: true, onTap: onCamera),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: _Tile(key: const Key('photoSearchGallery'), icon: Icons.photo_library_rounded, label: 'Choose from Gallery'.tr, primary: !showCamera, onTap: onGallery),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            const Icon(Icons.verified_user_outlined, size: 16, color: Luxe.goldDeep),
            const SizedBox(width: 8),
            Expanded(
              child: Text('Your photo is only used for this search. It is not saved.'.tr, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
            ),
          ],
        ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({super.key, required this.icon, required this.label, required this.onTap, this.primary = false});

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          height: 128,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            gradient: primary ? Luxe.inkGradient : null,
            color: primary ? null : cs.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: primary ? Colors.transparent : cs.outlineVariant),
            boxShadow: primary ? Luxe.shadowSoft(false) : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  gradient: primary ? Luxe.goldGradient : null,
                  color: primary ? null : Luxe.gold.withValues(alpha: .14),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(icon, size: 26, color: primary ? Luxe.onGold : Luxe.goldDeep),
              ),
              const SizedBox(height: 10),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: primary ? Colors.white : cs.onSurface),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
