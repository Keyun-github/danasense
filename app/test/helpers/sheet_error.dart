import 'package:danasense/core/widgets/glass/sheet_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// The scroll area under a sheet's header.
Finder sheetScrollArea() => find.descendant(
  of: find.byType(SheetPage),
  matching: find.byWidgetPredicate(
    (w) => w is SingleChildScrollView && w.scrollDirection == Axis.vertical,
  ),
);

Future<void> scrollSheetToEnd(WidgetTester tester) async {
  await tester.drag(sheetScrollArea(), const Offset(0, -3000));
  await tester.pumpAndSettle();
}

/// The save error is wholly inside the scroll area, and TalkBack announces it.
void expectErrorShown(WidgetTester tester, String key) {
  final area = tester.getRect(sheetScrollArea());
  final error = tester.getRect(find.byKey(Key(key)));
  expect(error.top, greaterThanOrEqualTo(area.top), reason: 'above $area');
  expect(error.bottom, lessThanOrEqualTo(area.bottom), reason: 'below $area');
  expect(
    tester.getSemantics(find.byKey(Key(key))),
    isSemantics(isLiveRegion: true),
  );
}
