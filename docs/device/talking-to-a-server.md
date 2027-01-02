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
Progress(sent(), label: texts().uploading)
```

`cancel:` stops an upload. The api's timeout covers the wait for the
answer, not the sending, which takes as long as the file is large.

`Upload(bytes, ...)` holds the file in memory, which suits a photo or a
document. For a large one, name the file and it is read from the disk as
it is sent:

```dart
Upload.file(video.path, contentType: 'video/mp4')        // the server is told the file's own name
Upload.stream(open, length: size, filename: 'clip.mov')  // pieces from somewhere else; `open` gives the stream
```

A stand-in route receives the file as `call.request.upload`, with its
`filename` and `fields`; `await upload.read()` gives its contents,
however it was given.

### An upload that goes on from where it stopped

A form is sent in one go: if the connection is lost, it starts over. A
server that takes a file in parts lets it go on. The open protocol for
that is [tus](https://tus.io); many storage services speak it, and there
are server libraries for the rest.

```dart
final sending = stored<String?>('video.sending', null);   // where an upload is, kept across starts
final sent = state(0.0);

await server.uploadInParts(
  '/files',
  Upload.file(video.path, contentType: 'video/mp4'),
  from: sending(),          // an earlier try, if there was one
  onStart: sending.set,     // the file's address at the server
  onProgress: sent.set,
);
sending.set(null);
```

The file goes up five megabytes at a time (`part:` says otherwise). When
the connection is lost, the server is asked how much it has and the rest
is sent, up to three times in one call. Given `from`, a later call, also
after the app was closed, sends only what is missing; if the server no
longer has the upload, it starts over and `onStart` is told the new
address. `about:` sends a description along, beside the file's name and
kind. What the call gives back is the file's address at the server.

## Saving an answer to a file

```dart
final got = state(0.0);

await server.download('/exports/7', to: '$folder/export.zip', onProgress: got.set);
```

The answer is written to the disk as it arrives, so a large file is never
held in memory.

* The file appears under its name only when all of it is there. Until
  then it is `export.zip.part`. A file already at that path stays as it
  was until a whole new one takes its place.
* **A download that stops goes on from where it stopped.** When the
  connection is lost halfway, what arrived is kept and the rest is asked
  for: up to three times in the same call, and again by the next
  `download` to the same file, so a Retry button needs nothing more than
  the same call. This needs a server that can give a part of a file and
  says which version it gives (`ETag` or `Last-Modified`, as file servers
  and storage services do). If the file has changed since, all of it is
  fetched. With a server that cannot, with `resume: false`, or when it is
  cancelled, nothing is kept. What is kept is `export.zip.part` and a
  small `export.zip.part.of`; a download never tried again leaves them
  for the app to remove.
* `onProgress` is told how much has arrived, from 0 to 1, when the server
  says how large the file is, and 1 at the end either way.
* `cancel:` stops it. The timeout covers the wait for the answer to
  begin, not the download.
* A refusal fails like any other call (`ServerError`, `Unauthorized`),
  with the server's message.
* Where the file goes is yours to say; the `path_provider` package names
  the folders a device offers. Missing folders on the way are made.

In a stand-in, the route answers with the contents (bytes, text or JSON)
and they are saved the same way.

Files by path need a file system: `Upload.file` and `download` are not
available on the web.

