* **`Motion` follows a scroll, a finger or a number.**
  `follow: Follow.scroll(over: 200)` stands the child as far along its
  poses as the scroll it is in has gone; `follow: Follow.entering()` as
  far as it has come into sight. `at:` stands it where the app says, from
  0 to 1: give it the number of a `Pull` and it follows the finger. No
  time runs. `ease` is now steady for these unless given (and is
  `Ease?` where it was `Ease`). On a page the browser does it, with no
  script.
