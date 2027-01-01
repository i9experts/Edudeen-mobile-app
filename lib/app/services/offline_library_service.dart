import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// One file a buyer saved on this phone so it opens without internet.
class OfflineFile {
  const OfflineFile({required this.key, required this.productId, required this.productName, required this.fileName, required this.mimeType, required this.size, required this.savedAt, required this.relPath});

  /// Library item key (`orderId:itemId`): all files saved from one purchase share it.
  final String key;
  final String productId;
  final String productName;
  final String fileName;
  final String mimeType;
  final int size;
  final DateTime savedAt;

  /// Path inside the offline folder.
  final String relPath;

  Map<String, dynamic> toJson() => {'key': key, 'productId': productId, 'productName': productName, 'fileName': fileName, 'mimeType': mimeType, 'size': size, 'savedAt': savedAt.toIso8601String(), 'relPath': relPath};

  static OfflineFile? fromJson(dynamic j) {
    if (j is! Map || '${j['key']}'.isEmpty || '${j['relPath']}'.isEmpty) return null;
    return OfflineFile(
      key: '${j['key']}',
      productId: '${j['productId'] ?? ''}',
      productName: '${j['productName'] ?? ''}',
      fileName: '${j['fileName'] ?? 'file'}',
      mimeType: '${j['mimeType'] ?? 'application/octet-stream'}',
      size: int.tryParse('${j['size']}') ?? 0,
      savedAt: DateTime.tryParse('${j['savedAt']}') ?? DateTime.fromMillisecondsSinceEpoch(0),
      relPath: '${j['relPath']}',
    );
  }
}

/// A downloaded file ready to be stored.
class OfflineSource {
  const OfflineSource({required this.fileName, required this.mimeType, required this.bytes});
  final String fileName;
  final String mimeType;
  final List<int> bytes;
}

/// Purchased files kept in the app's private folder. They leave with the account: [clearAll] runs on logout,
/// so the next person on a shared phone cannot open them. They are also kept out of cloud backups (they can be
/// downloaded again): iOS through [_excludeFromBackup], Android through `res/xml/*_rules.xml`.
///
/// Layout: `<support>/offline/<purchase>/<index>/<file name>`, so a viewer shows the real file name.
class OfflineLibraryService {
  OfflineLibraryService({
    Future<Directory> Function()? root,
    Future<Directory?> Function()? legacyRoot,
    Future<void> Function(String path)? excludeFromBackup,
    this.maxBytes = maxPurchaseBytes,
  })  : _root = root ?? _defaultRoot,
        // A custom root (tests) must not reach for the real Documents folder.
        _legacyRoot = legacyRoot ?? (root == null ? _defaultLegacyRoot : _noLegacyRoot),
        _exclude = excludeFromBackup ?? _excludeFromBackup;

  /// The one used by the app (logout clears it).
  static final OfflineLibraryService instance = OfflineLibraryService();

  /// Largest single purchase we keep offline (the rest can still be downloaded normally).
  static const maxPurchaseBytes = 150 * 1024 * 1024;

  final int maxBytes;
  final Future<Directory> Function() _root;
  final Future<Directory?> Function() _legacyRoot;
  final Future<void> Function(String path) _exclude;

  /// What is saved right now (newest first). Kept up to date for the UI.
  final RxList<OfflineFile> items = <OfflineFile>[].obs;
  final RxSet<String> busy = <String>{}.obs;

  /// Goes up on every [clearAll]. A download started before a logout must not be saved after it.
  int get generation => _generation;
  int _generation = 0;

  /// Reads and writes of the folder run one after another, so two saves cannot lose each other's manifest entry.
  Future<void> _queue = Future<void>.value();

  Future<T> _locked<T>(Future<T> Function() body) {
    final result = _queue.then((_) => body());
    _queue = result.then<void>((_) {}, onError: (_) {});
    return result;
  }

  static Future<Directory> _defaultRoot() async => Directory('${(await getApplicationSupportDirectory()).path}/offline');

  /// Where an earlier build kept the files (Documents is backed up to iCloud).
  static Future<Directory?> _defaultLegacyRoot() async => Directory('${(await getApplicationDocumentsDirectory()).path}/offline');

  static Future<Directory?> _noLegacyRoot() async => null;

  static Future<void> _excludeFromBackup(String path) async {
    if (!Platform.isIOS) return;
    try {
      await const MethodChannel('edudeen/backup').invokeMethod('excludeFromBackup', path);
    } catch (e) {
      debugPrint('offline backup exclusion failed: $e');
    }
  }

  bool isSaved(String key) => items.any((f) => f.key == key);
  List<OfflineFile> filesOf(String key) => items.where((f) => f.key == key).toList();
  int get totalBytes => items.fold(0, (a, f) => a + f.size);

  /// "48 KB" below 0.1 MB, otherwise "1.2 MB".
  static String sizeLabel(int bytes) {
    if (bytes >= 1024 * 1024 / 10) return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    return '${bytes <= 0 ? 0 : (bytes / 1024).ceil()} KB';
  }

  /// File name that is safe on every phone and cannot climb out of the folder.
  static String safeName(String name) {
    var n = name.split(RegExp(r'[\\/]')).last.replaceAll(RegExp(r'[<>:"|?*\x00-\x1F]'), '_').trim();
    n = n.replaceAll(RegExp(r'^\.+'), '');
    if (n.isEmpty) n = 'file';
    // A file system name is limited to 255 bytes; non-Latin letters take several.
    while (utf8.encode(n).length > 200) {
      n = String.fromCharCodes(n.runes.skip(1));
    }
    return n;
  }

  static String _folderOf(String key) => safeName(key.replaceAll(':', '_'));

  /// The offline folder, created if needed and marked as not for backup.
  Future<Directory> _ensureRoot() async {
    final d = await _root();
    if (!await d.exists()) await d.create(recursive: true);
    await _exclude(d.path);
    return d;
  }

  Future<List<OfflineFile>> _readManifest(Directory dir) async {
    final m = File('${dir.path}/manifest.json');
    if (!await m.exists()) return [];
    final raw = jsonDecode(await m.readAsString());
    final list = <OfflineFile>[];
    for (final e in (raw is List ? raw : const [])) {
      final f = OfflineFile.fromJson(e);
      if (f != null && await File('${dir.path}/${f.relPath}').exists()) list.add(f);
    }
    return list;
  }

  /// Moves files an earlier build left in Documents, then deletes that folder so no backed-up copy stays.
  Future<void> _migrate() async {
    try {
      final old = await _legacyRoot();
      if (old == null || !await old.exists()) return;
      try {
        final root = await _ensureRoot();
        final current = await _readManifest(root);
        final have = current.map((f) => f.key).toSet();
        final index = <String, int>{};
        for (final f in await _readManifest(old)) {
          if (have.contains(f.key)) continue;
          final i = index[f.key] = (index[f.key] ?? 0) + 1;
          final rel = '${_folderOf(f.key)}/$i/${safeName(f.fileName)}';
          await File('${root.path}/$rel').parent.create(recursive: true);
          await File('${old.path}/${f.relPath}').copy('${root.path}/$rel');
          current.add(OfflineFile(key: f.key, productId: f.productId, productName: f.productName, fileName: f.fileName, mimeType: f.mimeType, size: f.size, savedAt: f.savedAt, relPath: rel));
        }
        await _writeManifest(current);
      } finally {
        // Also when moving failed: the files can be downloaded again, a backed-up copy must not stay.
        await old.delete(recursive: true);
      }
    } catch (e) {
      debugPrint('offline migration failed: $e');
    }
  }

  /// Reads the manifest and drops entries whose file is gone.
  Future<List<OfflineFile>> load() => _locked(_load);

  Future<List<OfflineFile>> _load() async {
    try {
      await _migrate();
      final root = await _root();
      if (await root.exists()) await _exclude(root.path);
      final list = await _readManifest(root);
      list.sort((a, b) => b.savedAt.compareTo(a.savedAt));
      items.assignAll(list);
      return list;
    } catch (e) {
      debugPrint('offline manifest unreadable: $e');
      items.clear();
      return const [];
    }
  }

  Future<void> _writeManifest(List<OfflineFile> list) async {
    final root = await _ensureRoot();
    final tmp = File('${root.path}/manifest.json.tmp');
    await tmp.writeAsString(jsonEncode([for (final f in list) f.toJson()]), flush: true);
    await tmp.rename('${root.path}/manifest.json');
  }

  Future<void> _deleteFolder(String key, Directory root) async {
    final dir = Directory('${root.path}/${_folderOf(key)}');
    if (await dir.exists()) await dir.delete(recursive: true);
  }

  /// Stores every file of one purchase (replacing an older copy). Returns what was saved: nothing when [since]
  /// (the [generation] when the download started) is from before a logout.
  Future<List<OfflineFile>> save({required String key, required String productId, required String productName, required List<OfflineSource> files, DateTime? now, int? since}) => _locked(() async {
        if (files.isEmpty || (since != null && since != _generation)) return const <OfflineFile>[];
        await _load();
        final root = await _ensureRoot();
        await _deleteFolder(key, root);
        final saved = <OfflineFile>[];
        for (var i = 0; i < files.length; i++) {
          final s = files[i];
          final rel = '${_folderOf(key)}/${i + 1}/${safeName(s.fileName)}';
          await File('${root.path}/$rel').parent.create(recursive: true);
          await File('${root.path}/$rel').writeAsBytes(s.bytes, flush: true);
          saved.add(OfflineFile(key: key, productId: productId, productName: productName, fileName: s.fileName, mimeType: s.mimeType, size: s.bytes.length, savedAt: now ?? DateTime.now(), relPath: rel));
        }
        final all = [...items.where((f) => f.key != key), ...saved];
        await _writeManifest(all);
        all.sort((a, b) => b.savedAt.compareTo(a.savedAt));
        items.assignAll(all);
        return saved;
      });

  Future<void> remove(String key) => _locked(() async {
        await _load();
        final rest = items.where((f) => f.key != key).toList();
        await _deleteFolder(key, await _root());
        await _writeManifest(rest);
        items.assignAll(rest);
      });

  /// Deletes every saved file (logout).
  Future<void> clearAll() {
    _generation++;
    return _locked(() async {
      for (final dir in [_root, _legacyRoot]) {
        try {
          final d = await dir();
          if (d != null && await d.exists()) await d.delete(recursive: true);
        } catch (e) {
          debugPrint('offline clear failed: $e');
        }
      }
      items.clear();
    });
  }

  /// Opens the file in the phone's viewer; falls back to the share sheet when nothing can open it.
  Future<bool> open(OfflineFile f, {Future<bool> Function(String path, String mime)? opener, Future<void> Function(String path, String name)? fallback}) async {
    final root = await _root();
    final path = '${root.path}/${f.relPath}';
    if (!await File(path).exists()) {
      await load();
      return false;
    }
    try {
      final ok = await (opener ?? _open)(path, f.mimeType);
      if (ok) return true;
    } catch (_) {}
    await (fallback ?? _share)(path, f.fileName);
    return true;
  }

  static Future<bool> _open(String path, String mime) async => (await OpenFilex.open(path, type: mime)).type == ResultType.done;

  static Future<void> _share(String path, String name) => SharePlus.instance.share(ShareParams(files: [XFile(path, name: name)], subject: name));
}
