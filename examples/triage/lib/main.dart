import 'package:featherline/featherline.dart';

import 'icons.dart';
import 'inbox/inbox.dart';
import 'inbox/inbox_screens.dart';
import 'issues/issue_screens.dart';
import 'profile/profile_screens.dart';
import 'profile/settings.dart';
import 'repos/repo_screens.dart';
import 'samples.dart';
import 'session/session_screens.dart';
import 'texts.dart';
import 'theme.dart';

/// The app behind its sign-in: three tabs.
final Screen0 home = tabs(
  '/',
  [
    tab(inboxScreen, label: inboxLabel, icon: AppIcons.inbox),
    tab(
      reposScreen,
      label: () => texts().repositories,
      icon: AppIcons.repositories,
    ),
    tab(profileScreen, label: () => texts().profile, icon: AppIcons.profile),
  ],
  requires: signedIn,
  examples: [example('signed in', signedInOnSamples()), example('signed out')],
);

/// The inbox tab says how much is unread.
String inboxLabel() =>
    unreadCount() == 0 ? texts().inbox : '${texts().inbox} (${unreadCount()})';

/// Every screen, for the root, the check tool and the gallery.
final List<Screen> allScreens = <Screen>[
  home,
  signInScreen,
  inboxScreen,
  reposScreen,
  repoScreen,
  issueScreen,
  profileScreen,
];

void main() {
  // Follows the saved language choice for as long as the app runs.
  effect(applyLanguage);
  runApp(
    App(
      title: 'Triage',
      home: home,
      screens: allScreens.skip(1).toList(),
      light: lightTheme,
      dark: darkTheme,
    ),
  );
}
