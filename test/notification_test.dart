import 'package:flutter_scroll_shadow/flutter_scroll_shadow.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _outerColor = Colors.pink;
const _innerColor = Colors.green;

Widget _app(Widget child) => MaterialApp(home: Scaffold(body: child));

Widget _horizontalList() => SizedBox(
  height: 100,
  child: ListView.builder(
    scrollDirection: Axis.horizontal,
    itemCount: 20,
    itemBuilder: (context, index) =>
        SizedBox(width: 100, child: Text('Horizontal $index')),
  ),
);

Widget _verticalList({ScrollController? controller}) => ListView.builder(
  controller: controller,
  itemCount: 100,
  itemBuilder: (context, index) =>
      SizedBox(height: 50, child: Text('Vertical $index')),
);

/// The axes of the shadows currently drawn with [color].
Set<Axis> _shadowAxes(WidgetTester tester, Color color) => {
  for (final container in tester.widgetList<Container>(find.byType(Container)))
    if (container.decoration
        case BoxDecoration(
          gradient: LinearGradient(:final begin, :final colors),
        )
        when colors.contains(color))
      begin == Alignment.centerRight ? Axis.horizontal : Axis.vertical,
};

Future<void> _scrollHorizontally(WidgetTester tester) async {
  await tester.drag(find.text('Horizontal 1'), const Offset(-300, 0));
  await tester.pumpAndSettle();
  // Guarantee that the horizontal list has really been scrolled
  expect(find.text('Horizontal 0').hitTestable(), findsNothing);
}

void main() {
  testWidgets('Scrollbar around ScrollShadow drags the scrollable', (
    tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _app(
        ScrollConfiguration(
          behavior: const ScrollBehavior().copyWith(scrollbars: false),
          child: Scrollbar(
            controller: controller,
            thumbVisibility: true,
            // Not the default on Android, the default platform of the tests
            interactive: true,
            child: ScrollShadow(child: _verticalList(controller: controller)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(controller.offset, 0);

    final scrollbar = tester.getRect(find.byType(Scrollbar));
    await tester.dragFrom(
      scrollbar.topRight + const Offset(-3, 10),
      const Offset(0, 300),
    );
    await tester.pumpAndSettle();

    // Dragging the list itself downward would have left it at the top
    expect(controller.offset, greaterThan(0));
  });

  testWidgets('Nested plain scrollable does not change the outer shadow', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        ScrollShadow(
          color: _outerColor,
          child: ListView(
            children: [
              _horizontalList(),
              for (var i = 0; i < 20; i++)
                SizedBox(height: 100, child: Text('Vertical $i')),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(_shadowAxes(tester, _outerColor), {Axis.vertical});

    await _scrollHorizontally(tester);
    expect(_shadowAxes(tester, _outerColor), {Axis.vertical});
  });

  testWidgets('Nested ScrollShadow does not change the outer shadow', (
    tester,
  ) async {
    // No scrollable between the two ScrollShadow: both see depth 0
    await tester.pumpWidget(
      _app(
        ScrollShadow(
          color: _outerColor,
          child: Column(
            children: [
              ScrollShadow(color: _innerColor, child: _horizontalList()),
              Expanded(child: _verticalList()),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _scrollHorizontally(tester);

    expect(_shadowAxes(tester, _outerColor), {Axis.vertical});
    expect(_shadowAxes(tester, _innerColor), {Axis.horizontal});
  });

  for (final axis in Axis.values) {
    testWidgets('notificationPredicate selecting the ${axis.name} axis', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          ScrollShadow(
            color: _outerColor,
            notificationPredicate: (notification) =>
                notification.metrics.axis == axis,
            child: _horizontalList(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _scrollHorizontally(tester);

      expect(
        _shadowAxes(tester, _outerColor),
        axis == Axis.horizontal ? {Axis.horizontal} : isEmpty,
      );
    });
  }

  testWidgets('Notification rejected by the inner ScrollShadow reaches the '
      'outer one', (tester) async {
    await tester.pumpWidget(
      _app(
        ScrollShadow(
          color: _outerColor,
          child: ScrollShadow(
            color: _innerColor,
            notificationPredicate: (notification) => false,
            child: _verticalList(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(_shadowAxes(tester, _outerColor), {Axis.vertical});
    expect(_shadowAxes(tester, _innerColor), isEmpty);
  });
}
