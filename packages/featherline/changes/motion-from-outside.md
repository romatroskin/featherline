* **A `Motion` outside the scroll follows the page.** With
  `follow: Follow.scroll(...)`, an action beside a page's title, or a bar
  above a list that fills the page, follows how far the page (or that
  list) has been scrolled. It used to follow only a scroll it was inside.
* **`Animated(ease:)`** takes an `Ease`, as `Motion` does, so an app need
  not reach for Flutter's curves. `curve:` is still there.
