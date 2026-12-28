import 'package:flutter_scroll_shadow/flutter_scroll_shadow.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('Scroll notification dispatched during build', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);

    Widget app({required bool jump}) => MaterialApp(
      home: ScrollShadow(
        child: Builder(
          builder: (context) {
            if (jump) controller.jumpTo(200);
            return ListView.builder(
              controller: controller,
              itemCount: 100,
              itemBuilder: (context, index) =>
                  SizedBox(height: 50, child: Text('Item $index')),
            );
          },
        ),
      ),
    );

    List<double> opacities() => tester
        .widgetList<AnimatedOpacity>(find.byType(AnimatedOpacity))
        .map((shadow) => shadow.opacity)
        .toList();

    await tester.pumpWidget(app(jump: false));
    await tester.pumpAndSettle();
    expect(opacities(), [0.0, 1.0]);

    await tester.pumpWidget(app(jump: true));
    expect(tester.takeException(), isNull);

    await tester.pumpAndSettle();
    expect(controller.offset, 200);
    expect(opacities(), [1.0, 1.0]);
  });
}
