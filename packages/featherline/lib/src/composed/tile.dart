import 'package:featherline/featherline.dart';

/// A row in a list: a title, optional supporting text, and optional widgets
/// at either end. With [onTap] the title area becomes a button; [trailing]
/// stays separately tappable.
class Tile extends Component {
  /// A row that says [title].
  const Tile(
    this.title, {
    super.key,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.selected = false,
    this.style,
  });

  /// A look for this one row, over its own and the app's. `selected:` is
  /// the look while it is selected.
  final Style? style;

  /// The first line.
  final String title;

  /// A quieter second line.
  final String? subtitle;

  /// What sits before the words: an icon, an avatar.
  final Widget? leading;

  /// What sits after them: a value, a switch, a badge.
  final Widget? trailing;

  /// What a tap on the words does. Without it the row is not a button.
  final VoidCallback? onTap;

  /// Whether this is the chosen one of several rows.
  final bool selected;

  // A fill or an outline, as when a row is selected, is drawn a little
  // wider than the row, so its words stay in line with the rows around it.
  static const Style _look = Style(
    bleed: Gap.sm,
    selected: Style(fill: Tint.surface),
  );

  @override
  Widget build() {
    final String? subtitle = this.subtitle;
    final Widget? leading = this.leading;
    final Widget? trailing = this.trailing;
    final VoidCallback? onTap = this.onTap;
    // In the middle of a row at least a touch target tall, at its start.
    final Widget words = Row(gap: Gap.none, [
      Expanded(
        child: Styled(
          style: const Style(padY: Gap.sm),
          child: Column(gap: Gap.none, align: CrossAxisAlignment.start, [
            Text(title, maxLines: 2),
            if (subtitle != null) Text(subtitle, kind: TextKind.caption, maxLines: 2),
          ]),
        ),
      ),
    ]);
    final Widget main = onTap == null
        ? Styled(style: const Style(minHeight: 48), child: words)
        : Pressable(
            // Said as one button, with both lines.
            label: subtitle == null ? title : '$title\n$subtitle',
            onTap: onTap,
            builder: (context, press) => Styled(style: const Style(), press: press, child: words),
          );
    final Widget row = Styled(
      base: _look,
      slots: const [StyleSlot.tile],
      style: style,
      press: Press(selected: selected),
      // What is at either end keeps its own size, whatever it is: words
      // alone in a row would otherwise share the room with the title.
      // With nothing at its ends the row is its words alone: one row to lay
      // out in place of two, in a list that builds many.
      child: leading == null && trailing == null
          ? main
          : Row(gap: Gap.sm, [
              if (leading != null) Styled(child: leading),
              Expanded(child: main),
              if (trailing != null) Styled(child: trailing),
            ]),
    );
    return selected ? Meaning(selected: true, child: row) : row;
  }
}
