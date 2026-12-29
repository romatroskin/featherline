import 'package:featherline/featherline.dart';
import 'package:featherline_plume/featherline_plume.dart';

import 'main.dart';
import 'texts.dart';
import 'theme.dart';

/// The gallery for this app: `flutter run -t lib/plume.dart`.
void main() => runApp(
  Plume(allScreens, light: lightTheme, dark: darkTheme, locales: appLocales),
);
