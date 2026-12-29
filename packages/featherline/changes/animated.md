* `Animated` is a number that eases to where it should be, and
  `Animated.loop` one that goes round; both stand still when the device
  asks for reduced motion. Built on them: `Unfold` (content that opens by
  growing), `Accordion`, `Progress` and `Skeleton`.
* The built-in marks are public: `Mark(MarkKind.down)`, and `back`,
  `forward`, `tick`.
  `Animated`, `Unfold`, `Accordion`, `Progress`, `Skeleton` and `Mark` are new public names; an app with its own of the same name
  will be told it is defined twice, and can rename it or hide ours.
