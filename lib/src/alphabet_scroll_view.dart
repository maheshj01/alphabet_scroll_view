import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

part 'alphabet_scroll_controller.dart';
part 'alphabet_sidebar.dart';

/// The letters shown by default: `A`–`Z`, then `#` for everything else.
const List<String> kDefaultAlphabet = [
  'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J', 'K', 'L', 'M', //
  'N', 'O', 'P', 'Q', 'R', 'S', 'T', 'U', 'V', 'W', 'X', 'Y', 'Z', '#',
];

/// The letter that items are grouped under when their first character is not
/// part of [AlphabetScrollView.alphabet].
const String kFallbackLetter = '#';

/// Which side of the list the letter sidebar is placed on.
///
/// `start` and `end` follow the ambient [Directionality], so `end` is the
/// right side in left-to-right layouts and the left side in right-to-left
/// layouts.
enum SidebarAlignment {
  /// The leading edge (left in LTR, right in RTL).
  start,

  /// The trailing edge (right in LTR, left in RTL). The default.
  end,
}

/// The state of one letter in the sidebar, passed to
/// [AlphabetScrollView.letterBuilder].
enum AlphabetLetterState {
  /// The letter has items and is not selected.
  idle,

  /// The letter is under the user's finger, or, when the sidebar is not being
  /// touched, its section is at the top of the list.
  selected,

  /// No item starts with this letter. Only happens when
  /// [AlphabetScrollView.showAllLetters] is `true`.
  disabled,
}

/// Builds one letter of the sidebar.
typedef AlphabetLetterBuilder = Widget Function(
  BuildContext context,
  String letter,
  AlphabetLetterState state,
);

/// Builds a widget for a letter, used for the overlay and section headers.
typedef AlphabetWidgetBuilder = Widget Function(
  BuildContext context,
  String letter,
);

/// A scrollable list grouped by first letter, with a letter sidebar you can
/// tap or drag to jump to a letter, like the iOS contacts list.
///
/// ```dart
/// AlphabetScrollView.builder(
///   itemCount: contacts.length,
///   letterOf: (index) => contacts[index].name,
///   itemBuilder: (context, index) => ListTile(
///     title: Text(contacts[index].name),
///   ),
/// )
/// ```
///
/// Items are grouped by the first character of [letterOf], upper-cased. Items
/// whose first character is not in [alphabet] are grouped under `#`. Groups
/// are shown in [alphabet] order; inside a group, items keep the order of
/// their indices, so sort your data first if you want each group sorted.
///
/// Items are built lazily and can have any height. Jumping to a letter works
/// without knowing item heights; pass [itemExtent] when every item has the
/// same height to make jumps exact on the first frame.
class AlphabetScrollView extends StatefulWidget {
  /// Creates a list of [itemCount] items grouped by the first letter of
  /// [letterOf].
  const AlphabetScrollView.builder({
    super.key,
    required this.itemCount,
    required this.letterOf,
    required this.itemBuilder,
    this.controller,
    this.sectionHeaderBuilder,
    this.stickyHeaders = true,
    this.overlayBuilder,
    this.letterBuilder,
    this.sidebarAlignment = SidebarAlignment.end,
    this.sidebarWidth = 24,
    this.maxLetterExtent = 20,
    this.alphabet = kDefaultAlphabet,
    this.showAllLetters = false,
    this.enableHaptics = true,
    this.onLetterChanged,
    this.physics,
    this.padding,
    this.itemExtent,
    this.keyboardDismissBehavior = ScrollViewKeyboardDismissBehavior.manual,
    this.semanticsLabel = 'Alphabet index',
  })  : assert(itemCount >= 0),
        assert(itemExtent == null || itemExtent > 0),
        assert(sidebarWidth > 0),
        assert(maxLetterExtent > 0);

  /// The number of items in the list.
  final int itemCount;

  /// Returns the text item `index` is grouped by, usually its display name.
  ///
  /// Only the first character is used.
  final String Function(int index) letterOf;

  /// Builds the item at `index`, like [ListView.builder].
  final NullableIndexedWidgetBuilder itemBuilder;

  /// Controls scrolling, jumps to letters and reports the active letter.
  ///
  /// If `null`, the widget creates its own.
  final AlphabetScrollController? controller;

  /// Builds a header at the top of each letter's group. No headers are shown
  /// when `null`.
  ///
  /// When [stickyHeaders] is `true` the header stays pinned while its group
  /// scrolls, so give it an opaque background.
  final AlphabetWidgetBuilder? sectionHeaderBuilder;

  /// Whether section headers stay pinned at the top while their group
  /// scrolls. Defaults to `true`.
  final bool stickyHeaders;

  /// Builds the indicator shown next to the sidebar while it is touched.
  ///
  /// Defaults to a filled circle with the letter. Return
  /// `const SizedBox.shrink()` to hide it.
  final AlphabetWidgetBuilder? overlayBuilder;

  /// Builds each letter in the sidebar. Defaults to a small label that uses
  /// the theme's colors.
  final AlphabetLetterBuilder? letterBuilder;

  /// Which side of the list the sidebar is on. Defaults to
  /// [SidebarAlignment.end].
  final SidebarAlignment sidebarAlignment;

  /// The width of the sidebar. Defaults to 24.
  final double sidebarWidth;

  /// The largest height a letter in the sidebar can take. Letters shrink to
  /// fit when the sidebar is shorter than `letters × maxLetterExtent`.
  final double maxLetterExtent;

  /// The letters items can be grouped under, in display order.
  ///
  /// Defaults to [kDefaultAlphabet] (`A`–`Z`, `#`). Items whose first
  /// character is not in this list are grouped under `#`.
  final List<String> alphabet;

  /// Whether the sidebar shows every letter of [alphabet], including letters
  /// with no items, which are shown as [AlphabetLetterState.disabled].
  ///
  /// Defaults to `false`: only letters with items are shown.
  final bool showAllLetters;

  /// Whether to play a selection haptic when the touched letter changes.
  final bool enableHaptics;

  /// Called when the user selects a letter on the sidebar, with the letter the
  /// list scrolled to.
  final ValueChanged<String>? onLetterChanged;

  /// How the list responds to user input. See [ScrollView.physics].
  final ScrollPhysics? physics;

  /// Space around the list content (not around the sidebar).
  final EdgeInsetsGeometry? padding;

  /// The height of every item, if they all have the same height.
  ///
  /// Optional. When set, items are laid out with a fixed extent, which is
  /// faster and makes jumps exact without a correction pass.
  final double? itemExtent;

  /// See [ScrollView.keyboardDismissBehavior].
  final ScrollViewKeyboardDismissBehavior keyboardDismissBehavior;

  /// The label screen readers announce for the sidebar.
  final String semanticsLabel;

  @override
  State<AlphabetScrollView> createState() => _AlphabetScrollViewState();
}

class _Section {
  _Section(this.letter, this.key);

  final String letter;
  final GlobalKey key;
  final List<int> indices = [];
}

class _Touch {
  const _Touch(this.letter, this.y);

  final String letter;
  final double y;
}

/// How many times a jump re-measures and corrects itself after the first
/// frame, to account for estimated heights of groups that were never built.
const int _maxJumpCorrections = 4;

class _AlphabetScrollViewState extends State<AlphabetScrollView> {
  AlphabetScrollController? _internalController;
  AlphabetScrollController get _controller =>
      widget.controller ?? _internalController!;

  List<_Section> _sections = const [];
  Map<String, _Section> _sectionByLetter = const {};
  final Map<String, GlobalKey> _keys = {};
  late Set<String> _alphabetSet;
  late Map<String, int> _order;

  final ValueNotifier<_Touch?> _touch = ValueNotifier<_Touch?>(null);
  String? _lastTarget;
  String? _pendingLetter;
  bool _activeUpdateScheduled = false;

  @override
  void initState() {
    super.initState();
    if (widget.controller == null) {
      _internalController = AlphabetScrollController();
    }
    _attach(_controller);
    _computeSections();
  }

  @override
  void didUpdateWidget(AlphabetScrollView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldController = oldWidget.controller ?? _internalController!;
    if (widget.controller != oldWidget.controller) {
      _detach(oldController);
      if (widget.controller == null) {
        _internalController ??= AlphabetScrollController();
      }
      _attach(_controller);
    }
    // `letterOf` is usually a closure over the caller's data, so there is no
    // cheap way to tell whether the data changed. Regrouping is a single pass
    // over the labels, so redo it on every update.
    _computeSections();
  }

  @override
  void dispose() {
    _detach(_controller);
    _internalController?.dispose();
    _touch.dispose();
    super.dispose();
  }

  void _attach(AlphabetScrollController controller) {
    assert(
      controller._view == null || controller._view == this,
      'An AlphabetScrollController can only be used by one '
      'AlphabetScrollView at a time.',
    );
    controller._view = this;
    controller.addListener(_scheduleActiveLetterUpdate);
    _scheduleActiveLetterUpdate();
  }

  void _detach(AlphabetScrollController controller) {
    controller.removeListener(_scheduleActiveLetterUpdate);
    if (controller._view == this) controller._view = null;
  }

  // ---------------------------------------------------------------------------
  // Grouping

  String _normalize(String label) {
    final trimmed = label.trimLeft();
    if (trimmed.isEmpty) return kFallbackLetter;
    final first = trimmed.characters.first.toUpperCase();
    return _alphabetSet.contains(first) ? first : kFallbackLetter;
  }

  int _orderOf(String letter) => _order[letter] ?? widget.alphabet.length;

  void _computeSections() {
    _alphabetSet = widget.alphabet.toSet();
    _order = {
      for (final (i, letter) in widget.alphabet.indexed) letter: i,
    };

    final byLetter = <String, _Section>{};
    for (var i = 0; i < widget.itemCount; i++) {
      final letter = _normalize(widget.letterOf(i));
      final section = byLetter[letter] ??= _Section(
        letter,
        _keys[letter] ??= GlobalKey(debugLabel: 'AlphabetSection($letter)'),
      );
      section.indices.add(i);
    }
    _keys.removeWhere((letter, _) => !byLetter.containsKey(letter));

    _sections = byLetter.values.toList()
      ..sort((a, b) => _orderOf(a.letter).compareTo(_orderOf(b.letter)));
    _sectionByLetter = byLetter;
    _scheduleActiveLetterUpdate();
  }

  List<String> get _sidebarLetters {
    if (!widget.showAllLetters) {
      return [for (final s in _sections) s.letter];
    }
    return [
      ...widget.alphabet,
      if (_sectionByLetter.containsKey(kFallbackLetter) &&
          !_alphabetSet.contains(kFallbackLetter))
        kFallbackLetter,
    ];
  }

  /// The letter to scroll to for [letter]: itself when it has items, otherwise
  /// the closest following letter with items, otherwise the last one.
  String? _resolve(String letter) {
    if (_sectionByLetter.containsKey(letter)) return letter;
    if (_sections.isEmpty) return null;
    final order = _orderOf(letter);
    for (final section in _sections) {
      if (_orderOf(section.letter) >= order) return section.letter;
    }
    return _sections.last.letter;
  }

  // ---------------------------------------------------------------------------
  // Scrolling

  RenderSliver? _renderSliverOf(_Section section) {
    final renderObject = section.key.currentContext?.findRenderObject();
    if (renderObject is! RenderSliver ||
        !renderObject.attached ||
        renderObject.geometry == null) {
      return null;
    }
    return renderObject;
  }

  /// The scroll offset that puts [letter]'s group at the top, clamped to the
  /// scrollable range.
  ///
  /// Groups that have never been built have an estimated height, so this can
  /// be off until the list around the target has been laid out once.
  double? _offsetFor(String letter) {
    if (!_controller.hasClients) return null;
    final position = _controller.position;
    final section = _sectionByLetter[letter];
    if (section == null) return null;
    if (identical(section, _sections.first)) return position.minScrollExtent;

    final sliver = _renderSliverOf(section);
    if (sliver == null) return null;
    final viewport = RenderAbstractViewport.maybeOf(sliver);
    if (viewport == null) return null;
    final offset = viewport.getOffsetToReveal(sliver, 0).offset;
    return offset.clamp(position.minScrollExtent, position.maxScrollExtent);
  }

  void _jumpTo(String letter, [int attempt = 0]) {
    final offset = _offsetFor(letter);
    if (offset == null) return;
    _pendingLetter = letter;
    final position = _controller.position;
    if ((offset - position.pixels).abs() > 0.5) position.jumpTo(offset);
    if (attempt >= _maxJumpCorrections) return;

    // After the jump, the groups around the target are built and measured,
    // so the target's real offset is known. Re-measure and correct.
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _pendingLetter != letter) return;
      final corrected = _offsetFor(letter);
      if (corrected != null &&
          (corrected - _controller.position.pixels).abs() > 0.5) {
        _jumpTo(letter, attempt + 1);
      }
    });
    SchedulerBinding.instance.ensureVisualUpdate();
  }

  Future<void> _animateTo(String letter, Duration duration, Curve curve) async {
    final offset = _offsetFor(letter);
    if (offset == null) return;
    _pendingLetter = letter;
    await _controller.position
        .animateTo(offset, duration: duration, curve: curve);
    // Heights of groups passed during the animation may have replaced their
    // estimates, so finish with a precise jump.
    if (mounted && _pendingLetter == letter) _jumpTo(letter);
  }

  void _scheduleActiveLetterUpdate() {
    if (_activeUpdateScheduled) return;
    _activeUpdateScheduled = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _activeUpdateScheduled = false;
      if (mounted) _updateActiveLetter();
    });
    SchedulerBinding.instance.ensureVisualUpdate();
  }

  /// Sets the active letter to the first group that is not entirely scrolled
  /// past.
  void _updateActiveLetter() {
    String? active;
    for (final section in _sections) {
      final sliver = _renderSliverOf(section);
      if (sliver == null) continue;
      if (sliver.constraints.scrollOffset <
          sliver.geometry!.scrollExtent - 0.5) {
        active = section.letter;
        break;
      }
    }
    if (active == null && _sections.isNotEmpty) {
      active = _sections.last.letter;
    }
    _controller._activeLetter.value = active;
  }

  // ---------------------------------------------------------------------------
  // Sidebar input

  void _handleSelect(String letter, double y) {
    final previous = _touch.value?.letter;
    _touch.value = _Touch(letter, y);
    if (previous == letter) return;

    if (widget.enableHaptics) HapticFeedback.selectionClick();
    final target = _resolve(letter);
    if (target == null) return;
    _jumpTo(target);
    if (target != _lastTarget) {
      _lastTarget = target;
      widget.onLetterChanged?.call(target);
    }
  }

  void _handleRelease() {
    _touch.value = null;
    _lastTarget = null;
  }

  /// Moves by [delta] groups, for screen reader increase/decrease actions.
  void _step(int delta) {
    if (_sections.isEmpty) return;
    final current =
        _sections.indexWhere((s) => s.letter == _controller.activeLetter.value);
    final index = (current + delta).clamp(0, _sections.length - 1);
    final letter = _sections[index].letter;
    _jumpTo(letter);
    widget.onLetterChanged?.call(letter);
  }

  // ---------------------------------------------------------------------------
  // Build

  Widget _buildItems(_Section section) {
    final indices = section.indices;
    Widget? builder(BuildContext context, int i) =>
        widget.itemBuilder(context, indices[i]);
    final itemExtent = widget.itemExtent;
    if (itemExtent != null) {
      return SliverFixedExtentList.builder(
        itemExtent: itemExtent,
        itemCount: indices.length,
        itemBuilder: builder,
      );
    }
    return SliverList.builder(itemCount: indices.length, itemBuilder: builder);
  }

  Widget _buildScrollView(BuildContext context) {
    final padding =
        widget.padding?.resolve(Directionality.of(context)) ?? EdgeInsets.zero;
    final headerBuilder = widget.sectionHeaderBuilder;

    return CustomScrollView(
      controller: _controller,
      physics: widget.physics,
      keyboardDismissBehavior: widget.keyboardDismissBehavior,
      slivers: [
        if (padding.top > 0)
          SliverToBoxAdapter(child: SizedBox(height: padding.top)),
        for (final section in _sections)
          SliverPadding(
            key: section.key,
            padding: EdgeInsets.only(left: padding.left, right: padding.right),
            sliver: SliverMainAxisGroup(
              slivers: [
                if (headerBuilder != null)
                  if (widget.stickyHeaders)
                    PinnedHeaderSliver(
                      child: Builder(
                        builder: (context) =>
                            headerBuilder(context, section.letter),
                      ),
                    )
                  else
                    SliverToBoxAdapter(
                      child: Builder(
                        builder: (context) =>
                            headerBuilder(context, section.letter),
                      ),
                    ),
                _buildItems(section),
              ],
            ),
          ),
        if (padding.bottom > 0)
          SliverToBoxAdapter(child: SizedBox(height: padding.bottom)),
      ],
    );
  }

  Widget _buildOverlay(BuildContext context) {
    final atEnd = widget.sidebarAlignment == SidebarAlignment.end;
    final overlayBuilder = widget.overlayBuilder ?? _defaultOverlayBuilder;
    return ValueListenableBuilder<_Touch?>(
      valueListenable: _touch,
      builder: (context, touch, _) {
        if (touch == null) return const SizedBox.shrink();
        return PositionedDirectional(
          top: touch.y,
          end: atEnd ? 8 : null,
          start: atEnd ? null : 8,
          child: FractionalTranslation(
            translation: const Offset(0, -0.5),
            child: IgnorePointer(child: overlayBuilder(context, touch.letter)),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final sidebar = _AlphabetSidebar(
      key: const ValueKey<String>('alphabet_scroll_view.sidebar'),
      letters: _sidebarLetters,
      enabledLetters: _sectionByLetter.keys.toSet(),
      selection: Listenable.merge([_touch, _controller.activeLetter]),
      selectedLetter: () =>
          _touch.value?.letter ?? _controller.activeLetter.value,
      letterBuilder: widget.letterBuilder ?? _defaultLetterBuilder,
      width: widget.sidebarWidth,
      maxLetterExtent: widget.maxLetterExtent,
      semanticsLabel: widget.semanticsLabel,
      onSelect: _handleSelect,
      onRelease: _handleRelease,
      onStep: _step,
    );

    final list = Expanded(
      child: Stack(
        children: [
          Positioned.fill(
            // The sidebar replaces the platform scrollbar, which would
            // otherwise sit between the list and the sidebar on desktop.
            child: ScrollConfiguration(
              behavior:
                  ScrollConfiguration.of(context).copyWith(scrollbars: false),
              child: _buildScrollView(context),
            ),
          ),
          _buildOverlay(context),
        ],
      ),
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: widget.sidebarAlignment == SidebarAlignment.start
          ? [sidebar, list]
          : [list, sidebar],
    );
  }
}
