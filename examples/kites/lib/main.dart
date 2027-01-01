// The example as an app, to set beside the pages:
//
//   flutter create . --platforms ios,android --project-name kites_example   (once)
//   flutter run
//
// The same screens, theme and data as the website. The shop's server is
// the stand-in.
import 'package:featherline/featherline.dart';

import 'order.dart';
import 'parts.dart';
import 'screens.dart';
import 'server.dart';
import 'theme.dart';

void main() {
  shop.use(server.answer);
  runApp(
    App(
      home: front,
      screens: [home, order, more, kiteScreen, ask, reviewsScreen, about, parts, bag],
      light: lightTheme,
      dark: darkTheme,
    ),
  );
}
