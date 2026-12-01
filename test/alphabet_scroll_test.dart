import 'package:alphabet_scroll_view/alphabet_scroll_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _sidebarKey = ValueKey<String>('alphabet_scroll_view.sidebar');

/// Ten items for every letter A–Z, with varying heights.
final List<String> _names = [
  for (final letter in kDefaultAlphabet.take(26))
    for (var i = 0; i < 10; i++) '$letter item $i',
];

double _heightOf(int index) => 40.0 + (index % 5) * 15;

Finder _sidebarLetter(String letter) => find.descendant(
      of: find.byKey(_sidebarKey),
      matching: find.text(letter),
    );

Widget _app({
  List<String>? names,
  AlphabetScrollController? controller,
  bool showAllLetters = false,
  SidebarAlignment alignment = SidebarAlignment.end,
  TextDirection textDirection = TextDirection.ltr,
  bool headers = true,
  ValueChanged<String>? onLetterChanged,
  bool enableHaptics = true,
  double? itemExtent,
}) {
  final items = names ?? _names;
  return MaterialApp(
    home: Directionality(
      textDirection: textDirection,
      child: Scaffold(
        body: AlphabetScrollView.builder(
          itemCount: items.length,
          letterOf: (i) => items[i],
          controller: controller,
          showAllLetters: showAllLetters,
          sidebarAlignment: alignment,
          onLetterChanged: onLetterChanged,
          enableHaptics: enableHaptics,
          itemExtent: itemExtent,
          sectionHeaderBuilder: headers
              ? (context, letter) => Container(
                    color: Colors.white,
                    height: 30,
                    child: Text('Header $letter'),
                  )
              : null,
          itemBuilder: (context, i) => SizedBox(
            height: itemExtent ?? _heightOf(i),
            child: Text(items[i]),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('groups unsorted items and shows only letters with items',
      (tester) async {
    await tester.pumpWidget(_app(
      names: ['cat', 'Banana', 'apple', 'Cherry', '42 things', 'Émile'],
    ));

    for (final letter in ['A', 'B', 'C', '#']) {
      expect(_sidebarLetter(letter), findsOneWidget);
    }
    expect(_sidebarLetter('D'), findsNothing);

    // Groups are in alphabet order with `#` last, items keep their order.
    final order = ['apple', 'Banana', 'cat', 'Cherry', '42 things', 'Émile']
        .map((t) => tester.getTopLeft(find.text(t)).dy)
        .toList();
    expect(order, orderedEquals([...order]..sort()));
  });

  testWidgets('showAllLetters shows every letter of the alphabet',
      (tester) async {
    await tester
        .pumpWidget(_app(names: ['apple', 'zebra'], showAllLetters: true));
    for (final letter in kDefaultAlphabet) {
      expect(_sidebarLetter(letter), findsOneWidget);
    }
  });

  testWidgets('tapping a letter puts its section at the top', (tester) async {
    final letters = <String>[];
    await tester.pumpWidget(_app(onLetterChanged: letters.add));

    for (final letter in ['Q', 'Z', 'C', 'M']) {
      await tester.tap(_sidebarLetter(letter));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('Header $letter')).dy,
          moreOrLessEquals(0, epsilon: 1));
      expect(find.text('$letter item 0'), findsOneWidget);
    }
    expect(letters, ['Q', 'Z', 'C', 'M']);
  });

  testWidgets('tapping a letter without items jumps to the next letter',
      (tester) async {
    final letters = <String>[];
    await tester.pumpWidget(_app(
      names: [
        for (final n in _names)
          if (!n.startsWith('M')) n
      ],
      showAllLetters: true,
      onLetterChanged: letters.add,
    ));

    await tester.tap(_sidebarLetter('M'));
    await tester.pumpAndSettle();
    expect(letters, ['N']);
    expect(tester.getTopLeft(find.text('Header N')).dy,
        moreOrLessEquals(0, epsilon: 1));
  });

  testWidgets(
      'dragging along the sidebar selects letters in order and shows '
      'the overlay', (tester) async {
    final letters = <String>[];
    await tester.pumpWidget(_app(onLetterChanged: letters.add));

    final start = tester.getCenter(_sidebarLetter('A'));
    final end = tester.getCenter(_sidebarLetter('E'));
    final gesture = await tester.startGesture(start);
    await tester.pump();
    for (var i = 1; i <= 8; i++) {
      await gesture.moveTo(Offset.lerp(start, end, i / 8)!);
      await tester.pump();
    }

    // The default overlay shows the touched letter next to the sidebar.
    expect(find.text('E'), findsNWidgets(2));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.text('E'), findsOneWidget);

    expect(letters, ['A', 'B', 'C', 'D', 'E']);
    expect(tester.getTopLeft(find.text('Header E')).dy,
        moreOrLessEquals(0, epsilon: 1));
  });

  testWidgets('controller jumps, animates and reports the active letter',
      (tester) async {
    final controller = AlphabetScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(_app(controller: controller));
    await tester.pump();

    expect(controller.activeLetter.value, 'A');
    expect(controller.letters, kDefaultAlphabet.take(26));
    expect(controller.indexOfLetter('c'), 20);
    expect(controller.indexOfLetter('#'), isNull);

    controller.jumpToLetter('t');
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Header T')).dy,
        moreOrLessEquals(0, epsilon: 1));
    expect(controller.activeLetter.value, 'T');

    final done = controller.animateToLetter('F');
    await tester.pumpAndSettle();
    await done;
    expect(tester.getTopLeft(find.text('Header F')).dy,
        moreOrLessEquals(0, epsilon: 1));
    expect(controller.activeLetter.value, 'F');

    // Regular scrolling updates the active letter too.
    controller.jumpTo(0);
    await tester.pump();
    await tester.pump();
    expect(controller.activeLetter.value, 'A');
  });

  testWidgets('jumps are exact with itemExtent and without headers',
      (tester) async {
    final controller = AlphabetScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
        _app(controller: controller, itemExtent: 50, headers: false));

    controller.jumpToLetter('K');
    await tester.pump();
    expect(controller.offset, 10 * 10 * 50.0);
    expect(tester.getTopLeft(find.text('K item 0')).dy, 0);
  });

  testWidgets('sticky header stays pinned while its section scrolls',
      (tester) async {
    final controller = AlphabetScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(_app(controller: controller));

    controller.jumpTo(100);
    await tester.pump();
    expect(tester.getTopLeft(find.text('Header A')).dy, 0);
  });

  testWidgets('sidebar follows alignment and text direction', (tester) async {
    Future<double> sidebarLeft(SidebarAlignment a, TextDirection d) async {
      await tester.pumpWidget(_app(alignment: a, textDirection: d));
      return tester.getTopLeft(find.byKey(_sidebarKey)).dx;
    }

    final width = tester.view.physicalSize.width / tester.view.devicePixelRatio;
    expect(
        await sidebarLeft(SidebarAlignment.end, TextDirection.ltr), width - 24);
    expect(await sidebarLeft(SidebarAlignment.start, TextDirection.ltr), 0);
    expect(await sidebarLeft(SidebarAlignment.end, TextDirection.rtl), 0);
    expect(await sidebarLeft(SidebarAlignment.start, TextDirection.rtl),
        width - 24);
  });

  testWidgets('updates when the item count changes', (tester) async {
    await tester.pumpWidget(_app(names: ['apple', 'banana']));
    expect(_sidebarLetter('C'), findsNothing);

    await tester.pumpWidget(_app(names: ['apple', 'banana', 'cherry']));
    expect(_sidebarLetter('C'), findsOneWidget);
    expect(find.text('cherry'), findsOneWidget);

    await tester.pumpWidget(_app(names: []));
    expect(_sidebarLetter('A'), findsNothing);
  });

  testWidgets('plays a selection haptic when the touched letter changes',
      (tester) async {
    final calls = <String?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          calls.add(call.arguments as String?);
        }
        return null;
      },
    );
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));

    await tester.pumpWidget(_app());
    await tester.tap(_sidebarLetter('B'));
    await tester.pumpAndSettle();
    expect(calls, ['HapticFeedbackType.selectionClick']);

    await tester.pumpWidget(_app(enableHaptics: false));
    await tester.tap(_sidebarLetter('C'));
    await tester.pumpAndSettle();
    expect(calls, hasLength(1));
  });
}
