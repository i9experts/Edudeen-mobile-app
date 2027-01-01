import 'dart:convert';
import 'dart:io';

import 'package:book_store_app/app/data/models/orders/digital_download_file_model.dart';
import 'package:book_store_app/app/data/repositories/collections_repository.dart';
import 'package:book_store_app/app/data/repositories/order_repository.dart';
import 'package:book_store_app/app/modules/product_details/widgets/bundle_strip.dart';
import 'package:book_store_app/app/services/digital_download_service.dart';
import 'package:book_store_app/app/services/offline_library_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

OfflineSource _src(String name, int n) => OfflineSource(fileName: name, mimeType: 'application/pdf', bytes: List.filled(n, 7));

class _FakeOrders extends OrderRepository {
  _FakeOrders(this.links, {this.failBytes = false});
  final List<DigitalDownloadFile> links;
  final bool failBytes;
  int fetched = 0;

  @override
  Future<List<DigitalDownloadFile>> getDigitalDownloadLinks({required String orderId, required String productId}) async => links;

  @override
  Future<List<int>?> fetchDigitalFileBytes(DigitalDownloadFile file) async {
    fetched++;
    return failBytes ? null : List.filled(file.size ?? 10, 1);
  }
}

DigitalDownloadFile _link(String name, {int size = 10}) => DigitalDownloadFile(index: 0, fileName: name, mimeType: 'application/pdf', size: size, type: 'download', endpoint: '/x', token: 't');

class _FakeCollections extends CollectionsRepository {
  _FakeCollections(this.list);
  final List<Map> list;
  @override
  Future<List<Map>> bundlesForProduct(String productId) async => list;
}

void main() {
  late Directory tmp;
  late OfflineLibraryService svc;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('offline_test');
    svc = OfflineLibraryService(root: () async => Directory('${tmp.path}/offline'));
  });

  tearDown(() async {
    if (await tmp.exists()) await tmp.delete(recursive: true);
  });

  group('offline library', () {
    test('saves files and a fresh instance reads them back', () async {
      await svc.save(key: 'o1:i1', productId: 'p1', productName: 'Science 5', files: [_src('a.pdf', 5), _src('b.pdf', 7)]);
      expect(svc.isSaved('o1:i1'), isTrue);
      expect(svc.filesOf('o1:i1').length, 2);
      expect(svc.totalBytes, 12);

      final again = OfflineLibraryService(root: () async => Directory('${tmp.path}/offline'));
      final list = await again.load();
      expect(list.map((f) => f.fileName).toSet(), {'a.pdf', 'b.pdf'});
      expect(again.isSaved('o1:i1'), isTrue);
    });

    test('saving again replaces the old copy', () async {
      await svc.save(key: 'k', productId: 'p', productName: 'N', files: [_src('a.pdf', 5)]);
      await svc.save(key: 'k', productId: 'p', productName: 'N', files: [_src('c.pdf', 9)]);
      expect(svc.filesOf('k').map((f) => f.fileName), ['c.pdf']);
      expect(svc.totalBytes, 9);
    });

    test('remove deletes the files and the entry', () async {
      await svc.save(key: 'k', productId: 'p', productName: 'N', files: [_src('a.pdf', 5)]);
      await svc.save(key: 'k2', productId: 'p2', productName: 'M', files: [_src('z.pdf', 5)]);
      await svc.remove('k');
      expect(svc.isSaved('k'), isFalse);
      expect(svc.isSaved('k2'), isTrue);
      final left = tmp.listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('a.pdf'));
      expect(left, isEmpty);
    });

    test('clearAll (logout) removes everything', () async {
      await svc.save(key: 'k', productId: 'p', productName: 'N', files: [_src('a.pdf', 5)]);
      await svc.clearAll();
      expect(svc.items, isEmpty);
      expect(Directory('${tmp.path}/offline').existsSync(), isFalse);
      expect(await svc.load(), isEmpty);
    });

    test('a file deleted outside the app is dropped from the list', () async {
      final saved = await svc.save(key: 'k', productId: 'p', productName: 'N', files: [_src('a.pdf', 5)]);
      File('${tmp.path}/offline/${saved.single.relPath}').deleteSync();
      expect(await svc.load(), isEmpty);
    });

    test('file names cannot escape the folder', () {
      expect(OfflineLibraryService.safeName('../../etc/passwd'), 'passwd');
      expect(OfflineLibraryService.safeName('..\\..\\x.pdf'), 'x.pdf');
      expect(OfflineLibraryService.safeName('...'), 'file');
      expect(OfflineLibraryService.safeName('Class 5: Math?.pdf'), 'Class 5_ Math_.pdf');
    });

    test('each file keeps its real name, duplicates included', () async {
      final saved = await svc.save(key: 'o:i', productId: 'p', productName: 'N', files: [_src('Math (Part 1).pdf', 5), _src('Math (Part 1).pdf', 9)]);
      expect(saved.map((f) => f.relPath), ['o_i/1/Math (Part 1).pdf', 'o_i/2/Math (Part 1).pdf']);
      expect(File('${tmp.path}/offline/${saved[0].relPath}').lengthSync(), 5);
      expect(File('${tmp.path}/offline/${saved[1].relPath}').lengthSync(), 9);
    });

    test('a very long non-Latin name still fits a file system name', () async {
      final saved = await svc.save(key: 'k', productId: 'p', productName: 'N', files: [_src('${'ا' * 300}.pdf', 5)]);
      expect(saved.single.relPath, endsWith('.pdf'));
      expect(File('${tmp.path}/offline/${saved.single.relPath}').existsSync(), isTrue);
    });

    test('the folder is excluded from backup when created and before every save', () async {
      final excluded = <String>[];
      final s = OfflineLibraryService(root: () async => Directory('${tmp.path}/offline'), excludeFromBackup: (p) async => excluded.add(p));
      await s.save(key: 'k', productId: 'p', productName: 'N', files: [_src('a.pdf', 5)]);
      final first = excluded.length;
      expect(excluded.first, '${tmp.path}/offline');
      await s.save(key: 'k2', productId: 'p', productName: 'N', files: [_src('a.pdf', 5)]);
      expect(excluded.length, greaterThan(first));
    });

    test('two saves at the same time both stay', () async {
      await Future.wait([
        svc.save(key: 'a', productId: 'p', productName: 'N', files: [_src('a.pdf', 5)]),
        svc.save(key: 'b', productId: 'p', productName: 'N', files: [_src('b.pdf', 5)]),
      ]);
      expect((await svc.load()).map((f) => f.key).toSet(), {'a', 'b'});
    });

    test('a download started before logout is not saved after it', () async {
      final since = svc.generation;
      await svc.clearAll();
      expect(await svc.save(key: 'k', productId: 'p', productName: 'N', files: [_src('a.pdf', 5)], since: since), isEmpty);
      expect(Directory('${tmp.path}/offline').existsSync(), isFalse);
    });

    test('size labels use KB below 0.1 MB', () {
      expect(OfflineLibraryService.sizeLabel(0), '0 KB');
      expect(OfflineLibraryService.sizeLabel(600), '1 KB');
      expect(OfflineLibraryService.sizeLabel(48 * 1024), '48 KB');
      expect(OfflineLibraryService.sizeLabel(104857), '103 KB');
      expect(OfflineLibraryService.sizeLabel(104858), '0.1 MB');
      expect(OfflineLibraryService.sizeLabel(3 * 1024 * 1024 ~/ 2), '1.5 MB');
    });

    group('files left in the old Documents folder', () {
      late Directory old;
      late OfflineLibraryService moving;

      setUp(() async {
        old = Directory('${tmp.path}/documents/offline');
        await File('${old.path}/o_i/1_a.pdf').create(recursive: true);
        await File('${old.path}/o_i/1_a.pdf').writeAsBytes([1, 2, 3]);
        await File('${old.path}/manifest.json').writeAsString(jsonEncode([
          {'key': 'o:i', 'productId': 'p', 'productName': 'N', 'fileName': 'a.pdf', 'mimeType': 'application/pdf', 'size': 3, 'savedAt': '2027-01-01T10:00:00.000', 'relPath': 'o_i/1_a.pdf'}
        ]));
        moving = OfflineLibraryService(root: () async => Directory('${tmp.path}/offline'), legacyRoot: () async => old);
      });

      test('are moved on first load and the old folder is deleted', () async {
        final list = await moving.load();
        expect(list.single.relPath, 'o_i/1/a.pdf');
        expect(File('${tmp.path}/offline/o_i/1/a.pdf').readAsBytesSync(), [1, 2, 3]);
        expect(old.existsSync(), isFalse);
        expect((await moving.load()).length, 1);
      });

      test('an unreadable old folder is still deleted', () async {
        File('${old.path}/manifest.json').writeAsStringSync('not json');
        expect(await moving.load(), isEmpty);
        expect(old.existsSync(), isFalse);
      });

      test('are deleted by logout even before a load', () async {
        await moving.clearAll();
        expect(old.existsSync(), isFalse);
      });
    });

    test('a corrupt manifest gives an empty list instead of a crash', () async {
      await svc.save(key: 'k', productId: 'p', productName: 'N', files: [_src('a.pdf', 5)]);
      File('${tmp.path}/offline/manifest.json').writeAsStringSync('not json');
      expect(await svc.load(), isEmpty);
    });

    test('open uses the viewer, then falls back to share, and reports a missing file', () async {
      final saved = (await svc.save(key: 'k', productId: 'p', productName: 'N', files: [_src('a.pdf', 5)])).single;
      String? opened;
      expect(await svc.open(saved, opener: (p, m) async { opened = p; return true; }), isTrue);
      expect(opened, endsWith('a.pdf'));
      String? shared;
      expect(await svc.open(saved, opener: (p, m) async => false, fallback: (p, n) async => shared = n), isTrue);
      expect(shared, 'a.pdf');
      File('${tmp.path}/offline/${saved.relPath}').deleteSync();
      expect(await svc.open(saved, opener: (p, m) async => true), isFalse);
    });
  });

  group('save offline from the download service', () {
    test('downloads every file and keeps them', () async {
      final orders = _FakeOrders([_link('a.pdf'), _link('b.pdf')]);
      final d = DigitalDownloadService(repository: orders);
      expect(await d.saveOffline(busyKey: 'o:i', orderId: 'o', productId: 'p', productName: 'Science', offline: svc), isTrue);
      expect(orders.fetched, 2);
      expect(svc.filesOf('o:i').length, 2);
      expect(d.isBusy('o:i'), isFalse);
    });

    test('a failed file saves nothing', () async {
      final d = DigitalDownloadService(repository: _FakeOrders([_link('a.pdf')], failBytes: true));
      expect(await d.saveOffline(busyKey: 'o:i', orderId: 'o', productId: 'p', productName: 'S', offline: svc), isFalse);
      expect(svc.items, isEmpty);
      expect(d.isBusy('o:i'), isFalse);
    });

    test('a purchase that is too large is refused before downloading', () async {
      final orders = _FakeOrders([_link('big.pdf', size: OfflineLibraryService.maxPurchaseBytes + 1)]);
      final d = DigitalDownloadService(repository: orders);
      expect(await d.saveOffline(busyKey: 'o:i', orderId: 'o', productId: 'p', productName: 'S', offline: svc), isFalse);
      expect(orders.fetched, 0);
    });

    test('the limit holds when the server sends no size', () async {
      final small = OfflineLibraryService(root: () async => Directory('${tmp.path}/offline'), maxBytes: 15);
      // No size on the links: the fake returns 10 real bytes for each file, 20 in total.
      DigitalDownloadFile unsized(String name) => DigitalDownloadFile(index: 0, fileName: name, mimeType: 'application/pdf', size: null, type: 'download', endpoint: '/x', token: 't');
      final orders = _FakeOrders([unsized('a.pdf'), unsized('b.pdf')]);
      final d = DigitalDownloadService(repository: orders);
      expect(await d.saveOffline(busyKey: 'o:i', orderId: 'o', productId: 'p', productName: 'S', offline: small), isFalse);
      expect(orders.fetched, 2);
      expect(small.items, isEmpty);
      expect(Directory('${tmp.path}/offline').existsSync(), isFalse);
      expect(d.isBusy('o:i'), isFalse);
    });

    test('no links means nothing saved', () async {
      final d = DigitalDownloadService(repository: _FakeOrders([]));
      expect(await d.saveOffline(busyKey: 'o:i', orderId: 'o', productId: 'p', productName: 'S', offline: svc), isFalse);
    });
  });

  group('bundle strip', () {
    Widget app(Widget w) => GetMaterialApp(home: Scaffold(body: w));

    testWidgets('shows the bundles of a product', (t) async {
      final repo = _FakeCollections([
        {'slug': 'class-5-pack', 'name': 'Class 5 Pack', 'bundlePrice': 900, 'savings': 100, 'currency': 'PKR', 'discountPercent': 10, 'products': [{}, {}, {}]},
      ]);
      await t.pumpWidget(app(BundleStrip(productId: 'p1', repository: repo)));
      await t.pump();
      expect(find.text('Buy together and save'), findsOneWidget);
      expect(find.text('Class 5 Pack'), findsOneWidget);
      expect(find.text('-10%'), findsOneWidget);
      expect(find.byKey(const Key('bundle_class-5-pack')), findsOneWidget);
    });

    testWidgets('shows nothing without bundles', (t) async {
      await t.pumpWidget(app(BundleStrip(productId: 'p1', repository: _FakeCollections(const []))));
      await t.pump();
      expect(find.text('Buy together and save'), findsNothing);
    });

    testWidgets('ignores a bundle without a slug', (t) async {
      await t.pumpWidget(app(BundleStrip(productId: 'p1', repository: _FakeCollections([{'name': 'x'}]))));
      await t.pump();
      expect(find.text('Buy together and save'), findsNothing);
    });
  });
}
