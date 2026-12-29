# Tutorial: a reading list

A small app built in six steps: a list of books, a form to add one, a
screen for one book, books that survive a restart, and the check. It
takes about twenty minutes and uses most of what Featherline is.

Start from [the app made on the start page](../../site/pages/start.md), with
`featherline` and `featherline_check` added.

## 1. A type and some state

Put the logic in its own file. It imports `core.dart` only, so it can be
tested without drawing anything.

```dart
// lib/books/books.dart
import 'package:featherline/core.dart';

class const Book(final int id, final String title, final bool read);

final books = state<List<Book>>(const []);

/// How many are still to read. Follows `books` by itself.
final unread = computed(() => books().where((b) => !b.read).length);

void setRead(Book book, bool read) {
  books.set([for (final b in books()) b.id == book.id ? Book(b.id, b.title, read) : b]);
}
```

`state` holds a value. `computed` is a value worked out from others and
kept up to date. Changes are plain functions.

## 2. A screen with examples

```dart
// lib/books/books_screens.dart
import 'package:featherline/featherline.dart';

import 'books.dart';

const sampleBooks = [Book(1, 'Pedro Páramo', true), Book(2, 'The Waves', false)];

final home = screen('/', homeView, examples: [
  example('some books', [books.withValue(sampleBooks)]),
  example('no books', [books.withValue(const [])]),
]);

Widget homeView() => Page(title: 'Reading list', actions: [Button('Add', onTap: addBookScreen.go())], [
  Text('${unread()} to read', kind: .caption),
  ListOf(
    books(),
    (book) => Tile(
      book.title,
      trailing: Check(book.read, label: book.title, onChanged: (read) => setRead(book, read)),
      onTap: bookDetail.go(book.id),
    ),
    empty: 'Nothing here yet. Add the first book.',
  ),
]);
```

A screen is a path and a named function. The function reads state by
calling it, `books()`, and is drawn again when that state changes. Each
example is a state of the screen a user can see, made by putting values
in place; the list has two.

## 3. A form

The logic gains a field with its rules and a function that adds a book:

```dart
// lib/books/books.dart
final newTitle = field('', [required(), maxLength(120)]);

void addBook(String title) {
  final int id = books().fold(0, (max, b) => b.id > max ? b.id : max) + 1;
  books.set([...books(), Book(id, title.trim(), false)]);
}
```

The form itself goes with the screen, because sending it ends by going
back, and going somewhere is the screen's business:

```dart
// lib/books/books_screens.dart
final FormGroup addForm = form([newTitle], submit: () async {
  addBook(newTitle());
  addForm.reset();
  back();
});

final addBookScreen = screen('/add', addBookView, examples: [
  example('blank', []),
  example('save empty', []).then([.tap('Save'), .see('Required')]),
]);

Widget addBookView() => Page(title: 'Add a book', [
  Input(newTitle, label: 'Title', onSubmit: addForm.action),
  Button('Save', onTap: addForm.action),
]);
```

A `field` is state with rules. Its error shows under the input once the
user has left the field or tried to save. `addForm.action` is null while
the form is being sent, which disables the button. The second example
walks through the screen: it taps Save and expects to see the error.

## 4. A screen with an argument

```dart
final bookDetail = screenOf<int>('/books/:id', bookDetailView, examples: [
  example('to read', [books.withValue(sampleBooks)], 2),
  example('gone', [books.withValue(const [])], 2),
]);

Widget bookDetailView(int id) {
  final Book? book = books().where((b) => b.id == id).firstOrNull;
  if (book == null) {
    return Page(title: 'Book', [Message('This book is no longer in the list.')]);
  }
  return Page(title: book.title, [
    Tile('Read', trailing: Switch(book.read, label: 'Read', onChanged: (read) => setRead(book, read))),
  ]);
}
```

`bookDetail.go(7)` opens `/books/7`, and that path is also the deep
link. The third argument of an example is the value the screen is opened
with.

## 5. Books that survive a restart

Change one line. `stored` is `state` that is saved when it changes and
read back before the first screen is shown. A `shape` says once how a
`Book` becomes JSON and back.

```dart
final bookShape = shape<Book>(Book.new, {
  'id': (b) => b.id,
  'title': (b) => b.title,
  'read': (b) => b.read,
});

final books = stored<List<Book>>('books', const [], shape: bookShape.list);
```

Nothing else changes: `books()`, `books.set(...)` and the examples work
as before.

## 6. The app and the check

```dart
// lib/main.dart
import 'package:featherline/featherline.dart';

import 'books/books_screens.dart';

final List<Screen> allScreens = [home, addBookScreen, bookDetail];

void main() => runApp(App(title: 'Reading list', home: home, screens: [addBookScreen, bookDetail]));
```

```dart
// test/check_test.dart
import 'package:featherline_check/featherline_check.dart';
import 'package:my_app/main.dart';

void main() => checkScreens(allScreens);
```

`flutter test` draws all six examples on a phone and a tablet, in light
and dark, performs the walk-through, and reports anything that
overflows, is too small to tap, has too little contrast or has no label
for a screen reader.

## What to do next

* Move the texts out of the screens into `texts.dart`, so the app can
  speak more than one language: [Languages](../languages/languages.md).
* Load the books from a server: [Resources](../state/resources.md) and
  [Talking to a server](../device/talking-to-a-server.md).
* Make it work offline: [Working offline](../device/working-offline.md).
* Give it your look: [Theming and tokens](../components/theming.md).
