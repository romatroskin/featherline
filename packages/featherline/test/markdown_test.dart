import 'package:featherline/core.dart';
import 'package:flutter_test/flutter_test.dart';

String spans(List<MdSpan> s) => s.join(' ');
String para(String text, {bool lineBreaks = true}) =>
    spans((parseMarkdown(text, lineBreaks: lineBreaks).single as MdParagraph).spans);

void main() {
  group('marks inside a line', () {
    test('bold, italic, both and strike-through', () {
      expect(para('a **b** c'), '"a " "b"[b] " c"');
      expect(para('a *b* _c_'), '"a " "b"[i] " " "c"[i]');
      expect(para('***both***'), '"both"[b,i]');
      expect(para('~~gone~~ and ~gone~'), '"gone"[s] " and " "gone"[s]');
    });

    test('one mark inside another', () {
      expect(para('**bold *it***'), '"bold "[b] "it"[b,i]');
      expect(para('*a **b** c*'), '"a "[i] "b"[b,i] " c"[i]');
      expect(para('**see `x` now**'), '"see "[b] "x"[b,c] " now"[b]');
    });

    test('marks inside a link\'s address do not disturb the marks around it', () {
      expect(
        para('_Requested by **Ana** · [project thread](https://x.dev/a_b/c_d?e_f=1)_'),
        '"Requested by "[i] "Ana"[b,i] " · "[i] "project thread"[i,link=https://x.dev/a_b/c_d?e_f=1]',
      );
      expect(para('*see [it](https://x.dev/a*b) now*'), '"see "[i] "it"[i,link=https://x.dev/a*b] " now"[i]');
      expect(para('_a snake_case word inside_'), '"a snake_case word inside"[i]');
    });

    test('marks that are not marks stay as written', () {
      expect(para('snake_case_name and 2 * 3 * 4'), '"snake_case_name and 2 * 3 * 4"');
      expect(para(r'\*not italic\*'), '"*not italic*"');
      expect(para('an open **mark'), '"an open **mark"');
      expect(para('a_b_ c'), '"a_b_ c"');
    });

    test('code keeps what is inside as written', () {
      expect(para('use `a*b*c` here'), '"use " "a*b*c"[c] " here"');
      expect(para('``a ` b``'), '"a ` b"[c]');
      expect(para('a lone ` tick'), '"a lone ` tick"');
    });

    test('links, with marks in their text', () {
      expect(para('[the docs](https://x.dev/a)'), '"the docs"[link=https://x.dev/a]');
      expect(
        para('[**bold** link](https://x.dev "title")'),
        '"bold"[b,link=https://x.dev] " link"[link=https://x.dev]',
      );
      expect(para('[a](https://x.dev/a_(b))'), '"a"[link=https://x.dev/a_(b)]');
      expect(para('[not a link] (x)'), '"[not a link] (x)"');
    });

    test('a name and a number are links where the app says they lead', () {
      String spans(String text) =>
          (parseMarkdown(
                    text,
                    names: (String name) => name == 'nobody' ? null : 'https://x.dev/$name',
                    numbers: (int number) => 'https://x.dev/issues/$number',
                  ).single
                  as MdParagraph)
              .spans
              .join(' ');
      expect(
        spans('Thanks @ada-l, see #12.'),
        '"Thanks " "@ada-l"[link=https://x.dev/ada-l] ", see " "#12"[link=https://x.dev/issues/12] "."',
      );
      expect(spans('@team/core did it'), '"@team/core"[link=https://x.dev/team/core] " did it"');
      // One the app does not know stays a word, and so does what only looks like one.
      expect(spans('@nobody wrote to a@b.dev about C#7 and #12a'), '"@nobody wrote to a@b.dev about C#7 and #12a"');
      // Unless the app says, they are words.
      expect((parseMarkdown('@ada #12').single as MdParagraph).spans.join(' '), '"@ada #12"');
      // In code they are code.
      expect(spans('`@ada`'), '"@ada"[c]');
    });

    test('bare addresses become links, without the full stop after them', () {
      expect(para('see https://x.dev/a?b=1.'), '"see " "https://x.dev/a?b=1"[link=https://x.dev/a?b=1] "."');
      expect(para('(https://x.dev/a)'), '"(" "https://x.dev/a"[link=https://x.dev/a] ")"');
      expect(
        para('<https://x.dev> www.x.dev'),
        '"https://x.dev"[link=https://x.dev] " " "www.x.dev"[link=https://www.x.dev]',
      );
      expect(para('<me@x.dev>'), '"me@x.dev"[link=mailto:me@x.dev]');
    });

    test('images carry their description and address', () {
      expect(para('![a chart](https://x.dev/c.png)'), '"a chart"[image=https://x.dev/c.png]');
    });

    test('a line end is a new line in a comment and a space in a document', () {
      expect(para('one\ntwo'), '"one" <br> "two"');
      expect(para('one\ntwo', lineBreaks: false), '"one two"');
      expect(para('one  \ntwo', lineBreaks: false), '"one" <br> "two"');
    });
  });

  group('blocks', () {
    test('headings, paragraphs and rules', () {
      final blocks = parseMarkdown('# Title\n\nSome text\nmore\n\n---\n\n### Third ##\n');
      expect(blocks.map((b) => b.runtimeType), [MdHeading, MdParagraph, MdRule, MdHeading]);
      expect((blocks[0] as MdHeading).level, 1);
      expect(spans((blocks[0] as MdHeading).spans), '"Title"');
      expect((blocks[3] as MdHeading).level, 3);
      expect(spans((blocks[3] as MdHeading).spans), '"Third"');
    });

    test('a hash without a space is not a heading', () {
      expect(para('#123 is fixed'), '"#123 is fixed"');
    });

    test('fenced code keeps its lines and names its language', () {
      final code = parseMarkdown('```dart\nfinal a = 1;\n\n  **b**\n```\nafter');
      expect((code[0] as MdCode).text, 'final a = 1;\n\n  **b**');
      expect((code[0] as MdCode).language, 'dart');
      expect(code[1], isA<MdParagraph>());
    });

    test('code that is never closed runs to the end', () {
      final code = parseMarkdown('```\na\nb');
      expect((code.single as MdCode).text, 'a\nb');
    });

    test('a bulleted list with a nested list', () {
      final list = parseMarkdown('- one\n- two\n  - inner\n  - more\n- three').single as MdList;
      expect(list.ordered, false);
      expect(list.items.length, 3);
      final second = list.items[1].blocks;
      expect(second.map((b) => b.runtimeType), [MdParagraph, MdList]);
      expect((second[1] as MdList).items.length, 2);
    });

    test('a numbered list keeps its first number', () {
      final list = parseMarkdown('3. three\n4. four').single as MdList;
      expect(list.ordered, true);
      expect(list.start, 3);
      expect(list.items.length, 2);
    });

    test('task items know whether they are ticked', () {
      final list = parseMarkdown('- [x] done\n- [ ] not yet\n- plain').single as MdList;
      expect(list.items.map((i) => i.checked), [true, false, null]);
      expect(spans((list.items[0].blocks.single as MdParagraph).spans), '"done"');
    });

    test('items apart by a blank line are one list', () {
      final blocks = parseMarkdown('- one\n\n- two\n\nafter');
      expect(blocks.map((b) => b.runtimeType), [MdList, MdParagraph]);
      expect((blocks[0] as MdList).items.length, 2);
    });

    test('a list right after a paragraph', () {
      final blocks = parseMarkdown('Changes:\n- one\n- two');
      expect(blocks.map((b) => b.runtimeType), [MdParagraph, MdList]);
    });

    test('a year at the start of a line does not start a list', () {
      expect(parseMarkdown('It shipped in\n2026. Then more.').single, isA<MdParagraph>());
    });

    test('a quote holds blocks of its own', () {
      final quote = parseMarkdown('> said **this**\n> - and\n> - that\n\nafter')[0] as MdQuote;
      expect(quote.blocks.map((b) => b.runtimeType), [MdParagraph, MdList]);
    });

    test('a table has a header and rows of cells', () {
      final table =
          parseMarkdown('| Name | Lines |\n|---|--:|\n| `api` | 58 |\n| old \\| new | 165 |').single as MdTable;
      expect(table.header.map(spans), ['"Name"', '"Lines"']);
      expect(table.rows.length, 2);
      expect(spans(table.rows[0][0]), '"api"[c]');
      expect(spans(table.rows[1][0]), '"old | new"');
    });

    test('a line with a bar but no rule under it is a paragraph', () {
      expect(parseMarkdown('a | b\nc').single, isA<MdParagraph>());
    });

    test('html comments are left out', () {
      expect(para('<!-- a template\nhint -->\nReal text'), '"Real text"');
    });

    test('empty text is no blocks', () {
      expect(parseMarkdown(''), isEmpty);
      expect(parseMarkdown('\n\n  \n'), isEmpty);
    });
  });

  test('plain text for a preview', () {
    expect(
      plainText('## What\n\nAdds **`api`** and a [stand-in](https://x.dev).\n\n- one\n- [x] two\n\n```\ncode\n```'),
      'What Adds api and a stand-in. one two code',
    );
  });

  test('odd input never throws', () {
    for (final text in [
      '*',
      '**',
      '`',
      '[',
      '![',
      '[a](',
      '[a](b',
      '> ',
      '-',
      '1.',
      '|',
      '|\n|-|',
      '~~~',
      '\\',
      '<',
      '_',
      '***',
      '[]()',
      '![]()',
      '- \n  - \n',
      '#',
      '\t\t',
      '* * *',
      '[a]( "b',
      '``` `',
    ]) {
      parseMarkdown(text);
      plainText(text);
    }
  });
}
