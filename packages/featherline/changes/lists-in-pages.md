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
