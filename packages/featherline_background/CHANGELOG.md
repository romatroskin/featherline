# Changelog

## 0.1.0

* The first version. `useBackground` gives a call to a server that is
  under way when the app is left time to finish (iOS). `background.every`
  and `background.soon` have a task run later, again and again or once,
  by the system's own scheduler on iOS and Android; `runBackground` names
  the tasks. Needs `featherline` 0.6.10.
