# Wide screens

On a tablet or desktop a `Page` keeps its content to a readable width
(`Tokens.contentWidth`, 640 by default) and centres it. Pass
`fullWidth: true` for pages that need the room, such as tables.

`Grid` lays children out in as many equal columns as fit, and `Adaptive`
picks a layout by the width it is given:

```dart
Grid([for (final p in photos) Thumbnail(p)], minItemWidth: 160);

Adaptive(
  compact: () => Column([summary, details]),
  expanded: () => Row([Expanded(child: summary), Expanded(child: details)]),
);
```

`Adaptive` measures its own space, not the screen, so inside a normal page
it sees at most the content width. Use `fullWidth: true` on the page for a
layout that should spread out.
