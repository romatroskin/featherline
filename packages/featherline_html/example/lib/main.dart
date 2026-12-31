// The example as an app, to set beside the pages:
//
//   flutter create . --platforms ios,android     (once; see the Showroom's README for Android)
//   flutter run -t example/lib/main.dart
//
// The same screens, theme and data as the website. The shop's server is
// the stand-in.
import 'package:featherline/featherline.dart';

import 'screens.dart';
import 'server.dart';
import 'theme.dart';

void main() {
  shop.use(server.answer);
  runApp(App(home: home, light: lightTheme, dark: darkTheme));
}
