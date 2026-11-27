import 'package:brilliant/presentacion/widgets/estrella_elo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('muestra el número legible sobre la estrella con borde negro', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Center(child: EstrellaElo(elo: 1200, size: 60))),
      ),
    );

    final layers = tester.widgetList<Text>(find.text('1200.0')).toList();
    expect(layers, hasLength(2));
    expect(layers.first.style!.foreground!.style, PaintingStyle.stroke);
    expect(layers.first.style!.foreground!.color, Colors.black);
    expect(layers.last.style!.color, Colors.white);
    expect(find.bySemanticsLabel('ELO 1200.0'), findsOneWidget);

    final number = tester.renderObject<RenderBox>(find.text('1200.0').last);
    final topLeft = number.localToGlobal(Offset.zero);
    final bottomRight = number.localToGlobal(
      number.size.bottomRight(Offset.zero),
    );
    expect(bottomRight.dx - topLeft.dx, greaterThan(48));
    expect(bottomRight.dy - topLeft.dy, greaterThan(8));
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}
