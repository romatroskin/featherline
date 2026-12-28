import 'package:featherline/featherline.dart';

import 'screens.dart';

void main() => runApp(
  App(title: 'Showroom', home: home, screens: allScreens.skip(1).toList()),
);
