// The example as an app, to set beside the pages:
//
//   flutter create . --platforms ios,android --project-name kites_example   (once)
//   flutter run
//
// The same screens, theme and data as the website. The shop's server is
// the stand-in.
import 'package:featherline/featherline.dart';
import 'package:flutter/widgets.dart' show WidgetsFlutterBinding;

import 'background.dart';
import 'order.dart';
import 'parts.dart';
import 'screens.dart';
import 'server.dart';
import 'store.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  shop.use(server.answer);
  await startBackground();
  runApp(
    App(
      home: front,
      screens: [
        home,
        order,
        cartScreen,
        more,
        kiteScreen,
        ask,
        reviewsScreen,
        about,
        parts,
        bag,
        checkout,
        signIn,
        account,
        orderScreen,
      ],
      light: lightTheme,
      dark: darkTheme,
    ),
  );
}
