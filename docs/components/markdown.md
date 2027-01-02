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

Where `@ada` and `#123` lead depends on the app, so they are words unless
it says. Each function answers with the address, or null for one that
stays a word:

```dart
Markdown(
  comment.body,
  names: (String name) => 'https://github.com/$name',
  numbers: (int number) => 'https://github.com/$repo/issues/$number',
  onLink: openLink,
)
```

A line end inside a paragraph starts a new line, as in comments and chat.
Pass `lineBreaks: false` for a document whose lines are wrapped by hand.

A code block that names its language is coloured by what its parts are:
comments, strings, numbers and the words the language reserves, in the
theme's own colours, so it follows light and dark.

````text
```dart
final count = state(0); // a value
```
````

It knows Dart, JavaScript and TypeScript, JSON, YAML, shell, Python,
Swift, Kotlin, Java, C and C++, C#, Go, Rust, SQL, Ruby, TOML, CSS, HTML
and XML, and diffs, by their usual short names (`js`, `ts`, `sh`, `py`,
`kt`, `yml`). It is a reading aid, not a parser: code in another
language, or with no language named, is shown plain. A colour that could
not be read on the block's background is not used.

## HTML in the text

People put HTML in Markdown, and bots write whole comments in it. The
common kinds are read:

| Written | Shown as |
|---|---|
| `<table>` with `<tr>`, `<th>`, `<td>` | a table |
| `<details>` with `<summary>` | a part that folds away under its summary; `open` starts it unfolded |
| `<ul>`, `<ol>`, `<li>`, `<blockquote>`, `<pre>`, `<h1>` to `<h6>`, `<hr>` | what Markdown would give |
| `<b>`, `<strong>`, `<i>`, `<em>`, `<s>`, `<del>`, `<code>`, `<kbd>` | bold, italics, struck through, code |
| `<a href>`, `<img src alt>`, `<br>` | a link, a picture's link, a line break |
| `<sub>`, `<sup>` | lowered or raised: numbers and signs as letters of their own (H₂O, x²), words set small below or above the line |
| `<font color size>`, `<big>`, `<small>`, `style="color: …; font-size: …"` on a tag among words | the words in that colour, at that size |
| `align=` on `<p>`, `<div>`, `<h1>` to `<h6>`; `<center>` | the words, or a picture, set in the middle or at the end |
| `&amp;`, `&lt;`, `&nbsp;`, `&#39;` and their kind | what they stand for |

Markdown inside these is still read. A tag with no look of its own
(`<span>`, `<u>`) is dropped and its words kept; `<script>` and
`<style>` are left out with what is in them.

A colour is a name (`red`, `royalblue`), `#rgb`, `#rrggbb` or
`rgb(r, g, b)`. It is shown as written, on a light and on a dark screen
alike: a text written for a white page can be hard to read on a dark one,
and the text's writer is the one who can mend that. A size stays between
half and three times the text's own. A colour or a size set on a whole
paragraph or heading, and a background colour, are not followed. Angle brackets that are not HTML,
as in `List<T>`, stay as written, and so does HTML inside code.

Two things are left out because they are not for reading. A small picture
with an empty description (`<img width="16" alt="">`) is an icon beside
words that already say it. A line that names an address for links
elsewhere, `[name]: https://...`, shows nothing itself.

## Links by name, and footnotes

```md
See [the manual][docs] or the [road map].[^1]

[docs]: https://example.com/docs
[road map]: https://example.com/road
[^1]: It changes every month.
```

A link may give a name in place of an address, as `[text][name]`,
`[name][]` or `[name]` alone, and the address is said once anywhere in
the text. Names match whatever their case. Brackets with no such name
stay as written.

A footnote's mark, `[^1]`, becomes a raised number, and the notes it
points to are listed under a rule at the end, numbered in the order they
are first used. A note that nothing points to is left out. A tap on the
mark brings its note into view.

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
