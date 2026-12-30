* `quill scroll down`, `up`, `left` and `right` move the page, and
  `quill scroll to "<name>"` scrolls until something with that name is on
  screen. A list builds only the rows near the screen, so this is how a
  row further down is reached. The app needs `featherline` 0.5.6.
* `quill look dark`, `light` and `system` draw the app as on a phone set
  that way, for this run only, on any device and with any version of
  `featherline`.
* Both are on the page's `quill` too: `scroll(direction)`,
  `scrollTo(name)`, `look(name)`.
