// What each twin writes. The twins are plain Dart, so they are tested by
// their own names here; an app reaches them as `package:featherline`.
import 'package:featherline/core.dart' as core;
import 'package:featherline_html/src/twins.dart';
import 'package:flutter_test/flutter_test.dart';

/// The page at `/` of a site whose only screen shows [children].
Future<String> written(List<View> children, {bool live = false, String title = 'T'}) async {
  final Screen0 only = screen('/written/${_made++}', () => Page(title: title, children));
  return (await settledBody(only.path, live: live))!.html;
}

int _made = 0;

void main() {
  group('text and layout', () {
    test('the kinds of text are the elements they stand for', () async {
      final String html = await written(const <View>[
        Text('Big', kind: TextKind.title),
        Text('Part', kind: TextKind.heading),
        Text('Words <b>&</b> more'),
        Text('Small', kind: TextKind.caption, color: Color(0xFF112233), maxLines: 2),
      ]);
      expect(html, contains('<h1 class="fl-text fl-title">Big</h1>'));
      expect(html, contains('<h2 class="fl-text fl-heading">Part</h2>'));
      // What an app says is text, never markup.
      expect(html, contains('<p class="fl-text fl-body">Words &lt;b&gt;&amp;&lt;/b&gt; more</p>'));
      expect(html, contains('style="-webkit-line-clamp:2;color:#112233;" data-clamp>Small</p>'));
    });

    test('a page is one main with one h1, and its title', () async {
      final Screen0 one = screen('/page-test', () => const Page(title: 'Kites & co', <View>[Text('x')]));
      final Body body = (await settledBody(one.path))!;
      expect(body.title, 'Kites & co');
      expect('<h1'.allMatches(body.html).length, 1);
      expect(body.html, startsWith('<main class="fl-page">'));
      expect(body.html, contains('<h1 class="fl-text fl-title">Kites &amp; co</h1>'));
      final Screen0 wide = screen('/page-wide', () => const Page(title: 'W', <View>[], fullWidth: true));
      expect((await settledBody(wide.path))!.html, startsWith('<main class="fl-page fl-wide">'));
    });

    test('a column says its gap and how it lines things up', () async {
      final String html = await written(const <View>[
        Column(<View>[Text('a')], gap: Gap.lg, align: CrossAxisAlignment.center),
        Column(<View>[Text('b')], gap: Gap.none, align: CrossAxisAlignment.start),
      ]);
      expect(html, contains('<div class="fl-column" style="--gap:6;align-items:center">'));
      expect(html, contains('<div class="fl-column" style="--gap:0;align-items:flex-start">'));
    });
  });

  group('taps', () {
    final Screen0 there = screen('/taps/there', () => const Page(title: 'There', <View>[]));
    final Screen1<int> numbered = screenOf<int>('/taps/n/:n', (int n) => Page(title: 'N $n', const <View>[]));

    test('a tap made by go is a link; code is marked and never run', () async {
      int ran = 0;
      final Screen0 from = screen(
        '/taps/from',
        () => Page(title: 'From', <View>[
          Pressable(label: 'Go there', onTap: there.go(), builder: (_, _) => const Text('Go there')),
          Pressable(label: 'Seven', onTap: numbered.go(7), builder: (_, _) => const Text('Seven')),
          Pressable(label: 'Count', onTap: () => ran++, builder: (_, _) => const Text('Count')),
          Pressable(label: 'Off', onTap: null, builder: (_, _) => const Text('Off')),
        ]),
      );
      final Body plain = (await settledBody(from.path))!;
      expect(plain.html, contains('<a class="fl-press" href="/taps/there" aria-label="Go there">'));
      expect(plain.html, contains('<a class="fl-press" href="/taps/n/7" aria-label="Seven">'));
      expect(plain.html, contains('role="button" aria-disabled="true" data-needs-app aria-label="Count">'));
      expect(plain.html, contains('<a class="fl-press" role="button" aria-disabled="true" aria-label="Off">'));
      expect(plain.links, <String>['/taps/there', '/taps/n/7']);

      final Body live = (await settledBody(from.path, live: true))!;
      expect(live.html, contains('role="button" tabindex="0" data-tap="2" aria-label="Count">'));
      expect(ran, 0, reason: 'writing a page runs none of its taps');
      live.taps[2]();
      expect(ran, 1);
    });

    test('a screen with an argument reads it back from the address', () async {
      expect((await settledBody('/taps/n/42'))!.title, 'N 42');
      expect(await settledBody('/taps/n'), isNull);
      expect(await settledBody('/no/such/page'), isNull);
    });
  });

  group('fields', () {
    test('a text field is the browser\'s own, of the right kind, with its label', () async {
      final core.Cell<String> name = core.state('Ada "the first"');
      final core.Cell<String> note = core.state('two\nlines');
      final String html = await written(<View>[
        Input(name, label: 'Name', hint: 'Yours'),
        Input(core.state(''), label: 'Mail', kind: InputKind.email),
        Input(core.state(''), label: 'Count', kind: InputKind.number),
        Input(note, label: 'Note', lines: 3),
      ], live: true);
      expect(
        html,
        contains(
          '<span class="fl-label">Name</span><input type="text" value="Ada &quot;the first&quot;" data-input="0" placeholder="Yours">',
        ),
      );
      expect(html, contains('<input type="email" value="" data-input="1">'));
      expect(html, contains('<input type="text" inputmode="decimal" value="" data-input="2">'));
      expect(html, contains('<textarea rows="3" data-input="3">two\nlines</textarea>'));
    });

    test('a form field shows its error once it is touched, and not before', () async {
      final core.Field<String> mail = core.field('', <core.Rule<String>>[core.required('Needed')]);
      final Screen0 form = screen('/fields/form', () => Page(title: 'F', <View>[Input(mail, label: 'Mail')]));
      expect((await settledBody(form.path))!.html, isNot(contains('fl-error')));
      mail.touch();
      final String touched = (await settledBody(form.path))!.html;
      expect(touched, contains('aria-invalid="true"'));
      expect(touched, contains('<span class="fl-error" role="alert">Needed</span>'));
    });

    test('what is pressable can say it is a switch or a tick box, and when it cannot be changed', () async {
      bool? got;
      final Body body = (await settledBody(
        screen(
          '/fields/boxes',
          () => Page(title: 'B', <View>[
            Pressable(label: 'On', toggled: true, onTap: () => got = false, builder: (_, _) => const Text('s')),
            Pressable(label: 'Off', checked: false, onTap: null, builder: (_, _) => const Text('c')),
          ]),
        ).path,
        live: true,
      ))!;
      expect(
        body.html,
        contains('<a class="fl-press" role="switch" aria-checked="true" tabindex="0" data-tap="0" aria-label="On">'),
      );
      expect(
        body.html,
        contains('<a class="fl-press" role="checkbox" aria-checked="false" aria-disabled="true" aria-label="Off">'),
      );
      body.taps.single();
      expect(got, isFalse);
      // A box inside follows the ticked state through the stylesheet, and its
      // mark is in the ink around it.
      expect(
        const Style(selected: Style(fill: Tint.ink)).rules('.x', within: '.fl-press'),
        '.fl-press[aria-current] .x,.fl-press[aria-checked=true] .x,.fl-press:checked .x{background:currentColor;}',
      );
    });
  });

  group('markdown', () {
    test('is the HTML it stands for', () async {
      final String html = await written(const <View>[
        Markdown(
          '# Title\n\nSome **bold** and `code` and [a link](https://x.test).\n\n- one\n- [x] done\n\n> quoted\n\n'
          '| A | B |\n|---|---|\n| 1 | 2 |\n\n```dart\nvar x = 1 < 2;\n```\n\n<details><summary>More</summary>\n\nInside.\n\n</details>',
        ),
      ]);
      // The page's title is the h1; a document's own first heading is under it.
      expect(html, contains('<h2>Title</h2>'));
      expect(html, contains('<strong>bold</strong>'));
      expect(html, contains('<code>code</code>'));
      expect(html, contains('<a href="https://x.test">a link</a>'));
      expect(html, contains('<li class="fl-task"><input type="checkbox" class="fl-check" disabled checked> '));
      expect(html, contains('<blockquote><p>quoted</p></blockquote>'));
      expect(
        html,
        contains(
          '<table><thead><tr><th>A</th><th>B</th></tr></thead><tbody><tr><td>1</td><td>2</td></tr></tbody></table>',
        ),
      );
      expect(html, contains('<pre><code class="language-dart">var x = 1 &lt; 2;</code></pre>'));
      expect(html, contains('<details><summary>More</summary><p>Inside.</p></details>'));
    });

    test('colours and sizes among words are written as the text asks', () async {
      final String html = await written(const <View>[
        Markdown(
          'A <font color="red">warm</font> <big>day</big>, <span style="color:#0a7;font-size:80%">by the sea</span>.',
        ),
      ]);
      expect(html, contains('<span style="color:#ff0000">warm</span>'));
      expect(html, contains('<span style="font-size:1.2em">day</span>'));
      expect(html, contains('<span style="color:#00aa77;font-size:0.8em">by the sea</span>'));
    });

    test('where words are set, raised words, and a footnote\'s mark that leads to its note', () async {
      final String html = await written(const <View>[
        Markdown(
          '<h2 align="center">Kites</h2>\n\n<p align="right">By the sea</p>\n\n'
          'The 2<sup>nd</sup> sail, CO<sub>two</sub> and x<sup>2</sup>[^a].\n\n[^a]: City roast.',
        ),
        Markdown('Another[^b].\n\n[^b]: Its own note.'),
      ]);
      expect(html, contains('<h3 style="text-align:center">Kites</h3>'));
      expect(html, contains('<p style="text-align:end">By the sea</p>'));
      expect(html, contains('2<sup>nd</sup> sail, CO<sub>two</sub> and x²'));
      // Each text's notes are its own on the page.
      expect(html, contains('<a href="#fl-note-0-1">¹</a>'));
      expect(html, contains('<li id="fl-note-0-1"><p>City roast.</p></li>'));
      expect(html, contains('<a href="#fl-note-1-1">¹</a>'));
      expect(html, contains('<li id="fl-note-1-1"><p>Its own note.</p></li>'));
    });

    test('markup in the text is text', () async {
      final String html = await written(const <View>[Markdown('A <script>alert(1)</script> and `<b>`')]);
      expect(html, isNot(contains('<script>')));
    });
  });
}
