* **A download that stops goes on from where it stopped.** When the
  connection is lost halfway, what arrived is kept and the rest is asked
  for: up to three times in the same call, and again by the next
  `download` to the same file. It needs a server that can give a part of
  a file and says which version it gives (`ETag` or `Last-Modified`);
  if the file changed, all of it is fetched. `resume: false` starts over
  each time, as before, and so does a download that is cancelled.
