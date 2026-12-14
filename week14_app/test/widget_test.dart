import 'package:flutter_test/flutter_test.dart';

import 'package:week14_app/main.dart';

void main() {
  testWidgets('TurboDodgeApp shows start overlay and starts race', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const TurboDodgeApp());
    await tester.pump();

    expect(find.text('TURBO DODGE'), findsOneWidget);
    expect(find.text('START RACE'), findsOneWidget);
    expect(find.text('STAGE 1'), findsOneWidget);

    await tester.tap(find.text('START RACE'));
    await tester.pump();

    expect(find.text('TURBO DODGE'), findsNothing);
    expect(find.text('STAGE 1'), findsOneWidget);
  });
}
