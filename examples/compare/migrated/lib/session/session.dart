/// Who is signed in. Logic only.
library;

import 'package:featherline/core.dart';

import '../github/client.dart' as api;
import '../texts.dart';

/// The token of the signed-in user, kept in the keychain. Null when nobody
/// is signed in.
final token = secret('token');

/// The time someone is signed in. What belongs to the user is made through
/// it, so it is fetched only while signed in and forgotten, also on the
/// device, at sign-out.
final session = scope('session', token.call);

final tokenField = field('', [
  (String value) => value.trim().isEmpty ? texts().pasteYourToken : null,
]);

/// Checks the token with GitHub, and keeps it if it is accepted.
final FormGroup signInForm = form([tokenField], submit: () async {
  final String candidate = tokenField().trim();
  await api.checkToken(candidate);
  token.set(candidate);
  tokenField.reset();
});

/// Why the last attempt to sign in failed, in words for the user, or null.
String? signInProblem() => switch (signInForm.submitError) {
  null => null,
  Unauthorized() => texts().tokenNotAccepted,
  Offline() => texts().noConnection,
  final Object other => '$other',
};

/// Forgets the token, and with it everything that belonged to the user.
void signOut() => token.clear();
