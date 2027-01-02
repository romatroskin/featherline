# Layout

Six components place things. None takes pixel values: spacing is a step,
`Gap.none`, `.xs`, `.sm`, `.md`, `.lg` or `.xl`, which the tokens turn
into pixels.

## Page

The frame of a screen: a title, optional actions beside it, and the
content, which scrolls.

```dart
Page(title: texts().todos, actions: [Button(texts().add, onTap: newTodo.go())], [
  Text(texts().intro),
  todos.list(todoRow),
])
```

| Argument | |
|---|---|
| `title:` | shown at the top; a Back arrow sits before it when there is somewhere to go back to |
| `actions:` | controls at the trailing end of the title row |
| `gap:` | space between children, `.md` unless given |
| `fullWidth:` | on a wide window content is kept to a readable width; `true` lets it fill |

A list inside a page fills the space left and scrolls by itself, while
what is above it stays; so does a list in a `Column` in the page. On a
phone the page keeps clear of the notch and the home indicator.

Where a list has no room to fill, it is as tall as its rows and scrolls
with the page:

```dart
Page(title: 'Order', [
  Box([ListOf(lines, lineRow)]),     // a card as tall as its rows
  Button('Pay', onTap: pay),
])
```

The same happens by itself on a screen too short to leave the list
room under what is above it (a small phone, the keyboard up): the page
scrolls as one instead of overflowing. Every row is built then. For a
long list that scrolls together with other things, use `Scroll`, below:
it builds rows only as they come.

## Column and Row

```dart
Column([Text(a), Text(b)], gap: .sm)
Row([Icon(star), Text(count)], gap: .xs)
Row(labels, wrap: true)      // goes on to further lines when it runs out of room
```

`Column` stretches its children to its width. `Row` centres them on the
cross axis; `wrap: true` is for chips and labels of unknown number.

## Grid

```dart
Grid(cards, minItemWidth: 160)
```

As many columns as fit with each at least `minItemWidth` wide: two on a
phone, more on a tablet, with no breakpoints to write.

## Box

A surface that groups content: a card, a panel, a banner.

```dart
Box([Text(title, kind: .heading), Text(body)], outlined: true)
Box([Text(texts().offline)], fill: .primary)
```

| Argument | |
|---|---|
| `fill:` | `.surface` (default), `.background`, `.primary` or `.none` |
| `outlined:` | draws the border |
| `padding:`, `gap:` | steps, `.md` and `.sm` unless given |
| `center:` | centres its content |
| `style:` | a [Style](styles-any-look-in-one-value.md) for anything else |

## Layers

Things on top of each other: words over a picture, a shade over a card,
a mark in a corner.

```dart
Layers([
  Image('assets/heron.jpg', label: 'A kite over the sea', height: 220),
  Layer.fill(child: Box(const [], style: Style(gradient: [.none, Tint.color(Color(0xAA000000))]))),
  Layer(at: .bottomLeft, inset: .md, child: Text('Heron', kind: .title)),
  Layer(at: .topRight, inset: .sm, child: Badge('New', tone: .primary)),
])
```

The first child is the base: it is laid out as it would be alone, and
the whole is its size. Every other child lies over it, in order, the last
on top. `Layer` says where one sits (`at:` a corner, an edge or the
middle) and how far in from the edges (`inset:`); `Layer.fill` stretches
one over the whole base. A child that is not wrapped sits in the middle.

For something that hangs partly outside the base, place it at the corner
and move it with a style: `Style(moveX: 6, moveY: -6)`.

## Scroll

Several things of different kinds in one scroll: a header, a strip of
cards, then a list that loads page by page. See
[Different content in one scroll](../state/different-content-in-one-scroll.md).

## Adaptive

Different content by width, when wrapping and grids are not enough:

```dart
Adaptive(compact: () => phoneLayout(), expanded: () => desktopLayout())
```

`compact` is under 600 wide, `medium` under 840, `expanded` above. A
size that is not given uses the next smaller one. The width measured is
the space the component is given, not the screen. See
[Wide screens](../screens/wide-screens.md).

An app whose design changes elsewhere says so in its theme, once:

```dart
Tokens.light.copyWith(mediumFrom: 540, expandedFrom: 960)
```

## Panes

Two panes, side by side where there is room, and one on each side of
the fold on a phone that folds:

```dart
Panes(
  start: () => OrderList(),
  end: () => OrderDetail(chosen()),
  show: chosen() == null ? .start : .end,
)
```

* Where the screen folds down the middle, or two screens are joined by a
  hinge, `start` is on one side and `end` on the other. Nothing is drawn
  under a hinge; at a fold in one screen the panes have the usual gap
  between them.
* Otherwise, from the theme's `expandedFrom` width, they are side by
  side, and `start` takes `startShare` of the width (four tenths, unless
  told).
* With less room only the one `show` names is there, so a list and what
  was chosen from it take turns on a phone.

For the fold, `Panes` takes itself to be in the middle of the screen, as
the content of a full-width page is. Where the fold runs across the
screen, as on a phone stood half open on a table, `start` is above it and
`end` below, when the panes have a height to fill (in a box with a
height); in a page that scrolls they go by width.

### A fold in a layout of your own

```dart
final Fold? fold = Fold.of(context);          // null on a screen that is one
if (fold != null && fold.way == FoldWay.across) {
  // the picture above fold.bounds.top, the controls below fold.bounds.bottom
}
```

There is a fold when two screens are joined by a hinge (`fold.isHinge`:
nothing shows under it), and when a folding screen is held half open. A
folding screen that lies flat is one screen. A dialog opens on one side of
a fold; a sheet, a drawer and a toast span it.

To see a screen folded without a device: the check's sizes
`CheckSize.book`, `.tabletop` and `.twoScreens`, and Plume's **Book** size
(`PlumeSize.tabletop` can be added to its `sizes`). In a test of your own,
a fold is given to the view:

```dart
tester.view.displayFeatures = [Fold.middle(FoldWay.down, const Size(720, 840)).feature];
```
