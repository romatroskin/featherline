# Different content in one scroll

```dart
Page(title: 'Home', [
  Scroll([
    Pager(offers, offerView, label: 'Offers', height: 160),
    Text('Recent', kind: .heading),
    orders.list(orderRow),
  ]),
])
```

Everything in a `Scroll` moves together. A list inside it still builds its
rows only as they come into view, keeps its sections, and loads its next
page near the end. `onRefresh` runs when the whole scroll is pulled down.
Scrolling to an item (`reveal`, `show`, `showEnd`) works for a list inside
it as it does for one on its own.
