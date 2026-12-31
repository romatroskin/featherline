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
