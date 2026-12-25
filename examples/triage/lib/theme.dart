import 'package:featherline/featherline.dart';

// The brand, in one place. No screen carries any styling.
const Styles _styles = Styles(
  button: Style(radius: 10),
  secondaryButton: Style(fill: .none, border: .border),
  input: Style(radius: 10),
);

final Tokens lightTheme = Tokens.light.copyWith(
  primary: const Color(0xFF0969DA),
  onPrimary: const Color(0xFFFFFFFF),
  surface: const Color(0xFFF6F8FA),
  border: const Color(0xFFD0D7DE),
  radius: 12,
  styles: _styles,
);

final Tokens darkTheme = Tokens.dark.copyWith(
  background: const Color(0xFF0D1117),
  surface: const Color(0xFF161B22),
  border: const Color(0xFF30363D),
  primary: const Color(0xFF58A6FF),
  onPrimary: const Color(0xFF0D1117),
  radius: 12,
  styles: _styles,
);
