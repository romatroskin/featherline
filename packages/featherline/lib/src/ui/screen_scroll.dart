// How far a screen has been scrolled, for what is on the screen but not in
// the scroll: a bar above a list that fades as the list moves.
import 'package:flutter/widgets.dart';

/// Says how far the screen under it has been scrolled up and down: the
/// page's own scroll, or the list that fills the page.
class ScreenScroll extends StatefulWidget {
  /// Listens to the scrolls in [child].
  const ScreenScroll({super.key, required this.child});

  /// The screen.
  final Widget child;

  /// How far the screen around [context] has been scrolled, if it is in one.
  static ValueNotifier<double>? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_ScreenScrolled>()?.notifier;

  @override
  State<ScreenScroll> createState() => _ScreenScrollState();
}

class _ScreenScrollState extends State<ScreenScroll> {
  final ValueNotifier<double> _pixels = ValueNotifier<double>(0);

  @override
  void dispose() {
    _pixels.dispose();
    super.dispose();
  }

  bool _heard(ScrollNotification told) {
    // The page's own scroll, or the list in it: not a scroll inside those,
    // and not a field's text moving under its caret.
    if (told is ScrollUpdateNotification &&
        told.metrics.axis == Axis.vertical &&
        told.depth <= 1 &&
        told.context?.findAncestorWidgetOfExactType<EditableText>() == null) {
      _pixels.value = told.metrics.pixels;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) => _ScreenScrolled(
    notifier: _pixels,
    child: NotificationListener<ScrollNotification>(onNotification: _heard, child: widget.child),
  );
}

class _ScreenScrolled extends InheritedNotifier<ValueNotifier<double>> {
  const _ScreenScrolled({required ValueNotifier<double> super.notifier, required super.child});

  // What follows it listens to the number itself: nothing is built again.
  @override
  bool updateShouldNotify(_ScreenScrolled old) => !identical(old.notifier, notifier);
}
