* `Cancel`: give one to a call (`cancel:`) and call it to stop the request;
  the call fails with `Cancelled`.
* `server.upload(path, Upload(bytes, filename:, contentType:, fields:),
  onProgress:)` sends a file as a form and reports how much has been sent.
* Needs `http` 1.5 or later.
