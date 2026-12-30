// The example's screens, compiled to JavaScript for the pages of the site:
//
//   dart run featherline_html:site --js example/web/main.dart build/site/app.js
import 'package:featherline_html/live.dart';

import '../lib/screens.dart';

void main() => runLive(<Object>[home, kiteScreen, about]);
