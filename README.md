# [alphabet_scroll_view: ^1.0.0](https://pub.dev/packages/alphabet_scroll_view)

A scrollable list grouped by first letter, with a letter sidebar you can tap or drag to jump to a letter, like the iOS contacts list.

<img width="640" height="505" alt="Screen Recording 2026-12-01 at 14 24 41" src="https://github.com/user-attachments/assets/4813ff24-550e-453b-bbda-f1233070f6ca" />

## Features

- An API shaped like `ListView.builder`: pass an `itemCount`, a `letterOf` and an `itemBuilder`.
- Items are built lazily and can have any height. No `itemExtent` needed.
- Groups items by first letter for you. Items that don't start with a letter go under `#`.
- Optional sticky section headers.
- `AlphabetScrollController` to jump or animate to a letter and to listen to the letter at the top of the list.
- Custom overlay, custom sidebar letters, and haptic feedback when the letter changes.
- Sidebar on either side, following text direction (RTL aware).
- Screen reader support: the sidebar is an adjustable control.

## Installation

```bash
flutter pub add alphabet_scroll_view
```

```dart
import 'package:alphabet_scroll_view/alphabet_scroll_view.dart';
```

### Using an AI coding agent?

Install the [flutter-alphabet-scroll-view](https://github.com/maheshj01/skills/tree/main/skills/flutter-alphabet-scroll-view) skill so your agent (Claude Code, Cursor, Copilot, ...) knows this API, including how to migrate from 0.x:

```bash
npx skills add maheshj01/skills --skill flutter-alphabet-scroll-view
```

## Usage

```dart
AlphabetScrollView.builder(
  itemCount: contacts.length,
  letterOf: (index) => contacts[index].name,
  itemBuilder: (context, index) => ListTile(
    title: Text(contacts[index].name),
  ),
)
```

Groups are shown in alphabet order. Inside a group, items keep the order of their indices, so sort your data first if you want each group sorted.

### Section headers

```dart
AlphabetScrollView.builder(
  // ...
  sectionHeaderBuilder: (context, letter) => Container(
    color: Theme.of(context).colorScheme.surfaceContainerHighest,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    child: Text(letter),
  ),
  stickyHeaders: true, // default; give the header an opaque background
)
```

### Controller

`AlphabetScrollController` extends `ScrollController`, so you can use it anywhere a scroll controller works.

```dart
final controller = AlphabetScrollController();

AlphabetScrollView.builder(controller: controller, /* ... */);

controller.jumpToLetter('M');
await controller.animateToLetter('Q');

ValueListenableBuilder<String?>(
  valueListenable: controller.activeLetter,
  builder: (context, letter, _) => Text('Now showing: $letter'),
);
```

If no item starts with the requested letter, the list scrolls to the next letter that has items.

### Customizing the overlay and the sidebar

```dart
AlphabetScrollView.builder(
  // ...
  overlayBuilder: (context, letter) => CircleAvatar(
    radius: 28,
    child: Text(letter, style: const TextStyle(fontSize: 24)),
  ),
  letterBuilder: (context, letter, state) => Text(
    letter,
    style: TextStyle(
      fontWeight: state == AlphabetLetterState.selected
          ? FontWeight.bold
          : FontWeight.normal,
      color: state == AlphabetLetterState.disabled ? Colors.grey : null,
    ),
  ),
  sidebarAlignment: SidebarAlignment.start,
  showAllLetters: true, // show A-Z even when some letters have no items
  enableHaptics: true,
  onLetterChanged: (letter) => debugPrint('Scrolled to $letter'),
)
```

Return `const SizedBox.shrink()` from `overlayBuilder` to hide the overlay.

### Other alphabets

Pass `alphabet` to group by a different set of letters. Anything that doesn't start with one of them goes under `#`.

```dart
alphabet: const ['А', 'Б', 'В', 'Г', 'Д', /* ... */ '#'],
```

### All items the same height?

Pass `itemExtent`. It's optional, but it makes layout cheaper and jumps exact on the first frame.

## Migrating from 0.x

| 0.x | 1.0 |
| --- | --- |
| `AlphabetScrollView(list: ...)` with `AlphaModel` | `AlphabetScrollView.builder(itemCount: ..., letterOf: ...)` |
| `itemBuilder: (context, index, id)` | `itemBuilder: (context, index)` |
| `itemExtent` (required for scrolling) | Not needed. Optional `itemExtent` for fixed-height items |
| `overlayWidget: (value) => ...` | `overlayBuilder: (context, letter) => ...` |
| `selectedTextStyle` / `unselectedTextStyle` | `letterBuilder: (context, letter, state) => ...` |
| `isAlphabetsFiltered: false` | `showAllLetters: true` |
| `alignment: LetterAlignment.right` | `sidebarAlignment: SidebarAlignment.end` |

Refer to the [complete example](https://github.com/maheshj01/alphabet_scroll_view/blob/master/example/lib/main.dart).

### Contributing

You are welcome to contribute to this package, contribution doesnt necessarily mean sending a pull request it could be

- pointing out bugs/issues
- requesting a new feature
- improving the documentation

If you feel generous and confident send a PR but make sure theres an open issue if not feel free to create one before you send a PR. This helps Identify the problem and helps everyone to stay aligned with the issue :)
