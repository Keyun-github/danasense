import 'package:danasense/core/widgets/content_width.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<Rect> childRect(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: ContentWidth(child: SizedBox.expand(key: Key('child'))),
      ),
    );
    return tester.getRect(find.byKey(const Key('child')));
  }

  testWidgets('a wide screen centers 720 dp of content', (tester) async {
    final rect = await childRect(tester, const Size(1200, 800));
    expect(rect.width, 720);
    expect(rect.left, 240);
  });

  testWidgets('a phone uses the full width', (tester) async {
    final rect = await childRect(tester, const Size(400, 800));
    expect(rect.width, 400);
  });
}
