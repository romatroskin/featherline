* `Input(onSubmit:)` is called when the user presses Return or the
  keyboard's Done key, so a form can be sent from the keyboard.
* A stand-in can fail one route, `sample.fail('GET /todos', const
  Reply(500))`, and turn down requests without the right credentials,
  `stub({...}, accepts: ...)`.
* `paged` and `session.paged` take `cacheLimit:`.
