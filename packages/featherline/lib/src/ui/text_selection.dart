import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'strings.dart';
import 'tokens.dart';

/// The handles that mark the ends of selected text, and the caret's own
/// handle, drawn in the app's colour.
///
/// Flutter keeps its handles in the Material and Cupertino libraries, which
/// Featherline does not use, so these are drawn here: a bar with a dot on
/// iOS, a drop on Android, as people expect on each.
class SelectionHandles extends TextSelectionControls with TextSelectionHandleControls {
  /// Handles in [color], shaped for [platform] or for the current one.
  SelectionHandles(this.color, {TargetPlatform? platform}) : platform = platform ?? defaultTargetPlatform;

  /// The colour of the handles.
  final Color color;

  /// The platform whose handle shape is drawn.
  final TargetPlatform platform;

  bool get _bars => platform == TargetPlatform.iOS;

  static const double _drop = 22;
  static const double _dot = 12;
  static const double _bar = 2;

  @override
  Size getHandleSize(double textLineHeight) => _bars ? Size(_dot, textLineHeight + _dot) : const Size(_drop, _drop);

  @override
  Offset getHandleAnchor(TextSelectionHandleType type, double textLineHeight) {
    if (_bars) {
      // The bar covers the line; the dot sits above the start and below the
      // end.
      return switch (type) {
        TextSelectionHandleType.left => Offset(_dot / 2, textLineHeight + _dot),
        TextSelectionHandleType.right => Offset(_dot / 2, textLineHeight),
        TextSelectionHandleType.collapsed => Offset(_dot / 2, textLineHeight),
      };
    }
    // The drop hangs below the text, its point at the selection's end.
    return switch (type) {
      TextSelectionHandleType.left => const Offset(_drop, 0),
      TextSelectionHandleType.right => Offset.zero,
      TextSelectionHandleType.collapsed => const Offset(_drop / 2, -3),
    };
  }

  @override
  Widget buildHandle(BuildContext context, TextSelectionHandleType type, double textLineHeight, [VoidCallback? onTap]) {
    if (_bars && type == TextSelectionHandleType.collapsed) {
      // On iOS the caret has no handle of its own.
      return const SizedBox.shrink();
    }
    return GestureDetector(
      onTap: onTap,
      child: CustomPaint(
        size: getHandleSize(textLineHeight),
        painter: _bars ? _BarPainter(color, type, textLineHeight) : _DropPainter(color, type),
      ),
    );
  }
}

class _BarPainter extends CustomPainter {
  const _BarPainter(this.color, this.type, this.lineHeight);

  final Color color;
  final TextSelectionHandleType type;
  final double lineHeight;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()..color = color;
    final bool start = type == TextSelectionHandleType.left;
    const double dot = SelectionHandles._dot;
    final double x = size.width / 2;
    final double top = start ? dot : 0;
    canvas.drawRect(Rect.fromLTWH(x - SelectionHandles._bar / 2, top, SelectionHandles._bar, lineHeight), paint);
    canvas.drawCircle(Offset(x, start ? dot / 2 : lineHeight + dot / 2), dot / 2, paint);
  }

  @override
  bool shouldRepaint(_BarPainter old) => old.color != color || old.type != type || old.lineHeight != lineHeight;
}

class _DropPainter extends CustomPainter {
  const _DropPainter(this.color, this.type);

  final Color color;
  final TextSelectionHandleType type;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()..color = color;
    final double r = size.width / 2;
    // A circle with one square corner, which is the drop's point.
    final Path drop = Path()
      ..addOval(Rect.fromCircle(center: Offset(r, r), radius: r))
      ..addRect(Rect.fromLTWH(0, 0, r, r));
    canvas.save();
    switch (type) {
      case TextSelectionHandleType.left:
        // Point at the top right.
        canvas
          ..translate(size.width, 0)
          ..scale(-1, 1);
      case TextSelectionHandleType.right:
        // Point at the top left, as drawn.
        break;
      case TextSelectionHandleType.collapsed:
        // Point at the top centre.
        canvas
          ..translate(r, r)
          ..rotate(math.pi / 4)
          ..translate(-r, -r);
    }
    canvas.drawPath(drop, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_DropPainter old) => old.color != color || old.type != type;
}

/// Whether handles belong on this platform: where text is selected by
/// touch. With a mouse the selection itself is enough.
bool get showsSelectionHandles => switch (defaultTargetPlatform) {
  TargetPlatform.iOS || TargetPlatform.android || TargetPlatform.fuchsia => true,
  TargetPlatform.macOS || TargetPlatform.linux || TargetPlatform.windows => false,
};

/// The menu over selected text, with Cut, Copy, Paste and Select all, where
/// the platform has no menu of its own to show.
class SelectionMenu extends StatelessWidget {
  /// A menu for the selection of [field].
  const SelectionMenu({super.key, required EditableTextState this.field, required this.tokens, required this.strings})
    : region = null;

  /// A menu for text selected in [region], which is read and not edited:
  /// Copy and Select all.
  const SelectionMenu.reading({
    super.key,
    required SelectableRegionState this.region,
    required this.tokens,
    required this.strings,
  }) : field = null;

  /// The field whose selection the menu acts on, when it is a field.
  final EditableTextState? field;

  /// The text whose selection the menu acts on, when it is not a field.
  final SelectableRegionState? region;

  /// The theme the menu is drawn in.
  final Tokens tokens;

  /// The words of the menu's actions.
  final FeatherlineStrings strings;

  String? _label(ContextMenuButtonItem item) => switch (item.type) {
    ContextMenuButtonType.cut => strings.cut,
    ContextMenuButtonType.copy => strings.copy,
    ContextMenuButtonType.paste => strings.paste,
    ContextMenuButtonType.selectAll => strings.selectAll,
    ContextMenuButtonType.custom => item.label,
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    final List<(String, VoidCallback)> actions = <(String, VoidCallback)>[
      for (final ContextMenuButtonItem item in field?.contextMenuButtonItems ?? region!.contextMenuButtonItems)
        if ((_label(item), item.onPressed) case (final String label, final VoidCallback onPressed)) (label, onPressed),
    ];
    if (actions.isEmpty) {
      return const SizedBox.shrink();
    }
    final TextSelectionToolbarAnchors anchors = field?.contextMenuAnchors ?? region!.contextMenuAnchors;
    final EdgeInsets safe = MediaQuery.paddingOf(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(8, safe.top + 8, 8, safe.bottom + 8),
      child: CustomSingleChildLayout(
        delegate: TextSelectionToolbarLayoutDelegate(
          anchorAbove: anchors.primaryAnchor - Offset(8, safe.top + 8 + 8),
          anchorBelow: (anchors.secondaryAnchor ?? anchors.primaryAnchor) - Offset(8, safe.top + 8 - 24),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: tokens.surface,
            borderRadius: BorderRadius.circular(tokens.radius),
            border: Border.all(color: tokens.border),
            boxShadow: const <BoxShadow>[BoxShadow(color: Color(0x33000000), blurRadius: 12, offset: Offset(0, 4))],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(tokens.radius),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  for (final (String label, VoidCallback onPressed) in actions)
                    _MenuButton(label: label, onPressed: onPressed, tokens: tokens),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuButton extends StatefulWidget {
  const _MenuButton({required this.label, required this.onPressed, required this.tokens});

  final String label;
  final VoidCallback onPressed;
  final Tokens tokens;

  @override
  State<_MenuButton> createState() => _MenuButtonState();
}

class _MenuButtonState extends State<_MenuButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final Tokens tokens = widget.tokens;
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onPressed,
        onTapDown: (_) => setState(() => _down = true),
        onTapUp: (_) => setState(() => _down = false),
        onTapCancel: () => setState(() => _down = false),
        child: ColoredBox(
          color: _down ? tokens.muted.withValues(alpha: 0.16) : const Color(0x00000000),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: tokens.size(Gap.md)),
              // As small as its text in both directions: without a height
              // factor it would stretch the menu down the whole screen.
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: Text(widget.label, style: tokens.textStyle(TextKind.body).copyWith(fontWeight: FontWeight.w600)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The lens over the text while the caret or a handle is dragged with a
/// finger, which hides what it points at: the line under the finger, shown
/// a little larger just above it.
///
/// Where text is selected with a pointer there is nothing in the way, and
/// no lens.
TextMagnifierConfiguration textLens(Tokens tokens) => TextMagnifierConfiguration(
  magnifierBuilder: (BuildContext context, MagnifierController controller, ValueNotifier<MagnifierInfo> told) {
    switch (defaultTargetPlatform) {
      case TargetPlatform.iOS || TargetPlatform.android || TargetPlatform.fuchsia:
        return _TextLens(told: told, tokens: tokens);
      case TargetPlatform.linux || TargetPlatform.macOS || TargetPlatform.windows:
        return null;
    }
  },
);

class _TextLens extends StatefulWidget {
  const _TextLens({required this.told, required this.tokens});

  /// Where the finger, the caret, the line and the field are.
  final ValueNotifier<MagnifierInfo> told;
  final Tokens tokens;

  @override
  State<_TextLens> createState() => _TextLensState();
}

class _TextLensState extends State<_TextLens> {
  static const Size _size = Size(96, 44);

  /// How far above the caret's middle the lens sits, and how much larger
  /// it shows the text.
  static const double _above = 22;
  static const double _larger = 1.25;

  Offset? _at;
  Offset _look = Offset.zero;

  @override
  void initState() {
    super.initState();
    widget.told.addListener(_place);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _place();
  }

  @override
  void didUpdateWidget(_TextLens old) {
    super.didUpdateWidget(old);
    if (!identical(old.told, widget.told)) {
      old.told.removeListener(_place);
      widget.told.addListener(_place);
      _place();
    }
  }

  @override
  void dispose() {
    widget.told.removeListener(_place);
    super.dispose();
  }

  /// Puts the lens over the caret's line, following the finger along it,
  /// and keeps it, and what it shows, on the screen and in the field.
  void _place() {
    if (!mounted) {
      return;
    }
    final MagnifierInfo info = widget.told.value;
    final Rect screen = Offset.zero & MediaQuery.sizeOf(context);
    // Along the line it follows the finger, and stops at the line's ends.
    final double x = info.globalGesturePosition.dx.clamp(
      info.currentLineBoundaries.left,
      math.max(info.currentLineBoundaries.left, info.currentLineBoundaries.right),
    );
    final Rect wanted = Offset(x - _size.width / 2, info.caretRect.center.dy - _size.height - _above) & _size;
    final Rect placed = screen.width >= _size.width && screen.height >= _size.height
        ? MagnifierController.shiftWithinBounds(rect: wanted, bounds: screen)
        : wanted;
    // What it shows stays inside the field: at its middle when the field
    // is narrower than the lens sees.
    final double half = _size.width / 2 / _larger;
    final double lookX = info.fieldBounds.width < half * 2
        ? info.fieldBounds.center.dx
        : placed.center.dx.clamp(info.fieldBounds.left + half, info.fieldBounds.right - half);
    final Offset look = Offset(lookX - placed.center.dx, wanted.top - placed.top);
    if (placed.topLeft != _at || look != _look) {
      setState(() {
        _at = placed.topLeft;
        _look = look;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final Offset at = _at ?? Offset.zero;
    final Tokens tokens = widget.tokens;
    return Positioned(
      left: at.dx,
      top: at.dy,
      child: IgnorePointer(
        child: RawMagnifier(
          size: _size,
          magnificationScale: _larger,
          // It looks at the line it sits above.
          focalPointOffset: _look + Offset(0, _above + _size.height / 2),
          clipBehavior: Clip.hardEdge,
          decoration: MagnifierDecoration(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(_size.height / 2),
              side: BorderSide(color: tokens.border),
            ),
            shadows: const <BoxShadow>[BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 2))],
          ),
        ),
      ),
    );
  }
}
