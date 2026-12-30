/// Colouring code by what its parts are: comments, strings, numbers and
/// the words a language reserves.
///
/// This is a reading aid, not a parser. It knows enough of each language
/// to tell a comment from a string from a keyword, and nothing of what the
/// code means. Code in a language it does not know comes back as one plain
/// part.
library;

/// What a part of some code is.
enum CodeKind {
  /// Nothing in particular.
  plain,

  /// A comment.
  comment,

  /// Text in quotes.
  string,

  /// A number.
  number,

  /// A word the language reserves, such as `final` or `return`.
  keyword,

  /// A name that labels what follows: a key in JSON or YAML, a tag or an
  /// attribute in HTML.
  name,

  /// A line a diff adds.
  added,

  /// A line a diff takes away.
  removed,
}

/// A stretch of code that is all of one [kind].
// ignore: public_member_api_docs
class const CodePart(
  /// The code itself.
  final String text,

  /// What it is.
  final CodeKind kind,
) {
  @override
  String toString() => '${kind.name}(${text.replaceAll('\n', r'\n')})';
}

/// Whether [language], as written after a code fence, is one
/// [highlightCode] knows. Capitals do not matter.
bool knowsLanguage(String? language) =>
    language != null &&
    (_named(language) != null || _markup.contains(_key(language)) || _diff.contains(_key(language)));

/// [code] cut into parts, each with what it is, for the [language] written
/// after a code fence: `dart`, `js`, `json`, `yaml`, `sh` and others, with
/// their usual short names. Joined together the parts are [code] exactly.
///
/// An unknown or missing language, or code longer than a screen reader or
/// a person would read in one block, gives one plain part.
List<CodePart> highlightCode(String code, String? language) {
  if (language == null || code.isEmpty || code.length > _longest) {
    return <CodePart>[CodePart(code, CodeKind.plain)];
  }
  final String key = _key(language);
  if (_diff.contains(key)) {
    return _diffParts(code);
  }
  if (_markup.contains(key)) {
    return _markupParts(code);
  }
  final _Language? known = _named(language);
  return known == null ? <CodePart>[CodePart(code, CodeKind.plain)] : _parts(code, known);
}

/// Beyond this many characters a block is shown plain: it is a file, not a
/// snippet, and colouring it on every build would cost more than it gives.
const int _longest = 20000;

String _key(String language) => language.trim().toLowerCase();

const Set<String> _diff = <String>{'diff', 'patch'};
const Set<String> _markup = <String>{'html', 'xml', 'svg', 'xhtml', 'vue'};

/// What the tokenizer needs to know about a language.
class const _Language({
  required final Set<String> keywords,
  final List<String> lineComments = const <String>['//'],
  final (String, String)? blockComment = const ('/*', '*/'),
  final String quotes = '"\'',
  // Quotes that may hold line breaks.
  final String longQuotes = '',
  // Whether three quotes in a row open a string that may hold line breaks.
  final bool tripleQuotes = false,
  // Whether capitals matter in keywords.
  final bool exactCase = true,
  // Whether a word or a string followed by a colon is a name.
  final bool keys = false,
  // Whether words may have dashes and dots in them, as YAML keys do.
  final bool dashedWords = false,
});

Set<String> _words(String all) => all.split(' ').toSet();

final _Language _dart = _Language(
  keywords: _words(
    'abstract as assert async await base break case catch class const continue covariant default deferred do '
    'dynamic else enum export extends extension external factory false final finally for Function get hide if '
    'implements import in interface is late library mixin new null on operator part required rethrow return '
    'sealed set show static super switch sync this throw true try typedef var void when while with yield',
  ),
  tripleQuotes: true,
);

final _Language _javascript = _Language(
  keywords: _words(
    'abstract any as async await boolean break case catch class const continue debugger declare default delete do '
    'else enum export extends false finally for from function get if implements import in instanceof interface '
    'is keyof let namespace never new null number of private protected public readonly return set static string '
    'super switch this throw true try type typeof undefined unknown var void while with yield',
  ),
  longQuotes: '`',
  quotes: '"\'`',
);

final _Language _json = _Language(keywords: _words('true false null'), quotes: '"', keys: true);

final _Language _yaml = _Language(
  keywords: _words('true false null yes no on off ~'),
  lineComments: const <String>['#'],
  blockComment: null,
  keys: true,
  dashedWords: true,
);

final _Language _shell = _Language(
  keywords: _words(
    'if then else elif fi for while until do done case esac in function return exit export local readonly '
    'source alias unset set cd echo sudo',
  ),
  lineComments: const <String>['#'],
  blockComment: null,
  longQuotes: '"\'',
);

final _Language _python = _Language(
  keywords: _words(
    'and as assert async await break class continue def del elif else except False finally for from global if '
    'import in is lambda None nonlocal not or pass raise return True try while with yield match case self',
  ),
  lineComments: const <String>['#'],
  blockComment: null,
  tripleQuotes: true,
);

final _Language _swift = _Language(
  keywords: _words(
    'actor as associatedtype async await break case catch class continue default defer deinit do else enum '
    'extension fallthrough false fileprivate final for func guard if import in init inout internal is lazy let '
    'mutating nil open operator override private protocol public repeat required rethrows return self Self some '
    'static struct subscript super switch throw throws true try typealias var weak where while',
  ),
  tripleQuotes: true,
);

final _Language _kotlin = _Language(
  keywords: _words(
    'abstract as break by catch class companion const constructor continue data do else enum false final '
    'finally for fun if import in init interface internal is lateinit null object open operator override '
    'package private protected public return sealed super suspend this throw true try typealias val var when '
    'while',
  ),
  tripleQuotes: true,
);

final _Language _java = _Language(
  keywords: _words(
    'abstract assert boolean break byte case catch char class const continue default do double else enum '
    'extends false final finally float for if implements import instanceof int interface long native new null '
    'package private protected public record return short static super switch synchronized this throw throws '
    'transient true try var void volatile while',
  ),
);

final _Language _csharp = _Language(
  keywords: _words(
    'abstract as async await base bool break byte case catch char class const continue decimal default delegate '
    'do double else enum event false finally float for foreach get if in int interface internal is long '
    'namespace new null object out override private protected public readonly record ref return sealed set '
    'static string struct switch this throw true try using var virtual void while',
  ),
);

final _Language _go = _Language(
  keywords: _words(
    'break case chan const continue default defer else fallthrough false for func go goto if import interface '
    'map nil package range return select struct switch true type var',
  ),
  longQuotes: '`',
  quotes: '"\'`',
);

final _Language _rust = _Language(
  keywords: _words(
    'as async await break const continue crate dyn else enum extern false fn for if impl in let loop match mod '
    'move mut pub ref return self Self static struct super trait true type unsafe use where while',
  ),
  // A single quote is more often a lifetime than a character.
  quotes: '"',
  longQuotes: '"',
);

final _Language _c = _Language(
  keywords: _words(
    'auto bool break case catch char class const constexpr continue default delete do double else enum extern '
    'false float for friend goto if inline int long namespace new nullptr operator private protected public '
    'return short signed sizeof static struct switch template this throw true try typedef union unsigned using '
    'virtual void volatile while',
  ),
);

final _Language _sql = _Language(
  keywords: _words(
    'add all alter and as asc begin between by case check column commit constraint create cross database '
    'default delete desc distinct drop else end exists false foreign from full group having if in index inner '
    'insert into is join key left like limit not null offset on or order outer primary references right '
    'rollback select set table then true union unique update values view when where with',
  ),
  lineComments: const <String>['--'],
  quotes: "'",
  exactCase: false,
);

final _Language _ruby = _Language(
  keywords: _words(
    'alias and begin break case class def defined do else elsif end ensure false for if in module next nil not '
    'or redo require rescue retry return self super then true undef unless until when while yield',
  ),
  lineComments: const <String>['#'],
  blockComment: null,
);

final _Language _toml = _Language(
  keywords: _words('true false'),
  lineComments: const <String>['#', ';'],
  blockComment: null,
  tripleQuotes: true,
);

final _Language _css = _Language(
  keywords: _words('important inherit initial unset none auto'),
  lineComments: const <String>[],
  keys: true,
  dashedWords: true,
);

_Language? _named(String language) => switch (_key(language)) {
  'dart' || 'flutter' => _dart,
  'js' || 'javascript' || 'jsx' || 'mjs' || 'cjs' || 'ts' || 'typescript' || 'tsx' => _javascript,
  'json' || 'jsonc' || 'json5' => _json,
  'yaml' || 'yml' => _yaml,
  'sh' || 'bash' || 'shell' || 'zsh' || 'console' || 'fish' => _shell,
  'py' || 'python' => _python,
  'swift' => _swift,
  'kt' || 'kts' || 'kotlin' || 'gradle' || 'groovy' => _kotlin,
  'java' => _java,
  'cs' || 'csharp' || 'c#' => _csharp,
  'go' || 'golang' => _go,
  'rs' || 'rust' => _rust,
  'c' || 'h' || 'cpp' || 'c++' || 'cc' || 'hpp' || 'objc' || 'objective-c' => _c,
  'sql' || 'sqlite' || 'postgres' || 'postgresql' || 'mysql' => _sql,
  'rb' || 'ruby' => _ruby,
  'toml' || 'ini' => _toml,
  'css' || 'scss' => _css,
  _ => null,
};

bool _isDigit(int unit) => unit >= 0x30 && unit <= 0x39;

bool _startsWord(int unit) =>
    (unit >= 0x41 && unit <= 0x5A) || (unit >= 0x61 && unit <= 0x7A) || unit == 0x5F || unit == 0x24 || unit > 0x7F;

bool _inWord(int unit) => _startsWord(unit) || _isDigit(unit);

bool _isSpace(int unit) => unit == 0x20 || unit == 0x09 || unit == 0x0A || unit == 0x0D;

/// Collects parts, joining plain ones that follow each other.
class _Parts {
  final List<CodePart> list = <CodePart>[];
  final StringBuffer _plain = StringBuffer();

  void plain(String text) => _plain.write(text);

  void add(String text, CodeKind kind) {
    if (text.isEmpty) {
      return;
    }
    if (kind == CodeKind.plain) {
      _plain.write(text);
      return;
    }
    _flush();
    list.add(CodePart(text, kind));
  }

  void _flush() {
    if (_plain.isNotEmpty) {
      list.add(CodePart(_plain.toString(), CodeKind.plain));
      _plain.clear();
    }
  }

  List<CodePart> done() {
    _flush();
    return list;
  }
}

/// Where the string that opens at [from] with [quote] ends: after its
/// closing quote, at the end of its line when it may not hold line breaks,
/// or at the end of the code.
int _stringEnd(String code, int from, String quote, {required bool long}) {
  var i = from + quote.length;
  while (i < code.length) {
    final String char = code[i];
    if (char == r'\') {
      i += 2;
      continue;
    }
    if (code.startsWith(quote, i)) {
      return i + quote.length;
    }
    if (char == '\n' && !long) {
      return i;
    }
    i += 1;
  }
  return code.length;
}

/// The first character at or after [from] that is not a space or a tab, or
/// an empty string at the end.
String _nextOnLine(String code, int from) {
  var i = from;
  while (i < code.length && (code[i] == ' ' || code[i] == '\t')) {
    i += 1;
  }
  return i < code.length ? code[i] : '';
}

List<CodePart> _parts(String code, _Language language) {
  final _Parts parts = _Parts();
  final (String, String)? block = language.blockComment;
  var i = 0;
  while (i < code.length) {
    final int unit = code.codeUnitAt(i);

    if (block != null && code.startsWith(block.$1, i)) {
      final int close = code.indexOf(block.$2, i + block.$1.length);
      final int end = close < 0 ? code.length : close + block.$2.length;
      parts.add(code.substring(i, end), CodeKind.comment);
      i = end;
      continue;
    }

    // A comment runs to the end of its line. A `#` or `;` only starts one
    // at the start of a word, so `$#` and `a#b` are left alone.
    final bool atWordStart = i == 0 || _isSpace(code.codeUnitAt(i - 1));
    String? comment;
    for (final String mark in language.lineComments) {
      if (code.startsWith(mark, i) && (mark.length > 1 || atWordStart)) {
        comment = mark;
        break;
      }
    }
    if (comment != null) {
      final int lineEnd = code.indexOf('\n', i);
      final int end = lineEnd < 0 ? code.length : lineEnd;
      parts.add(code.substring(i, end), CodeKind.comment);
      i = end;
      continue;
    }

    final String char = code[i];
    if (language.quotes.contains(char)) {
      final String triple = char * 3;
      final bool isTriple = language.tripleQuotes && code.startsWith(triple, i);
      final int end = isTriple
          ? _stringEnd(code, i, triple, long: true)
          : _stringEnd(code, i, char, long: language.longQuotes.contains(char));
      // In JSON, a string before a colon is a key.
      final bool isKey = language.keys && _nextOnLine(code, end) == ':';
      parts.add(code.substring(i, end), isKey ? CodeKind.name : CodeKind.string);
      i = end;
      continue;
    }

    // A digit starts a number unless it is inside a longer token: after a
    // letter (`a1`), or after a dot that follows one (`v0.5.4`, `file.2`).
    final bool afterDottedWord = i >= 2 && code[i - 1] == '.' && _inWord(code.codeUnitAt(i - 2));
    if (_isDigit(unit) && (i == 0 || !_inWord(code.codeUnitAt(i - 1))) && !afterDottedWord) {
      var end = i + 1;
      while (end < code.length && (_inWord(code.codeUnitAt(end)) || code[end] == '.')) {
        // A dot belongs to the number only before another digit: `1.5`,
        // not `1.toString()` or the end of a sentence.
        if (code[end] == '.' && !(end + 1 < code.length && _isDigit(code.codeUnitAt(end + 1)))) {
          break;
        }
        end += 1;
      }
      parts.add(code.substring(i, end), CodeKind.number);
      i = end;
      continue;
    }

    if (_startsWord(unit) || (language.dashedWords && char == '~')) {
      var end = i + 1;
      while (end < code.length) {
        final int next = code.codeUnitAt(end);
        final bool dashed =
            language.dashedWords &&
            (code[end] == '-' || code[end] == '.') &&
            end + 1 < code.length &&
            _inWord(code.codeUnitAt(end + 1));
        if (!_inWord(next) && !dashed) {
          break;
        }
        end += 1;
      }
      final String word = code.substring(i, end);
      final bool reserved = language.keywords.contains(language.exactCase ? word : word.toLowerCase());
      // A word before a colon is a key; in YAML the colon must end the
      // key (`a: b` or `a:` at the end of a line), which leaves `http://`
      // and times such as `12:30` alone.
      final bool isKey =
          language.keys &&
          end < code.length &&
          code[end] == ':' &&
          (end + 1 == code.length || _isSpace(code.codeUnitAt(end + 1)));
      parts.add(
        word,
        isKey
            ? CodeKind.name
            : reserved
            ? CodeKind.keyword
            : CodeKind.plain,
      );
      i = end;
      continue;
    }

    parts.plain(char);
    i += 1;
  }
  return parts.done();
}

/// A diff, a line at a time.
List<CodePart> _diffParts(String code) {
  final _Parts parts = _Parts();
  final List<String> lines = code.split('\n');
  for (var n = 0; n < lines.length; n++) {
    final String line = lines[n];
    final String text = n == lines.length - 1 ? line : '$line\n';
    final CodeKind kind;
    if (line.startsWith('+++') || line.startsWith('---') || line.startsWith('@@') || line.startsWith('diff ')) {
      kind = CodeKind.comment;
    } else if (line.startsWith('+')) {
      kind = CodeKind.added;
    } else if (line.startsWith('-')) {
      kind = CodeKind.removed;
    } else {
      kind = CodeKind.plain;
    }
    parts.add(text, kind);
  }
  return parts.done();
}

/// HTML and its relatives: comments, tags with their attributes, and the
/// text between them left plain.
List<CodePart> _markupParts(String code) {
  final _Parts parts = _Parts();
  var i = 0;
  while (i < code.length) {
    if (code.startsWith('<!--', i)) {
      final int close = code.indexOf('-->', i + 4);
      final int end = close < 0 ? code.length : close + 3;
      parts.add(code.substring(i, end), CodeKind.comment);
      i = end;
      continue;
    }
    final bool opensTag =
        code[i] == '<' &&
        i + 1 < code.length &&
        (_startsWord(code.codeUnitAt(i + 1)) || code[i + 1] == '/' || code[i + 1] == '!' || code[i + 1] == '?');
    if (!opensTag) {
      parts.plain(code[i]);
      i += 1;
      continue;
    }
    // Inside a tag: its name, then attributes and their values.
    parts.plain('<');
    i += 1;
    while (i < code.length && (code[i] == '/' || code[i] == '!' || code[i] == '?')) {
      parts.plain(code[i]);
      i += 1;
    }
    var first = true;
    while (i < code.length && code[i] != '>') {
      final String char = code[i];
      if (char == '"' || char == "'") {
        final int end = _stringEnd(code, i, char, long: true);
        parts.add(code.substring(i, end), CodeKind.string);
        i = end;
        continue;
      }
      if (_startsWord(code.codeUnitAt(i))) {
        var end = i + 1;
        while (end < code.length && (_inWord(code.codeUnitAt(end)) || code[end] == '-' || code[end] == ':')) {
          end += 1;
        }
        parts.add(code.substring(i, end), first ? CodeKind.keyword : CodeKind.name);
        first = false;
        i = end;
        continue;
      }
      parts.plain(char);
      i += 1;
    }
  }
  return parts.done();
}
