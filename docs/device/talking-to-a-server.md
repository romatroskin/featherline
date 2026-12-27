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

## Stopping a request

```dart
final cancel = Cancel();
final found = server.get('/search', query: {'q': text}, shape: hitShape.list, cancel: cancel);

cancel();   // the connection is closed, and `found` fails with Cancelled
```

A `Cancel` can be given to any call, and to several at once. Calling it
closes the connection and makes the waiting call fail with `Cancelled`;
calling it again does nothing. A resource already ignores a late answer
to an older request, so this is for work that is costly to let run: a
large download, an upload, a search the user typed past.

## Sending a file

```dart
final sent = state(0.0);

final Photo photo = await server.upload(
  '/photos',
  Upload(bytes, filename: 'cat.jpg', contentType: 'image/jpeg', fields: {'album': 'pets'}),
  onProgress: sent.set,
  shape: photoShape,
);
```

The file goes as a form (`multipart/form-data`), in the field `file`
unless `field:` names another, with the other `fields` beside it and the
api's headers as on any call. `onProgress` is told how much has been
sent, from 0 to 1; set a piece of state with it and a screen that reads
that state shows the progress:

```dart
Slider(sent, label: texts().uploading, enabled: false)
```

`cancel:` stops an upload. The api's timeout covers the wait for the
answer, not the sending, which takes as long as the file is large. The
file is held in memory while it is sent, so this suits photos and
documents rather than long videos.

A stand-in route receives the file as `call.request.upload`, with its
`bytes`, `filename` and `fields`.

