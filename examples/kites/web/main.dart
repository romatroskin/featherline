// The example's screens, compiled for the pages of the site:
//
//   dart run featherline_html:site --js web/main.dart build/site/app.js
//
// It does not import `server.dart`: in a browser there is nothing to
// answer for the shop but what each page carries.
import 'package:featherline/core.dart' show Api;
import 'package:featherline_html/live.dart';

import 'package:kites_example/order.dart';
import 'package:kites_example/parts.dart';
import 'package:kites_example/screens.dart';

void main() =>
    runLive(<Object>[front, home, order, more, kiteScreen, about, ask, reviewsScreen, parts, bag], apis: <Api>[shop]);
