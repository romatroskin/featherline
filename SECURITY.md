# Security

## Reporting a problem

Please do not open a public issue for a security problem.

Report it privately through GitHub: on the repository's **Security** tab,
choose **Report a vulnerability**
(<https://github.com/romatroskin/featherline/security/advisories/new>).
Say what the problem is, how to reproduce it and which version you found
it in.

You can expect a first answer within a week. Once a fix is released, the
advisory is published and you are credited, unless you would rather not
be.

## Which versions get fixes

Featherline is before 1.0. Fixes go into the latest published version of
each package; older versions are not patched.

## What counts

Things in Featherline's own code that could expose or lose an app's or a
user's data, for example:

* a secret kept by `secret` ending up somewhere unprotected;
* one signed-in user's cached data or queued writes reaching another
  user after sign-out;
* the server client sending credentials to a host other than the one it
  was made for.

A problem in Flutter or in a plugin Featherline depends on belongs with
that project, though a note here is welcome if Featherline makes it
worse.
