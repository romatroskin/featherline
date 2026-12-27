# Scrolling a list to an item

```dart
final jump = reveal<Comment>();

ListOf(comments, commentRow, reveal: jump)

jump(comment);   // scroll to that comment
jump.end();      // scroll to the last item
```

It works for rows that are far away and not built yet, whatever their
heights. A list that loads page by page has it built in:
`comments.show(comment)` and `comments.showEnd()`, called from the logic
after adding what the user wrote.
