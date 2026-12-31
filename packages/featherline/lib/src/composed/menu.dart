import 'package:featherline/featherline.dart';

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
class Menu extends Component {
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

  static const Style _surface = Style(
    fill: Tint.surface,
    border: Tint.border,
    radius: 12,
    shadow: 6,
    pad: Edges.all(4),
    minWidth: 160,
    maxWidth: 320,
  );

  // A row is at least as tall as a touch target, with its words in the
  // middle of that height: the room above and below them makes it so.
  static const Style _row = Style(
    fill: Tint.none,
    radius: 8,
    pad: Edges.symmetric(x: 16, y: 14),
    minHeight: 48,
    hovered: Style(fill: Tint.background),
    pressed: Style(fill: Tint.background),
  );

  static const Style _dangerRow = Style(
    fill: Tint.none,
    ink: Tint.danger,
    radius: 8,
    pad: Edges.symmetric(x: 16, y: 14),
    minHeight: 48,
    hovered: Style(fill: Tint.background),
    pressed: Style(fill: Tint.background),
  );

  @override
  Widget build() {
    final Cell<bool> open = keep('open', () => state(false));
    final Widget Function(VoidCallback toggle, bool open)? opener = this.opener;
    void toggle() => open.set(!open.peek());

    Widget row(MenuItem item) {
      final VoidCallback? onTap = item.onTap;
      return Pressable(
        label: item.label,
        onTap: onTap == null
            ? null
            : () {
                open.set(false);
                onTap();
              },
        builder: (context, press) =>
            Styled(style: item.danger ? _dangerRow : _row, press: press, child: Text(item.label, maxLines: 1)),
      );
    }

    return Anchored(
      open: open(),
      onClose: () => open.set(false),
      side: side,
      align: align,
      takesKeys: true,
      panel: () => Meaning(
        label: label,
        group: true,
        child: Styled(
          style: _surface,
          child: Scroll(fit: true, gap: Gap.none, [for (final MenuItem item in items) row(item)]),
        ),
      ),
      child: opener == null ? Button(label, kind: kind, onTap: toggle) : opener(toggle, open()),
    );
  }
}
