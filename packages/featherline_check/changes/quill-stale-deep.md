* Quill warns when files under `lib` were changed after the app last
  loaded its code, as after a hot reload that did not compile: each
  answer carries a `warning` and `changedSinceLoaded`.
* `state` finds state up to three levels inside the app's own objects,
  also in lists and maps and behind getters: `board.counts[open]`.
