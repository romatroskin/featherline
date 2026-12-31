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

A list inside a page fills the space left and scrolls by itself. On a
phone the page keeps clear of the notch and the home indicator.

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
