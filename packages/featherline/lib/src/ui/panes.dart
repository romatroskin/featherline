import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/widgets.dart';

import 'tokens.dart';

/// Which way a fold runs.
enum FoldWay {
  /// From the top of the screen to its foot: a left half and a right half,
  /// as a book has.
  down,

  /// From side to side: an upper half and a lower one, as a phone stood
  /// half open on a table has.
  across,
}

/// A fold or hinge that parts the screen in two: where it is, and which
/// way it runs.
///
/// ```dart
/// final Fold? fold = Fold.of(context);
/// if (fold != null && fold.way == FoldWay.across) {
///   // The picture above the fold, the controls below.
/// }
/// ```
///
/// A screen that folds but lies flat is one screen, and has none. There is
/// one when two screens are joined by a hinge, which hides what is under
/// it, and when a folding screen is held half open. [Panes] puts a pane on
/// each side; a dialog opens on one side, not across it.
class Fold {
  /// A fold that covers [bounds] of the screen and runs [way].
  const Fold({required this.bounds, required this.way});

  /// A fold through the middle of a screen [screen] large, [width] wide:
  /// for the check, Plume and tests, which have no device to ask.
  factory Fold.middle(FoldWay way, Size screen, {double width = 0}) => Fold(
    way: way,
    bounds: way == FoldWay.down
        ? Rect.fromLTWH((screen.width - width) / 2, 0, width, screen.height)
        : Rect.fromLTWH(0, (screen.height - width) / 2, screen.width, width),
  );

  /// Where it is, in the screen's own logical pixels. A hinge has a width;
  /// a fold in one screen has none.
  final Rect bounds;

  /// Which way it runs.
  final FoldWay way;

  /// Whether it is a hinge between two screens: nothing shows under it.
  bool get isHinge => (way == FoldWay.down ? bounds.width : bounds.height) > 0;

  /// The fold that parts the screen [context] is on, or null.
  static Fold? of(BuildContext context) => from(MediaQuery.displayFeaturesOf(context), MediaQuery.sizeOf(context));

  /// The fold among [features] that parts a screen [size] large, or null:
  /// a hinge, or a fold held half open, that goes from one edge to the
  /// other with screen on both sides of it.
  static Fold? from(List<DisplayFeature> features, Size size) {
    for (final DisplayFeature feature in features) {
      final bool divides =
          feature.type == DisplayFeatureType.hinge ||
          (feature.type == DisplayFeatureType.fold && feature.state == DisplayFeatureState.postureHalfOpened);
      if (!divides) {
        continue;
      }
      final Rect bounds = feature.bounds;
      if (bounds.top <= 0 && bounds.bottom >= size.height && bounds.left > 0 && bounds.right < size.width) {
        return Fold(bounds: bounds, way: FoldWay.down);
      }
      if (bounds.left <= 0 && bounds.right >= size.width && bounds.top > 0 && bounds.bottom < size.height) {
        return Fold(bounds: bounds, way: FoldWay.across);
      }
    }
    return null;
  }

  /// This fold as the system would report it.
  DisplayFeature get feature => DisplayFeature(
    bounds: bounds,
    type: isHinge ? DisplayFeatureType.hinge : DisplayFeatureType.fold,
    state: isHinge ? DisplayFeatureState.unknown : DisplayFeatureState.postureHalfOpened,
  );

  @override
  String toString() => 'Fold(${way.name}, $bounds)';
}

/// Which of two panes is shown when there is room for one.
enum PanesShow {
  /// The first pane: a list, before anything is chosen from it.
  start,

  /// The second pane: what was chosen.
  end,
}

/// Two panes that sit side by side where there is room, and on either side
/// of the fold on a phone that folds.
///
/// ```dart
/// Panes(
///   start: () => OrderList(),
///   end: () => OrderDetail(chosen()),
///   show: chosen() == null ? PanesShow.start : PanesShow.end,
/// )
/// ```
///
/// * Where the screen folds down the middle, or two screens are joined by
///   a hinge, [start] is on one side and [end] on the other. Nothing is
///   drawn under a hinge; at a fold in one screen the panes have [gap]
///   between them.
/// * Where it folds across, and the panes have a height to fill, [start]
///   is above the fold and [end] below it.
/// * Otherwise, from the theme's `expandedFrom` width, they are side by
///   side: [start] takes [startShare] of the width.
/// * With less room, only the one [show] names is there.
///
/// It goes by the width it is given, as `Adaptive` does. For the fold it
/// takes itself to be in the middle of the screen, as a full-width page's
/// content is.
class Panes extends StatelessWidget {
  /// Two panes, [start] and [end].
  const Panes({
    super.key,
    required this.start,
    required this.end,
    this.show = PanesShow.start,
    this.startShare = 0.4,
    this.gap = Gap.md,
  }) : assert(startShare > 0 && startShare < 1, 'A share is between 0 and 1.');

  /// The first pane: at the start of a line, or the only one.
  final Widget Function() start;

  /// The second pane.
  final Widget Function() end;

  /// Which is shown when there is room for one.
  final PanesShow show;

  /// How much of the width [start] takes when they are side by side with
  /// no fold between them.
  final double startShare;

  /// The room between them when they are side by side with no fold.
  final Gap gap;

  /// The fold or hinge that divides a screen [size] large into a left and a
  /// right half, if [features] has one: its left and right edges.
  static (double left, double right)? foldOf(List<DisplayFeature> features, Size size) {
    final Fold? fold = Fold.from(features, size);
    return fold != null && fold.way == FoldWay.down ? (fold.bounds.left, fold.bounds.right) : null;
  }

  @override
  Widget build(BuildContext context) {
    final Tokens tokens = TokenTheme.of(context);
    final Fold? parted = Fold.of(context);
    final (double, double)? fold = parted != null && parted.way == FoldWay.down
        ? (parted.bounds.left, parted.bounds.right)
        : null;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        if (parted != null && parted.way == FoldWay.across && constraints.hasBoundedHeight) {
          return _Across(fold: parted, height: constraints.maxHeight, gap: tokens.size(gap), start: start, end: end);
        }
        if (fold != null) {
          // One pane on each side, and the hinge's own width left empty
          // between them. A fold with no width is a crease: the panes have
          // the usual room between them, half on each side of it.
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(child: start()),
              SizedBox(width: fold.$2 > fold.$1 ? fold.$2 - fold.$1 : tokens.size(gap)),
              Expanded(child: end()),
            ],
          );
        }
        if (tokens.sizeClass(constraints.maxWidth) == SizeClass.expanded) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(flex: (startShare * 1000).round(), child: start()),
              SizedBox(width: tokens.size(gap)),
              Expanded(flex: ((1 - startShare) * 1000).round(), child: end()),
            ],
          );
        }
        return show == PanesShow.start ? start() : end();
      },
    );
  }
}

/// The two panes above and below a fold that runs across the screen.
///
/// Where the fold is, is known in the screen's terms; where these panes
/// are on the screen is known only once they are laid out. So the first
/// frame parts the height in the middle, and the next puts the parting on
/// the fold.
class _Across extends StatefulWidget {
  const _Across({required this.fold, required this.height, required this.gap, required this.start, required this.end});

  final Fold fold;
  final double height;

  /// The room between the panes where the fold is a crease with no height.
  final double gap;
  final Widget Function() start;
  final Widget Function() end;

  @override
  State<_Across> createState() => _AcrossState();
}

class _AcrossState extends State<_Across> {
  double? _top;

  void _measure() {
    if (!mounted) {
      return;
    }
    final RenderObject? box = context.findRenderObject();
    if (box is RenderBox && box.hasSize) {
      final double top = box.localToGlobal(Offset.zero).dy;
      if (_top == null || (top - _top!).abs() > 0.5) {
        setState(() => _top = top);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
    final bool crease = widget.fold.bounds.height <= 0;
    final double hinge = crease ? widget.gap : widget.fold.bounds.height;
    final double? top = _top;
    // At a crease the room between the panes lies half on each side of it.
    final double above = top == null
        ? (widget.height - hinge) / 2
        : widget.fold.bounds.top - top - (crease ? hinge / 2 : 0);
    // With the fold above these panes, or too near an edge to leave a pane
    // room, they share the height evenly.
    final bool fits = above >= 48 && widget.height - above - hinge >= 48;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (fits) SizedBox(height: above, child: widget.start()) else Expanded(child: widget.start()),
        SizedBox(height: hinge),
        Expanded(child: widget.end()),
      ],
    );
  }
}
