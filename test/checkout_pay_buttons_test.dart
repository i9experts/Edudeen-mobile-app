import 'package:book_store_app/app/modules/checkout/widgets/pay_buttons.dart';
import 'package:book_store_app/core/design/luxe_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

Widget _host(List<Widget> buttons, {double scale = 1.0}) => GetMaterialApp(
      home: MediaQuery(
        data: MediaQueryData(size: const Size(360, 800), textScaler: TextScaler.linear(scale)),
        child: Scaffold(body: Align(alignment: Alignment.bottomCenter, child: Padding(padding: const EdgeInsets.all(20), child: PayButtons(buttons: buttons)))),
      ),
    );

LuxeButton _b(String label) => LuxeButton(label: label, style: LuxeButtonStyle.ghost, onPressed: () {});

void main() {
  const labels = ['Cash on Delivery', 'Bank Transfer', 'Place free order', 'JazzCash', 'Faysal Bank'];

  for (final scale in [1.0, 1.3]) {
    for (final n in [1, 2, 3, 4, 5]) {
      testWidgets('$n payment button(s) at 360 pt and text x$scale: full labels, no overflow', (t) async {
        await t.binding.setSurfaceSize(const Size(360, 800));
        addTearDown(() => t.binding.setSurfaceSize(null));
        await t.pumpWidget(_host([for (final l in labels.take(n)) _b(l)], scale: scale));
        await t.pump();
        expect(t.takeException(), isNull);
        for (final l in labels.take(n)) {
          expect(find.text(l), findsOneWidget);
          // The label's own box is not squeezed: a laid-out single line (or two at x1.3) in full width.
          final w = t.getSize(find.text(l)).width;
          expect(w, greaterThan(40));
        }
        if (PayButtons.stacks(n, scale, 360)) {
          // Stacked: every button as wide as the bar.
          final widths = {for (final f in find.byType(LuxeButton).evaluate()) t.getSize(find.byWidget(f.widget)).width};
          expect(widths.length, 1);
          expect(widths.first, closeTo(320, 1));
        }
      });
    }
  }

  testWidgets('no button -> the no-payment-method note', (t) async {
    await t.pumpWidget(_host(const []));
    expect(find.byKey(const Key('noPaymentMethod')), findsOneWidget);
  });

  test('two buttons stack at large text, one row at normal text', () {
    expect(PayButtons.stacks(2, 1.0, 402), isFalse);
    expect(PayButtons.stacks(2, 1.3, 402), isTrue);
    expect(PayButtons.stacks(1, 1.3, 360), isFalse);
  });

  test('bar height grows with the stack', () {
    expect(PayButtons.heightFor(1), 78);
    expect(PayButtons.heightFor(2), 78);
    expect(PayButtons.heightFor(3), 12 + 12 + 3 * 54 + 16);
  });
}
