import 'package:book_store_app/app/services/offline_library_service.dart';
import 'package:book_store_app/utils/toast_util.dart';
import 'package:book_store_app/core/design/luxe_overlays.dart';
import 'package:book_store_app/core/design/luxe.dart';
import 'package:book_store_app/core/design/luxe_commerce.dart';
import 'dart:typed_data';

import 'package:book_store_app/app/data/models/orders/digital_download_file_model.dart';
import 'package:book_store_app/app/data/repositories/order_repository.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';

/// One place for "download a purchased digital item" (Library + My Orders):
/// fetch short-lived signed links, let the buyer pick when there are several
/// files, then hand the bytes to the OS share sheet (save to Files, open in a
/// PDF reader, send to WhatsApp...). Files never sit in a public folder.
class DigitalDownloadService {
  DigitalDownloadService({OrderRepository? repository})
      : _repo = repository ?? OrderRepository();

  final OrderRepository _repo;

  /// Item ids currently preparing, so buttons can show progress.
  final RxSet<String> busy = <String>{}.obs;

  bool isBusy(String key) => busy.contains(key);

  Future<void> download({
    required String busyKey,
    required String orderId,
    required String productId,
  }) async {
    if (busy.contains(busyKey)) return;
    busy.add(busyKey);
    try {
      final files = await _repo.getDigitalDownloadLinks(
        orderId: orderId,
        productId: productId,
      );
      if (files.isEmpty) return;
      if (files.length == 1) {
        await _share(files.first);
      } else {
        final picked = await _pick(files);
        if (picked != null) await _share(picked);
      }
    } finally {
      busy.remove(busyKey);
    }
  }

  /// Downloads every file of the purchase and keeps it on this phone (for use without internet).
  /// Returns true when saved. Shows its own messages.
  Future<bool> saveOffline({
    required String busyKey,
    required String orderId,
    required String productId,
    required String productName,
    OfflineLibraryService? offline,
  }) async {
    final store = offline ?? OfflineLibraryService.instance;
    if (busy.contains(busyKey)) return false;
    busy.add(busyKey);
    final since = store.generation;
    bool tooLarge(int bytes) {
      if (bytes <= store.maxBytes) return false;
      ToastUtil.showToast('This is too large to keep offline. Use Download instead.'.tr);
      return true;
    }

    try {
      final links = await _repo.getDigitalDownloadLinks(orderId: orderId, productId: productId);
      if (links.isEmpty) return false;
      // The server's sizes avoid a useless download; they can be missing, so the real bytes are counted too.
      if (tooLarge(links.fold<int>(0, (a, f) => a + (f.size ?? 0)))) return false;
      var total = 0;
      final sources = <OfflineSource>[];
      for (final f in links) {
        final bytes = await _repo.fetchDigitalFileBytes(f);
        if (bytes == null) return false; // the repository already showed why
        total += bytes.length;
        if (tooLarge(total)) return false;
        sources.add(OfflineSource(fileName: f.fileName, mimeType: f.mimeType, bytes: bytes));
      }
      final saved = await store.save(key: busyKey, productId: productId, productName: productName, files: sources, since: since);
      if (saved.isEmpty) return false; // logged out meanwhile
      ToastUtil.showToast('Saved on this phone'.tr);
      return true;
    } catch (_) {
      ToastUtil.showToast('Could not save this offline.'.tr);
      return false;
    } finally {
      busy.remove(busyKey);
    }
  }

  Future<DigitalDownloadFile?> _pick(List<DigitalDownloadFile> files) {
    return LuxeSheet.show<DigitalDownloadFile>(
      title: 'Choose a file',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final f in files)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: LuxeSurface(
                child: LuxeListItem(
                  title: f.fileName,
                  subtitle: f.size == null ? null : _size(f.size!),
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(color: Luxe.gold.withValues(alpha: .16), borderRadius: BorderRadius.circular(13)),
                    child: Icon(f.mimeType.contains('pdf') ? Icons.picture_as_pdf_outlined : Icons.insert_drive_file_outlined, size: 20, color: Luxe.goldDeep),
                  ),
                  onTap: () => Get.back(result: f),
                ),
              ),
            ),
        ],
      ),
    );
  }

  static String _size(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Future<void> _share(DigitalDownloadFile file) async {
    final bytes = await _repo.fetchDigitalFileBytes(file);
    if (bytes == null) return;
    final xfile = XFile.fromData(
      Uint8List.fromList(bytes),
      name: file.fileName,
      mimeType: file.mimeType,
    );
    await SharePlus.instance.share(
      ShareParams(files: [xfile], subject: file.fileName),
    );
  }
}
