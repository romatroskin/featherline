import 'dart:async';

import 'package:flutter/scheduler.dart' show SchedulerBinding;
import 'package:flutter/widgets.dart' hide Column, Icon, Image, Page, Row, Text;

import 'tokens.dart';

/// Which side of its anchor a floating panel opens on.
enum AnchorSide {
  /// Under the anchor.
  below,

  /// Over the anchor.
  above,

  /// Beside the anchor, where a line of text starts: the left in English.
  start,

  /// Beside the anchor, where a line of text ends: the right in English.
  end,
}

/// How a floating panel lines up with its anchor along the side it is on.
enum AnchorAlign {
  /// Edges together where text starts, or tops together beside the anchor.
  start,

  /// Middles together.
  center,

  /// Edges together where text ends, or bottoms together beside the anchor.
  end,
}

/// Floats a [panel] next to [child] while [open] is true.
///
/// This is what [Tooltip] and [Menu] are made of. Build your own popover,
/// dropdown or hint on it and it gets the same behaviour: the panel is
/// drawn above everything else on the screen, follows its anchor when the
/// screen scrolls or changes size, opens on the other side when there is no
/// room on [side], and never runs off the edge of the screen.
///
/// ```dart
/// final Cell<bool> open = state(false);
///
/// Anchored(
///   open: open(),
///   onClose: () => open.set(false),
///   panel: () => Box([Text('Roasted on Monday')], style: card),
///   child: Button('When?', onTap: () => open.set(true)),
/// )
/// ```
///
/// [onClose] is called when the user taps outside both the panel and the
/// anchor, or presses Escape. Set [open] to false there; without [onClose]
/// the panel stays until [open] changes.
class Anchored extends StatefulWidget {
  /// Floats [panel] next to [child] while [open] is true.
  const Anchored({
    super.key,
    required this.open,
    required this.panel,
    required this.child,
    this.onClose,
    this.side = AnchorSide.below,
    this.align = AnchorAlign.start,
    this.gap = Gap.xs,
    this.matchWidth = false,
    this.takesKeys = false,
  }) : onRest = false;

  /// Floats [panel] next to [child] by itself, as a hint does: after the
  /// pointer has rested on [child] for [wait], while [child] has the
  /// keyboard, and for [stay] after a long press. The panel cannot be
  /// pressed; it is for a few words.
  ///
  /// ```dart
  /// Anchored.onRest(
  ///   panel: () => Styled(style: hintLook, child: Text('Share the roast log')),
  ///   child: Button('Share', onTap: share),
  /// )
  /// ```
  const Anchored.onRest({
    super.key,
    required this.panel,
    required this.child,
    this.side = AnchorSide.above,
    this.align = AnchorAlign.center,
    this.gap = Gap.xs,
  }) : open = false,
       onClose = null,
       matchWidth = false,
       takesKeys = false,
       onRest = true;

  /// How long the pointer rests on the anchor before an [Anchored.onRest]
  /// panel appears.
  static const Duration wait = Duration(milliseconds: 500);

  /// How long an [Anchored.onRest] panel stays after a long press.
  static const Duration stay = Duration(milliseconds: 1500);

  /// Whether the panel is showing. An [Anchored.onRest] shows by itself.
  final bool open;

  /// Builds the panel. Called only while it shows.
  final Widget Function() panel;

  /// What the panel is anchored to. It is always shown.
  final Widget child;

  /// Called when the user taps outside or presses Escape.
  final VoidCallback? onClose;

  /// The side of [child] the panel opens on, when there is room.
  final AnchorSide side;

  /// How the panel lines up with [child] along that side.
  final AnchorAlign align;

  /// The space between [child] and the panel.
  final Gap gap;

  /// Whether the panel is at least as wide as [child], as a dropdown under
  /// a field is.
  final bool matchWidth;

  /// Whether the panel takes the keyboard while it is open, as a list of
  /// things to choose does: the arrow keys and Tab move among what can be
  /// pressed in it, and when it was opened from the keyboard the first of
  /// them has the keyboard at once.
  final bool takesKeys;

  /// Whether the panel shows by itself: see [Anchored.onRest].
  final bool onRest;

  @override
  State<Anchored> createState() => _AnchoredState();
}

class _AnchoredState extends State<Anchored> {
  final OverlayPortalController _portal = OverlayPortalController();

  /// Ties the panel to the anchor, so a tap on either is not a tap outside.
  final Object _group = Object();

  /// For a panel that shows by itself: whether it shows, and why it might.
  bool _restShown = false;
  bool _hovered = false;
  bool _focused = false;
  Timer? _timer;

  /// For a panel that takes the keyboard: whether the anchor has it, and
  /// whether the panel was opened from it. Opened by a tap or a click,
  /// nothing in the panel is given a focus ring.
  bool _anchorFocused = false;
  bool _byKeyboard = false;

  bool get _open => widget.onRest ? _restShown : widget.open;

  @override
  void initState() {
    super.initState();
    if (widget.open) {
      _portal.show();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _showRest(bool value) {
    if (mounted && _restShown != value) {
      setState(() => _restShown = value);
      value ? _portal.show() : _portal.hide();
    }
  }

  void _settle() {
    _timer?.cancel();
    if (_focused) {
      _showRest(true);
    } else if (_hovered) {
      _timer = Timer(Anchored.wait, () => _showRest(true));
    } else {
      _showRest(false);
    }
  }

  void _held() {
    _timer?.cancel();
    _showRest(true);
    _timer = Timer(Anchored.stay, _settle);
  }

  @override
  void didUpdateWidget(Anchored old) {
    super.didUpdateWidget(old);
    if (widget.open != old.open) {
      _byKeyboard = widget.open && _anchorFocused;
      // Flutter does not let an overlay be shown or hidden while widgets
      // are being built, which is when this runs, so it is done right
      // after this frame.
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.open != _portal.isShowing) {
          widget.open ? _portal.show() : _portal.hide();
        }
      });
    }
  }

  void _close() => widget.onClose?.call();

  Widget _panel(BuildContext context, OverlayChildLayoutInfo info) {
    final Tokens tokens = TokenTheme.of(context);
    final Rect anchor = MatrixUtils.transformRect(info.childPaintTransform, Offset.zero & info.childSize);
    final bool reduced = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return CustomSingleChildLayout(
      delegate: _Place(
        anchor: anchor,
        side: widget.side,
        align: widget.align,
        gap: tokens.size(widget.gap),
        leftToRight: Directionality.of(context) == TextDirection.ltr,
        minWidth: widget.matchWidth ? anchor.width : 0,
      ),
      child: TapRegion(
        groupId: _group,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: 1),
          duration: reduced ? Duration.zero : tokens.motion,
          builder: (BuildContext context, double shown, Widget? panel) => Opacity(opacity: shown, child: panel),
          // As wide as what is in it, and no wider than the screen: a box
          // would otherwise stretch across all the room there is.
          child: IntrinsicWidth(
            child: widget.onRest
                ? IgnorePointer(child: widget.panel())
                : (widget.takesKeys ? _FocusFirst(takeFocus: _byKeyboard, child: widget.panel()) : widget.panel()),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool open = _open;
    Widget child = widget.child;
    if (widget.onRest) {
      child = MouseRegion(
        onEnter: (_) {
          _hovered = true;
          _settle();
        },
        onExit: (_) {
          _hovered = false;
          _settle();
        },
        child: Focus(
          canRequestFocus: false,
          skipTraversal: true,
          onFocusChange: (bool focused) {
            // A hint for focus is for the keyboard; a tap also focuses.
            _focused = focused && FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
            _settle();
          },
          child: GestureDetector(behavior: HitTestBehavior.translucent, onLongPress: _held, child: child),
        ),
      );
    } else if (widget.takesKeys) {
      child = Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onFocusChange: (bool focused) => _anchorFocused = focused,
        child: child,
      );
    }
    return TapRegion(
      groupId: _group,
      onTapOutside: open ? (_) => _close() : null,
      child: Actions(
        // Escape asks to dismiss; only an open panel answers.
        actions: <Type, Action<Intent>>{
          if (open)
            DismissIntent: CallbackAction<DismissIntent>(
              onInvoke: (_) {
                _close();
                return null;
              },
            ),
        },
        child: OverlayPortal.overlayChildLayoutBuilder(controller: _portal, overlayChildBuilder: _panel, child: child),
      ),
    );
  }
}

/// Places a panel beside its anchor: on the asked side when it fits there,
/// on the opposite side when that has more room, and inside the screen.
class _Place extends SingleChildLayoutDelegate {
  const _Place({
    required this.anchor,
    required this.side,
    required this.align,
    required this.gap,
    required this.leftToRight,
    required this.minWidth,
  });

  final Rect anchor;
  final AnchorSide side;
  final AnchorAlign align;
  final double gap;
  final bool leftToRight;
  final double minWidth;

  /// Kept clear between a panel and the edge of the screen.
  static const double _margin = 8;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final double maxWidth = (constraints.maxWidth - _margin * 2).clamp(0, double.infinity);
    final double maxHeight = (constraints.maxHeight - _margin * 2).clamp(0, double.infinity);
    return BoxConstraints(minWidth: minWidth.clamp(0, maxWidth), maxWidth: maxWidth, maxHeight: maxHeight);
  }

  /// Where a panel of [length] goes along one axis: after [far] when it
  /// fits or has more room there, otherwise before [near].
  static double _across(double near, double far, double length, double extent, double gap, {required bool after}) {
    final double roomAfter = extent - _margin - far - gap;
    final double roomBefore = near - gap - _margin;
    final bool fitsAfter = length <= roomAfter;
    final bool fitsBefore = length <= roomBefore;
    final bool goAfter = after
        ? (fitsAfter || (!fitsBefore && roomAfter >= roomBefore))
        : !(fitsBefore || (!fitsAfter && roomBefore > roomAfter));
    return goAfter ? far + gap : near - gap - length;
  }

  /// Where a panel of [length] goes along the other axis, lined up with the
  /// anchor from [near] to [far].
  static double _along(double near, double far, double length, AnchorAlign align, {required bool forwards}) =>
      switch (align) {
        AnchorAlign.center => (near + far - length) / 2,
        AnchorAlign.start => forwards ? near : far - length,
        AnchorAlign.end => forwards ? far - length : near,
      };

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    double x;
    double y;
    switch (side) {
      case AnchorSide.below || AnchorSide.above:
        y = _across(anchor.top, anchor.bottom, childSize.height, size.height, gap, after: side == AnchorSide.below);
        x = _along(anchor.left, anchor.right, childSize.width, align, forwards: leftToRight);
      case AnchorSide.start || AnchorSide.end:
        // "End" is the right in a language read left to right.
        final bool after = (side == AnchorSide.end) == leftToRight;
        x = _across(anchor.left, anchor.right, childSize.width, size.width, gap, after: after);
        y = _along(anchor.top, anchor.bottom, childSize.height, align, forwards: true);
    }
    final double maxX = size.width - _margin - childSize.width;
    final double maxY = size.height - _margin - childSize.height;
    return Offset(maxX < _margin ? _margin : x.clamp(_margin, maxX), maxY < _margin ? _margin : y.clamp(_margin, maxY));
  }

  @override
  bool shouldRelayout(_Place old) =>
      anchor != old.anchor ||
      side != old.side ||
      align != old.align ||
      gap != old.gap ||
      leftToRight != old.leftToRight ||
      minWidth != old.minWidth;
}

/// Gives the keyboard to the first control inside [child] once it is on
/// screen, and keeps the arrow keys and Tab among its controls.
class _FocusFirst extends StatefulWidget {
  const _FocusFirst({required this.child, required this.takeFocus});

  final Widget child;

  /// Whether to take the keyboard when shown.
  final bool takeFocus;

  @override
  State<_FocusFirst> createState() => _FocusFirstState();
}

class _FocusFirstState extends State<_FocusFirst> {
  final FocusScopeNode _scope = FocusScopeNode(debugLabel: 'Menu');

  @override
  void initState() {
    super.initState();
    // The controls can take the keyboard only once they have been built.
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scope.context != null) {
        // The list as a whole has the keyboard either way, so Escape and
        // the arrow keys reach it. Only when the keyboard opened it does
        // the first item take it, and show that it has.
        _scope.requestFocus();
        if (widget.takeFocus) {
          _scope.nextFocus();
        }
      }
    });
  }

  @override
  void dispose() {
    _scope.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FocusScope(node: _scope, child: widget.child);
}
