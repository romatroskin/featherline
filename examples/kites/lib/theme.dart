// The shop's theme, as any Featherline app writes one: made from its brand
// colour, with the look of its components said once. The app gives these
// to `App`; the site's build gives the same two to `renderSite`.
import 'package:featherline/featherline.dart';

const Color brand = Color(0xFF0B7A75);

const Styles _styles = Styles(
  button: Style(radius: 999, padX: Gap.lg),
  secondaryButton: Style(
    fill: .none,
    border: .border,
    hovered: Style(fill: .surface),
  ),
  input: Style(radius: 8, focused: Style(border: .primary)),
  tile: Style(hovered: Style(fill: .surface)),
);

// As wide as a page of a website is; on a phone the screen is narrower
// than this and nothing changes.
final Tokens lightTheme = Tokens.from(brand).copyWith(styles: _styles, radius: 14, contentWidth: 1040);
final Tokens darkTheme = Tokens.from(brand, dark: true).copyWith(styles: _styles, radius: 14, contentWidth: 1040);
