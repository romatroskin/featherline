# Changelog

## 0.6.13

* **A fold, anywhere**: `Fold.of(context)` is the fold or hinge that parts
  the screen (where it is, which way it runs, whether it is a hinge), for
  a layout of your own. `Panes` now also parts at a fold that runs across
  the screen, where it has a height to fill, and a dialog opens on one
  side of a fold, not across it. `Preview(fold:)` shows a screen folded.
* **An upload goes on from where it stopped**: `server.uploadInParts(path,
  file, from:, onStart:, onProgress:)` sends a file in parts to a server
  that speaks tus, the open protocol for this. When the connection is lost
  the server is asked how much it has and the rest is sent; given where an
  earlier try left it (`from`), a later call sends only what is missing,
  also after the app was closed. `Upload.part(start, end)` reads a stretch
  of a file, and a request's body may be bytes (`Uint8List`), sent as
  they are.

## 0.6.12

* **`Markdown` follows colours and sizes among words**: `<font color>`
  and `<font size>`, `<big>`, `<small>`, and `color` and `font-size` in a
  `style`. A colour is a name, `#rgb`, `#rrggbb` or `rgb(…)`, and is shown
  as written on a light and on a dark screen alike; sizes stay between
  half and three times the text's. `MdSpan.color` and `MdSpan.scale` carry
  them, and `mdColor` reads a colour.

## 0.6.11

* `apart(work)` runs code the system started on its own, without `main`
  (a push that arrives while the app is closed): saved state and secrets
  are opened first, and what the work saves is on the disk before it is
  done. `keepEntry(name, function)` and `keptEntry(name)` let such code
  find a function of the app again. The push packages use them; an app
  seldom does.

## 0.6.10

* **`whenSaved`** completes when everything saved so far (`stored`,
  `secret`) has reached its store, for work that ends as soon as it is
  done: a task run in the background.
* **`onCallsUnderWay`** tells a listener how many calls to servers are
  under way. It is what the new `featherline_background` package goes by
  to ask the system for more time when the app is left mid-call.
* **A download that stops goes on from where it stopped.** When the
  connection is lost halfway, what arrived is kept and the rest is asked
  for: up to three times in the same call, and again by the next
  `download` to the same file. It needs a server that can give a part of
  a file and says which version it gives (`ETag` or `Last-Modified`);
  if the file changed, all of it is fetched. `resume: false` starts over
  each time, as before, and so does a download that is cancelled.

## 0.6.9

* **`Markdown` sets words where the text says.** `<p align="center">`,
  `<div align="right">` around blocks, `<h2 align="center">` and
  `<center>` are followed, for headings, paragraphs and pictures.
* **Words in `<sup>` and `<sub>` sit above and below the line.** They were
  only set smaller. Numbers and signs keep their own raised and lowered
  letters.
* **A footnote's mark leads to its note.** A tap brings the note into
  view; the app's `onLink` is not asked.
* **A lens over the text.** While a finger drags the caret or a handle in
  an `Input`, or a handle in selected `Markdown`, the line under it is
  shown a little larger just above: the finger hides what it points at.
  On iOS and Android; where text is selected with a pointer there is none.

## 0.6.8

* **`Markdown` links `@name` and `#123` where the app says they lead.**
  `names:` is given a name and `numbers:` a number; each answers with the
  address, or null for one that stays a word. Without them they are words,
  as before. `parseMarkdown` takes the same two.
* **A `Motion` outside the scroll follows the page.** With
  `follow: Follow.scroll(...)`, an action beside a page's title, or a bar
  above a list that fills the page, follows how far the page (or that
  list) has been scrolled. It used to follow only a scroll it was inside.
* **`Animated(ease:)`** takes an `Ease`, as `Motion` does, so an app need
  not reach for Flutter's curves. `curve:` is still there.

## 0.6.7

* **A list anywhere in a page.** A `ListOf`, a paged list, a `view` or a
  `Scroll` used to need a height to fill, and broke a page where it had
  none. Now:
  * In a `Column` in the page, however deep, it fills the room that is
    left and scrolls, as it does straight in the page.
  * Where there is no height to fill (in a `Box` on a page that scrolls,
    in a `Scroll(fit: true)`), it is as tall as its rows and scrolls with
    what it is in. Every row is built then; a list that loads page by
    page asks for more when its last row comes into sight.
  * On a screen too short to leave a list 160 pixels under what is above
    it (a small phone, the keyboard up), the page scrolls as one instead
    of overflowing.
  For a long list that scrolls together with other things and still
  builds its rows only as they come, `Scroll` is the one to use.
* **`Motion` follows a scroll, a finger or a number.**
  `follow: Follow.scroll(over: 200)` stands the child as far along its
  poses as the scroll it is in has gone; `follow: Follow.entering()` as
  far as it has come into sight. `at:` stands it where the app says, from
  0 to 1: give it the number of a `Pull` and it follows the finger. No
  time runs. `ease` is now steady for these unless given (and is
  `Ease?` where it was `Ease`). On a page the browser does it, with no
  script.

## 0.6.6

* **Fixed: Quill's `scroll` on a desktop.** A page there is scrolled with
  a wheel and offers a screen reader no scrolling, so `scroll` and
  `scrollTo` found nothing to move. Where nothing offers it, what scrolls
  is found among what is built, and moved itself.
* **Fixed: Quill's `go` and `back` while the app is animating.** They
  changed the screens wherever the app happened to be; in the middle of a
  frame Flutter refused it ("setState() or markNeedsBuild() called during
  build") and left the screens where no `back` got out. They now wait for
  the frame to end, as Quill's other commands do.
* **Fixed: a short text in a row beside a `Spacer` or an `Expanded`.**
  `Row([Text('Total'), Spacer(), Text('€360')])` put the price two thirds
  along the row: each text was given a share of the room and left most of
  it empty. A text that does not fill its share is now as wide as it is,
  and what stretches takes the rest, so the price is at the end, as it
  already was on a page. A long text still wraps in its share.

## 0.6.5

* **Fixed:** a row being carried in a list put in order by hand no longer
  carries the line under it.
* **Four more built-in languages**: Featherline's own texts ("Back", "Try
  again", "Move up") and the default rule messages ("Required") are now
  also in French, German, Portuguese and Italian, beside English and
  Spanish. `FeatherlineStrings.fr`, `.de`, `.pt`, `.it`.
* **Quill can look at what is being carried.** A drag can leave its
  finger down (`quillDrag(..., held, kept)`), and `quillLetGo` lifts it,
  so a picture can be taken of a row in the air. The finger lifts by
  itself after half a minute.

## 0.6.4

* **Fixed: Quill on a screen that is animating.** A command could arrive
  while a frame was being painted, which an app showing a spinner or a
  moving picture nearly always is in; `scroll` then failed with Flutter's
  "a scrollable's position should not change during the build, layout, and
  paint phases", and a tap or a drag could be lost. What changes the app
  now waits for the frame to end.
* **A list put in order by hand**: `ListOf(items, row, onMove: (from, to) {...})`.
  A finger held on a row picks it up, and it is dropped where it is let
  go. `to` is counted in the new order, so
  `all.insert(to, all.removeAt(from))` changes the list. A screen reader
  is offered "Move up" and "Move down" on each row; the two phrases are
  new in `FeatherlineStrings` (`moveUp`, `moveDown`), with English
  defaults and Spanish built in. Not for a list in sections. The whole
  row picks it up, the room beside its words too.
* **Several shadows, and shadows inside the box**: `Style(shadows: [...])`
  takes a list of `Shade`, each in a stylesheet's own measures: how soft,
  where it falls, how far it reaches, its colour, and `inner: true` for
  one that falls inside, as on something pressed in. In place of `shadow`,
  which stays as it was. A shadow inside is not eased between states.

## 0.6.3

* **`Grid(fill: true)`**: a few children share the whole width, with no
  column left empty beside them. Two things side by side on a wide screen
  and one over the other on a phone, with nothing written twice.
* **A `view` can be one part of a page that scrolls.** Wrapped as
  `Styled(child: items.view(...))`, it is as tall as what it shows, while
  waiting and after failing too. Before, a view had to have a height to
  fill, so a page with one in it could not scroll.

## 0.6.2

* **Rows cost less to build.** Measured on a phone, 0.6 built a frame of a
  long list about a twentieth slower than before it; this is the answer.
  * A `Row` no longer builds itself again while it is laid out to learn
    whether it has a width.
  * A look that is only padding and measures, the same in every state, is
    drawn with nothing that animates. **Changed:** such a look no longer
    eases when its padding or size changes; one with a fill, a border or a
    state still does.
  * A control's fade while held is made at its first press, not for every
    control built.
  * A `Tile` with nothing at its ends is one row instead of a row in a row.
  * The space between the children of a `Row`, a `Column` or a `Box` is the
    row's own; no widget is built for each gap.
  * A look asks the device whether it wants less motion only when it has
    something to ease.

## 0.6.1

* **`Menu` and `Tooltip` are built from primitives**, one source for the
  app and the web. They look and behave as before.
* **`Anchored.onRest`**: a panel that shows by itself, as a hint does: when
  the pointer rests on its anchor, while the anchor has the keyboard, and
  for a while after a long press.
* **`Anchored(takesKeys: true)`**: the panel takes the keyboard while it is
  open, for a list of things to choose of your own.
* **`Meaning(tip:)`** gives a screen reader a few words that help, and
  **`Meaning(group: true)`** names a group whose parts are still said.
* **`Scroll(fit: true)`**: only as tall as what it holds, scrolling where
  there is no room: a list inside a panel.
* Quill can step a value: the app answers `raise` and `lower` for a stepper
  or a slider, and `see` marks what can be stepped.
* Quill can use a finger: the app answers `swipe`, `hold` and `drag` with
  the pointer events a real finger makes.
* **`Ring` and `Stepper` are built from primitives**, one source for the
  app and the web. They look and behave as before.
* **`Styled(fit: true)`**: what is inside is drawn smaller, never larger,
  when the room there is would not hold it.
* **`Meaning(onRaise:, onLower:, raised:, lowered:)`**: a value a screen reader raises and
  lowers with its own gesture, for a number stepper of your own.
* **`Style(gradientRound: true)`**: a gradient that goes outward from the
  middle.

## 0.6.0

Components are now built from Featherline's own primitives, in one source
that also compiles for the web: `featherline_html` writes an app out as
plain HTML pages. Anything Featherline's components do, a component of
your own can do with the same primitives.

* **`Callout` is built from primitives.** A callout that can be closed now
  keeps the same room on both sides of its words, so they are a little
  narrower than before.
* **`Button` is built from primitives.** It looks and behaves as before.
* **`Styled` takes the theme's looks**: `base:` is a component's own look,
  `slots:` names which of the theme's `Styles` lie over it (a `StyleSlot`),
  and `style:` is the look for one use, over both. `Styled(style:)` alone
  is as before, but `style` is no longer required.
* **A `Style`'s `weight` and `uppercase` reach the `Text` inside it**, as
  its ink does. Before, only a `Button` read them.
* **`Check` and `Switch` are built from primitives.** They look and behave
  as before.
* **`Pressable(checked:)` and `Pressable(toggled:)`**: a tick box or a
  switch of your own is said as one by a screen reader, and its style's
  `selected:` look applies while it is ticked or on.
* **`Tint.ink`**: the colour of the words around, for a mark drawn beside
  them.
* A `Style`'s `shiftX` and `shiftY` now move smoothly when they change.
* **`Styled`**: a child drawn with a `Style` and nothing of the theme's.
* **`Meaning`**: what a screen reader says of a part of your own
  component: a label in place of what is inside, a picture, something
  said when it changes, or decoration left unsaid.
* **`Style`** gains `hug` (as small as what is inside, where a parent
  would stretch it) and `shiftX`, `shiftY` (drawn out of place by a share
  of its own size, toward the end of a line).
* **`Place`** gains the corners and edges that follow the way lines run:
  `topStart`, `topEnd`, `start`, `end`, `bottomStart`, `bottomEnd`.
  `Place.alignment` is now an `AlignmentGeometry`.
* **`Badge` is built from these**, in a source file with no Flutter in
  it. It looks and behaves as before.
* **`Panes`**: two panes side by side where there is room, one on each
  side of the fold or hinge on a phone that folds, and one at a time on a
  narrow screen (`show:` says which).
* **Breakpoints of your own**: `Tokens(mediumFrom:, expandedFrom:)` say
  where an app's layouts change, instead of 600 and 840. `Adaptive`, the
  tabs and sheets go by them; `Tokens.sizeClass(width)` answers by them,
  and `SizeClass.of` takes them as arguments.
* `Message` is built from primitives, one source for the app and the web.
  `Scroll(center: true)` puts a few things in the middle of the room and
  scrolls only when they are taller than it.
* **Changed:** `Place.alignment` is an `AlignmentGeometry`, so a place can
  follow the reading direction.
* **`Avatar`, `Spinner`, `Progress` and `Skeleton` are built from
  primitives**, each in a source file with no Flutter in it. They look and
  behave as before, with one difference: with reduced motion a `Spinner`
  now stands still.
* What they needed is part of the primitives: `Styled(center:)`,
  `Meaning(value:)`, `Pose(shiftX:, shiftY:)`, `strings` (Featherline's own
  words where a component is being built), `Image(placeholder:)` and
  `TextLook(scales:)`.
* **`Tile` is built from primitives.** It looks and behaves as before.
* **`Style(bleed:)`**: a fill or an outline drawn that much wider than
  what is inside, when the look gives no side padding of its own. What a
  row uses so that being selected does not move its words.
* **A look with nothing to draw adds nothing to the tree**: a `Styled`
  whose style is empty is only its child.
* **`Meaning(selected:)`**: the chosen one of several.

## 0.5.8

* `core.dart` gives `brandTheme` and `BrandTheme`: the colours made from
  one brand colour, light and dark, as plain numbers, for programs with no
  Flutter in them. A test keeps the core free of Flutter.
* **Text of your own**: `TextLook` (size, weight, line height, room between
  letters, font, colour, italic, capitals, underline) on `Text(look:)`, and
  `Tokens.texts` to restyle the four kinds everywhere. `Text` takes
  `align:`. `FontWeight` and `TextAlign` come with Featherline's import.
* **Exact measures in a `Style`**: `pad` with `Edges` for each side,
  `width`, `height`, `minWidth`, `maxWidth` and `aspect`.
* **Gradient, shadow and border in full**: `gradientAngle`,
  `gradientStops`, `shadowTint`, `shadowX`, `shadowY`, and `borderEdges`
  for a border on some sides only.
* **Colours of your own**: `Tint.pair(light, dark)` follows light and dark
  like a role of the theme.
* **One way of drawing**: `Tile`, `Check` and `Switch` now draw their style
  as `Box` and `Button` do, so gradients, corners, blur, shadows and
  movement work on them too. A styled row's shadow is a touch darker than
  before, to match the rest.
* **`Layers`**: things on top of each other. The first child gives the
  size; `Layer(at:, inset:)` places another over it, and `Layer.fill`
  stretches one across it.
* **`Style` says shape, glass and movement**: `corners` (each corner's own
  radius, with `Corners.top` and the like), `clip`, `blur` (frosted glass),
  and `rotate`, `scale`, `moveX`, `moveY`, which change how a thing is
  drawn without changing the room it takes and move smoothly between
  states.
* **`Motion`**: movement of your own, said as poses. `from:` for something
  that comes in, `steps:` for keyframes, `repeat:` for one that never
  stops, `delay:` to stagger, `play:` to run again. A `Pose` is opacity,
  turn, scale and move; `Ease` is how it gathers speed. Layout is never
  changed, and reduced motion is honoured.
* **`Text.rich`** with `Span`: words that differ inside one line.
* Quill's picture is taken after a frame is whole, and tried again if it
  fails, so a screen with something that never stops moving can be
  pictured.

## 0.5.7

* `Markdown` follows links by name (`[text][name]`, `[name][]`, `[name]`,
  with `[name]: address` anywhere in the text), reads footnotes (`[^1]`
  becomes a raised number, and the notes are listed at the end in the
  order used), and shows `<sub>` and `<sup>`: numbers and signs lowered
  or raised (H₂O, x²), words set smaller. `MdSpan` has `small` for those.

## 0.5.6

* Quill can scroll the screen of a running app (`quill scroll down`,
  `quill scroll to "<name>"`, with `featherline_check` 0.4.3), so rows
  further down a list can be reached and pressed by name.

## 0.5.5

* The agent guide says how to use Quill from a browser when there is no
  shell on the computer the app runs on.
* `Markdown` reads the HTML people put in it: tables, `<details>` as a
  part that folds away, lists, quotes, `<pre>`, headings and rules; bold,
  italics, strike-through and code by their tags; links, pictures and
  `<br>`; and entities such as `&amp;`. A tag with no look of its own is
  dropped and its words kept, where before every tag was shown as
  written. Angle brackets that are not HTML (`List<T>`) and HTML inside
  code are left alone.
* `Markdown` leaves out two things that are not for reading: a line that
  names an address for links (`[name]: https://...`), where bots also
  keep their own data, and a small picture with an empty description
  beside words. Both were found on a bot's comment in Triage, which
  showed a block of letters and a bare address.

## 0.5.4

Four fixes found by using the example apps on the iOS simulator.

* A paged list's `header:` stays on screen while the list loads and when
  it has failed, with the spinner or the failure below it, where the rows
  will be. Before, the header appeared only once the rows had arrived.
* `Spinner` stays round where its parent stretches it (a column, a list's
  header): it sits in the middle of the space, where before it was drawn
  as an oval across it.
* Going to a tab (`cups.go()`) when the tabbed screen is not the app's
  first screen no longer closes the tabs and everything else down to the
  first screen: it closes only what is above the tabs. When the tabs are
  not open, it opens them on that tab.
* In a code block, a version inside a longer word (`v0.5.4`) is no longer
  half-coloured as a number.

## 0.5.3

Files: sending one from the disk and saving an answer to the disk.
Nothing in an existing app has to change.

* `Upload.file(path)` sends a file from the disk as it is read, so a large
  one is never held in memory; `Upload.stream(open, length:, filename:)`
  does the same for pieces from somewhere else. `upload.read()` gives the
  contents of any upload, for a stand-in or a test.
* `server.download(path, to: file)` saves an answer to the disk as it
  arrives, with `onProgress` and `cancel`. The file appears under its name
  only when all of it is there; a download that is cancelled, cut off or
  refused leaves nothing behind and does not touch a file already there.
* `Upload.filename` is now read-only as a getter; it was a `final` field,
  so code that reads it is unaffected.

## 0.5.2

Two known gaps closed. Nothing in an existing app has to change.

* A list filtered with `where:` no longer stops dead when nothing loaded
  so far passes the filter and there are pages left. It loads up to three
  more pages by itself, then says "Nothing found so far" and offers to
  search further; `empty:` shows only when the pages have run out. The two
  texts are `nothingFoundSoFar` and `searchFurther` in
  `FeatherlineStrings`, in English and Spanish.
* `Markdown` colours a code block that names its language: comments,
  strings, numbers and reserved words, in the theme's own colours, light
  and dark. It knows Dart, JavaScript and TypeScript, JSON, YAML, shell,
  Python, Swift, Kotlin, Java, C and C++, C#, Go, Rust, SQL, Ruby, TOML,
  CSS, HTML and XML, and diffs. Code in another language, or with none
  named, is shown as before.

## 0.5.1

Success and warning colours. Nothing in an existing app has to change.

* `Tokens` has `success` and `warning`, and `Badge`, `Callout` and
  `SwipeAction` take `tone: .success` and `tone: .warning`. A theme need
  not name the colours: left out, they are a green and an amber that read
  on its page, light or dark. `Tint.success` and `Tint.warning` reach
  them from a `Style` or a `Draw`.
* A callout with `tone: .warning` is announced by screen readers when it
  appears, as one with `.danger` is.
* `PressPreview` shows the controls below it as if held down, focused or
  under the pointer, for galleries and pictures. Plume's states sheet is
  made with it.
* The agent guide (`AGENTS.md`) has the rule of one `view` or `list` on a
  page, a tappable component of your own with its pressed and selected
  looks, and a recipe for a notification from the device.

One thing to check in your code: `Tone` has two more values, so a
`switch` over every `Tone` with no `default` needs the two new cases.

## 0.5.0

Building blocks for components of your own, and the common components
that were missing, each made from one of the blocks.

**New building blocks**

* `Anchored` floats a panel beside a control: above everything, following
  its anchor, opening on the other side when there is no room, staying on
  the screen, closing on a tap outside or Escape.
* `Animated` is a number that eases to where it should be, and
  `Animated.loop` one that goes round. Both stand still when the device
  asks for reduced motion.
* `Pull` is a number that follows a finger between stops and settles on
  one when let go.
* `Draw` is a canvas with paints in the theme's colours (`Paints`), for a
  drawing that follows light and dark.

**New components**

* On `Anchored`: `Tooltip`, and `Menu` with `MenuItem`.
* On `Animated`: `Unfold` (content that opens by growing), `Accordion`,
  `Progress` and `Skeleton`.
* On `Pull`: `Swipe`, a row pulled aside to show `SwipeAction`s, which a
  screen reader can do by name.
* On `Draw`: `Ring`, a ring that fills or goes round.
* `Badge` (a label, a count or a dot, alone or pinned to a corner),
  `Avatar` (a round picture, or initials when there is none) and `Callout`
  (a message set apart, with an optional action and close button), with
  `Tone` for what they are about.
* The built-in marks are public: `Mark(MarkKind.down)`, and `back`,
  `forward`, `tick`.

**Changed**

* `Pressable(selected: true)` gives its builder a `press` that is
  selected, so a style's `selected:` look applies in a component of your
  own without `press.copyWith(selected: ...)`.
* A selected `Tile` is drawn a little wider than the row, so its words do
  not touch the edge of the highlight and stay in line with other rows.
* A `Page`'s side margins are part of what scrolls. A shadow or a
  highlight that reaches into them is no longer cut off, and a drag that
  starts in the margin scrolls the page.
* A `Box` with `center: true` is as big as its content where nothing
  stretches it, as a `Button` is. Before, it filled whatever room it was
  offered.
* `Axis`, `Canvas`, `Offset`, `Paint`, `Path`, `Radius`, `Rect`, `RRect`
  and `Size` come with Featherline's import.

**Upgrading from 0.4**

* **Names.** `Accordion`, `Anchored`, `Animated`, `Avatar`, `Badge`,
  `Callout`, `Draw`, `Mark`, `Menu`, `MenuItem`, `Paints`, `Progress`,
  `Pull`, `Ring`, `Skeleton`, `Swipe`, `SwipeAction`, `Tone`, `Tooltip`
  and `Unfold` are new. An app with a class of its own by one of these
  names, in a file imported beside Featherline, is told the name is
  defined twice. Use the built-in one, rename yours, or hide ours:
  `import 'package:featherline/featherline.dart' hide Avatar;`.
* **Imports.** A file that imports `Size`, `Offset`, `Rect` and the like
  from Flutter by name may be told that import is unnecessary. Remove it.
* **Centred boxes.** A `Box(center: true)` that relied on filling a width
  it was only offered, not given, is now as wide as its content. Put it
  where it is stretched (a column does that), or give it a width.
* The packages that work with Featherline need their versions for 0.5:
  `featherline_check` 0.4.0, `featherline_notifications` 0.2.1,
  `featherline_plume` 0.2.1, `featherline_push_apple` 0.1.1,
  `featherline_push_firebase` 0.1.1.

## 0.4.5

* Push notifications: `push.enable()`, `push.token`, `push.last`, topics,
  and a push that opens the screen its `open` names. Delivery is a
  carrier's, plugged in with `usePush`; `MemoryPush` stands in for one in
  examples and tests.

## 0.4.4

* `Tokens.from(brand, dark:)` works a whole theme out of one brand colour,
  light or dark, with every pair of colours text is written with passing
  contrast.
* A debug build can be shown in a theme being designed in Preen, and goes
  back to its own when the app starts again.

## 0.4.3

* Quill's panel inside the app: hold two fingers on the screen of a debug
  build, or call `openQuill()`, to see the calls to servers, what open
  screens keep, what is saved on the device, and the app's screens. A
  release build has neither.
* A debug build draws its own screen into a PNG for `quill picture`, and
  tells Quill when it last loaded its code, so Quill can warn that a hot
  reload did not go through.

## 0.4.2

* What is kept with `secret(...)` is never given to Quill, the inspector:
  only whether there is one. `Stored.isSecret` says which state that is.
* In a debug build, Quill is given values of the app's own types through
  their shapes, field hints on screen, and the status of a call the
  server refused.

## 0.4.1

* A debug build now answers Quill, the inspector in `featherline_check`:
  it describes its state, notes its last 50 server calls and reports what
  is on screen. A release build is not affected.
* `Input` offers screen readers a tap action, which gives the field the
  keyboard. Before, it could be focused by touch only.

## 0.4.0

* A toast shown from the button of another toast no longer throws.
* `Input` on iOS keeps one system menu while it is asked for again, which
  could throw "Attempted to show while another instance was still visible".
* `Slider` has a thicker track and a filled knob, and `Stepper` holds its
  buttons and number in one soft shape, to match buttons, segments and
  fields.
* `Cancel`: give one to a call (`cancel:`) and call it to stop the request;
  the call fails with `Cancelled`.
* `server.upload(path, Upload(bytes, filename:, contentType:, fields:),
  onProgress:)` sends a file as a form and reports how much has been sent.
* Needs `http` 1.5 or later.
* `DateRangeInput` holds a `DateRange`: two taps in a calendar choose the
  first and last day. `formatDateRange` writes one.
* `DateTimeInput` chooses a day and then a time, and holds one `DateTime`.
* `formatMoney(amount, currency, code: true)` adds the currency code, for
  currencies that share a symbol.
* A list that refreshes on a pull also refreshes on F5 or Ctrl/Cmd+R, and
  offers Refresh as an action to screen readers.
* `drawer(content)` shows a panel from the side, for a menu or filters.
* `DataTable` and `DataColumn`: values in rows and columns, with headings
  that sort, rows that can be tapped, and sideways scrolling when the
  columns need more room than there is.
* `Markdown` text can be selected and copied, with handles and a menu on
  touch devices and by dragging with a mouse. `selectable: false` turns
  it off.
* `resources((key) => ...)` and `session.resources(...)`: one resource per
  key, made on demand and shared, keeping the 20 most recently used (or
  `keep:`) and dropping the rest, also from the device.
* `Segments`: a few choices side by side with the chosen one filled, for a
  filter over a list or tabs inside a page.
* `toast(text, action:, onAction:)`: a line at the bottom of the screen
  that goes away by itself, for something that already happened.
* `Slider`: a number chosen by dragging along a track, bound to state,
  with steps, a format for its value, arrow keys and screen reader actions.
* `Stepper`: a whole number raised and lowered one press at a time.

## 0.3.2

* Every public name now has a doc comment, so the API pages on pub.dev
  explain what each one is.

## 0.3.1

* The code is formatted with `dart format`, at the width set in the
  package's `analysis_options.yaml`. Nothing behaves differently.

## 0.3.0

* `queued(about:)`: of several waiting writes about the same thing, only
  the last is sent.
* The agent guide gained what a migration run showed it lacked: the files
  every app has, signing in, what a list and a resource offer, and the
  scaffolding of a logic test and an on-screen test.
* The agent guide corrects two lines of its sign-in recipe that did not
  compile cleanly, and says how a stand-in route reads a request, how
  paging follows the server, and how a test reads the device.
* `kept<T>('name', (made) => [...])`: an example can put state a screen
  makes for itself with `keep` into a state of its choosing.
* `Tile`, `Check`, `Switch` and `Page` take styles: `Styles(tile:, check:,
  toggle:, page:)` for the whole app, and `style:` on one `Tile`, `Check`
  or `Switch`. Their looks are unchanged when nothing is said.
* Scrolling to an item or the end works for a list inside a `Scroll`,
  also when none of its rows are on screen yet.
* `Input(onSubmit:)` is called when the user presses Return or the
  keyboard's Done key, so a form can be sent from the keyboard.
* A stand-in can fail one route, `sample.fail('GET /todos', const
  Reply(500))`, and turn down requests without the right credentials,
  `stub({...}, accepts: ...)`.
* `paged` and `session.paged` take `cacheLimit:`.
* `Scroll`: different kinds of content that scroll as one, such as a
  carousel, a heading and a list. A list inside it still builds its rows as
  they come into view, keeps its sections and loads its next page.
* `TimeInput` and the `Time` value: a field that opens a choice of hour and
  minute, to 12 with AM and PM or to 24 as the language does.
* `Select` has a field to narrow a long list by typing.
* `Select`, `DateInput` and `TimeInput` take `style:`.
* `TimeInput` chooses with three wheels (hour, minute, AM or PM), as a
  phone's own clock does, in place of a grid of numbers.
* The time wheels fade out at their top and bottom edges, so a number is
  no longer cut in half there.
* Saved state: `stored('key', initial)` is state that is saved when it
  changes and restored on the next start. `App` opens the device's storage
  by itself; tests and previews stay in memory.
* Secrets: `secret('token')` is text kept in the keychain on iOS and macOS
  and in encrypted storage on Android.
* Permissions: `permission(.camera)` is state that says where the app
  stands, with `request()` and `openSettings()`.
* Offline: `resource(..., cache: 'name')` keeps the last value for the next
  start, and `queued` declares writes that wait for a connection. `outbox`
  says how many are waiting.
* Notifications: `notify`, `cancelNotice`, `scheduledNotices`. The device
  side is in the `featherline_notifications` package.
* Serialization: `shape` describes a type once for writing and reading
  JSON, with `listOf`, `mapOf`, `date`, `decimal` and `oneOf`. `stored`,
  `resource` and `queued` take `shape:`.
* Your own components: `Component` (a class with one `build()` method),
  `Pressable`, `Box`, and `tokens` while building.
* `Style`: one value for any look, with different looks while hovered,
  pressed, focused, selected, invalid or disabled. `Tokens.styles` restyles
  the built-in components; `Button` and `Input` take `style:`.
* `keep` gives a screen or a component state of its own that is let go when
  it closes.
* `tabs` for a tabbed home screen; `confirm`, `alert` and `sheet` for
  dialogs and sheets.
* `scope` declares what belongs to the signed-in user: fetched only while
  signed in, and reset on sign-out. `resetAll` for a one-off reset.
* `paged` takes `cache:`; `resource` and `paged` take `when:`.
* New components: `Switch`, `Choose` (one of a few options), `Icon` and
  `Image`. `Input` takes `lines:` for several lines and `kind:` for email,
  number, phone, URL and password fields.
* Hot reload: screen bodies are written as named functions, and texts as a
  function with `byLanguage`. The check tool reports an inline screen body.
* `Box(center:)`, `Pressable(selected:)`, `ListOf(header:)`,
  `paged.list(header:, where:)`, `Image(radius:)`, `Disposable`.
* `shape` reaches into nested JSON with dotted names; `present`.
* `screenOf(fromPath:, toPath:)` for paths with several parameters.
* Lists in sections: `section:` names each item's section, under a
  heading that stays at the top while the section scrolls.
* `Pager`: items swiped through sideways that snap into place, for a
  carousel or a strip of cards, with dots, a peek of the next item, and
  arrows where there is a mouse.
* A page's Back is an arrow beside the title. `reveal<T>()` asks a list to scroll
  to any of its items or its end, also rows not built yet; a paged list
  has `show(item)` and `showEnd()`.
* The device's status bar and Android's navigation bar follow the theme,
  so the clock and battery show on a light background.
* `Select` (one of many, in a sheet) and `DateInput` (a calendar that
  follows the language), with `calendarWeeks` and friends in the core.
* `Input` has selection handles and a menu with Cut, Copy, Paste and
  Select all, drawn in the app's colours, on every platform.
* `queued(onRejected:)` tells the app when the server refuses a write, so
  it can put back what it showed.
* `Row(wrap: true)` puts children that do not fit on further lines.
* `Markdown` shows markdown text in the app's type and colours;
  `parseMarkdown` and `plainText` read it without any UI.
* `api` declares a server: typed calls through shapes, errors that the
  outbox and resources understand, paging, and `stub`, a stand-in server
  for examples and tests.
* `ListOf` rows follow the state they read.
* Text in a `Row` wraps instead of overflowing.

## 0.2.0

First release.

* State: `state`, `computed`, `effect`, `batch`, and a journal that undoes changes.
* Async data: `resource`, and `paged` for lists that load page by page.
* Screens: `screen`, `screenOf`, typed navigation, deep links, guards, examples with walk-through steps.
* Forms: `field`, `form` and validation rules.
* Languages: `localized`, `setLocale`, built-in English and Spanish texts, right-to-left layout.
* Components: `Page`, `Column`, `Row`, `Text`, `Input`, `Button`, `Check`, `Tile`, `ListOf`, `Message`, `Spinner`.
* Design tokens with light and dark themes and a readable content width on wide screens.
* `Preview`, for showing one screen outside its app.
