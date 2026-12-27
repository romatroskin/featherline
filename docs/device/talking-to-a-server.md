# Talking to a server

```dart
final github = api(
  'https://api.github.com',
  headers: () => {if (session.isOpen) 'Authorization': 'Bearer ${session.key}'},
  onUnauthorized: signOut,
);

Future<Account> me() => github.get('/user', shape: accountShape);

final repos = session.paged((cursor) => github.page('/user/repos', cursor, shape: repoShape));

await github.post('/repos/$repo/issues/$n/comments', body: {'body': text});
```

`api` declares a server. Answers are read as JSON and, with a shape, into
your types; `headers` is asked for every request, so it can carry the
current token. `get`, `post`, `put`, `patch` and `delete` cover the calls,
and `send` gives the raw answer when the status or headers matter.

Failures mean something to the rest of the framework:

| Thrown | When | What follows |
|---|---|---|
| `Offline` | no connection, or no answer in time | a resource shows its error with Try again; a queued write waits |
| `Unauthorized` | the server answers 401 | `onUnauthorized` runs, usually signing out |
| `Rejected` | the server refuses a write for good (400, 403, 404, 409, 410, 422) | a queued write is set aside in `outbox.failed`, not retried |
| `ServerError` | any other error, and any failed GET (also a 404) | carries the status and the server's message |

`page` fetches one page for `paged`. By default the next page is the
address in the server's `Link` header. For a server that says it in the
body:

```dart
api.page('/feed', cursor, shape: postShape,
  items: (body) => (body as Map)['data'],
  next: (reply) => (reply.body as Map)['next'],
  cursorParameter: 'after')
```

## A stand-in server

```dart
final sample = stub({
  'GET /user': (call) => {'login': 'ana', 'name': 'Ana Torres'},
  'GET /repos/:owner/:repo/issues': (call) => issuesOf(call.path['repo']!, state: call.query('state')),
  'POST /repos/:owner/:repo/issues/:number/comments': (call) => Reply(201, call.body),
});

example('loaded', [github.answeredBy(sample.answer), token.withValue('sample')])
```

`stub` is a table of routes answered from memory, in the server's own
format. Put in place of the network with `answeredBy`, it lets examples,
the gallery, the check tool and tests run without a connection, and load
their data the same way the real app does. `sample.calls` lists what was
asked, and `sample.reachable = false` acts as a lost connection.
