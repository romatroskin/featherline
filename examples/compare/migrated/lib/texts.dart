import 'package:featherline/core.dart';

/// Every text the app shows.
class const Texts({
  required final String signInTitle,
  required final String token,
  required final String pasteYourToken,
  required final String signIn,
  required final String tokenNotAccepted,
  required final String noConnection,
  required final String repositories,
  required final String signOut,
  required final String filter,
  required final String noRepositories,
  required final String noDescription,
});

Texts texts() => byLanguage<Texts>({
  'en': const Texts(
    signInTitle: 'Sign in to GitHub',
    token: 'Token',
    pasteYourToken: 'Paste your token',
    signIn: 'Sign in',
    tokenNotAccepted: 'The token was not accepted',
    noConnection: 'No connection',
    repositories: 'Repositories',
    signOut: 'Sign out',
    filter: 'Filter',
    noRepositories: 'No repositories',
    noDescription: 'No description',
  ),
});

/// The languages the app is written in.
const List<String> appLocales = ['en'];
