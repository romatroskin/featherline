# Lists in sections

```dart
ListOf(contacts, contactRow, section: (c) => c.name[0])
threads.list(threadRow, section: (t) => dayOf(t.updatedAt))
```

`section` names the section of each item. Items next to each other with
the same name sit under one heading, which stays at the top of the list
while its section scrolls past and is pushed away by the next. Sort the
items by section first. `sectionHeader: (name) => ...` draws the heading
your own way.
