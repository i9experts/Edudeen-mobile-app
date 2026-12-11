import 'package:book_store_app/core/design/luxe_filter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget host(List<String> picked) => MaterialApp(
        home: Scaffold(
          body: LuxeFilterBar<String>(
            title: 'Filter orders',
            noun: 'orders',
            values: const ['all', 'ship'],
            selected: 'all',
            labelOf: (v) => v == 'all' ? 'All' : 'To ship',
            countOf: (v) => v == 'all' ? 20 : 1,
            keyOf: (v) => Key('opt_$v'),
            onSelected: picked.add,
          ),
        ),
      );

  testWidgets('a pick takes effect only on apply', (t) async {
    final picked = <String>[];
    await t.pumpWidget(host(picked));
    expect(find.text('All · 20'), findsOneWidget);

    await t.tap(find.byKey(const Key('filterButton')));
    await t.pumpAndSettle();
    expect(find.text('Show 20 orders'), findsOneWidget);

    await t.tap(find.byKey(const Key('opt_ship')));
    await t.pumpAndSettle();
    expect(find.text('Show 1 order'), findsOneWidget);
    expect(picked, isEmpty);

    await t.tap(find.byKey(const Key('filterApply')));
    await t.pumpAndSettle();
    expect(picked, ['ship']);
    expect(find.text('Filter orders'), findsNothing);
  });

  testWidgets('reset returns to the first option and close keeps the filter', (t) async {
    final picked = <String>[];
    await t.pumpWidget(host(picked));
    await t.tap(find.byKey(const Key('filterButton')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('opt_ship')));
    await t.tap(find.byKey(const Key('filterReset')));
    await t.pumpAndSettle();
    expect(find.text('Show 20 orders'), findsOneWidget);
    await t.tap(find.byIcon(Icons.close_rounded));
    await t.pumpAndSettle();
    expect(picked, isEmpty);
  });
}
