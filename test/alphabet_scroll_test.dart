import 'package:alphabet_scroll_view/alphabet_scroll_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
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

double _topOf(WidgetTester tester, String text) =>
    tester.getTopLeft(find.text(text)).dy;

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
  EdgeInsetsGeometry? padding,
  bool stickyHeaders = true,
  AlphabetWidgetBuilder? overlayBuilder,
  AlphabetLetterBuilder? letterBuilder,
  List<String> alphabet = kDefaultAlphabet,
  double maxLetterExtent = 20,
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
          padding: padding,
          stickyHeaders: stickyHeaders,
          overlayBuilder: overlayBuilder,
          letterBuilder: letterBuilder,
          alphabet: alphabet,
          maxLetterExtent: maxLetterExtent,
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

  group('controller lifecycle', () {
    testWidgets('switching controllers detaches the old one', (tester) async {
      final first = AlphabetScrollController();
      final second = AlphabetScrollController();
      addTearDown(first.dispose);
      addTearDown(second.dispose);

      await tester.pumpWidget(_app(controller: first));
      await tester.pump();
      expect(first.letters, hasLength(26));

      await tester.pumpWidget(_app(controller: second));
      await tester.pump();
      expect(first.letters, isEmpty);
      expect(first.hasClients, isFalse);
      expect(second.letters, hasLength(26));

      second.jumpToLetter('K');
      await tester.pumpAndSettle();
      expect(_topOf(tester, 'Header K'), moreOrLessEquals(0, epsilon: 1));
      expect(second.activeLetter.value, 'K');

      // Back to the view's own controller.
      await tester.pumpWidget(_app());
      await tester.pump();
      expect(second.letters, isEmpty);
      expect(second.hasClients, isFalse);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a controller that outlives its view is detached',
        (tester) async {
      final controller = AlphabetScrollController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(_app(controller: controller));
      await tester.pump();
      await tester.pumpWidget(const SizedBox());
      await tester.pump();

      expect(controller.letters, isEmpty);
      expect(controller.indexOfLetter('A'), isNull);

      // It can be attached to a new view afterwards.
      await tester.pumpWidget(_app(controller: controller));
      await tester.pump();
      expect(controller.letters, hasLength(26));
      expect(tester.takeException(), isNull);
    });

    testWidgets('asserts when the controller is not attached', (tester) async {
      final controller = AlphabetScrollController();
      addTearDown(controller.dispose);
      expect(() => controller.jumpToLetter('A'), throwsAssertionError);
      expect(() => controller.animateToLetter('A'), throwsAssertionError);
    });

    testWidgets('asserts when one controller is used by two views',
        (tester) async {
      final controller = AlphabetScrollController();
      addTearDown(controller.dispose);
      Widget view() => Expanded(
            child: AlphabetScrollView.builder(
              controller: controller,
              itemCount: 2,
              letterOf: (i) => ['apple', 'banana'][i],
              itemBuilder: (context, i) => const SizedBox(height: 40),
            ),
          );

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: Column(children: [view(), view()])),
      ));
      final error = tester.takeException();
      expect(error, isAssertionError);
      expect('$error', contains('only be used by one AlphabetScrollView'));
    });
  });

  group('scrolling edge cases', () {
    testWidgets('a cancelled drag hides the overlay', (tester) async {
      await tester.pumpWidget(_app(
        overlayBuilder: (context, letter) => Text('overlay $letter'),
      ));

      final gesture = await tester.startGesture(
        tester.getCenter(_sidebarLetter('A')),
      );
      await tester.pump();
      await gesture.moveTo(tester.getCenter(_sidebarLetter('C')));
      await tester.pump();
      expect(find.text('overlay C'), findsOneWidget);

      await gesture.cancel();
      await tester.pumpAndSettle();
      expect(find.textContaining('overlay'), findsNothing);
    });

    testWidgets('jumping to short sections at the end stops at the end',
        (tester) async {
      final controller = AlphabetScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(_app(
        controller: controller,
        names: [
          for (final n in _names)
            if (!n.startsWith('Y') && !n.startsWith('Z')) n,
          'Y only',
          'Z only',
        ],
      ));

      await tester.tap(_sidebarLetter('Z'));
      await tester.pumpAndSettle();

      final position = controller.position;
      expect(position.pixels, position.maxScrollExtent);
      expect(find.text('Z only'), findsOneWidget);
      final listBottom = tester.getBottomLeft(find.byType(CustomScrollView)).dy;
      expect(tester.getBottomLeft(find.text('Z only')).dy,
          moreOrLessEquals(listBottom, epsilon: 1));
    });

    testWidgets('a new jump during an animation wins', (tester) async {
      final controller = AlphabetScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(_app(controller: controller));

      final animation = controller.animateToLetter(
        'Z',
        duration: const Duration(seconds: 1),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      controller.jumpToLetter('C');
      await tester.pumpAndSettle();
      await animation;

      expect(_topOf(tester, 'Header C'), moreOrLessEquals(0, epsilon: 1));
      expect(controller.activeLetter.value, 'C');
    });

    testWidgets('activeLetter follows the user scrolling the list',
        (tester) async {
      final controller = AlphabetScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(_app(controller: controller));

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -3000));
      await tester.pumpAndSettle();

      final active = controller.activeLetter.value!;
      expect(active, isNot('A'));
      // The active letter's sticky header is the one pinned at the top.
      expect(_topOf(tester, 'Header $active'), 0);
    });

    testWidgets('onLetterChanged ignores jumps made from code and scrolling',
        (tester) async {
      final controller = AlphabetScrollController();
      addTearDown(controller.dispose);
      final letters = <String>[];
      await tester.pumpWidget(
        _app(controller: controller, onLetterChanged: letters.add),
      );

      controller.jumpToLetter('K');
      await tester.pumpAndSettle();
      final animation = controller.animateToLetter('P');
      await tester.pumpAndSettle();
      await animation;
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -500));
      await tester.pumpAndSettle();

      expect(letters, isEmpty);
    });
  });

  group('layout options', () {
    testWidgets('padding insets the list but not jumps to later letters',
        (tester) async {
      final controller = AlphabetScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(_app(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(10, 50, 20, 40),
      ));

      final list = tester.getRect(find.byType(CustomScrollView));
      expect(_topOf(tester, 'Header A'), list.top + 50);
      expect(tester.getTopLeft(find.text('A item 0')).dx, list.left + 10);
      final item = find
          .ancestor(of: find.text('A item 0'), matching: find.byType(SizedBox))
          .first;
      expect(tester.getTopRight(item).dx, list.right - 20);

      controller.jumpToLetter('K');
      await tester.pumpAndSettle();
      expect(_topOf(tester, 'Header K'), moreOrLessEquals(0, epsilon: 1));

      // The first letter goes back to the very top, padding included.
      controller.jumpToLetter('A');
      await tester.pumpAndSettle();
      expect(controller.offset, 0);
      expect(_topOf(tester, 'Header A'), list.top + 50);

      // The end of a lazy list is only known once it has been built.
      controller.jumpToLetter('Z');
      await tester.pumpAndSettle();
      controller.jumpTo(controller.position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(tester.getBottomLeft(find.text('Z item 9')).dy,
          moreOrLessEquals(list.bottom - 40, epsilon: 1));
    });

    testWidgets('non-sticky headers scroll away with their section',
        (tester) async {
      final controller = AlphabetScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _app(controller: controller, stickyHeaders: false),
      );

      controller.jumpTo(10);
      await tester.pump();
      expect(_topOf(tester, 'Header A'), -10);
    });

    testWidgets('a short sidebar shrinks letters and still maps taps',
        (tester) async {
      tester.view.physicalSize = const Size(800, 300);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final letters = <String>[];
      await tester.pumpWidget(_app(onLetterChanged: letters.add));

      final sidebar = tester.getRect(find.byKey(_sidebarKey));
      final extent = sidebar.height / 26;
      var previousBottom = sidebar.top;
      for (final letter in kDefaultAlphabet.take(26)) {
        final rect = tester.getRect(_sidebarLetter(letter));
        expect(rect.top, greaterThanOrEqualTo(previousBottom - 0.01));
        expect(rect.height, lessThanOrEqualTo(extent + 0.01));
        previousBottom = rect.bottom;
      }
      expect(previousBottom, lessThanOrEqualTo(sidebar.bottom + 0.01));

      for (final letter in ['T', 'B', 'X']) {
        await tester.tap(_sidebarLetter(letter));
        await tester.pumpAndSettle();
      }
      expect(letters, ['T', 'B', 'X']);
    });

    testWidgets('maxLetterExtent: infinity spreads letters over the height',
        (tester) async {
      await tester.pumpWidget(_app(maxLetterExtent: double.infinity));

      final sidebar = tester.getRect(find.byKey(_sidebarKey));
      final extent = sidebar.height / 26;
      expect(tester.getCenter(_sidebarLetter('A')).dy,
          moreOrLessEquals(sidebar.top + extent / 2, epsilon: 1));
      expect(tester.getCenter(_sidebarLetter('Z')).dy,
          moreOrLessEquals(sidebar.bottom - extent / 2, epsilon: 1));
    });

    testWidgets('the overlay sits on the list side of the sidebar in RTL',
        (tester) async {
      await tester.pumpWidget(_app(
        textDirection: TextDirection.rtl,
        overlayBuilder: (context, letter) => Text('overlay $letter'),
      ));

      final sidebar = tester.getRect(find.byKey(_sidebarKey));
      final gesture = await tester.startGesture(
        tester.getCenter(_sidebarLetter('B')),
      );
      await tester.pump();

      final overlay = tester.getRect(find.text('overlay B'));
      expect(sidebar.left, 0);
      expect(overlay.left, greaterThanOrEqualTo(sidebar.right));
      expect(
          overlay.center.dy,
          moreOrLessEquals(tester.getCenter(_sidebarLetter('B')).dy,
              epsilon: 1));
      await gesture.up();
    });
  });

  group('builders and grouping', () {
    testWidgets('letterBuilder gets idle, selected and disabled states',
        (tester) async {
      await tester.pumpWidget(_app(
        names: ['apple', 'banana', 'cherry'],
        showAllLetters: true,
        letterBuilder: (context, letter, state) =>
            Text('$letter:${state.name}'),
      ));
      await tester.pump();

      // Without a touch, the letter at the top of the list is selected.
      expect(find.text('A:selected'), findsOneWidget);
      expect(find.text('B:idle'), findsOneWidget);
      expect(find.text('C:idle'), findsOneWidget);
      expect(find.text('M:disabled'), findsOneWidget);
      expect(find.text('#:disabled'), findsOneWidget);

      final gesture = await tester.startGesture(
        tester.getCenter(find.text('C:idle')),
      );
      await tester.pump();
      expect(find.text('C:selected'), findsOneWidget);
      expect(find.text('A:idle'), findsOneWidget);
      await gesture.up();
      await tester.pumpAndSettle();
    });

    testWidgets('overlayBuilder replaces the default overlay', (tester) async {
      await tester.pumpWidget(_app(
        overlayBuilder: (context, letter) => Text('overlay $letter'),
      ));

      final gesture = await tester.startGesture(
        tester.getCenter(_sidebarLetter('D')),
      );
      await tester.pump();
      expect(find.text('overlay D'), findsOneWidget);
      // The default overlay would add a second 'D'.
      expect(find.text('D'), findsOneWidget);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(find.text('overlay D'), findsNothing);
    });

    testWidgets('groups by a custom alphabet', (tester) async {
      await tester.pumpWidget(_app(
        names: ['борис', 'анна', 'Вера', 'Bob', 'алексей'],
        alphabet: const ['А', 'Б', 'В', '#'],
      ));

      for (final letter in ['А', 'Б', 'В', '#']) {
        expect(_sidebarLetter(letter), findsOneWidget);
      }
      final order = ['анна', 'алексей', 'борис', 'Вера', 'Bob']
          .map((t) => _topOf(tester, t))
          .toList();
      expect(order, orderedEquals([...order]..sort()));
    });

    testWidgets('empty and blank labels go under #', (tester) async {
      final controller = AlphabetScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(_app(
        controller: controller,
        names: ['', '  apple', ' ', '1x'],
      ));
      await tester.pump();

      expect(controller.letters, ['A', '#']);
      expect(controller.indexOfLetter('A'), 1);
      expect(controller.indexOfLetter('#'), 0);
    });

    testWidgets('an empty list builds and ignores controller jumps',
        (tester) async {
      final controller = AlphabetScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(_app(controller: controller, names: []));
      await tester.pump();

      expect(controller.letters, isEmpty);
      expect(controller.activeLetter.value, isNull);
      controller.jumpToLetter('A');
      await controller.animateToLetter('B');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('screen readers can step through letters', (tester) async {
    final semantics = tester.ensureSemantics();
    final controller = AlphabetScrollController();
    addTearDown(controller.dispose);
    final letters = <String>[];
    await tester.pumpWidget(
      _app(controller: controller, onLetterChanged: letters.add),
    );
    await tester.pump();

    final sidebar = find.bySemanticsLabel('Alphabet index');
    expect(
      tester.getSemantics(sidebar),
      isSemantics(
        label: 'Alphabet index',
        value: 'A',
        increasedValue: 'B',
        decreasedValue: 'A',
        hasIncreaseAction: true,
        hasDecreaseAction: true,
      ),
    );

    tester.semantics.performAction(
      find.semantics.byLabel('Alphabet index'),
      SemanticsAction.increase,
    );
    await tester.pumpAndSettle();
    expect(controller.activeLetter.value, 'B');
    expect(_topOf(tester, 'Header B'), moreOrLessEquals(0, epsilon: 1));
    expect(
      tester.getSemantics(sidebar),
      isSemantics(value: 'B', increasedValue: 'C', decreasedValue: 'A'),
    );

    tester.semantics.performAction(
      find.semantics.byLabel('Alphabet index'),
      SemanticsAction.decrease,
    );
    await tester.pumpAndSettle();
    expect(controller.activeLetter.value, 'A');
    expect(letters, ['B', 'A']);

    semantics.dispose();
  });
}
