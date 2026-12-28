# Markdown

```dart
Markdown(issue.body, onLink: openLink)
```

Shows text written in markdown in the app's own type and colours:
headings, bold, italic, strike-through, inline code, links, bare web
addresses, bulleted, numbered and task lists (nested), quotes, code blocks,
tables and images. Wide code and tables scroll sideways, so nothing
overflows on a narrow phone or with large text. A link is announced as a
link and calls `onLink` with its address; the app decides what opening
means (another screen, or the browser).

A line end inside a paragraph starts a new line, as in comments and chat.
Pass `lineBreaks: false` for a document whose lines are wrapped by hand.

The text can be selected and copied: a long press selects a word and
shows handles and a menu with Copy and Select all where text is selected
by touch, and a mouse drags to select. A selection reaches across
paragraphs, lists and quotes. Pass `selectable: false` for a short label
that should not be.

For logic and one-line previews, without any UI:

```dart
plainText('**Fixed** in `api`')   // 'Fixed in api'
parseMarkdown(text)               // the blocks, to show some other way
```
