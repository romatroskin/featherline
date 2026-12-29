* `Upload.file(path)` sends a file from the disk as it is read, so a large
  one is never held in memory; `Upload.stream(open, length:, filename:)`
  does the same for pieces from somewhere else. `upload.read()` gives the
  contents of any upload, for a stand-in or a test.
* `server.download(path, to: file)` saves an answer to the disk as it
  arrives, with `onProgress` and `cancel`. The file appears under its name
  only when all of it is there; a download that is cancelled, cut off or
  refused leaves nothing behind and does not touch a file already there.
* `Upload.filename` is now read-only as a getter; it was a `final` field,
  so code that reads it is unaffected.
