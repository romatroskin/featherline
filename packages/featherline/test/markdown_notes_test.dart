import 'package:featherline/core.dart';
import 'package:flutter_test/flutter_test.dart';

String spans(List<MdSpan> s) => s.join(' ');
List<MdSpan> first(String text) => (parseMarkdown(text).first as MdParagraph).spans;
String words(MdBlock block) => (block as MdParagraph).spans.map((MdSpan s) => s.text).join();

void main() {
  group('links by name', () {
    test('text and name, the name alone, and the name with empty brackets', () {
      const String defs =
          '\n\n[docs]: https://example.com/docs\n[Road Map]: <https://example.com/road> "Where it goes"';
      expect(spans(first('See [the manual][docs].$defs')), '"See " "the manual"[link=https://example.com/docs] "."');
      expect(spans(first('See [docs].$defs')), '"See " "docs"[link=https://example.com/docs] "."');
      expect(spans(first('See [docs][].$defs')), '"See " "docs"[link=https://example.com/docs] "."');
      // Names are matched whatever their case and spacing.
      expect(spans(first('The [road  map] is long.$defs')), contains('link=https://example.com/road'));
      // The lines that say where a name leads show nothing.
      expect(parseMarkdown('See [docs].$defs').length, 1);
    });

    test('marks inside the text of the link are kept', () {
      expect(
        spans(first('[**bold** move][m]\n\n[m]: https://x.test')),
        '"bold"[b,link=https://x.test] " move"[link=https://x.test]',
      );
    });

    test('a picture by name', () {
      final MdSpan picture = first('![A heron][pic]\n\n[pic]: https://x.test/heron.png').single;
      expect(picture.image, 'https://x.test/heron.png');
      expect(picture.text, 'A heron');
    });

    test('brackets with no such name stay as written, and so does a task', () {
      expect(spans(first('An array [0] and [text][nowhere].')), '"An array [0] and [text][nowhere]."');
      expect(spans(first('a [x](https://y.test) b\n\n[x]: https://other.test')), contains('link=https://y.test'));
      final MdList list = parseMarkdown('- [x] done\n- [ ] not\n\n[x]: https://x.test').first as MdList;
      expect(list.items.first.checked, isTrue);
    });

    test('a name defined inside code is not a name', () {
      expect(spans(first('See [docs].\n\n```\n[docs]: https://example.com\n```')), '"See [docs]."');
    });
  });

  group('footnotes', () {
    test('a mark becomes a raised number and the notes are listed at the end, in the order used', () {
      final List<MdBlock> blocks = parseMarkdown(
        'Roasted light[^b], rested four days[^a]. Light again[^b].\n\n'
        '[^a]: Longer for naturals.\n'
        '[^b]: City roast,\n    dropped at 205.\n'
        '[^unused]: Never pointed to.\n',
      );
      expect(words(blocks.first), 'Roasted light¹, rested four days². Light again¹.');
      expect(blocks[1], isA<MdRule>());
      final MdList notes = blocks[2] as MdList;
      expect(notes.ordered, isTrue);
      expect(notes.items.length, 2);
      expect(words(notes.items[0].blocks.single), 'City roast,\ndropped at 205.');
      expect(words(notes.items[1].blocks.single), 'Longer for naturals.');
    });

    test('a note may hold marks and links, and may point to another note', () {
      final List<MdBlock> blocks = parseMarkdown(
        'One[^1].\n\n[^1]: See **this**[^2] and [docs].\n[^2]: The end.\n\n[docs]: https://x.test',
      );
      final MdList notes = blocks.last as MdList;
      expect(notes.items.length, 2);
      final List<MdSpan> one = (notes.items.first.blocks.single as MdParagraph).spans;
      expect(one.any((MdSpan s) => s.bold && s.text == 'this'), isTrue);
      expect(one.any((MdSpan s) => s.link == 'https://x.test'), isTrue);
      expect(one.any((MdSpan s) => s.text == '²'), isTrue);
    });

    test('a mark leads to its note, and the list of notes says it is one', () {
      final List<MdBlock> blocks = parseMarkdown('One[^a] and two[^b].\n\n[^a]: First.\n[^b]: Second.');
      expect(spans(first('One[^a] and two[^b].\n\n[^a]: First.\n[^b]: Second.')), contains('"²"[link=#note-2]'));
      expect((blocks.last as MdList).notes, isTrue);
      expect((parseMarkdown('1. One\n2. Two').single as MdList).notes, isFalse);
    });

    test('a mark with no note stays as written, and text without notes gets no list', () {
      expect(spans(first('Nothing here[^9].')), '"Nothing here[^9]."');
      expect(parseMarkdown('Plain.').length, 1);
    });

    test('one text\'s notes do not leak into the next', () {
      parseMarkdown('A[^1].\n\n[^1]: Note.\n\n[n]: https://x.test');
      expect(spans(first('B[^1] and [n].')), '"B[^1] and [n]."');
    });
  });

  group('sub and sup', () {
    test('numbers and signs get their own raised and lowered letters', () {
      expect(
        spans(first('H<sub>2</sub>O and x<sup>2</sup> and 10<sup>-3</sup>')),
        '"H" "₂" "O and x" "²" " and 10" "⁻³"',
      );
    });

    test('words sit above or below the line; numbers have letters of their own and do not', () {
      final List<MdSpan> s = first('2<sup>nd</sup> and CO<sub>two</sub> and x<sup>2</sup>');
      expect(s[1].text, 'nd');
      expect(s[1].raised && s[1].small && !s[1].lowered, isTrue);
      expect(s[3].text, 'two');
      expect(s[3].lowered && !s[3].raised, isTrue);
      expect(s.last.text, '²');
      expect(s.last.raised, isFalse);
    });

    test('words are set smaller, with their marks kept', () {
      final List<MdSpan> s = first('<sub>Updated <b>today</b></sub> and 2<sup>nd</sup>');
      expect(s[0].small, isTrue);
      expect(s[1].small && s[1].bold, isTrue);
      expect(s.last.text, 'nd');
      expect(s.last.small, isTrue);
      expect(s[2].small, isFalse);
    });
  });
}
