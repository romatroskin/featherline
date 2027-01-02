# The way to 1.0

1.0 is a promise that the API stops breaking. So the way there is mostly
proving what is built, not adding to it. No dates: the later steps wait on
people outside the project using it.

## 0.6.x: close the known gaps

Additive work, released as patch versions as it is done. What is left is
the list in [Known gaps](known-gaps.md): a push that does work while the
app is closed for every carrier, a fold anywhere but in `Panes`, a list
with no height that builds only the rows in sight, an upload that goes on
from where it stopped, and on the web motion that follows the scroll in
every browser and more languages.

## 0.7: the one planned breaking release

* First, what is written and tested but not yet seen on the device that
  matters, in one pass: a real iPhone and a real Android phone, Safari and
  Firefox, an iPad and an Android tablet. The list is at the end of
  [Known gaps](known-gaps.md).
* Then the changes that break: `Animated(curve:)` gives way to `ease:`, a
  page with a list scrolls as one by default, and `featherline_html` stops
  calling itself a preview.
* Whether `featherline_background` keeps the plugin under it or has its
  own code on iOS, where a missing line of setup now ends the app.

## 0.8 and 0.9: proof from outside

* One real app built end to end by an agent and put in the stores. It is
  what the project says it is for, and it has not been done.
* People outside the project using it, and what they run into mended.
* The built-in words read by people who speak French, German, Portuguese
  and Italian.
* VoiceOver and TalkBack, on devices.
* Performance on an older Android phone.

## 1.0: the API stays

* Some months of real use with no change that breaks.
* Every public name documented.
* **The manual read line by line against the code.** Every page of
  `docs/`, every README and the agents' guide: each example compiled and
  run, each argument and default checked where it is declared, each claim
  either shown to hold or taken out. The examples in the docs become
  tests, so a page cannot fall behind again.
* **The sources read line by line.** Every file of every package, for
  what tests do not show: a public name that should be private, two ways
  to do one thing, an error swallowed, a listener never removed, a
  comment that no longer holds, a dependency not needed. What is found is
  mended or written down.
* A written rule for what stable means: what can change in a patch
  release, in a minor one, and what waits for 2.0.

## After 1.0

Ideas, not promises. Which come first depends on what people building
with it ask for.

* **More of the platform with no plugin under it.** Work in the
  background, notifications and saved state with code of our own on each
  side, so a missing line of setup is an error that says what to do, and
  a plugin's release cannot break an app.
* **The web as a first target.** Forms posted to a server with no script,
  pages written on a server for each reader, a smaller script, and a
  service worker so a site opens with no connection.
* **Desktop as more than a wide phone.** Menus in the menu bar, keyboard
  shortcuts, several windows, drag and drop from other apps.
* **More primitives, so fewer components are special.** A table, a
  select and a date field built from primitives in the app, as they are
  the browser's own on a page.
* **Tools.** Plume showing several sizes side by side and a screen
  folded; Quill recording what was done as a test; Preen for type and
  spacing as well as colour; the check run against a screen reader.
* **For agents.** A server that gives an agent the guide, the map of an
  app and Quill as tools; runs of agents building whole apps, kept as
  tests of the guide itself.
* **Data.** A local database behind `resource` for apps that hold a lot
  offline, and changes from a server as they happen.
* **Watches, televisions and cars**, where Flutter reaches them.

## What could change this

Everything so far was checked by its two authors, on simulators. An API
that reads well to them can read wrong to the first ten people who did
not write it. If that happens, 0.8 and 0.9 are where it is mended, and
they take as long as that takes.
