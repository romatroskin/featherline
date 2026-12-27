# Tabs

```dart
final home = tabs('/', [
  tab(inbox, label: () => texts().inbox),
  tab(search, label: () => texts().search),
  tab(settings, label: () => texts().settings),
]);

runApp(App(home: home, screens: [inbox, search, settings, message]));
```

Each tab is an ordinary screen. The bar runs along the bottom on a phone
and down the side on a wide screen. A tab keeps its place and its state
while another is showing, and is built the first time it is visited.
`settings.go()` from anywhere switches to that tab, and a link or a tapped
notification that points at a tab's path does the same. A screen opened
from inside a tab covers the tabs.
