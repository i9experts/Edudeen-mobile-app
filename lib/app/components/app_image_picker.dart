import 'dart:io';

import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_commerce.dart';
import 'package:book_store_app/core/design/luxe_overlays.dart';
import 'package:book_store_app/app/services/device_camera.dart';
import 'package:book_store_app/app/services/permission_rationale.dart';
import 'package:book_store_app/utils/toast_util.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

/// Production-level reusable image picker.
///
/// iOS  → image_picker triggers the native system dialog; no manual
///         permission code is needed or used.
/// Android → gallery uses the system Photo Picker (no storage/media
///           permission). Only the camera has a permission lifecycle:
///           check → rationale → request → settings redirect.
///
/// Usage anywhere in the app:
/// ```dart
/// AppImagePicker.show(
///   onPicked: (file) => c.logoFile.value = file,
///   canRemove: c.hasLogo.value,
///   onRemove:  () => c.clearLogo(),
/// );
/// ```
class AppImagePicker {
  AppImagePicker._();

  static final _picker = ImagePicker();

  // ── Public entry point ──────────────────────────────────────────────────────

  static void show({
    required ValueChanged<File> onPicked,
    bool canRemove = false,
    VoidCallback? onRemove,
    String title = 'Choose Photo',
    double maxSide = 1024,
  }) {
    LuxeSheet.show(
      maxHeightFactor: .6,
      title: title,
      child: _PickerSheet(
        title: title,
        canRemove: canRemove,
        showCamera: DeviceCamera.available,
        onCamera: () async {
          Get.back();
          final file = await _fromCamera(maxSide);
          if (file != null) onPicked(file);
        },
        onGallery: () async {
          Get.back();
          final file = await _fromGallery(maxSide);
          if (file != null) onPicked(file);
        },
        onRemove: (canRemove && onRemove != null)
            ? () {
                Get.back();
                onRemove();
              }
            : null,
      ),
    );
  }

  /// Opens the camera or the gallery directly (screens that draw their own
  /// choice UI). Same permission flow as [show]; null = nothing picked.
  static Future<File?> pick(ImageSource source, {double maxSide = 1024}) =>
      source == ImageSource.camera ? _fromCamera(maxSide) : _fromGallery(maxSide);

  // ── Pick methods ────────────────────────────────────────────────────────────

  static Future<File?> _fromGallery(double maxSide) async {
    // Android: system Photo Picker, no permission. iOS: PHPicker, same.
    return _pickImage(ImageSource.gallery, maxSide);
  }

  static Future<File?> _fromCamera(double maxSide) async {
    if (!DeviceCamera.available) {
      ToastUtil.showToast('No camera available on this device');
      return null;
    }
    // iOS: image_picker handles its own system permission prompt
    if (!Platform.isAndroid || await _checkAndroid(Permission.camera)) {
      return _pickImage(ImageSource.camera, maxSide);
    }
    return null;
  }

  /// [maxSide] caps the longest side. Most uploads stay at 1024; a store
  /// banner needs at least 1280 px wide (server rule), so its form passes more.
  static Future<File?> _pickImage(ImageSource source, double maxSide) async {
    try {
      final xfile = await _picker.pickImage(
        source: source,
        maxWidth: maxSide,
        maxHeight: maxSide,
        imageQuality: 85,
      );
      return xfile != null ? File(xfile.path) : null;
    } catch (e) {
      debugPrint('AppImagePicker error: $e');
      return null;
    }
  }

  // ── Android permission helpers ──────────────────────────────────────────────

  /// Full Android permission lifecycle.
  /// Returns true if permission is granted and we can proceed.
  static Future<bool> _checkAndroid(Permission permission) async {
    PermissionStatus status = await permission.status;

    if (status.isGranted || status.isLimited) return true;

    if (status.isPermanentlyDenied) {
      _showSettingsDialog(_permissionLabel(permission));
      return false;
    }

    // Explain why before Android's system dialog (R7: English + Urdu).
    const kind = PermissionKind.camera;
    if (!await PermissionRationale.ask(kind)) return false;

    status = await permission.request();

    if (status.isGranted || status.isLimited) return true;

    if (status.isPermanentlyDenied) {
      _showSettingsDialog(_permissionLabel(permission));
    }
    return false;
  }

  static String _permissionLabel(Permission p) =>
      p == Permission.camera ? 'Camera'.tr : 'Photos'.tr;

  // ── Dialogs ─────────────────────────────────────────────────────────────────

  /// Settings redirect dialog — shown when permission is permanently denied.
  static void _showSettingsDialog(String permissionName) {
    LuxeDialog.show(
      icon: Icons.settings_outlined,
      title: '$permissionName: ${'access is off'.tr}',
      message: 'Turn it on in your phone settings to upload photos.',
      confirmLabel: 'Open Settings',
    ).then((go) {
      if (go == true) openAppSettings();
    });
  }
}

// ── Bottom sheet ──────────────────────────────────────────────────────────────

class _PickerSheet extends StatelessWidget {
  final String title;
  final bool canRemove;
  final VoidCallback onCamera;
  final VoidCallback onGallery;
  final VoidCallback? onRemove;
  final bool showCamera;

  const _PickerSheet({
    required this.title,
    required this.canRemove,
    this.showCamera = true,
    required this.onCamera,
    required this.onGallery,
    this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showCamera) _Option(icon: Icons.camera_alt_rounded, label: 'Take Photo', onTap: onCamera),
        _Option(icon: Icons.photo_library_rounded, label: 'Choose from Gallery', onTap: onGallery),
        if (onRemove != null) _Option(icon: Icons.delete_outline_rounded, label: 'Remove Photo', onTap: onRemove!, danger: true),
      ],
    );
  }
}

class _Option extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool danger;

  const _Option({
    required this.icon,
    required this.label,
    required this.onTap,
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final color = danger ? const Color(0xFFDE4560) : Luxe.goldDeep;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: LuxeSurface(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: color.withValues(alpha: .14), borderRadius: BorderRadius.circular(13)),
                child: Icon(icon, size: 20, color: color),
              ),
              const SizedBox(width: 14),
              Expanded(child: Text(label.tr, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: danger ? color : cs.onSurface))),
            ],
          ),
        ),
      ),
    );
  }
}
