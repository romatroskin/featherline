# State that belongs to a screen or a component

A top-level `final` lives as long as the app. For state that should start
fresh each time a screen opens, or that each instance of a component should
have for itself, ask for it while building:

```dart
Widget searchView() {
  final query = keep('query', () => state(''));
  final results = keep('results', () => resource(() => api.search(query())));
  return Page(title: 'Search', [Input(query, label: 'Search'), results.view(...)]);
}
```

The first build makes it; later builds get the same object. When the screen
closes or the component leaves the tree it is let go, and an effect or
resource is disposed. Kept things are told apart by name, so they can be
asked for in any order, and they survive a hot reload.
