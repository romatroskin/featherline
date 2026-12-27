# How long state lives

| Lifetime | Declared as | Ends when |
|---|---|---|
| The app | a top-level `final`: `state`, `stored`, `resource` | the app closes |
| A signed-in user | through a scope: `session.state`, `session.resource` | they sign out or another user signs in |
| A screen or sheet | `keep('name', ...)` in its body | it closes |
| A component | `keep('name', ...)` in its `build` | it leaves the screen |
