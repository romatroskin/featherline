/// The icons the app uses, from the `cupertino_icons` font.
///
/// Featherline ships no icon set and does not depend on Material or
/// Cupertino, so an app names the glyphs it needs.
library;

import 'package:featherline/featherline.dart';

const String _font = 'CupertinoIcons';
const String _package = 'cupertino_icons';

abstract final class AppIcons {
  static const IconData inbox = IconData(
    0xf871,
    fontFamily: _font,
    fontPackage: _package,
  );
  static const IconData repositories = IconData(
    0xf434,
    fontFamily: _font,
    fontPackage: _package,
  );
  static const IconData profile = IconData(
    0xf419,
    fontFamily: _font,
    fontPackage: _package,
  );
  static const IconData issue = IconData(
    0xf7df,
    fontFamily: _font,
    fontPackage: _package,
  );
  static const IconData pullRequest = IconData(
    0xf4e8,
    fontFamily: _font,
    fontPackage: _package,
  );
  static const IconData comments = IconData(
    0xf3fb,
    fontFamily: _font,
    fontPackage: _package,
  );
}
