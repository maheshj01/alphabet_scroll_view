part of 'alphabet_scroll_view.dart';

/// A [ScrollController] for [AlphabetScrollView] that can also scroll to a
/// letter and report which letter is currently at the top of the list.
///
/// Because it extends [ScrollController], everything a regular scroll
/// controller offers (`offset`, `addListener`, `jumpTo`, `animateTo`, ...)
/// keeps working.
///
/// ```dart
/// final controller = AlphabetScrollController();
///
/// controller.jumpToLetter('M');
/// controller.animateToLetter('Q');
/// controller.activeLetter.addListener(() {
///   print(controller.activeLetter.value);
/// });
/// ```
class AlphabetScrollController extends ScrollController {
  /// Creates a controller for an [AlphabetScrollView].
  AlphabetScrollController({
    super.initialScrollOffset,
    super.keepScrollOffset,
    super.debugLabel,
    super.onAttach,
    super.onDetach,
  });

  _AlphabetScrollViewState? _view;

  final ValueNotifier<String?> _activeLetter = ValueNotifier<String?>(null);

  /// The letter of the section currently at the top of the list.
  ///
  /// It is `null` until the list has been laid out, and when the list is
  /// empty.
  ValueListenable<String?> get activeLetter => _activeLetter;

  /// The letters that currently have at least one item, in display order.
  List<String> get letters =>
      _view?._sections.map((s) => s.letter).toList(growable: false) ??
      const <String>[];

  /// The index of the first item (as passed to `itemBuilder`) in the section
  /// for [letter], or `null` if no item starts with that letter.
  int? indexOfLetter(String letter) {
    final view = _view;
    if (view == null) return null;
    return view._sectionByLetter[view._normalize(letter)]?.indices.first;
  }

  /// Immediately scrolls so the section for [letter] is at the top.
  ///
  /// If no item starts with [letter], the closest following letter that has
  /// items is used instead (the last section if there is none), which matches
  /// the iOS contacts list.
  void jumpToLetter(String letter) {
    assert(_view != null,
        'AlphabetScrollController is not attached to an AlphabetScrollView.');
    final view = _view;
    if (view == null) return;
    final target = view._resolve(view._normalize(letter));
    if (target != null) view._jumpTo(target);
  }

  /// Animates the list so the section for [letter] is at the top.
  ///
  /// See [jumpToLetter] for how a letter without items is handled.
  Future<void> animateToLetter(
    String letter, {
    Duration duration = const Duration(milliseconds: 300),
    Curve curve = Curves.easeInOut,
  }) {
    assert(_view != null,
        'AlphabetScrollController is not attached to an AlphabetScrollView.');
    final view = _view;
    if (view == null) return Future<void>.value();
    final target = view._resolve(view._normalize(letter));
    if (target == null) return Future<void>.value();
    return view._animateTo(target, duration, curve);
  }

  @override
  void dispose() {
    _activeLetter.dispose();
    super.dispose();
  }
}
