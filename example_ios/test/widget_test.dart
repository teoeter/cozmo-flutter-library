import 'package:flutter_test/flutter_test.dart';

import 'package:example_ios/main.dart';

void main() {
  testWidgets('App renders title and connect button',
      (WidgetTester tester) async {
    await tester.pumpWidget(const CozmoApp());

    // Title appears in the AppBar.
    expect(find.text('Cozmonaut Link'), findsWidgets);

    // Connect button is shown when disconnected.
    expect(find.text('Connect'), findsOneWidget);
  });
}
