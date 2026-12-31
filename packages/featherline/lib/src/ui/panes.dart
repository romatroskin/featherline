import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/widgets.dart';

import 'tokens.dart';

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
///   a hinge, [start] is on one side and [end] on the other, and nothing
///   is drawn under the hinge.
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
    for (final DisplayFeature feature in features) {
      final bool divides =
          feature.type == DisplayFeatureType.hinge ||
          (feature.type == DisplayFeatureType.fold && feature.state == DisplayFeatureState.postureHalfOpened);
      final Rect bounds = feature.bounds;
      // From top to bottom, and with screen on both sides of it.
      if (divides && bounds.top <= 0 && bounds.bottom >= size.height && bounds.left > 0 && bounds.right < size.width) {
        return (bounds.left, bounds.right);
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final Tokens tokens = TokenTheme.of(context);
    final (double, double)? fold = foldOf(MediaQuery.displayFeaturesOf(context), MediaQuery.sizeOf(context));
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        if (fold != null) {
          // One pane on each side, and the hinge's own width left empty
          // between them. A fold with no width still parts them.
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(child: start()),
              SizedBox(width: fold.$2 - fold.$1),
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
