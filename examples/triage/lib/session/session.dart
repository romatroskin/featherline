/// Who is signed in. Logic only: no UI is imported here.
library;

import 'package:featherline/core.dart';

import '../github/client.dart' as api;
import '../github/models.dart';
import '../texts.dart';

/// The personal access token, kept in the keychain.
final token = secret('token');

/// The time someone is signed in. Everything that belongs to the user is
/// made through it, so it is fetched only while signed in and forgotten,
/// also on the device, at sign-out.
final session = scope('session', token.call);

/// The signed-in user. Kept on the device, so the profile shows offline.
final account = session.resource(
  () => api.fetchAccount(session.key),
  cache: 'account',
  shape: accountShape,
);

// --- Signing in ------------------------------------------------------------

final tokenField = field('', [
  (String value) => value.trim().isEmpty ? texts().pasteYourToken : null,
]);

final FormGroup signInForm = form(
  [tokenField],
  submit: () async {
    final String candidate = tokenField().trim();
    // Asking who the token belongs to is how it is checked.
    final Account who = await api.fetchAccount(candidate);
    token.set(candidate);
    account.set(who);
    tokenField.reset();
  },
);

/// What went wrong with the last attempt, in words for the user, or null.
String? signInProblem() => switch (signInForm.submitError) {
  null => null,
  Unauthorized() => texts().tokenNotAccepted,
  Offline() => texts().noConnection,
  final Object other => '$other',
};

/// Signs out. The scope forgets everything that belonged to the user.
void signOut() => token.clear();
