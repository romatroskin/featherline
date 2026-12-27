# Carousels and strips of cards

```dart
final shown = state(0);

Pager(photos, photoView, label: 'Photos', height: 240, page: shown)   // one at a time
Pager(photos, photoView, label: 'Photos', height: 240, peek: 0.15)    // the next one shows at the edge
Pager(cards, cardView, label: 'Offers', height: 120, width: 160)      // a strip that snaps card by card
```

The user swipes sideways and each item snaps into place. `page` follows
the item in view and moves the pager when set. Dots under it show the
place; with a mouse, arrows appear at the sides and work from the
keyboard. A screen reader hears the label and "2 / 5".
