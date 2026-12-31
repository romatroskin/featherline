import 'dart:async';

import 'package:flutter/scheduler.dart' show SchedulerBinding;
import 'package:flutter/widgets.dart' hide Column, Icon, Image, Page, Row, Text;
import 'package:flutter/widgets.dart' as fl;

import '../composed/button.dart';
import 'components.dart';
import 'style.dart';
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
  });

  /// Whether the panel is showing.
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

  @override
  State<Anchored> createState() => _AnchoredState();
}

class _AnchoredState extends State<Anchored> {
  final OverlayPortalController _portal = OverlayPortalController();

  /// Ties the panel to the anchor, so a tap on either is not a tap outside.
  final Object _group = Object();

  @override
  void initState() {
    super.initState();
    if (widget.open) {
      _portal.show();
    }
  }

  @override
  void didUpdateWidget(Anchored old) {
    super.didUpdateWidget(old);
    if (widget.open != old.open) {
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
          child: IntrinsicWidth(child: widget.panel()),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool open = widget.open;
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
        child: OverlayPortal.overlayChildLayoutBuilder(
          controller: _portal,
          overlayChildBuilder: _panel,
          child: widget.child,
        ),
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

/// A short hint that appears next to [child]: under the pointer after a
/// moment, when [child] is focused from the keyboard, and on a long press.
///
/// ```dart
/// Tooltip('Share the roast log', child: IconButton(...))
/// ```
///
/// Screen readers are given [message] as the control's hint. A tooltip is
/// for a few words that help; what the user must know belongs on the
/// screen, because a tooltip cannot be reached by a tap.
class Tooltip extends StatefulWidget {
  /// A hint saying [message] for [child].
  const Tooltip(this.message, {super.key, required this.child, this.side = AnchorSide.above});

  /// What the hint says.
  final String message;

  /// What the hint is about.
  final Widget child;

  /// The side of [child] the hint opens on, when there is room.
  final AnchorSide side;

  /// How long the pointer rests on [child] before the hint appears.
  static const Duration wait = Duration(milliseconds: 500);

  /// How long the hint stays after a long press.
  static const Duration stay = Duration(milliseconds: 1500);

  @override
  State<Tooltip> createState() => _TooltipState();
}

class _TooltipState extends State<Tooltip> {
  bool _shown = false;
  bool _hovered = false;
  bool _focused = false;
  Timer? _timer;

  void _show(bool value) {
    if (mounted && _shown != value) {
      setState(() => _shown = value);
    }
  }

  void _settle() {
    _timer?.cancel();
    if (_focused) {
      _show(true);
    } else if (_hovered) {
      _timer = Timer(Tooltip.wait, () => _show(true));
    } else {
      _show(false);
    }
  }

  void _held() {
    _timer?.cancel();
    _show(true);
    _timer = Timer(Tooltip.stay, _settle);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Widget _hint() {
    final Tokens tokens = TokenTheme.of(context);
    // The hint is drawn in the text colour with the background colour for
    // its words, so it stands out from the screen in light and in dark.
    return IgnorePointer(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 240),
        child: DecoratedBox(
          decoration: BoxDecoration(color: tokens.text, borderRadius: BorderRadius.circular(6)),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: tokens.size(.sm), vertical: tokens.size(.xs)),
            child: fl.Text(widget.message, style: tokens.textStyle(.caption).copyWith(color: tokens.background)),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Anchored(
      open: _shown,
      side: widget.side,
      align: AnchorAlign.center,
      panel: _hint,
      child: Semantics(
        tooltip: widget.message,
        child: MouseRegion(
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
            child: GestureDetector(behavior: HitTestBehavior.translucent, onLongPress: _held, child: widget.child),
          ),
        ),
      ),
    );
  }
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

/// One thing a [Menu] offers.
class MenuItem {
  /// An item saying [label] that calls [onTap] when chosen. A null [onTap]
  /// shows it switched off.
  const MenuItem(this.label, {required this.onTap, this.danger = false});

  /// What the item says.
  final String label;

  /// Called when the item is chosen, after the menu has closed.
  final VoidCallback? onTap;

  /// Whether choosing it destroys something, which shows it in the danger
  /// colour.
  final bool danger;
}

/// A button that opens a short list of things to do, next to itself.
///
/// ```dart
/// Menu('More', items: [
///   MenuItem('Rename', onTap: rename),
///   MenuItem('Duplicate', onTap: duplicate),
///   MenuItem('Delete', danger: true, onTap: delete),
/// ])
/// ```
///
/// The list closes when an item is chosen, on a tap outside, and on Escape.
/// From the keyboard, Enter opens it, the arrow keys move through the items
/// and Enter chooses one.
///
/// For an opener that is not a button, pass [opener]: it is given a
/// function that opens or closes the list, and whether it is open.
///
/// ```dart
/// Menu('Sort', items: sorts, opener: (toggle, open) => Chip('Sort', chosen: open, onTap: toggle))
/// ```
class Menu extends StatefulWidget {
  /// A menu opened by a button saying [label].
  const Menu(
    this.label, {
    super.key,
    required this.items,
    this.kind = ButtonKind.secondary,
    this.side = AnchorSide.below,
    this.align = AnchorAlign.start,
    this.opener,
  });

  /// What the opening button says, and what a screen reader calls the menu.
  final String label;

  /// What the menu offers, in order.
  final List<MenuItem> items;

  /// The kind of the opening button.
  final ButtonKind kind;

  /// The side of the opener the list opens on, when there is room.
  final AnchorSide side;

  /// How the list lines up with the opener.
  final AnchorAlign align;

  /// Builds the opener in place of the button.
  final Widget Function(VoidCallback toggle, bool open)? opener;

  static const Style _surface = Style(fill: Tint.surface, border: Tint.border, radius: 12, shadow: 6);

  static const Style _row = Style(
    fill: Tint.none,
    radius: 8,
    padX: Gap.md,
    minHeight: 48,
    hovered: Style(fill: Tint.background),
    pressed: Style(fill: Tint.background),
  );

  @override
  State<Menu> createState() => _MenuState();
}

class _MenuState extends State<Menu> {
  bool _open = false;

  /// Whether the opener has the keyboard.
  bool _openerFocused = false;

  /// Whether the list was opened from the keyboard, which then goes on to
  /// its first item. Opened by a tap or a click, nothing is given a focus
  /// ring.
  bool _byKeyboard = false;

  void _set(bool open) {
    if (mounted && _open != open) {
      setState(() {
        _open = open;
        _byKeyboard = open && _openerFocused;
      });
    }
  }

  Widget _list() {
    return _FocusFirst(
      takeFocus: _byKeyboard,
      child: Semantics(
        container: true,
        label: widget.label,
        explicitChildNodes: true,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 160, maxWidth: 320),
          child: IntrinsicWidth(
            child: styled(
              context: context,
              style: Menu._surface,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: SingleChildScrollView(
                  child: fl.Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[for (final MenuItem item in widget.items) _item(item)],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _item(MenuItem item) {
    final VoidCallback? onTap = item.onTap;
    return Pressable(
      label: item.label,
      onTap: onTap == null
          ? null
          : () {
              _set(false);
              onTap();
            },
      // The row is at least as tall as a touch target, with its words in
      // the middle of that height.
      builder: (BuildContext context, Press press) => styled(
        context: context,
        press: press,
        style: item.danger ? Menu._row.merge(const Style(ink: Tint.danger)) : Menu._row,
        child: Align(alignment: AlignmentDirectional.centerStart, child: Text(item.label, maxLines: 1)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Widget Function(VoidCallback toggle, bool open)? opener = widget.opener;
    void toggle() => _set(!_open);
    return Anchored(
      open: _open,
      onClose: () => _set(false),
      side: widget.side,
      align: widget.align,
      panel: _list,
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onFocusChange: (bool focused) => _openerFocused = focused,
        child: opener == null ? Button(widget.label, kind: widget.kind, onTap: toggle) : opener(toggle, _open),
      ),
    );
  }
}
