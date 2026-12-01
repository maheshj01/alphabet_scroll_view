part of 'alphabet_scroll_view.dart';

/// The vertical strip of letters. It reports the letter under the pointer
/// while the user taps or drags on it.
class _AlphabetSidebar extends StatelessWidget {
  const _AlphabetSidebar({
    super.key,
    required this.letters,
    required this.enabledLetters,
    required this.selection,
    required this.selectedLetter,
    required this.letterBuilder,
    required this.width,
    required this.maxLetterExtent,
    required this.semanticsLabel,
    required this.onSelect,
    required this.onRelease,
    required this.onStep,
  });

  final List<String> letters;
  final Set<String> enabledLetters;

  /// Rebuilds the sidebar when the highlighted letter may have changed.
  final Listenable selection;
  final String? Function() selectedLetter;
  final AlphabetLetterBuilder letterBuilder;
  final double width;
  final double maxLetterExtent;
  final String semanticsLabel;

  /// Called with the touched letter and the vertical center of that letter,
  /// in this widget's coordinate space.
  final void Function(String letter, double centerY) onSelect;
  final VoidCallback onRelease;
  final void Function(int delta) onStep;

  @override
  Widget build(BuildContext context) {
    if (letters.isEmpty) return SizedBox(width: width);

    return LayoutBuilder(builder: (context, constraints) {
      final count = letters.length;
      final extent = math.min(maxLetterExtent, constraints.maxHeight / count);
      final top = (constraints.maxHeight - extent * count) / 2;

      void handle(Offset localPosition) {
        final index =
            ((localPosition.dy - top) / extent).floor().clamp(0, count - 1);
        onSelect(letters[index], top + extent * (index + 0.5));
      }

      return ListenableBuilder(
        listenable: selection,
        builder: (context, _) {
          final selected = selectedLetter();
          return Semantics(
            container: true,
            label: semanticsLabel,
            value: selected,
            increasedValue: selected == null ? null : _neighbor(selected, 1),
            decreasedValue: selected == null ? null : _neighbor(selected, -1),
            onIncrease: selected == null ? null : () => onStep(1),
            onDecrease: selected == null ? null : () => onStep(-1),
            child: ExcludeSemantics(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onVerticalDragDown: (d) => handle(d.localPosition),
                onVerticalDragUpdate: (d) => handle(d.localPosition),
                onVerticalDragEnd: (_) => onRelease(),
                onVerticalDragCancel: onRelease,
                child: SizedBox(
                  width: width,
                  height: constraints.maxHeight,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (final letter in letters)
                        SizedBox(
                          height: extent,
                          width: width,
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: letterBuilder(
                                context,
                                letter,
                                !enabledLetters.contains(letter)
                                    ? AlphabetLetterState.disabled
                                    : letter == selected
                                        ? AlphabetLetterState.selected
                                        : AlphabetLetterState.idle,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      );
    });
  }

  /// The nearest enabled letter in direction [delta] from [letter], or
  /// [letter] itself at either end.
  String _neighbor(String letter, int delta) {
    for (var i = letters.indexOf(letter) + delta;
        i >= 0 && i < letters.length;
        i += delta) {
      if (enabledLetters.contains(letters[i])) return letters[i];
    }
    return letter;
  }
}

Widget _defaultLetterBuilder(
  BuildContext context,
  String letter,
  AlphabetLetterState state,
) {
  final theme = Theme.of(context);
  final colors = theme.colorScheme;
  final base = theme.textTheme.labelSmall ?? const TextStyle(fontSize: 11);
  return Text(
    letter,
    style: base.copyWith(
      fontWeight: state == AlphabetLetterState.selected
          ? FontWeight.w800
          : FontWeight.w600,
      color: switch (state) {
        AlphabetLetterState.selected => colors.primary,
        AlphabetLetterState.idle => colors.onSurfaceVariant,
        AlphabetLetterState.disabled =>
          colors.onSurface.withValues(alpha: 0.38),
      },
    ),
  );
}

Widget _defaultOverlayBuilder(BuildContext context, String letter) {
  final theme = Theme.of(context);
  final colors = theme.colorScheme;
  return Container(
    width: 56,
    height: 56,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: colors.primary,
      shape: BoxShape.circle,
      boxShadow: const [
        BoxShadow(
            color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 2)),
      ],
    ),
    child: Text(
      letter,
      style: (theme.textTheme.headlineSmall ?? const TextStyle(fontSize: 24))
          .copyWith(color: colors.onPrimary, fontWeight: FontWeight.w600),
    ),
  );
}
