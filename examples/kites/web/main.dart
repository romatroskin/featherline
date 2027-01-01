// The example's screens, compiled for the pages of the site:
//
//   dart run featherline_html:site --js web/main.dart build/site/app.js
//
// In a browser there is nothing to answer for the shop but what each page
// carries, and the shop's server for the rest. Compiled with
// `-Ddemo=true` there is no server: the stand-in answers, as it does for
// the tests, so that a demonstration can be used with nothing behind it.
// `-Dbase=/kites` is for a site that is not at the root of its host.
import 'package:featherline/core.dart' show Api;
import 'package:featherline_html/live.dart';

import 'package:kites_example/order.dart';
import 'package:kites_example/parts.dart';
import 'package:kites_example/screens.dart';
import 'package:kites_example/store.dart';
import 'package:kites_example/server.dart';

void main() => runLive(
  <Object>[
    front,
    home,
    order,
    more,
    kiteScreen,
    about,
    ask,
    reviewsScreen,
    parts,
    bag,
    cartScreen,
    checkout,
    signIn,
    account,
    orderScreen,
  ],
  apis: <Api>[shop],
  base: const String.fromEnvironment('base'),
  otherwise: const bool.fromEnvironment('demo') ? server.answer : null,
);
