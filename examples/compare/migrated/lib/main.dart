import 'package:featherline/featherline.dart';

import 'repos/repo_screens.dart';
import 'session/session_screens.dart';

/// Every screen, for the root, the check and the pictures. The first is
/// the home screen.
final List<Screen> allScreens = [reposScreen, signInScreen, repoScreen];

void main() => runApp(App(title: 'Repositories', home: reposScreen, screens: allScreens.skip(1).toList()));
