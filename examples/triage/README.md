# Triage

A GitHub client built with [Featherline](../../packages/featherline): the
notifications inbox, your repositories, their issues and pull requests,
commenting, and starring a repository. It talks to GitHub's real API.

It is the larger example: a production-shaped app organised by feature.

## What it shows

| In the app | Featherline piece |
|---|---|
| The token is kept in the keychain | `secret` |
| Nothing is fetched before signing in; signing out forgets the account, also on the device | `scope` |
| Inbox, repositories, issues and comments load page by page | `paged` |
| All of them open without a connection, with what they last had | `cache:` |
| Marking as read, commenting and starring work offline and are sent later, in order | `queued`, `outbox` |
| The REST calls, with the token on each and failures that mean something | `api` |
| GitHub's JSON is described once per type, for reading the API and for the cache | `shape` with dotted names |
| A repository's issues, and an issue's comments and draft, exist while their screen is open | `keep` |
| Three tabs, a rail on wide screens, a repository beside the list on tablets | `tabs`, `detail:` |
| Paths with several parts, such as an issue's | `screenOf` with `fromPath` and `toPath` |
| Issue text and comments as written: headings, lists, code, tables; a link to an issue opens in the app | `Markdown` |
| Pills, avatars and a segmented control | `Component`, `Pressable`, `Box`, `Style` |
| English and Spanish; light and dark | `byLanguage`, `Tokens` |
| Every screen in every state, checked without a token | examples, the check tool, `stub` |

## Layout

```
lib/
  main.dart                 the tabs and the list of every screen
  texts.dart                every text, in each language
  theme.dart                the brand
  widgets.dart              the app's own components
  samples.dart              the stand-in server as an example override
  github/
    models.dart             types and their shapes
    client.dart             the REST calls
    sample_server.dart      answers in GitHub's format, from memory
  session/  inbox/  repos/  issues/  profile/
    <feature>.dart          logic: imports only featherline/core.dart
    <feature>_screens.dart  screens and their examples
test/
  logic_test.dart           the logic, without drawing anything
  app_test.dart             the app from sign-in to sign-out
  check_test.dart           every example of every screen
  fixtures/                 responses as GitHub sent them
```

The rule that keeps it tidy: a logic file imports `package:featherline/core.dart`
only. It cannot reach a widget, and its tests run without one.

## Running it

```sh
flutter create . --platforms=ios,android   # once, to add the platform folders
rm test/widget_test.dart analysis_options.yaml   # two files it adds that this app does not use
dart run featherline_check:doctor           # says what the new platform files still need
flutter run
```

Sign in with a GitHub personal access token. For the inbox it needs the
`notifications` scope; for private repositories, `repo`. The token goes to
the device's keychain and is sent only to GitHub.

To browse every screen without a token:

```sh
flutter run -t lib/plume.dart
```

## What is verified

* `test/logic_test.dart` reads issues and a repository exactly as GitHub
  sent them (the files in `test/fixtures`), and runs the rest against the
  stand-in server.
* The client was run against the live API for a repository's issues, one
  issue and its comments, including following GitHub's next-page links.
* It was run on the iOS simulator with a real account: the inbox and the
  repository list loaded live, a repository's closed pull requests listed,
  and one opened with its description. Posting a comment to the real
  GitHub has not been tried, nor has starring a repository there.

## Without an account

```sh
flutter run -t lib/main_sample.dart
```

runs the app on its sample data: the stand-in server answers in place of
GitHub and nothing is kept on the device. Sign in with the token
`sample-token`.
