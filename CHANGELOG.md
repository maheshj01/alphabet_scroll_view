## v1.0.0 - 2026-12-01

The API now works like `ListView.builder` ([#12](https://github.com/maheshj01/alphabet_scroll_view/issues/12)). This is a breaking change. See "Migrating from 0.x" in the README.

```dart
AlphabetScrollView.builder(
  itemCount: names.length,
  letterOf: (index) => names[index],
  itemBuilder: (context, index) => Text(names[index]),
)
```

**Breaking**

- Use `AlphabetScrollView.builder` instead of `AlphabetScrollView(list: ...)`. `AlphaModel` is removed.
- `itemExtent` is no longer needed. Items can have any height.
- Renamed: `overlayWidget` → `overlayBuilder`, `isAlphabetsFiltered` → `showAllLetters`, `alignment` → `sidebarAlignment`.
- `selectedTextStyle` and `unselectedTextStyle` are replaced by `letterBuilder`.
- Requires Flutter 3.27 or later.

**New**

- `AlphabetScrollController` to jump to a letter and listen to the current letter.
- Sticky section headers with `sectionHeaderBuilder`.
- Haptic feedback when the letter changes.
- Dark mode, right-to-left and screen reader support.

<!-- ## [0.4.0] - 1 April 2021

- Improve overlay widget positioning.
- renamed the "waterMark" property to "overlayWidget" -->

## v0.3.2 - 2021-10-07

- update docs and dependencies

## v0.3.1 - 1 April 2021

- adds support for alphabet styling

## v0.3.0 - 1 April 2021

- Migrate to Null safety.

## v0.2.0 - 24 Jan 2021

Adds Support to

- align Alphabet List on left or Right
- show custom overlay Widget when input in contact with the alphabet List.
- improved Scroll Accuracy
- minor fixes

## [0.1.0] - 20 Jan 2021

- Initial Release.
