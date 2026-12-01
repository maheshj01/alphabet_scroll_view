import 'package:example/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('tapping a sidebar letter scrolls to that section', (
    tester,
  ) async {
    await tester.pumpWidget(const ExampleApp());
    await tester.pump();
    expect(find.text('Contacts · A'), findsOneWidget);

    final sidebar = find.byKey(
      const ValueKey<String>('alphabet_scroll_view.sidebar'),
    );
    await tester.tap(find.descendant(of: sidebar, matching: find.text('R')));
    await tester.pumpAndSettle();

    expect(find.text('Contacts · R'), findsOneWidget);
    expect(find.text('Rafael'), findsOneWidget);
  });
}
