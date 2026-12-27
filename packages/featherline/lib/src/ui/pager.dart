import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' hide Column, Icon, Image, Page, Row, Text;

import '../core/reactive.dart';
import 'components.dart';
import 'marks.dart';
import 'strings.dart';
import 'style.dart';
import 'tokens.dart';
import 'watch.dart';

/// Things the user swipes through sideways, one at a time, each snapping
/// into place: a carousel of pictures, the steps of a welcome, a strip of
/// cards.
///
/// ```dart
/// final shown = state(0);
///
/// Pager(photos, photoView, label: 'Photos', height: 240, page: shown)
/// ```
///
/// By default each item fills the width. [peek] lets the next one show at
/// the edge, as a hint that there is more; [width] makes every item that
/// wide instead, for a strip of cards that snaps card by card.
///
/// [page] follows the item in view and moves the pager when set from
/// elsewhere. With a mouse there is nothing to swipe with, so arrows show
/// at the sides; they also work from the keyboard.
class Pager<T> extends StatefulWidget {
  /// A strip showing each of [items] through [item], one or a few at a time.
  const Pager(
    this.items,
    this.item, {
    super.key,
    required this.label,
    required this.height,
    this.page,
    this.peek = 0,
    this.width,
    this.gap = Gap.sm,
    this.dots = true,
  }) : assert(peek >= 0 && peek <= 0.4, 'peek is the part of the next item that shows, from 0 to 0.4');

  /// The values to show, in order.
  final List<T> items;

  /// Builds the card for one value.
  final Widget Function(T item) item;

  /// What the pager holds, for a screen reader: "Photos".
  final String label;

  /// How tall the items are.
  final double height;

  /// The number of the item in view, counting from 0.
  final Cell<int>? page;

  /// How much of the next item shows at the edge, as a part of the width.
  final double peek;

  /// How wide one item is. Leave null for items that fill the width.
  final double? width;

  /// The space between items.
  final Gap gap;

  /// Whether a row of dots under the pager shows which item is in view.
  final bool dots;

  @override
  State<Pager<T>> createState() => _PagerState<T>();
}

class _PagerState<T> extends State<Pager<T>> {
  PageController? _controller;
  double _fraction = 1;
  int _current = 0;
  Effect? _follow;

  @override
  void initState() {
    super.initState();
    _current = _clamp(widget.page?.peek() ?? 0);
    _listen();
  }

  @override
  void didUpdateWidget(Pager<T> old) {
    super.didUpdateWidget(old);
    if (!identical(old.page, widget.page)) {
      _listen();
    }
    if (_current >= widget.items.length) {
      _current = _clamp(_current);
    }
  }

  int _clamp(int page) => widget.items.isEmpty ? 0 : page.clamp(0, widget.items.length - 1);

  /// Moves the pager when the state is set from elsewhere.
  void _listen() {
    _follow?.dispose();
    final Cell<int>? page = widget.page;
    if (page == null) {
      return;
    }
    _follow = effect(() {
      final int asked = _clamp(page());
      if (asked != _current) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _go(asked));
        WidgetsBinding.instance.scheduleFrame();
      }
    });
  }

  void _go(int page) {
    final PageController? controller = _controller;
    if (!mounted || controller == null || !controller.hasClients) {
      return;
    }
    final int target = _clamp(page);
    final bool still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (still) {
      controller.jumpToPage(target);
    } else {
      controller.animateToPage(target, duration: TokenTheme.of(context).motion, curve: Curves.easeOut);
    }
  }

  void _changed(int page) {
    setState(() => _current = page);
    final Cell<int>? cell = widget.page;
    if (cell != null && cell.peek() != page) {
      cell.set(page);
    }
  }

  PageController _controllerFor(double fraction) {
    if (_controller == null || (fraction - _fraction).abs() > 0.001) {
      _controller?.dispose();
      _fraction = fraction;
      _controller = PageController(initialPage: _current, viewportFraction: fraction);
    }
    return _controller!;
  }

  @override
  void dispose() {
    _follow?.dispose();
    _controller?.dispose();
    super.dispose();
  }

  static bool get _hasMouse => switch (defaultTargetPlatform) {
    TargetPlatform.macOS || TargetPlatform.linux || TargetPlatform.windows => true,
    TargetPlatform.iOS || TargetPlatform.android || TargetPlatform.fuchsia => false,
  };

  @override
  Widget build(BuildContext context) {
    final Tokens tokens = TokenTheme.of(context);
    final FeatherlineStrings strings = FeatherlineStrings.of(context);
    final int count = widget.items.length;
    if (count == 0) {
      return SizedBox(height: widget.height);
    }
    final double gap = tokens.size(widget.gap);
    final bool whole = widget.width == null && widget.peek == 0;
    return Semantics(
      container: true,
      // The arrows stay controls of their own; without this their names
      // and taps would be folded into the pager's.
      explicitChildNodes: true,
      label: widget.label,
      value: '${_current + 1} / $count',
      child: Column(gap: Gap.sm, [
        SizedBox(
          height: widget.height,
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final double available = constraints.maxWidth;
              final double fraction = widget.width != null
                  ? ((widget.width! + gap) / available).clamp(0.1, 1.0)
                  : 1 - widget.peek;
              final PageController controller = _controllerFor(fraction);
              final Widget pages = PageView.builder(
                controller: controller,
                // Whole pages are centred; narrower ones start at the edge,
                // so the first lines up with the content above it.
                padEnds: whole,
                itemCount: count,
                onPageChanged: _changed,
                itemBuilder: (BuildContext context, int index) {
                  final T value = widget.items[index];
                  return Padding(
                    padding: whole ? EdgeInsets.zero : EdgeInsetsDirectional.only(end: gap),
                    child: Watch(() => widget.item(value)),
                  );
                },
              );
              if (!_hasMouse || count < 2) {
                return pages;
              }
              return Stack(
                children: <Widget>[
                  pages,
                  if (_current > 0)
                    PositionedDirectional(
                      start: 0,
                      top: 0,
                      bottom: 0,
                      child: Center(child: _Arrow(strings.previous, MarkKind.back, () => _go(_current - 1))),
                    ),
                  if (_current < count - 1)
                    PositionedDirectional(
                      end: 0,
                      top: 0,
                      bottom: 0,
                      child: Center(child: _Arrow(strings.next, MarkKind.forward, () => _go(_current + 1))),
                    ),
                ],
              );
            },
          ),
        ),
        if (widget.dots && count > 1)
          ExcludeSemantics(
            child: Center(
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: <Widget>[
                  for (int i = 0; i < math.min(count, 12); i++)
                    AnimatedContainer(
                      duration: tokens.motion,
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        // Past twelve items the last dot stands for the rest.
                        color: (i == _current || (i == 11 && _current > 11))
                            ? tokens.primary
                            : tokens.muted.withValues(alpha: 0.35),
                      ),
                    ),
                ],
              ),
            ),
          ),
      ]),
    );
  }
}

class _Arrow extends StatelessWidget {
  const _Arrow(this.label, this.kind, this.onTap);

  final String label;
  final MarkKind kind;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Tokens tokens = TokenTheme.of(context);
    return Pressable(
      label: label,
      onTap: onTap,
      builder: (BuildContext context, Press press) => Padding(
        padding: const EdgeInsets.all(4),
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: tokens.background.withValues(alpha: 0.9),
            border: press.focused ? Border.all(color: tokens.primary, width: 2) : Border.all(color: tokens.border),
          ),
          child: SizedBox.square(
            dimension: 40,
            child: Center(child: Mark(kind, color: tokens.text)),
          ),
        ),
      ),
    );
  }
}
