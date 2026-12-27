import 'package:flutter/widgets.dart' hide Column, Icon, Image, Page, Row, Text;
import 'package:flutter/widgets.dart' as fl;

import '../core/reactive.dart';
import 'components.dart';
import 'style.dart';
import 'tokens.dart';
import 'watch.dart';

/// A few choices side by side with the chosen one filled: a filter over a
/// list, or tabs inside a page. Bound to a piece of state, like [Input].
///
/// ```dart
/// final filter = state(IssueFilter.open);
///
/// Segments(filter, label: 'Show', options: {
///   IssueFilter.open: 'Open',
///   IssueFilter.closed: 'Closed',
///   IssueFilter.all: 'All',
/// })
/// ```
///
/// As tabs inside a page, show what belongs to the chosen one below it:
///
/// ```dart
/// Segments(tab, label: 'Section', options: {Tab.about: 'About', Tab.reviews: 'Reviews'}),
/// switch (tab()) { Tab.about => aboutPart(), Tab.reviews => reviewsPart() },
/// ```
///
/// The options share the width equally, so they fit in a longer language
/// too. For more than four or five, or for long texts, use [Select] or
/// [Choose].
class Segments<T> extends StatelessWidget {
  /// A choice among [options], bound to [value].
  const Segments(this.value, {super.key, required this.label, required this.options, this.enabled = true, this.style});

  /// The state holding the chosen option.
  final Cell<T> value;

  /// What a screen reader says before each option; it is not shown.
  final String label;

  /// Every option with the text to show for it, in order.
  final Map<T, String> options;

  /// Whether the user can change the choice.
  final bool enabled;

  /// Changes the look of each segment. The `selected` look is the chosen one.
  final Style? style;

  static const Style _look = Style(
    fill: Tint.surface,
    radius: 999,
    padX: Gap.sm,
    padY: Gap.sm,
    selected: Style(fill: Tint.primary, ink: Tint.onPrimary),
  );

  @override
  Widget build(BuildContext context) {
    final Tokens tokens = TokenTheme.of(context);
    // The segments follow the state on their own; a component's build is not tracked.
    return Watch(() {
      final T chosen = value();
      return fl.Row(
        children: <Widget>[
          for (final (int index, MapEntry<T, String> option) in options.entries.indexed) ...<Widget>[
            if (index > 0) SizedBox(width: tokens.size(.sm)),
            Expanded(
              child: Pressable(
                label: '$label: ${option.value}',
                selected: option.key == chosen,
                onTap: enabled ? () => value.set(option.key) : null,
                builder: (BuildContext context, Press press) => Box(
                  padding: .none,
                  press: press.copyWith(selected: option.key == chosen),
                  style: _look.merge(style),
                  center: true,
                  <Widget>[Text(option.value, maxLines: 1)],
                ),
              ),
            ),
          ],
        ],
      );
    });
  }
}
