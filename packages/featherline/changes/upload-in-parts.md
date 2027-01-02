* **An upload goes on from where it stopped**: `server.uploadInParts(path,
  file, from:, onStart:, onProgress:)` sends a file in parts to a server
  that speaks tus, the open protocol for this. When the connection is lost
  the server is asked how much it has and the rest is sent; given where an
  earlier try left it (`from`), a later call sends only what is missing,
  also after the app was closed. `Upload.part(start, end)` reads a stretch
  of a file, and a request's body may be bytes (`Uint8List`), sent as
  they are.
