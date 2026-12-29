### Added

- Success and warning colours. `Tokens` has `success` and `warning`, and
  `Badge`, `Callout` and `SwipeAction` take `tone: .success` and
  `tone: .warning`. A theme need not name them: left out, they are a green
  and an amber that read on its page, light or dark. `Tint.success` and
  `Tint.warning` reach them from a `Style` or a `Draw`.
- A callout with `tone: .warning` is announced by screen readers when it
  appears, as one with `.danger` is.

### Changed

- `Tone` has two more values. A `switch` over every `Tone` in your own
  code, with no `default`, needs the two new cases.
