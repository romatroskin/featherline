import 'package:featherline/core.dart';

/// Every text the user reads.
class Texts {
  const Texts({
    required this.appTitle,
    required this.signInToGitHub,
    required this.token,
    required this.pasteYourToken,
    required this.signIn,
    required this.tokenNotAccepted,
    required this.noConnection,
    required this.repositories,
    required this.signOut,
    required this.filter,
    required this.noRepositories,
    required this.noDescription,
    required this.stars,
  });

  final String appTitle;
  final String signInToGitHub;
  final String token;
  final String pasteYourToken;
  final String signIn;
  final String tokenNotAccepted;
  final String noConnection;
  final String repositories;
  final String signOut;
  final String filter;
  final String noRepositories;
  final String noDescription;
  final String Function(int count) stars;
}

String _stars(int count) => '★ $count';

final appLocales = ['en'];

Texts texts() => byLanguage({
  'en': const Texts(
    appTitle: 'Repositories',
    signInToGitHub: 'Sign in to GitHub',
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
    stars: _stars,
  ),
});
