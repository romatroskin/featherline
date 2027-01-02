/// Reading markdown: the text format of issue trackers, chats and notes.
///
/// [parseMarkdown] turns text into blocks, which the `Markdown` component
/// shows. [plainText] gives the words alone, for a one-line preview.
///
/// What is understood is what GitHub, GitLab and most chat apps write:
/// headings, paragraphs, bold, italic, strike-through, inline code, links,
/// images, bare web addresses, bulleted, numbered and task lists (nested),
/// quotes, fenced and indented code, rules and tables. HTML comments are
/// left out. The HTML people put in Markdown is read too: tables, a part
/// that folds away, lists, line breaks, links, pictures and the tags for
/// bold, italics and code; a tag with no look of its own (`<sub>`,
/// `<span>`, `<div>`) is dropped and its words kept.
library;

/// A run of text with one look.
class MdSpan {
  /// A run of [text] with the looks given.
  const MdSpan(
    this.text, {
    this.bold = false,
    this.italic = false,
    this.strike = false,
    this.code = false,
    this.link,
    this.image,
    this.lineBreak = false,
    this.small = false,
    this.raised = false,
    this.lowered = false,
    this.color,
    this.scale,
  });

  /// A line break inside a paragraph.
  const MdSpan.lineBreak() : this('\n', lineBreak: true);

  /// The words. For an image, its description.
  final String text;

  /// Whether the run is in bold.
  final bool bold;

  /// Whether the run is in italics.
  final bool italic;

  /// Whether the run is struck through.
  final bool strike;

  /// Whether the run is inline code.
  final bool code;

  /// Whether the run is set smaller than the words around it: what
  /// `<sub>` and `<sup>` give when their text has no raised or lowered
  /// letters of its own (`<sub>Updated today</sub>`).
  final bool small;

  /// Whether the run sits above the line, as `<sup>` puts words. Numbers
  /// and signs have raised letters of their own and are not marked.
  final bool raised;

  /// Whether the run sits below the line, as `<sub>` puts words.
  final bool lowered;

  /// The colour the text asks for, as `0xAARRGGBB`, or null for the colour
  /// of the words around it: `<font color="red">`, or `style="color: …"`
  /// on a tag among words. It is shown as written, on a light and on a
  /// dark screen alike.
  final int? color;

  /// How large the run is next to the words around it (1.2 is a fifth
  /// larger), or null for their size: `<big>`, `<small>`,
  /// `<font size="5">`, or `style="font-size: …"`.
  final double? scale;

  /// Where a tap leads, if this run is a link. A footnote's mark leads to
  /// its note: `#note-1` for the first, which is not an address.
  final String? link;

  /// The address of the picture, if this run is an image.
  final String? image;

  /// Whether this run is a line break and nothing else.
  final bool lineBreak;

  MdSpan _with({
    bool? bold,
    bool? italic,
    bool? strike,
    String? link,
    bool? small,
    bool? raised,
    bool? lowered,
    String? text,
    int? color,
    double? scale,
  }) => MdSpan(
    text ?? this.text,
    bold: bold ?? this.bold,
    italic: italic ?? this.italic,
    strike: strike ?? this.strike,
    code: code,
    link: link ?? this.link,
    image: image,
    lineBreak: lineBreak,
    small: small ?? this.small,
    raised: raised ?? this.raised,
    lowered: lowered ?? this.lowered,
    color: color ?? this.color,
    scale: scale ?? this.scale,
  );

  @override
  String toString() {
    final String marks = <String>[
      if (bold) 'b',
      if (italic) 'i',
      if (strike) 's',
      if (code) 'c',
      if (small) 'small',
      if (raised) 'raised',
      if (lowered) 'lowered',
      if (color != null) 'color=#${(color! & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}',
      if (scale != null) 'x${scale!.toStringAsFixed(2)}',
      if (link != null) 'link=$link',
      if (image != null) 'image=$image',
    ].join(',');
    return lineBreak ? '<br>' : (marks.isEmpty ? '"$text"' : '"$text"[$marks]');
  }
}

/// One block of a document.
sealed class MdBlock {
  const MdBlock();
}

/// Where a heading or a paragraph is set across the page, when the text
/// says: `<p align="center">`, `<div align="right">`, `<center>`.
enum MdAlign {
  /// Where reading starts.
  start,

  /// In the middle.
  center,

  /// Where reading ends.
  end,
}

/// A heading.
class MdHeading extends MdBlock {
  /// A heading of [level] made of [spans].
  const MdHeading(this.level, this.spans, {this.align});

  /// Where it is set across the page, when the text says.
  final MdAlign? align;

  /// 1 for the largest, down to 6.
  final int level;

  /// The text of the heading.
  final List<MdSpan> spans;
}

/// A paragraph.
class MdParagraph extends MdBlock {
  /// A paragraph made of [spans].
  const MdParagraph(this.spans, {this.align});

  /// Where it is set across the page, when the text says.
  final MdAlign? align;

  /// The text of the paragraph.
  final List<MdSpan> spans;
}

/// A block of code, shown as written.
class MdCode extends MdBlock {
  /// A block of code with its [text] and, when the fence named one, its
  /// [language].
  const MdCode(this.text, {this.language});

  /// The code, line breaks included.
  final String text;

  /// The language named after the opening fence, if any.
  final String? language;
}

/// A quotation, which holds blocks of its own.
class MdQuote extends MdBlock {
  /// A quotation made of [blocks].
  const MdQuote(this.blocks);

  /// What is quoted.
  final List<MdBlock> blocks;
}

/// A bulleted or numbered list.
class MdList extends MdBlock {
  /// A list of [items], numbered from [start] when [ordered].
  const MdList(this.items, {this.ordered = false, this.start = 1, this.notes = false});

  /// Whether these are the text's footnotes, which its marks lead to: the
  /// mark that links to `#note-2` leads to the second item.
  final bool notes;

  /// The items, in order.
  final List<MdItem> items;

  /// Whether the items are numbered rather than bulleted.
  final bool ordered;

  /// The number of the first item of a numbered list.
  final int start;
}

/// One item of a list.
class MdItem {
  /// An item made of [blocks]; [checked] is set for a task-list item.
  const MdItem(this.blocks, {this.checked});

  /// What the item holds: usually one paragraph, sometimes a nested list.
  final List<MdBlock> blocks;

  /// For a task item, whether it is ticked; null for an ordinary item.
  final bool? checked;
}

/// A horizontal line between sections.
class MdRule extends MdBlock {
  /// A horizontal line.
  const MdRule();
}

/// A part that folds away under a line of [summary], as HTML's
/// `<details>` does.
class MdDetails extends MdBlock {
  /// [blocks] folded away under [summary].
  const MdDetails(this.summary, this.blocks, {this.open = false});

  /// The line that is always shown.
  final List<MdSpan> summary;

  /// What it folds away.
  final List<MdBlock> blocks;

  /// Whether it starts unfolded.
  final bool open;
}

/// A table.
class MdTable extends MdBlock {
  /// A table with a [header] row and [rows] under it.
  const MdTable(this.header, this.rows);

  /// The cells of the first row.
  final List<List<MdSpan>> header;

  /// The other rows, each a list of cells.
  final List<List<List<MdSpan>>> rows;
}

/// Reads markdown into blocks.
///
/// With [lineBreaks], a line end inside a paragraph starts a new line, as in
/// comments on GitHub and in chat apps; without it, lines of a paragraph run
/// together, as in a document.
///
/// Where `@ada` and `#123` lead depends on the app, so they are words
/// unless it says: [names] is given a name (`ada`, or `team/name`) and
/// [numbers] a number, and each answers with the address it links to, or
/// null for one that stays a word.
List<MdBlock> parseMarkdown(
  String text, {
  bool lineBreaks = true,
  String? Function(String name)? names,
  String? Function(int number)? numbers,
}) {
  final String cleaned = text.replaceAll('\r\n', '\n').replaceAll('\r', '\n').replaceAll(_htmlComment, '');
  final List<String> lines = cleaned.split('\n');
  final _Notes before = _notes;
  final _Notes notes = _notes = _Notes()..takeFrom(lines);
  final (String? Function(String)?, String? Function(int)?) leadsBefore = (_names, _numbers);
  _names = names;
  _numbers = numbers;
  try {
    final List<MdBlock> blocks = _Blocks(lines, lineBreaks).parse();
    // The footnotes that were pointed to, in the order they first were.
    // One may point to another, so the list can grow while it is read.
    final List<MdItem> items = <MdItem>[];
    for (int i = 0; i < notes.used.length; i++) {
      items.add(MdItem(_Blocks(notes.footnotes[notes.used[i]]!.split('\n'), lineBreaks).parse()));
    }
    return items.isEmpty ? blocks : <MdBlock>[...blocks, const MdRule(), MdList(items, ordered: true, notes: true)];
  } finally {
    _notes = before;
    _names = leadsBefore.$1;
    _numbers = leadsBefore.$2;
  }
}

/// Where a name and a number lead, for the text being read now.
String? Function(String name)? _names;
String? Function(int number)? _numbers;

/// `@ada`, `@ada-l` or `@team/name`, and `#123`.
final RegExp _atName = RegExp(r'^@([A-Za-z0-9](?:[A-Za-z0-9-]*[A-Za-z0-9])?(?:/[A-Za-z0-9._-]*[A-Za-z0-9])?)');
final RegExp _hashNumber = RegExp(r'^#(\d+)(?![A-Za-z0-9_])');

/// What the text says once and uses elsewhere: the addresses links point
/// to by name (`[docs]: https://...`), and its footnotes (`[^1]: ...`).
class _Notes {
  final Map<String, String> addresses = <String, String>{};
  final Map<String, String> footnotes = <String, String>{};

  /// The names of the footnotes pointed to so far, in order.
  final List<String> used = <String>[];

  static String key(String name) => name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  /// Reads the definitions out of [lines]. A footnote's lines are emptied,
  /// since they are shown at the end; a named address stays, and is
  /// skipped as a line of its own later. Code is left alone.
  void takeFrom(List<String> lines) {
    String? fence;
    for (int i = 0; i < lines.length; i++) {
      final RegExpMatch? fenced = _fence.firstMatch(lines[i]);
      if (fence != null) {
        if (fenced != null && fenced[2]!.startsWith(fence) && (fenced[3] ?? '').isEmpty) {
          fence = null;
        }
        continue;
      }
      if (fenced != null) {
        fence = fenced[2];
        continue;
      }
      final RegExpMatch? footnote = _footnoteLine.firstMatch(lines[i]);
      if (footnote != null) {
        final List<String> body = <String>[footnote[2]!];
        lines[i] = '';
        // Its further lines are indented.
        while (i + 1 < lines.length && RegExp(r'^(?: {2,}|\t)\S').hasMatch(lines[i + 1])) {
          i++;
          body.add(lines[i].trim());
          lines[i] = '';
        }
        footnotes.putIfAbsent(key(footnote[1]!), () => body.join('\n'));
        continue;
      }
      final RegExpMatch? named = _referenceLine.firstMatch(lines[i]);
      if (named != null) {
        addresses.putIfAbsent(key(named[1]!), () => named[2]!);
      }
    }
  }
}

/// The notes of the text being read. Reading is done in one go, so one
/// place is enough; `parseMarkdown` puts back what was there before.
_Notes _notes = _Notes();

/// The words of markdown text without its marks, on one line: for a preview
/// in a list or a notification.
String plainText(String markdown) {
  final StringBuffer out = StringBuffer();
  void walk(List<MdBlock> blocks) {
    for (final MdBlock block in blocks) {
      switch (block) {
        case MdHeading(:final List<MdSpan> spans) || MdParagraph(:final List<MdSpan> spans):
          out
            ..write(spans.map((MdSpan s) => s.lineBreak ? ' ' : s.text).join())
            ..write(' ');
        case MdCode(:final String text):
          out
            ..write(text)
            ..write(' ');
        case MdQuote(:final List<MdBlock> blocks):
          walk(blocks);
        case MdDetails(:final List<MdSpan> summary, :final List<MdBlock> blocks):
          out
            ..write(summary.map((MdSpan s) => s.text).join())
            ..write(' ');
          walk(blocks);
        case MdList(:final List<MdItem> items):
          for (final MdItem item in items) {
            walk(item.blocks);
          }
        case MdTable(:final List<List<MdSpan>> header, :final List<List<List<MdSpan>>> rows):
          for (final List<List<MdSpan>> row in <List<List<MdSpan>>>[header, ...rows]) {
            for (final List<MdSpan> cell in row) {
              out
                ..write(cell.map((MdSpan s) => s.text).join())
                ..write(' ');
            }
          }
        case MdRule():
          break;
      }
    }
  }

  walk(parseMarkdown(markdown));
  return out.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
}

final RegExp _htmlComment = RegExp(r'<!--.*?-->', dotAll: true);
final RegExp _heading = RegExp(r'^ {0,3}(#{1,6})(?:[ \t]+(.*?))?(?:[ \t]+#+)?[ \t]*$');
final RegExp _fence = RegExp(r'^( {0,3})(`{3,}|~{3,})[ \t]*([^`\s]*)[^`]*$');
final RegExp _rule = RegExp(r'^ {0,3}([-*_])[ \t]*(?:\1[ \t]*){2,}$');
final RegExp _quote = RegExp(r'^ {0,3}> ?');
final RegExp _bullet = RegExp(r'^( *)([-*+])([ \t]+|$)');
final RegExp _numbered = RegExp(r'^( *)(\d{1,9})([.)])([ \t]+|$)');
final RegExp _task = RegExp(r'^\[([ xX])\][ \t]+');
final RegExp _tableRule = RegExp(r'^ {0,3}\|?[ \t]*:?-+:?[ \t]*(\|[ \t]*:?-+:?[ \t]*)*\|?[ \t]*$');
final RegExp _blank = RegExp(r'^[ \t]*$');

/// `[name]: address`, with an optional title after it, alone on a line.
final RegExp _referenceLine = RegExp(
  r'''^ {0,3}\[([^\]\n]+)\]:[ \t]*<?([^\s>]+)>?([ \t]+("[^"]*"|'[^']*'|\([^)]*\)))?[ \t]*$''',
);

/// `[^name]: the footnote`.
final RegExp _footnoteLine = RegExp(r'^ {0,3}\[\^([^\]\s]+)\]:[ \t]*(.*)$');

// --- HTML ---------------------------------------------------------------------

/// A tag: `<name attributes>`, `</name>` or `<name/>`.
final RegExp _tag = RegExp(r'^<(/?)([A-Za-z][A-Za-z0-9-]*)((?:\s[^<>]*)?)\s*(/?)>');
final RegExp _anyTag = RegExp(r'</?[A-Za-z][A-Za-z0-9-]*(?:\s[^<>]*)?\s*/?>');

/// A line that opens a block written in HTML.
final RegExp _htmlBlock = RegExp(
  r'^ {0,3}<(table|details|pre|ul|ol|blockquote|h[1-6]|hr)(?:\s[^<>]*)?/?>',
  caseSensitive: false,
);

final RegExp _blockOpens = RegExp(
  r'(?<=\S)\s*<(?:table|details|pre|ul|ol|blockquote|h[1-6]|hr)(?:\s[^<>]*)?/?>',
  caseSensitive: false,
);
final RegExp _blockCloses = RegExp(
  r'</(?:table|details|pre|ul|ol|blockquote|h[1-6])\s*>(?=\s*\S)',
  caseSensitive: false,
);

/// A line that holds nothing but the tags of wrappers with no look.
final RegExp _wrapperLine = RegExp(
  r'^\s*(?:</?(?:p|div|center|section|article|header|footer|main|nav|figure|picture|html|body)(?:\s[^<>]*)?>\s*)+$',
  caseSensitive: false,
);

/// A wrapper's closing tag, and the opening tags a line begins with.
final RegExp _wrapperCloses = RegExp(r'</(?:p|div|center)\s*>', caseSensitive: false);
final RegExp _openingTags = RegExp(r'^\s*(?:<(?:p|div|center)(?:\s[^<>]*)?>\s*)+', caseSensitive: false);
final RegExp _alignSaid = RegExp(
  r'''<(?:center\b|[a-z][a-z0-9]*\s[^<>]*?\balign\s*=\s*["']?(left|center|right|start|end)\b)''',
  caseSensitive: false,
);

/// Where the tags in [html] say their words are set, if they do.
MdAlign? _alignOf(String html) {
  final RegExpMatch? said = _alignSaid.firstMatch(html);
  if (said == null) {
    return null;
  }
  return switch (said[1]?.toLowerCase()) {
    'left' || 'start' => MdAlign.start,
    'right' || 'end' => MdAlign.end,
    _ => MdAlign.center,
  };
}

final RegExp _row = RegExp(r'<tr(?:\s[^<>]*)?>(.*?)(?=</tr\s*>|<tr[\s>]|$)', caseSensitive: false, dotAll: true);
final RegExp _cell = RegExp(
  r'<(t[hd])(?:\s[^<>]*)?>(.*?)(?=</t[hd]\s*>|<t[hd][\s>]|$)',
  caseSensitive: false,
  dotAll: true,
);
final RegExp _summary = RegExp(r'<summary(?:\s[^<>]*)?>(.*?)</summary\s*>', caseSensitive: false, dotAll: true);
final RegExp _preCode = RegExp(r'^\s*<code((?:\s[^<>]*)?)>(.*?)</code\s*>\s*$', caseSensitive: false, dotAll: true);
final RegExp _li = RegExp(r'<li(?:\s[^<>]*)?>', caseSensitive: false);
final RegExp _entity = RegExp(r'&(#[0-9]{1,7}|#[xX][0-9a-fA-F]{1,6}|[A-Za-z][A-Za-z0-9]{1,10});');

/// The tags HTML has. Only these are read as tags: `List<T>` and `<int>`
/// in a sentence about code are left as written. A name with a dash in it
/// is an element of somebody's own (`<relative-time>`), and counts.
const Set<String> _htmlNames = <String>{
  'a', 'abbr', 'article', 'audio', 'b', 'bdi', 'bdo', 'big', 'blockquote', 'body', 'br', 'button', 'caption', //
  'center', 'cite', 'code', 'col', 'colgroup', 'dd', 'del', 'details', 'dfn', 'div', 'dl', 'dt', 'em', 'figcaption',
  'figure', 'font', 'footer', 'form', 'h1', 'h2', 'h3', 'h4', 'h5', 'h6', 'head', 'header', 'hr', 'html', 'i',
  'iframe', 'img', 'input', 'ins', 'kbd', 'label', 'li', 'link', 'main', 'mark', 'meta', 'nav', 'nobr', 'ol', 'p',
  'picture', 'pre', 'q', 's', 'samp', 'script', 'section', 'small', 'source', 'span', 'strike', 'strong', 'style',
  'sub', 'summary', 'sup', 'svg', 'table', 'tbody', 'td', 'template', 'tfoot', 'th', 'thead', 'time', 'title', 'tr',
  'tt', 'u', 'ul', 'var', 'video', 'wbr',
};

/// Tags that stand alone, with nothing to close.
const Set<String> _voidNames = <String>{'br', 'hr', 'img', 'wbr', 'input', 'source', 'col', 'meta', 'link'};

/// Tags whose contents are not for reading.
const Set<String> _unseenNames = <String>{
  'script',
  'style',
  'svg',
  'iframe',
  'video',
  'audio',
  'head',
  'title',
  'template',
};

const Map<String, String> _entityNames = <String, String>{
  'amp': '&', 'lt': '<', 'gt': '>', 'quot': '"', 'apos': "'", 'nbsp': '\u00A0', 'copy': '©', 'reg': '®', //
  'trade': '™', 'hellip': '…', 'mdash': '—', 'ndash': '–', 'larr': '←', 'rarr': '→', 'uarr': '↑', 'darr': '↓',
  'middot': '·', 'bull': '•', 'times': '×', 'laquo': '«', 'raquo': '»', 'deg': '°', 'lsquo': '‘', 'rsquo': '’',
  'ldquo': '“', 'rdquo': '”', 'check': '✓', 'euro': '€', 'pound': '£', 'yen': '¥', 'sect': '§', 'para': '¶',
};

bool _isHtml(String name) => _htmlNames.contains(name) || name.contains('-');

/// What `&name;` or `&#number;` stands for, or null when it is no entity.
String? _entityOf(String body) {
  if (body.startsWith('#')) {
    final bool hex = body[1] == 'x' || body[1] == 'X';
    final int? point = int.tryParse(body.substring(hex ? 2 : 1), radix: hex ? 16 : 10);
    return point == null || point == 0 || point > 0x10FFFF || (point >= 0xD800 && point <= 0xDFFF)
        ? null
        : String.fromCharCode(point);
  }
  return _entityNames[body];
}

/// [text] with its entities turned into what they stand for.
String _entities(String text) => text.replaceAllMapped(_entity, (Match m) => _entityOf(m[1]!) ?? m[0]!);

/// [text] as HTML reads it: line ends and runs of spaces are one space.
String _oneLine(String text) => text.replaceAll(RegExp(r'\s+'), ' ').trim();

/// The value of the attribute [name] among [attributes], or null.
String? _attribute(String attributes, String name) {
  final RegExpMatch? found = RegExp(
    '(?:^|\\s)$name\\s*=\\s*(?:"([^"]*)"|\'([^\']*)\'|([^\\s"\'=<>`]+))',
    caseSensitive: false,
  ).firstMatch(attributes);
  final String? value = found == null ? null : found[1] ?? found[2] ?? found[3];
  return value == null ? null : _entities(value);
}

const Map<String, int> _colorNames = <String, int>{
  'black': 0x000000,
  'silver': 0xC0C0C0,
  'gray': 0x808080,
  'grey': 0x808080,
  'white': 0xFFFFFF,
  'maroon': 0x800000,
  'red': 0xFF0000,
  'purple': 0x800080,
  'fuchsia': 0xFF00FF,
  'magenta': 0xFF00FF,
  'green': 0x008000,
  'lime': 0x00FF00,
  'olive': 0x808000,
  'yellow': 0xFFFF00,
  'navy': 0x000080,
  'blue': 0x0000FF,
  'teal': 0x008080,
  'aqua': 0x00FFFF,
  'cyan': 0x00FFFF,
  'orange': 0xFFA500,
  'pink': 0xFFC0CB,
  'brown': 0xA52A2A,
  'gold': 0xFFD700,
  'crimson': 0xDC143C,
  'indigo': 0x4B0082,
  'violet': 0xEE82EE,
  'tomato': 0xFF6347,
  'coral': 0xFF7F50,
  'salmon': 0xFA8072,
  'khaki': 0xF0E68C,
  'darkred': 0x8B0000,
  'darkgreen': 0x006400,
  'darkblue': 0x00008B,
  'darkorange': 0xFF8C00,
  'darkgray': 0xA9A9A9,
  'darkgrey': 0xA9A9A9,
  'lightgray': 0xD3D3D3,
  'lightgrey': 0xD3D3D3,
  'dimgray': 0x696969,
  'dimgrey': 0x696969,
  'slategray': 0x708090,
  'slategrey': 0x708090,
  'royalblue': 0x4169E1,
  'steelblue': 0x4682B4,
  'dodgerblue': 0x1E90FF,
  'skyblue': 0x87CEEB,
  'forestgreen': 0x228B22,
  'seagreen': 0x2E8B57,
  'limegreen': 0x32CD32,
  'firebrick': 0xB22222,
  'orangered': 0xFF4500,
  'hotpink': 0xFF69B4,
  'rebeccapurple': 0x663399,
};

final RegExp _rgbColor = RegExp(r'^rgba?\(\s*(\d{1,3})\s*[,\s]\s*(\d{1,3})\s*[,\s]\s*(\d{1,3})\s*(?:[,/][^)]*)?\)$');

/// The colour [written] names, as `0xAARRGGBB`, or null when it is none
/// this reads: a name, `#rgb`, `#rrggbb` or `rgb(r, g, b)`.
int? mdColor(String written) {
  final String value = written.trim().toLowerCase();
  final int? named = _colorNames[value];
  if (named != null) {
    return 0xFF000000 | named;
  }
  if (value.startsWith('#')) {
    final String hex = value.substring(1);
    final int? number = int.tryParse(hex, radix: 16);
    if (number == null) {
      return null;
    }
    return switch (hex.length) {
      3 => 0xFF000000 | ((number >> 8 & 0xF) * 0x11 << 16) | ((number >> 4 & 0xF) * 0x11 << 8) | (number & 0xF) * 0x11,
      6 => 0xFF000000 | number,
      // With how far it is see-through at the end: left out.
      8 => 0xFF000000 | (number >> 8),
      _ => null,
    };
  }
  final RegExpMatch? rgb = _rgbColor.firstMatch(value);
  if (rgb != null) {
    final List<int> parts = <int>[for (int i = 1; i <= 3; i++) int.parse(rgb[i]!)];
    if (parts.every((int part) => part <= 255)) {
      return 0xFF000000 | parts[0] << 16 | parts[1] << 8 | parts[2];
    }
  }
  return null;
}

/// What `style` says for [property], or null.
String? _styled(String attributes, String property) {
  final String? style = _attribute(attributes, 'style');
  if (style == null) {
    return null;
  }
  for (final String rule in style.split(';')) {
    final int colon = rule.indexOf(':');
    if (colon > 0 && rule.substring(0, colon).trim().toLowerCase() == property) {
      return rule.substring(colon + 1).replaceAll(RegExp(r'!\s*important', caseSensitive: false), '').trim();
    }
  }
  return null;
}

int? _colorAsked(String name, String attributes) {
  final String? written = _styled(attributes, 'color') ?? (name == 'font' ? _attribute(attributes, 'color') : null);
  return written == null ? null : mdColor(written);
}

// What <font size="1"> to "7" come to beside the usual size.
const List<double> _fontSizes = <double>[0.63, 0.82, 1, 1.13, 1.5, 2, 3];

const Map<String, double> _sizeNames = <String, double>{
  'xx-small': 0.6,
  'x-small': 0.75,
  'small': 0.89,
  'medium': 1,
  'large': 1.2,
  'x-large': 1.5,
  'xx-large': 2,
  'smaller': 0.83,
  'larger': 1.2,
};

final RegExp _sizeWritten = RegExp(r'^(\d*\.?\d+)\s*(px|pt|em|rem|%)$');

double? _scaleAsked(String name, String attributes) {
  final String? style = _styled(attributes, 'font-size')?.toLowerCase();
  if (style != null) {
    final double? named = _sizeNames[style];
    if (named != null) {
      return named;
    }
    final RegExpMatch? size = _sizeWritten.firstMatch(style);
    final double? number = size == null ? null : double.tryParse(size[1]!);
    if (number != null && number > 0) {
      return switch (size![2]) {
        'px' => number / 16,
        'pt' => number / 12,
        '%' => number / 100,
        _ => number,
      }.clamp(0.5, 3.0);
    }
  }
  if (name == 'font') {
    final String? size = _attribute(attributes, 'size')?.trim();
    final int? number = size == null ? null : int.tryParse(size.startsWith('+') ? size.substring(1) : size);
    if (number != null) {
      // "+1" and "-1" count from 3, the usual size.
      final bool fromUsual = size!.startsWith('+') || size.startsWith('-');
      return _fontSizes[((fromUsual ? 3 + number : number) - 1).clamp(0, 6)];
    }
  }
  return switch (name) {
    'big' => 1.2,
    'small' => 0.85,
    _ => null,
  };
}

/// Where the tag that closes [name] is, searching from [from] and stepping
/// over the same tag opened again inside, or null.
({int start, int end})? _closingTag(String text, int from, String name) {
  final RegExp either = RegExp('<(/?)$name(?:\\s[^<>]*)?>', caseSensitive: false);
  int depth = 0;
  for (final RegExpMatch found in either.allMatches(text, from)) {
    if (found[1] == '/') {
      if (depth == 0) {
        return (start: found.start, end: found.end);
      }
      depth--;
    } else if (!found[0]!.endsWith('/>')) {
      depth++;
    }
  }
  return null;
}

class _Blocks {
  _Blocks(this.lines, this.lineBreaks);

  final List<String> lines;
  final bool lineBreaks;
  int at = 0;

  List<MdBlock> parse() {
    final List<MdBlock> out = <MdBlock>[];
    while (at < lines.length) {
      final String line = lines[at];
      if (_blank.hasMatch(line)) {
        at++;
        continue;
      }
      // A line that names an address for links elsewhere in the text
      // (`[name]: https://...`) shows nothing itself. Bots also keep their
      // own data in such lines.
      if (_referenceLine.hasMatch(line)) {
        at++;
        continue;
      }
      // A line that is only the tags of a wrapper with no look of its own
      // (`<div align="center">`, `</p>`) is a gap between blocks. It may
      // say where what is inside it is set, until the wrapper closes.
      if (_wrapperLine.hasMatch(line)) {
        if (_wrapperCloses.hasMatch(line)) {
          _align = null;
        }
        _align = _alignOf(line) ?? _align;
        at++;
        continue;
      }
      final MdBlock? block =
          _fenced(line) ??
          _htmlAt(line) ??
          _headingAt(line) ??
          _ruleAt(line) ??
          _quoteAt() ??
          _listAt() ??
          _tableAt() ??
          _indented();
      // A paragraph may open with the tag that says where it is set, on
      // its own first line: `<p align="center">Words</p>`.
      final MdAlign? own = block == null ? _alignOf(_openingTags.stringMatch(line) ?? '') : null;
      final MdBlock found = block ?? _paragraph();
      // Nothing to read: a paragraph that was only tags.
      if (found is MdParagraph && found.spans.every((MdSpan s) => s.image == null && s.text.trim().isEmpty)) {
        continue;
      }
      final MdAlign? align = own ?? _align;
      out.add(switch (found) {
        MdParagraph(:final List<MdSpan> spans) when align != null => MdParagraph(spans, align: align),
        MdHeading(:final int level, :final List<MdSpan> spans, align: null) when align != null => MdHeading(
          level,
          spans,
          align: align,
        ),
        _ => found,
      });
    }
    return out;
  }

  /// Where the wrapper that is open now sets what is inside it.
  MdAlign? _align;

  MdBlock? _fenced(String line) {
    final RegExpMatch? open = _fence.firstMatch(line);
    if (open == null) {
      return null;
    }
    final int indent = open[1]!.length;
    final String marker = open[2]!;
    final String language = open[3]!;
    at++;
    final List<String> body = <String>[];
    while (at < lines.length) {
      final String next = lines[at];
      final String trimmed = next.trim();
      if (trimmed.startsWith(marker) && trimmed.replaceAll(marker[0], '').isEmpty) {
        at++;
        break;
      }
      body.add(_dropIndent(next, indent));
      at++;
    }
    return MdCode(body.join('\n'), language: language.isEmpty ? null : language);
  }

  /// A block written in HTML: a table, a part that folds away, a list, a
  /// quote, code, a heading or a rule.
  MdBlock? _htmlAt(String line) {
    final RegExpMatch? open = _htmlBlock.firstMatch(line);
    if (open == null) {
      return null;
    }
    final String name = open[1]!.toLowerCase();
    if (name == 'hr') {
      _keepRest(line.substring(open.end));
      return const MdRule();
    }
    // Everything up to the tag that closes this one, over as many lines as
    // it takes.
    final String rest = lines.sublist(at).join('\n');
    final int from = rest.indexOf(open[0]!) + open[0]!.length;
    final ({int start, int end})? close = _closingTag(rest, from, name);
    if (close == null) {
      return null;
    }
    final String inner = rest.substring(from, close.start);
    final MdBlock? block = switch (name) {
      'table' => _htmlTable(inner),
      'details' => _htmlDetails(inner, open[0]!),
      'pre' => _htmlPre(inner),
      'ul' || 'ol' => _htmlList(inner, ordered: name == 'ol'),
      'blockquote' => MdQuote(_inside(inner)),
      _ => MdHeading(int.parse(name.substring(1)), _inline(_oneLine(inner), false), align: _alignOf(open[0]!)),
    };
    if (block == null) {
      return null;
    }
    // Go on after the closing tag; what follows it on its line is kept.
    final int linesUsed = '\n'.allMatches(rest.substring(0, close.end)).length;
    final int lineEnd = rest.indexOf('\n', close.end);
    at += linesUsed;
    _keepRest(rest.substring(close.end, lineEnd == -1 ? rest.length : lineEnd));
    return block;
  }

  /// Leaves [rest], the end of the line at [at], to be read next, or moves
  /// on when nothing is left of it.
  void _keepRest(String rest) {
    if (_blank.hasMatch(rest)) {
      at++;
    } else {
      lines[at] = rest;
    }
  }

  /// The blocks of [text] that was inside a tag, read as markdown.
  List<MdBlock> _inside(String text) {
    // A block that starts in the middle of a line (`<li>a<ul>`) gets a
    // line of its own, as the reader expects of a block. Not inside a code
    // fence, where a line is as written.
    final List<String> inner = <String>[];
    var fenced = false;
    for (final String line in text.split('\n')) {
      if (_fence.hasMatch(line)) {
        fenced = !fenced;
      }
      inner.addAll(
        fenced
            ? <String>[line]
            : line
                  .replaceAllMapped(_blockOpens, (Match m) => '\n${m[0]}')
                  .replaceAllMapped(_blockCloses, (Match m) => '${m[0]}\n')
                  .split('\n'),
      );
    }
    // HTML is often indented to show its nesting; that is not code.
    final int indent = inner
        .where((String l) => !_blank.hasMatch(l))
        .map(_indentOf)
        .fold<int>(1 << 20, (int least, int n) => n < least ? n : least);
    return _Blocks(<String>[
      for (final String l in inner) _blank.hasMatch(l) ? '' : _dropIndent(l, indent),
    ], lineBreaks).parse();
  }

  MdBlock? _htmlTable(String inner) {
    final List<List<List<MdSpan>>> rows = <List<List<MdSpan>>>[];
    var headed = false;
    for (final RegExpMatch row in _row.allMatches(inner)) {
      final List<List<MdSpan>> cells = <List<MdSpan>>[];
      for (final RegExpMatch cell in _cell.allMatches(row[1]!)) {
        if (rows.isEmpty && cell[1]!.toLowerCase() == 'th') {
          headed = true;
        }
        cells.add(_inline(_oneLine(cell[2]!), false));
      }
      if (cells.isNotEmpty) {
        rows.add(cells);
      }
    }
    if (rows.isEmpty) {
      return null;
    }
    // Every row as wide as the widest, so the table has no holes.
    final int width = rows.map((List<List<MdSpan>> r) => r.length).reduce((int a, int b) => a > b ? a : b);
    for (final List<List<MdSpan>> row in rows) {
      while (row.length < width) {
        row.add(const <MdSpan>[]);
      }
    }
    // A table needs a first row to stand above the others; one with no
    // heading cells gives its first row.
    return MdTable(rows.first, headed || rows.length > 1 ? rows.sublist(1) : const <List<List<MdSpan>>>[]);
  }

  MdBlock _htmlDetails(String inner, String tag) {
    final RegExpMatch? summary = _summary.firstMatch(inner);
    final String body = summary == null ? inner : inner.replaceRange(summary.start, summary.end, '');
    return MdDetails(
      summary == null ? const <MdSpan>[MdSpan('Details')] : _inline(_oneLine(summary[1]!), false),
      _inside(body),
      open: RegExp(r'\sopen\b', caseSensitive: false).hasMatch(tag),
    );
  }

  MdBlock _htmlPre(String inner) {
    final RegExpMatch? code = _preCode.firstMatch(inner);
    String text = code == null ? inner : code[2]!;
    final String? language = code == null ? null : _attribute(code[1]!, 'class')?.replaceFirst('language-', '');
    text = _entities(text.replaceAll(_anyTag, ''));
    if (text.startsWith('\n')) {
      text = text.substring(1);
    }
    return MdCode(text.trimRight(), language: language == null || language.isEmpty ? null : language);
  }

  MdBlock? _htmlList(String inner, {required bool ordered}) {
    final List<MdItem> items = <MdItem>[];
    int from = 0;
    while (true) {
      final RegExpMatch? item = _li.firstMatch(inner.substring(from));
      if (item == null) {
        break;
      }
      final int start = from + item.end;
      // To the tag that closes it, or to the next item, or to the end.
      final ({int start, int end})? close = _closingTag(inner, start, 'li');
      final int next = inner.indexOf(RegExp('<li\\b', caseSensitive: false), start);
      final int end =
          close != null &&
              (next == -1 || close.start < next || _closingTag(inner, next, 'li') != null && close.start > next)
          ? close.start
          : (next == -1 ? inner.length : next);
      items.add(MdItem(_inside(inner.substring(start, end))));
      from = close != null && end == close.start ? close.end : end;
    }
    return items.isEmpty ? null : MdList(items, ordered: ordered);
  }

  MdBlock? _headingAt(String line) {
    final RegExpMatch? match = _heading.firstMatch(line);
    if (match == null) {
      return null;
    }
    at++;
    return MdHeading(match[1]!.length, _inline(match[2] ?? '', lineBreaks));
  }

  MdBlock? _ruleAt(String line) {
    if (!_rule.hasMatch(line)) {
      return null;
    }
    at++;
    return const MdRule();
  }

  MdBlock? _quoteAt() {
    if (!_quote.hasMatch(lines[at])) {
      return null;
    }
    final List<String> inner = <String>[];
    while (at < lines.length) {
      final String line = lines[at];
      if (_quote.hasMatch(line)) {
        inner.add(line.replaceFirst(_quote, ''));
      } else if (_blank.hasMatch(line) || _startsBlock(line)) {
        break;
      } else {
        // A paragraph inside a quote may go on without the mark.
        inner.add(line);
      }
      at++;
    }
    return MdQuote(_Blocks(inner, lineBreaks).parse());
  }

  /// Where an item's own text starts, and what kind of item it is.
  ({int indent, int content, bool ordered, int number})? _marker(String line) {
    final RegExpMatch? bullet = _bullet.firstMatch(line);
    if (bullet != null) {
      final int space = bullet[3]!.isEmpty || bullet[3]!.length > 4 ? 1 : bullet[3]!.length;
      return (indent: bullet[1]!.length, content: bullet[1]!.length + 1 + space, ordered: false, number: 1);
    }
    final RegExpMatch? numbered = _numbered.firstMatch(line);
    if (numbered != null) {
      final int space = numbered[4]!.isEmpty || numbered[4]!.length > 4 ? 1 : numbered[4]!.length;
      final int width = numbered[1]!.length + numbered[2]!.length + 1;
      return (indent: numbered[1]!.length, content: width + space, ordered: true, number: int.parse(numbered[2]!));
    }
    return null;
  }

  MdBlock? _listAt() {
    final first = _marker(lines[at]);
    if (first == null || first.indent > 3 || _rule.hasMatch(lines[at])) {
      return null;
    }
    final List<MdItem> items = <MdItem>[];
    while (at < lines.length) {
      final String line = lines[at];
      final marker = _marker(line);
      if (marker == null ||
          marker.ordered != first.ordered ||
          marker.indent > first.indent + 1 ||
          _rule.hasMatch(line)) {
        break;
      }
      final List<String> inner = <String>[line.length <= marker.content ? '' : line.substring(marker.content)];
      at++;
      while (at < lines.length) {
        final String next = lines[at];
        if (_blank.hasMatch(next)) {
          // A blank line stays in the item only if what follows is indented
          // under it.
          int after = at + 1;
          while (after < lines.length && _blank.hasMatch(lines[after])) {
            after++;
          }
          if (after < lines.length && _indentOf(lines[after]) >= marker.content.clamp(2, 4)) {
            inner.add('');
            at++;
            continue;
          }
          break;
        }
        final int indent = _indentOf(next);
        if (indent >= 2 && indent >= (marker.indent + 2)) {
          inner.add(_dropIndent(next, marker.content));
          at++;
        } else if (_marker(next) != null || _startsBlock(next)) {
          break;
        } else {
          // A paragraph inside an item may go on without the indent.
          inner.add(next.trimLeft());
          at++;
        }
      }
      bool? checked;
      final RegExpMatch? task = _task.firstMatch(inner.first);
      if (task != null) {
        checked = task[1] != ' ';
        inner[0] = inner.first.substring(task.end);
      }
      items.add(MdItem(_Blocks(inner, lineBreaks).parse(), checked: checked));
      // Blank lines between items do not end the list.
      int after = at;
      while (after < lines.length && _blank.hasMatch(lines[after])) {
        after++;
      }
      if (after < lines.length && after != at) {
        final next = _marker(lines[after]);
        if (next != null && next.ordered == first.ordered && next.indent <= first.indent + 1) {
          at = after;
        }
      }
    }
    return MdList(items, ordered: first.ordered, start: first.number);
  }

  MdBlock? _tableAt() {
    if (at + 1 >= lines.length || !lines[at].contains('|') || !_tableRule.hasMatch(lines[at + 1])) {
      return null;
    }
    final List<String> head = _cells(lines[at]);
    if (head.length != _cells(lines[at + 1]).length) {
      return null;
    }
    at += 2;
    final List<List<List<MdSpan>>> rows = <List<List<MdSpan>>>[];
    while (at < lines.length && lines[at].contains('|') && !_blank.hasMatch(lines[at])) {
      final List<String> cells = _cells(lines[at]);
      rows.add(<List<MdSpan>>[for (int i = 0; i < head.length; i++) _inline(i < cells.length ? cells[i] : '', false)]);
      at++;
    }
    return MdTable(<List<MdSpan>>[for (final String cell in head) _inline(cell, false)], rows);
  }

  static List<String> _cells(String line) {
    String row = line.trim();
    if (row.startsWith('|')) {
      row = row.substring(1);
    }
    if (row.endsWith('|') && !row.endsWith(r'\|')) {
      row = row.substring(0, row.length - 1);
    }
    final List<String> cells = <String>[];
    final StringBuffer cell = StringBuffer();
    bool inCode = false;
    for (int i = 0; i < row.length; i++) {
      final String c = row[i];
      if (c == r'\' && i + 1 < row.length && row[i + 1] == '|') {
        cell.write('|');
        i++;
      } else if (c == '`') {
        inCode = !inCode;
        cell.write(c);
      } else if (c == '|' && !inCode) {
        cells.add(cell.toString().trim());
        cell.clear();
      } else {
        cell.write(c);
      }
    }
    cells.add(cell.toString().trim());
    return cells;
  }

  MdBlock? _indented() {
    if (_indentOf(lines[at]) < 4) {
      return null;
    }
    final List<String> body = <String>[];
    while (at < lines.length && (_indentOf(lines[at]) >= 4 || _blank.hasMatch(lines[at]))) {
      body.add(_dropIndent(lines[at], 4));
      at++;
    }
    while (body.isNotEmpty && body.last.trim().isEmpty) {
      body.removeLast();
    }
    return MdCode(body.join('\n'));
  }

  MdBlock _paragraph() {
    final List<String> body = <String>[lines[at]];
    at++;
    while (at < lines.length) {
      final String line = lines[at];
      if (_blank.hasMatch(line) || _startsBlock(line)) {
        break;
      }
      // A line of = or - under the text makes it a heading.
      final String trimmed = line.trim();
      if (body.isNotEmpty && RegExp(r'^=+$').hasMatch(trimmed)) {
        at++;
        return MdHeading(1, _inline(body.join('\n').trim(), lineBreaks));
      }
      body.add(line);
      at++;
    }
    final List<MdSpan> spans = _inline(body.map((String l) => l.trimLeft()).join('\n').trimRight(), lineBreaks);
    // A tag that was left out can leave a line break at either end.
    while (spans.isNotEmpty && spans.first.lineBreak) {
      spans.removeAt(0);
    }
    while (spans.isNotEmpty && spans.last.lineBreak) {
      spans.removeLast();
    }
    return MdParagraph(spans);
  }

  /// Whether this line ends the paragraph before it.
  bool _startsBlock(String line) {
    if (_heading.hasMatch(line) || _fence.hasMatch(line) || _rule.hasMatch(line) || _quote.hasMatch(line)) {
      return true;
    }
    if (_htmlBlock.hasMatch(line) || _wrapperLine.hasMatch(line)) {
      return true;
    }
    final marker = _marker(line);
    // A numbered list interrupts a paragraph only when it starts at 1, so a
    // line that happens to begin with a year and a full stop does not.
    return marker != null && marker.indent <= 3 && (!marker.ordered || marker.number == 1) && line.trim().length > 2;
  }

  static int _indentOf(String line) {
    int n = 0;
    for (int i = 0; i < line.length; i++) {
      if (line[i] == ' ') {
        n++;
      } else if (line[i] == '\t') {
        n += 4;
      } else {
        break;
      }
    }
    return n;
  }

  static String _dropIndent(String line, int count) {
    int i = 0;
    int dropped = 0;
    while (i < line.length && dropped < count) {
      if (line[i] == ' ') {
        dropped++;
      } else if (line[i] == '\t') {
        dropped += 4;
      } else {
        break;
      }
      i++;
    }
    return line.substring(i);
  }
}

const String _punctuation = r'''!"#$%&'()*+,-./:;<=>?@[\]^_`{|}~''';
final RegExp _bareLink = RegExp(r'^(https?://|www\.)[^\s<]+');
final RegExp _angleLink = RegExp(r'^<((?:https?://|mailto:)[^\s<>]+)>');
final RegExp _angleMail = RegExp(r'^<([^\s<>@]+@[^\s<>@]+\.[^\s<>@]+)>');

/// Reads the marks inside one line or paragraph.
const String _plainSigns = '0123456789+-=()';
const String _raisedSigns = '⁰¹²³⁴⁵⁶⁷⁸⁹⁺⁻⁼⁽⁾';
const String _loweredSigns = '₀₁₂₃₄₅₆₇₈₉₊₋₌₍₎';

/// [span] as `<sup>` shows it. Numbers and signs have raised letters of
/// their own, which sit right in any font and are copied as written;
/// other words are only set smaller.
MdSpan _raised(MdSpan span) => _shifted(span, _raisedSigns);

/// [span] as `<sub>` shows it.
MdSpan _lowered(MdSpan span) => _shifted(span, _loweredSigns);

MdSpan _shifted(MdSpan span, String signs) {
  if (span.lineBreak || span.image != null || span.text.isEmpty) {
    return span;
  }
  final List<int> units = span.text.runes.toList();
  if (units.every((int unit) => _plainSigns.contains(String.fromCharCode(unit)))) {
    final List<int> shifted = signs.runes.toList();
    return span._with(
      text: String.fromCharCodes(<int>[
        for (final int unit in units) shifted[_plainSigns.indexOf(String.fromCharCode(unit))],
      ]),
    );
  }
  // The innermost of `<sub>` and `<sup>` says where the words sit.
  return span.raised || span.lowered
      ? span._with(small: true)
      : span._with(small: true, raised: signs == _raisedSigns, lowered: signs == _loweredSigns);
}

List<MdSpan> _inline(String text, bool lineBreaks) {
  final List<MdSpan> out = <MdSpan>[];
  final StringBuffer plain = StringBuffer();

  void flush() {
    if (plain.isNotEmpty) {
      out.add(MdSpan(plain.toString()));
      plain.clear();
    }
  }

  bool isWord(int i) => i >= 0 && i < text.length && RegExp(r'[\p{L}\p{N}]', unicode: true).hasMatch(text[i]);
  bool isSpace(int i) => i < 0 || i >= text.length || text[i].trim().isEmpty;

  int i = 0;
  while (i < text.length) {
    final String c = text[i];

    // An escaped mark is itself.
    if (c == r'\' && i + 1 < text.length) {
      final String next = text[i + 1];
      if (next == '\n') {
        flush();
        out.add(const MdSpan.lineBreak());
        i += 2;
        continue;
      }
      if (_punctuation.contains(next)) {
        plain.write(next);
        i += 2;
        continue;
      }
    }

    if (c == '\n') {
      final String before = plain.toString();
      final bool hard = lineBreaks || before.endsWith('  ');
      final String kept = before.trimRight();
      plain
        ..clear()
        ..write(kept);
      if (hard) {
        flush();
        out.add(const MdSpan.lineBreak());
      } else {
        plain.write(' ');
      }
      i++;
      continue;
    }

    // Code: everything up to the same number of backticks, as written.
    if (c == '`') {
      int run = 1;
      while (i + run < text.length && text[i + run] == '`') {
        run++;
      }
      final String fence = '`' * run;
      int close = text.indexOf(fence, i + run);
      while (close != -1 && close + run < text.length && text[close + run] == '`') {
        // A longer run is not the end.
        int skip = close;
        while (skip < text.length && text[skip] == '`') {
          skip++;
        }
        close = text.indexOf(fence, skip);
      }
      if (close != -1) {
        String code = text.substring(i + run, close).replaceAll('\n', ' ');
        if (code.length > 1 && code.startsWith(' ') && code.endsWith(' ') && code.trim().isNotEmpty) {
          code = code.substring(1, code.length - 1);
        }
        flush();
        out.add(MdSpan(code, code: true));
        i = close + run;
        continue;
      }
      plain.write(fence);
      i += run;
      continue;
    }

    // A footnote's mark: its number, raised.
    if (c == '[' && i + 1 < text.length && text[i + 1] == '^') {
      final int end = text.indexOf(']', i);
      final String name = end == -1 ? '' : _Notes.key(text.substring(i + 2, end));
      if (_notes.footnotes.containsKey(name)) {
        if (!_notes.used.contains(name)) {
          _notes.used.add(name);
        }
        flush();
        final int number = _notes.used.indexOf(name) + 1;
        out.add(_raised(MdSpan('$number', link: '#note-$number')));
        i = end + 1;
        continue;
      }
    }

    // An image or a link.
    if (c == '[' || (c == '!' && i + 1 < text.length && text[i + 1] == '[')) {
      final bool image = c == '!';
      final int open = image ? i + 1 : i;
      final int close = _closingBracket(text, open);
      // A link by name: `[text][name]`, `[name][]` or `[name]` alone, where
      // the text says `[name]: address` somewhere.
      if (close != -1 && (close + 1 >= text.length || text[close + 1] != '(')) {
        final String label = text.substring(open + 1, close);
        int end = close + 1;
        String name = label;
        if (end < text.length && text[end] == '[') {
          final int second = text.indexOf(']', end);
          if (second != -1) {
            final String given = text.substring(end + 1, second);
            name = given.trim().isEmpty ? label : given;
            end = second + 1;
          }
        }
        final String? address = _notes.addresses[_Notes.key(name)];
        if (address != null) {
          flush();
          if (image) {
            out.add(MdSpan(_inline(label, false).map((MdSpan s) => s.text).join(), image: address));
          } else {
            for (final MdSpan span in _inline(label, false)) {
              out.add(span._with(link: address));
            }
          }
          i = end;
          continue;
        }
      }
      if (close != -1 && close + 1 < text.length && text[close + 1] == '(') {
        final ({String address, int end})? target = _target(text, close + 1);
        if (target != null) {
          final String label = text.substring(open + 1, close);
          flush();
          if (image) {
            out.add(MdSpan(_inline(label, false).map((MdSpan s) => s.text).join(), image: target.address));
          } else {
            for (final MdSpan span in _inline(label, false)) {
              out.add(span._with(link: target.address));
            }
          }
          i = target.end;
          continue;
        }
      }
    }

    // What `&amp;` and its kind stand for.
    if (c == '&') {
      final RegExpMatch? entity = _entity.matchAsPrefix(text, i) as RegExpMatch?;
      final String? stands = entity == null ? null : _entityOf(entity[1]!);
      if (stands != null) {
        plain.write(stands);
        i = entity!.end;
        continue;
      }
    }

    // A web or mail address in angle brackets, or a tag.
    if (c == '<') {
      final String rest = text.substring(i);
      final RegExpMatch? tag = _tag.firstMatch(rest);
      final String name = tag == null ? '' : tag[2]!.toLowerCase();
      if (tag != null && _isHtml(name)) {
        final int after = i + tag.end;
        final String attributes = tag[3] ?? '';
        if (tag[1] == '/') {
          // A closing tag with nothing open: left out.
          i = after;
          continue;
        }
        if (_voidNames.contains(name) || tag[4] == '/' || attributes.trimRight().endsWith('/')) {
          if (name == 'br') {
            final String kept = plain.toString().trimRight();
            plain
              ..clear()
              ..write(kept);
            flush();
            out.add(const MdSpan.lineBreak());
          } else if (name == 'img') {
            final String? source = _attribute(attributes, 'src');
            // A small picture with an empty description is an icon beside
            // words that already say it (a tick before "Build succeeded");
            // its address would only be noise.
            final int? side = int.tryParse(_attribute(attributes, 'width') ?? _attribute(attributes, 'height') ?? '');
            final bool icon = _attribute(attributes, 'alt') == '' && side != null && side <= 48;
            if (source != null && source.isNotEmpty && !icon) {
              flush();
              out.add(MdSpan(_attribute(attributes, 'alt') ?? '', image: source));
            }
          }
          i = after;
          continue;
        }
        final ({int start, int end})? close = _closingTag(text, after, name);
        if (close == null) {
          // Never closed: the tag is left out and its words stay.
          i = after;
          continue;
        }
        final String inner = text.substring(after, close.start);
        flush();
        if (_unseenNames.contains(name)) {
          // Not for reading.
        } else if (name == 'code' || name == 'kbd' || name == 'tt' || name == 'samp') {
          out.add(MdSpan(_entities(inner.replaceAll(_anyTag, '')).replaceAll('\n', ' '), code: true));
        } else {
          final String? href = name == 'a' ? _attribute(attributes, 'href') : null;
          final int? color = _colorAsked(name, attributes);
          final double? scale = _scaleAsked(name, attributes);
          for (final MdSpan inside in _inline(inner, lineBreaks)) {
            // The colour nearest the words is theirs; sizes multiply, as
            // on a page.
            final MdSpan span = inside.lineBreak || inside.image != null
                ? inside
                : inside._with(
                    color: inside.color ?? color,
                    scale: scale == null ? null : ((inside.scale ?? 1) * scale).clamp(0.5, 3.0),
                  );
            out.add(switch (name) {
              'b' || 'strong' => span._with(bold: true),
              'i' || 'em' => span._with(italic: true),
              's' || 'del' || 'strike' => span._with(strike: true),
              'sup' => _raised(span),
              'sub' => _lowered(span),
              'a' when href != null && href.isNotEmpty && span.link == null && span.image == null => span._with(
                link: href,
              ),
              _ => span,
            });
          }
        }
        i = close.end;
        continue;
      }
      final RegExpMatch? web = _angleLink.firstMatch(rest);
      if (web != null) {
        flush();
        out.add(MdSpan(web[1]!, link: web[1]));
        i += web.end;
        continue;
      }
      final RegExpMatch? mail = _angleMail.firstMatch(rest);
      if (mail != null) {
        flush();
        out.add(MdSpan(mail[1]!, link: 'mailto:${mail[1]}'));
        i += mail.end;
        continue;
      }
    }

    // A name or a number, where the app says it leads somewhere.
    if (c == '@' && _names != null && !isWord(i - 1)) {
      final RegExpMatch? name = _atName.firstMatch(text.substring(i));
      final String? to = name == null ? null : _names!(name[1]!);
      if (name != null && to != null) {
        flush();
        out.add(MdSpan(name[0]!, link: to));
        i += name.end;
        continue;
      }
    }
    if (c == '#' && _numbers != null && !isWord(i - 1)) {
      final RegExpMatch? number = _hashNumber.firstMatch(text.substring(i));
      final String? to = number == null ? null : _numbers!(int.parse(number[1]!));
      if (number != null && to != null) {
        flush();
        out.add(MdSpan(number[0]!, link: to));
        i += number.end;
        continue;
      }
    }

    // A bare web address.
    if ((c == 'h' || c == 'w') && !isWord(i - 1)) {
      final RegExpMatch? bare = _bareLink.firstMatch(text.substring(i));
      if (bare != null) {
        String address = bare[0]!;
        // Closing punctuation belongs to the sentence, not the address.
        while (address.isNotEmpty && '.,;:!?\'"*_~'.contains(address[address.length - 1])) {
          address = address.substring(0, address.length - 1);
        }
        while (address.endsWith(')') && '('.allMatches(address).length < ')'.allMatches(address).length) {
          address = address.substring(0, address.length - 1);
        }
        if (address.length > (address.startsWith('www.') ? 4 : 8)) {
          flush();
          out.add(MdSpan(address, link: address.startsWith('www.') ? 'https://$address' : address));
          i += address.length;
          continue;
        }
      }
    }

    // Bold, italic and strike-through.
    if (c == '*' || c == '_' || c == '~') {
      int run = 1;
      while (i + run < text.length && text[i + run] == c) {
        run++;
      }
      final bool opens =
          !isSpace(i + run) && (c != '_' || !isWord(i - 1)) && (c != '~' || run == 2 || run == 1) && run <= 3;
      if (opens) {
        final int close = _closingRun(text, i + run, c, run, isWord, isSpace);
        if (close != -1) {
          final List<MdSpan> inner = _inline(text.substring(i + run, close), lineBreaks);
          flush();
          for (final MdSpan span in inner) {
            out.add(switch ((c, run)) {
              ('~', _) => span._with(strike: true),
              (_, 1) => span._with(italic: true),
              (_, 2) => span._with(bold: true),
              _ => span._with(bold: true, italic: true),
            });
          }
          i = close + run;
          continue;
        }
      }
      plain.write(c * run);
      i += run;
      continue;
    }

    plain.write(c);
    i++;
  }
  flush();
  return out;
}

/// The `]` that closes the `[` at [open], or -1.
int _closingBracket(String text, int open) {
  int depth = 0;
  for (int i = open; i < text.length; i++) {
    final String c = text[i];
    if (c == r'\') {
      i++;
    } else if (c == '`') {
      final int end = text.indexOf('`', i + 1);
      if (end == -1) {
        return -1;
      }
      i = end;
    } else if (c == '[') {
      depth++;
    } else if (c == ']') {
      depth--;
      if (depth == 0) {
        return i;
      }
    }
  }
  return -1;
}

/// The address in `(address "title")` starting at [open], and where it ends.
({String address, int end})? _target(String text, int open) {
  int i = open + 1;
  while (i < text.length && text[i] == ' ') {
    i++;
  }
  final StringBuffer address = StringBuffer();
  if (i < text.length && text[i] == '<') {
    final int end = text.indexOf('>', i);
    if (end == -1) {
      return null;
    }
    address.write(text.substring(i + 1, end));
    i = end + 1;
  } else {
    int depth = 0;
    while (i < text.length) {
      final String c = text[i];
      if (c == r'\' && i + 1 < text.length) {
        address.write(text[i + 1]);
        i += 2;
        continue;
      }
      if (c == '(') {
        depth++;
      } else if (c == ')') {
        if (depth == 0) {
          break;
        }
        depth--;
      } else if (c == ' ' || c == '\n') {
        break;
      }
      address.write(c);
      i++;
    }
  }
  while (i < text.length && (text[i] == ' ' || text[i] == '\n')) {
    i++;
  }
  // An optional title in quotes is read past.
  if (i < text.length && (text[i] == '"' || text[i] == "'")) {
    final int end = text.indexOf(text[i], i + 1);
    if (end == -1) {
      return null;
    }
    i = end + 1;
    while (i < text.length && text[i] == ' ') {
      i++;
    }
  }
  if (i >= text.length || text[i] != ')') {
    return null;
  }
  return (address: address.toString(), end: i + 1);
}

/// Where the run of [mark] that closes an opening run of [length] starts, or
/// -1.
int _closingRun(String text, int from, String mark, int length, bool Function(int) isWord, bool Function(int) isSpace) {
  int i = from;
  while (i < text.length) {
    final String c = text[i];
    if (c == r'\') {
      i += 2;
      continue;
    }
    if (c == '`') {
      final int end = text.indexOf('`', i + 1);
      i = end == -1 ? i + 1 : end + 1;
      continue;
    }
    // A link's address is not text: marks inside it mean nothing.
    if (c == ']' && i + 1 < text.length && text[i + 1] == '(') {
      final ({String address, int end})? target = _target(text, i + 1);
      if (target != null) {
        i = target.end;
        continue;
      }
    }
    if (c == mark) {
      int run = 1;
      while (i + run < text.length && text[i + run] == mark) {
        run++;
      }
      final bool closes = !isSpace(i - 1) && (mark != '_' || !isWord(i + run)) && i > from;
      if (closes && run >= length) {
        return i;
      }
      // An underscore inside a word neither opens nor closes anything.
      if (!closes && !isSpace(i + run) && (mark != '_' || !isWord(i - 1))) {
        // Marks that open something of their own: go past what they enclose.
        final int nested = _closingRun(text, i + run, mark, run, isWord, isSpace);
        if (nested != -1) {
          i = nested + run;
          continue;
        }
      }
      i += run;
      continue;
    }
    i++;
  }
  return -1;
}
