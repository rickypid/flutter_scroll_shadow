import 'package:flutter_scroll_shadow/flutter_scroll_shadow.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _TestMetrics with ScrollMetrics {
  _TestMetrics(this.axisDirection);

  @override
  final AxisDirection axisDirection;

  @override
  double get minScrollExtent => 0;

  @override
  double get maxScrollExtent => 100;

  @override
  double get pixels => 50;

  @override
  double get viewportDimension => 200;

  @override
  double get devicePixelRatio => 1;

  @override
  bool get hasContentDimensions => true;

  @override
  bool get hasPixels => true;

  @override
  bool get hasViewportDimension => true;
}

class _MetricsNotificationWidget extends StatelessWidget {
  const _MetricsNotificationWidget({
    required this.notificationPredicate,
  });

  final ScrollNotificationPredicate notificationPredicate;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      ElevatedButton(
        onPressed: () => _dispatch(context, Axis.horizontal),
        child: const Text('Horizontal'),
      ),
      ElevatedButton(
        onPressed: () => _dispatch(context, Axis.vertical),
        child: const Text('Vertical'),
      ),
      Expanded(
        child: ScrollShadow(
          notificationPredicate: notificationPredicate,
          child: const SizedBox.expand(),
        ),
      ),
    ],
  );

  void _dispatch(BuildContext context, Axis axis) {
    final direction = axis == Axis.horizontal
        ? AxisDirection.right
        : AxisDirection.down;
    final metrics = _TestMetrics(direction);
    ScrollMetricsNotification(
      metrics: metrics,
      context: context,
    ).dispatch(context);
  }
}

bool _hasShadowGradient(WidgetTester tester, Axis axis) {
  final begin = axis == Axis.horizontal
      ? Alignment.centerRight
      : Alignment.bottomCenter;
  final match = find.byWidgetPredicate((widget) {
    if (widget is! Container) return false;
    if (widget.decoration is! BoxDecoration) return false;
    final gradient = (widget.decoration as BoxDecoration).gradient;
    return gradient is LinearGradient && gradient.begin == begin;
  });
  return match.evaluate().isNotEmpty;
}

void main() {
  testWidgets(
    'Scrollbar around ScrollShadow drags the scrollable',
    (tester) async {
      final controller = ScrollController();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ScrollConfiguration(
              behavior: const ScrollBehavior().copyWith(scrollbars: false),
              child: Scrollbar(
                controller: controller,
                thumbVisibility: true,
                child: ScrollShadow(
                  child: ListView.builder(
                    controller: controller,
                    itemCount: 100,
                    itemBuilder: (context, index) => SizedBox(
                      height: 50,
                      child: Text('Item $index'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(controller.offset, 0);

      final scrollbarRect = tester.getRect(find.byType(Scrollbar));
      await tester.dragFrom(
        Offset(scrollbarRect.right - 10, scrollbarRect.top + 20),
        Offset(0, scrollbarRect.height * 0.7),
      );
      await tester.pumpAndSettle();

      expect(controller.offset, greaterThan(0));
    },
  );

  testWidgets(
    'notificationPredicate only handles the selected axis',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: _MetricsNotificationWidget(
              notificationPredicate: (notification) =>
                  notification.metrics.axis == Axis.vertical,
            ),
          ),
        ),
      );

      await tester.tap(find.text('Horizontal'));
      await tester.pump();
      expect(_hasShadowGradient(tester, Axis.horizontal), isFalse);

      await tester.tap(find.text('Vertical'));
      await tester.pump();
      expect(_hasShadowGradient(tester, Axis.vertical), isTrue);
    },
  );

  testWidgets(
    'plain nested scrollable does not change outer shadow',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ScrollShadow(
              child: ListView(
                children: [
                  SizedBox(
                    height: 100,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: 20,
                      itemBuilder: (context, index) =>
                          SizedBox(
                            width: 100,
                            child: Text('Horizontal $index'),
                          ),
                    ),
                  ),
                  for (var i = 0; i < 20; i++)
                    SizedBox(height: 100, child: Text('Vertical $i')),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(_hasShadowGradient(tester, Axis.vertical), isTrue);
      await tester.fling(
        find.text('Horizontal 0'),
        const Offset(-300, 0),
        500,
      );
      await tester.pumpAndSettle();

      expect(_hasShadowGradient(tester, Axis.vertical), isTrue);
      expect(find.text('Horizontal 0').hitTestable(), findsOneWidget);
    },
  );
}
