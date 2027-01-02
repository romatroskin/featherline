import 'package:featherline/core.dart';
import 'package:flutter_test/flutter_test.dart';

String spans(List<MdSpan> s) => s.join(' ');
String para(String text) => spans((parseMarkdown(text).single as MdParagraph).spans);

/// The blocks of [text], each on a line, with what is inside in brackets.
String shape(List<MdBlock> blocks) => blocks
    .map(
      (MdBlock block) => switch (block) {
        MdHeading(:final int level, :final List<MdSpan> spans) => 'h$level(${spans.map((MdSpan s) => s.text).join()})',
        MdParagraph(:final List<MdSpan> spans) => 'p(${spans.map((MdSpan s) => s.lineBreak ? '/' : s.text).join()})',
        MdCode(:final String text, :final String? language) => 'code:$language(${text.replaceAll('\n', r'\n')})',
        MdQuote(:final List<MdBlock> blocks) => 'quote[${shape(blocks)}]',
        MdList(:final List<MdItem> items, :final bool ordered) =>
          '${ordered ? 'ol' : 'ul'}[${items.map((MdItem i) => shape(i.blocks)).join(' | ')}]',
        MdRule() => 'rule',
        MdDetails(:final List<MdSpan> summary, :final List<MdBlock> blocks, :final bool open) =>
          'details${open ? '*' : ''}(${summary.map((MdSpan s) => s.text).join()})[${shape(blocks)}]',
        MdTable(:final List<List<MdSpan>> header, :final List<List<List<MdSpan>>> rows) =>
          'table(${header.map((List<MdSpan> c) => c.map((MdSpan s) => s.text).join()).join(',')})'
              '[${rows.map((List<List<MdSpan>> r) => r.map((List<MdSpan> c) => c.map((MdSpan s) => s.text).join()).join(',')).join(' | ')}]',
      },
    )
    .join(' ');

void main() {
  group('tags among words', () {
    test('bold, italics, strike-through and code', () {
      expect(para('a <b>b</b> <strong>c</strong>'), '"a " "b"[b] " " "c"[b]');
      expect(para('<i>a</i> <em>b</em>'), '"a"[i] " " "b"[i]');
      expect(para('<s>a</s><del>b</del>'), '"a"[s] "b"[s]');
      expect(para('press <kbd>Cmd</kbd> or <code>a &lt; b</code>'), '"press " "Cmd"[c] " or " "a < b"[c]');
      expect(para('<b>bold <i>both</i></b>'), '"bold "[b] "both"[b,i]');
    });

    test('markdown inside a tag is still read', () {
      expect(para('<b>see `x` and *y*</b>'), '"see "[b] "x"[b,c] " and "[b] "y"[b,i]');
    });

    test('a link and a picture', () {
      expect(
        para('<a href="https://x.dev/a?b=1&amp;c=2">the <b>docs</b></a>'),
        '"the "[link=https://x.dev/a?b=1&c=2] "docs"[b,link=https://x.dev/a?b=1&c=2]',
      );
      expect(para("<a href='https://x.dev'>x</a>"), '"x"[link=https://x.dev]');
      expect(para('<img src="https://x.dev/a.png" alt="A chart" width="16">'), '"A chart"[image=https://x.dev/a.png]');
      expect(para('<img src="a.png"/> end'), '""[image=a.png] " end"');
      // An anchor with nowhere to go is its words.
      expect(para('<a name="top">Top</a>'), '"Top"');
    });

    test('a line break', () {
      expect(para('one<br>two<br/>three<br />four'), '"one" <br> "two" <br> "three" <br> "four"');
    });

    test('a tag with no look of its own is dropped and its words kept', () {
      expect(para('<span class="note">note</span> <u>u</u> <abbr title="x">abbr</abbr>'), '"note" " " "u" " " "abbr"');
      expect(para('<relative-time datetime="2026-12-29T18:58:25Z">Dec 29</relative-time>'), '"Dec 29"');
    });

    test('what is not for reading is left out', () {
      expect(para('a<script>alert(1)</script>b<style>p{}</style>c'), '"a" "b" "c"');
    });

    test('a tag left open or closed alone is left out', () {
      expect(para('a <b>b and c'), '"a b and c"');
      expect(para('a</td> b</div>'), '"a b"');
    });

    test('angle brackets that are not HTML stay as written', () {
      expect(para('a List<T> and Map<String, int> and <int>'), '"a List<T> and Map<String, int> and <int>"');
      expect(para('if a < b and c > d'), '"if a < b and c > d"');
      expect(para('<https://x.dev>'), '"https://x.dev"[link=https://x.dev]');
      expect(para('`<b>code</b>` stays'), '"<b>code</b>"[c] " stays"');
    });

    test('entities', () {
      expect(para('a &amp; b &lt;c&gt; &quot;d&quot; &#39;e&#x27; &copy; &hellip;'), '"a & b <c> "d" \'e\' © …"');
      expect(para('R&D, a & b, &nosuch; &#0;'), '"R&D, a & b, &nosuch; &#0;"');
    });
  });

  group('blocks', () {
    test('a table', () {
      expect(
        shape(
          parseMarkdown(
            '<table>\n<tr><th>Name</th><th>Status</th></tr>\n<tr><td>site</td><td><b>Ready</b></td></tr>\n</table>',
          ),
        ),
        'table(Name,Status)[site,Ready]',
      );
    });

    test('a table as a bot writes it: on many lines, with attributes, links and pictures', () {
      const String comment = '''
## Deploying with Workers

<table>
<thead><tr><th>Name</th><th>Status</th><th>Preview</th><th>Commit</th></tr></thead>
<tbody>
<tr>
<td><a href="https://dash.x.dev/a">site</a></td>
<td align="center" valign="middle"><img src="https://x.dev/ok.png" height="16" width="16"
alt="✅"> <a href="https://dash.x.dev/b">Build</a> succeeded</td>
<td>No Preview URL was reported.<br><sub>This is likely because previews are disabled.</sub></td>
<td>6c4cfbd</td>
</tr>
</tbody>
</table>

<sub>Updated: <relative-time datetime="2026-12-29T18:58:25.502Z">Dec 29, 2026</relative-time> | <a href="https://dash.x.dev/c">Dashboard</a></sub>
''';
      final List<MdBlock> blocks = parseMarkdown(comment);
      expect(
        shape(blocks),
        'h2(Deploying with Workers) '
        'table(Name,Status,Preview,Commit)'
        '[site,✅ Build succeeded,No Preview URL was reported.\nThis is likely because previews are disabled.,6c4cfbd] '
        'p(Updated: Dec 29, 2026 | Dashboard)',
      );
      final MdTable table = blocks[1] as MdTable;
      expect(spans(table.rows.single[0]), '"site"[link=https://dash.x.dev/a]');
      expect(
        spans(table.rows.single[1]),
        '"✅"[image=https://x.dev/ok.png] " " "Build"[link=https://dash.x.dev/b] " succeeded"',
      );
      // Not a tag is left on the page.
      expect(plainText(comment), isNot(contains('<')));
    });

    test('a table without heading cells takes its first row, and short rows are filled', () {
      expect(shape(parseMarkdown('<table><tr><td>a</td><td>b</td></tr><tr><td>c</td></tr></table>')), 'table(a,b)[c,]');
    });

    test('a part that folds away, with markdown inside', () {
      expect(
        shape(
          parseMarkdown(
            '<details>\n<summary>Stack <b>trace</b></summary>\n\n```dart\nfinal a = 1;\n```\n\nSee **above**.\n</details>\n\nAfter',
          ),
        ),
        r'details(Stack trace)[code:dart(final a = 1;) p(See above.)] p(After)',
      );
      expect(shape(parseMarkdown('<details open><summary>S</summary>x</details>')), 'details*(S)[p(x)]');
      expect(shape(parseMarkdown('<details>\nno summary\n</details>')), 'details(Details)[p(no summary)]');
    });

    test('one folded part inside another', () {
      expect(
        shape(
          parseMarkdown(
            '<details><summary>Out</summary>\n<details><summary>In</summary>\ndeep\n</details>\n</details>',
          ),
        ),
        'details(Out)[details(In)[p(deep)]]',
      );
    });

    test('lists, also one inside another', () {
      expect(
        shape(parseMarkdown('<ul>\n  <li>one</li>\n  <li>two <b>bold</b></li>\n</ul>')),
        'ul[p(one) | p(two bold)]',
      );
      expect(shape(parseMarkdown('<ol><li>a<li>b</ol>')), 'ol[p(a) | p(b)]');
      expect(
        shape(parseMarkdown('<ul><li>a<ul><li>a1</li><li>a2</li></ul></li><li>b</li></ul>')),
        'ul[p(a) ul[p(a1) | p(a2)] | p(b)]',
      );
    });

    test('a heading, a rule, a quote and code', () {
      expect(shape(parseMarkdown('<h1 align="center">Featherline</h1>')), 'h1(Featherline)');
      expect(shape(parseMarkdown('a\n<hr>\nb')), 'p(a) rule p(b)');
      expect(shape(parseMarkdown('<blockquote>\nsaid **so**\n</blockquote>')), 'quote[p(said so)]');
      expect(
        shape(parseMarkdown('<pre><code class="language-dart">final a = &lt;int&gt;[];\n</code></pre>')),
        r'code:dart(final a = <int>[];)',
      );
      expect(shape(parseMarkdown('<pre>\n  two\n    four\n</pre>')), r'code:null(  two\n    four)');
    });

    test('wrappers with no look are gaps between blocks', () {
      expect(
        shape(
          parseMarkdown(
            '<div align="center">\n<img src="logo.png" alt="Logo">\n</div>\n\n<p>One</p>\n<p align="center">\nTwo\n</p>',
          ),
        ),
        'p(Logo) p(One) p(Two)',
      );
    });

    test('a paragraph that was only tags is not there', () {
      expect(shape(parseMarkdown('a\n\n<script>alert(1)</script>\n\n<span></span>\n\nb')), 'p(a) p(b)');
    });

    test('HTML inside a code fence is code', () {
      expect(
        shape(parseMarkdown('```html\n<table><tr><td>a</td></tr></table>\n```')),
        r'code:html(<table><tr><td>a</td></tr></table>)',
      );
    });

    test('a block tag that never closes does not swallow the page', () {
      expect(shape(parseMarkdown('<details>\nopen forever\n\nnext')), 'p(open forever) p(next)');
      expect(shape(parseMarkdown('<table>\nnot a table')), 'p(not a table)');
    });

    test('text after a closing tag on the same line is kept', () {
      expect(shape(parseMarkdown('<details><summary>S</summary>x</details> and more')), 'details(S)[p(x)] p(and more)');
    });
  });

  test('a line that names an address for links shows nothing', () {
    expect(shape(parseMarkdown('[bot-data]: #eyJ2ZXJzaW9uIjoy\n\nBuilt.')), 'p(Built.)');
    expect(shape(parseMarkdown('See below.\n\n[docs]: https://example.com "The docs"\n')), 'p(See below.)');
    // Words that only look like one stay.
    expect(parseMarkdown('[note]: this is said in full').single, isA<MdParagraph>());
    // And inside a paragraph it is a line of the paragraph.
    expect(parseMarkdown('Kept\n[a]: b').length, 1);
  });

  test('an icon beside words is left out, a picture with a description is kept', () {
    final List<MdSpan> icon =
        (parseMarkdown(
                  '<img src="https://x.test/tick.png" width="16" height="16" alt=""> <a href="https://x.test/log">Build succeeded</a>',
                ).single
                as MdParagraph)
            .spans;
    expect(icon.any((MdSpan s) => s.image != null), isFalse);
    expect(icon.map((MdSpan s) => s.text).join().trim(), 'Build succeeded');
    final List<MdSpan> kept =
        (parseMarkdown('<img src="https://x.test/shot.png" width="16" alt="A screenshot">').single as MdParagraph)
            .spans;
    expect(kept.single.image, 'https://x.test/shot.png');
    final List<MdSpan> large =
        (parseMarkdown('<img src="https://x.test/shot.png" width="600" alt="">').single as MdParagraph).spans;
    expect(large.single.image, 'https://x.test/shot.png');
  });

  group('where words are set', () {
    MdAlign? of(MdBlock block) => switch (block) {
      MdParagraph(:final MdAlign? align) || MdHeading(:final MdAlign? align) => align,
      _ => null,
    };

    test('a wrapper says where what is inside it is set, until it closes', () {
      final List<MdBlock> blocks = parseMarkdown(
        '<div align="center">\n\n# Kites\n\nSewn by the sea.\n\n</div>\n\nAfter it.',
      );
      expect(blocks.map(of), <MdAlign?>[MdAlign.center, MdAlign.center, null]);
    });

    test('a paragraph and a heading say it for themselves', () {
      final List<MdBlock> blocks = parseMarkdown(
        '<p align="right">To the end.</p>\n\n<h2 align="center">In the middle</h2>\n\n'
        '<p align="center">\n  <img src="https://x.test/a.png" alt="A">\n</p>\n\n<center>Old style</center>\n\nPlain.',
      );
      expect(blocks.map(of), <MdAlign?>[MdAlign.end, MdAlign.center, MdAlign.center, MdAlign.center, null]);
      expect((blocks[0] as MdParagraph).spans.single.text, 'To the end.');
    });

    test('text that says nothing is set where reading starts', () {
      expect(parseMarkdown('# Title\n\nWords.').map(of), <MdAlign?>[null, null]);
    });
  });

  group('colours and sizes among words', () {
    test('a colour by name, by number, and in a style', () {
      expect(para('A <font color="red">warm</font> day'), '"A " "warm"[color=#ff0000] " day"');
      expect(para('<span style="color: #0a7">sea</span>'), '"sea"[color=#00aa77]');
      expect(
        para('<span style="background-color: red; color: rgb(10, 20, 30) !important">ink</span>'),
        '"ink"[color=#0a141e]',
      );
      expect(mdColor('#336699cc'), 0xFF336699);
      expect(mdColor('RebeccaPurple'), 0xFF663399);
      expect(mdColor('rgb(0 128 255 / 50%)'), 0xFF0080FF);
    });

    test('a colour this does not read is left out, and the words stay', () {
      expect(para('<font color="var(--ink)">plain</font>'), '"plain"');
      expect(para('<span style="color: rgb(300, 0, 0)">plain</span>'), '"plain"');
      expect(mdColor('#12'), isNull);
    });

    test('the colour nearest the words is theirs', () {
      expect(
        para('<font color="red">a <font color="blue">b</font> c</font>'),
        '"a "[color=#ff0000] "b"[color=#0000ff] " c"[color=#ff0000]',
      );
    });

    test('larger and smaller, by tag, by font size and in a style', () {
      expect(para('<big>loud</big> and <small>quiet</small>'), '"loud"[x1.20] " and " "quiet"[x0.85]');
      expect(
        para('<font size="5">five</font> <font size="+1">up</font> <font size="-1">down</font>'),
        '"five"[x1.50] " " "up"[x1.13] " " "down"[x0.82]',
      );
      expect(
        para(
          '<span style="font-size: 24px">a</span><span style="font-size:150%">b</span>'
          '<span style="font-size: 0.8em">c</span><span style="font-size: x-large">d</span>',
        ),
        '"a"[x1.50] "b"[x1.50] "c"[x0.80] "d"[x1.50]',
      );
    });

    test('sizes inside each other multiply, within bounds', () {
      expect(para('<big><big>very</big></big>'), '"very"[x1.44]');
      expect(para('<span style="font-size: 900px">huge</span>'), '"huge"[x3.00]');
      expect(para('<span style="font-size: 1px">tiny</span>'), '"tiny"[x0.50]');
    });

    test('with the other looks, and on a link', () {
      expect(
        para('<font color="green">**bold** and [a link](https://x.dev)</font>'),
        '"bold"[b,color=#008000] " and "[color=#008000] "a link"[color=#008000,link=https://x.dev]',
      );
    });
  });
}
