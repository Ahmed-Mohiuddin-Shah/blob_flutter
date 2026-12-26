import 'package:blob_flutter/presentation/widgets/liquid.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const frame = Duration(milliseconds: 16);

  Future<void> show(WidgetTester t, Size size, Rect target) => t.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: LiquidMarker(size: size, target: target),
      ),
    ),
  );
  List<Rect> drops(WidgetTester t) => [
    for (final d in t.widget<LiquidLayer>(find.byType(LiquidLayer)).drops)
      d.rect,
  ];

  /// Five tabs in a row or a column, with the drop on number [i].
  Rect tab(int i, {required bool down}) => down
      ? Rect.fromLTWH(19, i * 68 + 4, 54, 34)
      : Rect.fromLTWH(i * 80 + 13, 4, 54, 34);

  for (final down in [false, true]) {
    final size = down ? const Size(92, 340) : const Size(400, 68);
    testWidgets('one connected drop, ${down ? 'down' : 'across'} the bar', (
      t,
    ) async {
      await show(t, size, tab(0, down: down));
      expect(drops(t), hasLength(1));

      await show(t, size, tab(4, down: down));
      var last = drops(t).first.center;
      var stretched = 0.0;
      for (var i = 0; i < 60; i++) {
        // Turns back on the way, like someone changing their mind.
        if (i == 12) await show(t, size, tab(1, down: down));
        await t.pump(frame);
        final now = drops(t);
        if (now.length > 1) {
          final [front, back, neck] = now;
          expect(neck.contains(front.center), isTrue);
          expect(neck.contains(back.center), isTrue);
          expect(neck.shortestSide, greaterThan(15));
          final gap = (front.center - back.center).distance;
          expect(gap, lessThan(90));
          if (gap > stretched) stretched = gap;
        }
        expect((now.first.center - last).distance, lessThan(45));
        last = now.first.center;
      }
      expect(stretched, greaterThan(40));
      expect(drops(t), [tab(1, down: down)]);
    });
  }

  testWidgets('glides whole between rows of pills', (t) async {
    const size = Size(300, 100);
    await show(t, size, const Rect.fromLTWH(0, 0, 80, 44));
    await show(t, size, const Rect.fromLTWH(180, 52, 100, 44));
    for (var i = 0; i < 45; i++) {
      await t.pump(frame);
      expect(drops(t), hasLength(1));
    }
    expect(drops(t).single, const Rect.fromLTWH(180, 52, 100, 44));
  });
}
