/// What a `Badge` or a `Callout` is about, which decides its colours.
enum Tone {
  /// Nothing in particular: the quiet colours of the surface.
  neutral,

  /// Worth noticing: the theme's primary colour.
  primary,

  /// Something is wrong or will be lost: the theme's danger colour.
  danger,

  /// Something went well or is in order: the theme's success colour.
  success,

  /// Something needs care but is not wrong yet: the theme's warning colour.
  warning,
}
