import 'package:featherline/featherline.dart';

import 'repos/repos_screens.dart';
import 'session/session_screens.dart';

/// Every screen, for the app, the check and the pictures. The home is first.
final List<Screen> allScreens = [reposScreen, signInScreen, repoScreen];

const _indigo = Color(0xFF3F51B5);
const _indigoOnDark = Color(0xFF9FA8DA);

final lightTheme = Tokens.light.copyWith(primary: _indigo);
final darkTheme = Tokens.dark.copyWith(primary: _indigoOnDark);

App repositoriesApp({Store? store, Store? secrets}) => App(
  title: 'Repositories',
  home: reposScreen,
  screens: allScreens.skip(1).toList(),
  light: lightTheme,
  dark: darkTheme,
  store: store,
  secrets: secrets,
);

void main() => runApp(repositoriesApp());
