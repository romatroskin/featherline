// The same names as Featherline's components, taking the same arguments,
// that write HTML.
//
// This is the prototype's whole answer to "what does a twin cost": each
// component below is its twin, and the stylesheet at the end is the theme.
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:featherline/core.dart' as core;

part 'draw.dart';
part 'forms.dart';
part 'more.dart';
part 'theme.dart';

/// What a screen builds. Here, something that can write itself as HTML.
abstract class View {
  const View();

  void _write(_Page page);
}

/// The spacing steps, as in Featherline.
enum Gap {
  none(0),
  xs(1),
  sm(2),
  md(4),
  lg(6),
  xl(8);

  const Gap(this.units);
  final int units;
}

/// The roles of text, as in Featherline.
enum TextKind { title, heading, body, caption }

/// The roles of a button, as in Featherline.
enum ButtonKind { primary, secondary, danger }

const HtmlEscape _escape = HtmlEscape(HtmlEscapeMode.element);
const HtmlEscape _attribute = HtmlEscape(HtmlEscapeMode.attribute);
String _e(String text) => _escape.convert(text);
String _a(String text) => _attribute.convert(text);

/// One page while it is written: its text so far, and the taps whose
/// meaning is found out afterwards.
class _Page {
  final StringBuffer out = StringBuffer();
  final List<void Function()> taps = <void Function()>[];
  String title = '';

  /// What the page showed as still being fetched.
  final List<Future<void> Function()> waiting = <Future<void> Function()>[];

  /// Everything fetched that the page showed, loaded or not: how to fetch
  /// each again.
  final List<Future<void> Function()> shown = <Future<void> Function()>[];

  /// The boxes that are ticked or not, by number.
  final List<void Function(bool value)> checks = <void Function(bool value)>[];

  /// The text fields in the page, by number.
  final List<Input> inputs = <Input>[];

  /// What is chosen or typed in the browser's own controls, by number: a
  /// select, a radio group, a range, a date. Each is given its text.
  final List<void Function(String text)> sets = <void Function(String text)>[];

  /// The looks given to one component for one use, each with the class
  /// that carries it. The same look given twice is one class.
  final Map<String, String> looks = <String, String>{};

  /// The class for [style], or nothing when there is none: ` s3`.
  String look(Style? style, {bool tile = false, String? within}) {
    if (style == null) {
      return '';
    }
    final String rules = style.rules('.\u0001', tile: tile, within: within);
    if (rules.isEmpty) {
      return '';
    }
    return ' ${looks.putIfAbsent(rules, () => 's${looks.length + 1}')}';
  }

  /// The looks a component has of its own, under the theme's: each with
  /// the class that carries it.
  final Map<String, String> bases = <String, String>{};

  /// The class for a component's own look, or nothing: ` b2`. Its rules
  /// weigh nothing, so the theme's and a look for one use both win.
  String base(Style? style, {String? within, bool tile = false}) {
    if (style == null) {
      return '';
    }
    final String rules = style.rules(':where(.\u0003)', within: within, tile: tile);
    if (rules.isEmpty) {
      return '';
    }
    return ' ${bases.putIfAbsent(rules, () => 'b${bases.length + 1}')}';
  }

  /// How many components of the app's own have been written: each is told
  /// apart by its number, for what it keeps.
  int components = 0;

  /// How many things that follow a drag the page has, to tell them apart.
  int pulls = 0;

  /// How many texts in Markdown the page has, so that the notes of each are its own.
  int markdowns = 0;

  /// How many `Animated` the page has, so that each keeps its own place.
  int animateds = 0;

  /// The movements used, each with the name of its keyframes. The same
  /// movement given twice is one set of keyframes.
  final Map<String, String> motions = <String, String>{};

  /// The class for a movement whose rules are [css], with a mark where its
  /// name goes.
  String motion(String css) => motions.putIfAbsent(css, () => 'm${motions.length + 1}');

  /// The rules of the looks used, for the page's stylesheet.
  String get lookCss => <String>[
    for (final MapEntry<String, String> one in bases.entries) one.key.replaceAll('\u0003', one.value),
    for (final MapEntry<String, String> one in motions.entries) one.key.replaceAll('\u0002', one.value),
    // Twice the class, so that a look given for one use wins over the
    // component's own and the theme's, whatever order they are written in.
    for (final MapEntry<String, String> one in looks.entries) one.key.replaceAll('\u0001', '${one.value}.${one.value}'),
  ].join();

  /// A place in the text to put the address a tap leads to, once known.
  ///
  /// With [role] false the element says what it is itself (a tick box, a
  /// switch), and is not also called a button.
  String tap(void Function() onTap, {bool role = true}) {
    taps.add(onTap);
    return '\u0000tap${role ? '' : 'n'}${taps.length - 1}\u0000';
  }
}

/// Shows a resource, as Featherline's `resource.view` does: what [builder]
/// makes of the data once there is some, and otherwise that it is being
/// fetched, or that it failed with a way to try again.
extension ResourceView<T> on core.Resource<T> {
  View view(View Function(T data) builder, {View? loading, View Function(Object error)? error}) =>
      _ResourceView<T>(this, builder, loading, error);
}

class _ResourceView<T> extends View {
  const _ResourceView(this.resource, this.builder, this.loading, this.error);

  final core.Resource<T> resource;
  final View Function(T data) builder;
  final View? loading;
  final View Function(Object error)? error;

  @override
  void _write(_Page page) {
    // Reading it here is what starts the fetch, and what makes a live page
    // follow it.
    final core.Async<T> now = resource();
    page.shown.add(resource.reload);
    // What it has may be from before, shown while it is fetched again: a
    // page being written waits for the fetch all the same.
    if (now.isLoading && now.hasData) {
      page.waiting.add(resource.reload);
    }
    if (now.hasData) {
      builder(now.data as T)._write(page);
    } else if (now.error != null) {
      if (error != null) {
        error!(now.error!)._write(page);
      } else {
        page.out.write('<div class="fl-failed" role="alert"><p class="fl-text">${_e(_pageWords.couldNotLoad)}</p>');
        _writeButton(page, strings.tryAgain, resource.reload, ButtonKind.secondary);
        page.out.write('</div>');
      }
    } else {
      page.waiting.add(resource.reload);
      if (loading != null) {
        loading!._write(page);
      } else {
        page.out.write(
          '<div class="fl-loading" role="status"><span class="fl-spinner" aria-label="${_a(strings.loading)}"></span></div>',
        );
      }
    }
  }
}

/// Shows a list that comes a page at a time, as Featherline's
/// `paged.list`: its rows, then a way to fetch more while there is more.
/// (In the app the next page comes when the end is scrolled to; a page of
/// HTML asks.)
extension PagedList<T, C> on core.Paged<T, C> {
  View list(View Function(T item) item, {String? empty, View? header, bool Function(T item)? where}) =>
      _PagedList<T, C>(this, item, empty, header, where);
}

class _PagedList<T, C> extends View {
  const _PagedList(this.paged, this.item, this.empty, this.header, this.where);

  final core.Paged<T, C> paged;
  final View Function(T item) item;
  final String? empty;
  final View? header;
  final bool Function(T item)? where;

  @override
  void _write(_Page page) {
    final core.Async<List<T>> now = paged();
    page.shown.add(paged.reload);
    if (now.isLoading && now.hasData) {
      page.waiting.add(paged.reload);
    }
    page.out.write('<div class="fl-column" style="--gap:0">');
    header?._write(page);
    if (now.hasData) {
      final List<T> rows = where == null ? now.data! : now.data!.where(where!).toList();
      for (final T row in rows) {
        item(row)._write(page);
      }
      if (rows.isEmpty && !paged.hasMore) {
        page.out.write('<p class="fl-text fl-caption">${_e(empty ?? _pageWords.empty)}</p>');
      }
      if (paged.hasMore) {
        _writeButton(
          page,
          paged.isLoadingMore ? strings.loading : _pageWords.showMore,
          paged.isLoadingMore ? null : paged.loadMore,
          ButtonKind.secondary,
        );
      }
    } else if (now.error != null) {
      page.out.write('<div class="fl-failed" role="alert"><p class="fl-text">${_e(_pageWords.couldNotLoad)}</p>');
      _writeButton(page, strings.tryAgain, paged.reload, ButtonKind.secondary);
      page.out.write('</div>');
    } else {
      page.waiting.add(paged.reload);
      page.out.write(
        '<div class="fl-loading" role="status"><span class="fl-spinner" aria-label="${_a(strings.loading)}"></span></div>',
      );
    }
    page.out.write('</div>');
  }
}

/// One part of a `Text.rich`: some words, and how they differ.
class Span {
  const Span(this.text, {this.look});

  final String text;
  final TextLook? look;

  String get _html => look == null ? _e(text) : '<span style="${_a(look!.css)}">${_e(text)}</span>';
}

class Text extends View {
  const Text(this.data, {this.kind = TextKind.body, this.color, this.maxLines, this.look, this.align}) : spans = null;

  /// Words that do not all look the same, in one run of text.
  const Text.rich(List<Span> this.spans, {this.kind = TextKind.body, this.color, this.maxLines, this.look, this.align})
    : data = '';

  final String data;
  final TextKind kind;
  final Color? color;
  final int? maxLines;
  final TextLook? look;
  final TextAlign? align;
  final List<Span>? spans;

  @override
  void _write(_Page page) {
    final String tag = switch (kind) {
      TextKind.title => 'h1',
      TextKind.heading => 'h2',
      TextKind.body || TextKind.caption => 'p',
    };
    final String clamp = maxLines == null ? '' : '-webkit-line-clamp:$maxLines;';
    // The look first, so that a colour given outright wins, as in the app.
    final String ink = '${look?.css ?? ''}${color == null ? '' : 'color:${color!.css};'}';
    final String side = align == null ? '' : 'text-align:${align!.name};';
    final String all = '$clamp$ink$side';
    final String style = all.isEmpty ? '' : ' style="${_a(all)}"';
    page.out.write(
      '<$tag class="fl-text fl-${kind.name}"$style${maxLines == null ? '' : ' data-clamp'}>'
      '${spans == null ? _e(data) : spans!.map((Span one) => one._html).join()}</$tag>',
    );
  }
}

class Column extends View {
  const Column(this.children, {this.gap = Gap.md, this.align = CrossAxisAlignment.stretch});

  final List<View> children;
  final Gap gap;
  final CrossAxisAlignment align;

  @override
  void _write(_Page page) {
    page.out.write(
      '<div class="fl-column" style="--gap:${gap.units}'
      '${align == CrossAxisAlignment.stretch ? '' : ';align-items:${align == CrossAxisAlignment.center ? 'center' : 'flex-${align.name}'}'}">',
    );
    for (final View child in children) {
      child._write(page);
    }
    page.out.write('</div>');
  }
}

/// What a text field is for, as in Featherline.
enum InputKind { text, email, number, phone, url, password }

/// A text field bound to a piece of state, as Featherline's `Input`: the
/// browser's own field, with its label, and under it the error of a form
/// field once the user has left it or tried to send the form.
class Input extends View {
  const Input(
    this.value, {
    required this.label,
    this.hint,
    this.kind = InputKind.text,
    this.lines = 1,
    this.onSubmit,
    this.style,
  });

  final Style? style;

  final core.Cell<String> value;
  final String label;
  final String? hint;
  final InputKind kind;
  final int lines;
  final void Function()? onSubmit;

  @override
  void _write(_Page page) {
    final int number = page.inputs.length;
    page.inputs.add(this);
    final core.Cell<String> value = this.value;
    final String? error = value is core.Field<String> ? value.error : null;
    final String common =
        'data-input="$number"${page.look(style).isEmpty ? '' : ' class="${page.look(style).trim()}"'}${hint == null ? '' : ' placeholder="${_a(hint!)}"'}'
        '${error == null ? '' : ' aria-invalid="true"'}';
    page.out.write('<label class="fl-field"><span class="fl-label">${_e(label)}</span>');
    if (lines > 1) {
      page.out.write('<textarea rows="$lines" $common>${_e(value())}</textarea>');
    } else {
      final (String type, String? mode) = switch (kind) {
        InputKind.text => ('text', null),
        InputKind.email => ('email', null),
        InputKind.number => ('text', 'decimal'),
        InputKind.phone => ('tel', null),
        InputKind.url => ('url', null),
        InputKind.password => ('password', null),
      };
      page.out.write('<input type="$type"${mode == null ? '' : ' inputmode="$mode"'} value="${_a(value())}" $common>');
    }
    if (error != null) {
      page.out.write('<span class="fl-error" role="alert">${_e(error)}</span>');
    }
    page.out.write('</label>');
  }
}

class Page extends View {
  const Page(
    this.children, {
    required this.title,
    this.actions = const <View>[],
    this.gap = Gap.md,
    this.fullWidth = false,
  });

  final bool fullWidth;

  final List<View> children;
  final String title;
  final List<View> actions;
  final Gap gap;

  @override
  void _write(_Page page) {
    page.title = title;
    // The looks given for one use are written first in the page, where
    // the script that keeps it live can change them with the rest.
    page.out.write('<main class="fl-page${fullWidth ? ' fl-wide' : ''}">\u0000looks\u0000<header class="fl-page-top">');
    // The way back is put in by the site, which knows where this page is.
    page.out.write('\u0000back\u0000<h1 class="fl-text fl-title">${_e(title)}</h1>');
    if (actions.isNotEmpty) {
      page.out.write('<div class="fl-actions">');
      for (final View action in actions) {
        action._write(page);
      }
      page.out.write('</div>');
    }
    page.out.write('</header><div class="fl-column" style="--gap:${gap.units}">');
    for (final View child in children) {
      child._write(page);
    }
    page.out.write('</div></main>');
  }
}

/// Markdown, read by the same reader the app uses and written as the HTML
/// it stands for.
class Markdown extends View {
  const Markdown(this.data, {this.onLink, this.lineBreaks = true, this.selectable = true, this.names, this.numbers});

  final String data;
  final void Function(String address)? onLink;
  final bool lineBreaks;
  final bool selectable;
  final String? Function(String name)? names;
  final String? Function(int number)? numbers;

  @override
  void _write(_Page page) {
    page.out.write('<div class="fl-markdown">');
    // A footnote's mark is a link to its note, which is told apart from
    // the notes of other texts on the page.
    _notesAs = 'fl-note-${page.markdowns++}-';
    _blocks(page.out, core.parseMarkdown(data, lineBreaks: lineBreaks, names: names, numbers: numbers));
    page.out.write('</div>');
  }

  /// What the notes of the text being written are called on the page.
  static String _notesAs = 'fl-note-';

  static String _set(core.MdAlign? align) => switch (align) {
    core.MdAlign.center => ' style="text-align:center"',
    core.MdAlign.end => ' style="text-align:end"',
    core.MdAlign.start || null => '',
  };

  static void _spans(StringBuffer out, List<core.MdSpan> spans) {
    for (final core.MdSpan span in spans) {
      if (span.lineBreak) {
        out.write('<br>');
        continue;
      }
      if (span.image != null && span.link == null) {
        out.write('<img src="${_a(span.image!)}" alt="${_a(span.text)}">');
        continue;
      }
      String inner = _e(span.text);
      if (span.code) inner = '<code>$inner</code>';
      if (span.bold) inner = '<strong>$inner</strong>';
      if (span.italic) inner = '<em>$inner</em>';
      if (span.strike) inner = '<del>$inner</del>';
      if (span.raised) {
        inner = '<sup>$inner</sup>';
      } else if (span.lowered) {
        inner = '<sub>$inner</sub>';
      } else if (span.small) {
        inner = '<small>$inner</small>';
      }
      final int? color = span.link == null ? span.color : null;
      final double? scale = span.scale;
      if (color != null || scale != null) {
        final String looks = <String>[
          if (color != null) 'color:#${(color & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}',
          if (scale != null) 'font-size:${_n(scale)}em',
        ].join(';');
        inner = '<span style="$looks">$inner</span>';
      }
      final String? link = span.link;
      if (link != null) {
        final String to = link.startsWith('#note-') ? '#$_notesAs${link.substring(6)}' : link;
        inner = '<a href="${_a(to)}">$inner</a>';
      }
      out.write(inner);
    }
  }

  static void _blocks(StringBuffer out, List<core.MdBlock> blocks) {
    for (final core.MdBlock block in blocks) {
      switch (block) {
        case core.MdHeading(:final int level, :final List<core.MdSpan> spans):
          // The page's own title is the one h1.
          final int tag = (level + 1).clamp(2, 6);
          out.write('<h$tag${_set(block.align)}>');
          _spans(out, spans);
          out.write('</h$tag>');
        case core.MdParagraph(:final List<core.MdSpan> spans):
          out.write('<p${_set(block.align)}>');
          _spans(out, spans);
          out.write('</p>');
        case core.MdCode(:final String text, :final String? language):
          out.write(
            '<pre><code${language == null ? '' : ' class="language-${_a(language)}"'}>${_e(text)}</code></pre>',
          );
        case core.MdQuote(:final List<core.MdBlock> blocks):
          out.write('<blockquote>');
          _blocks(out, blocks);
          out.write('</blockquote>');
        case core.MdList(:final List<core.MdItem> items, :final bool ordered, :final int start, :final bool notes):
          out.write(ordered ? '<ol${start == 1 ? '' : ' start="$start"'}>' : '<ul>');
          for (final (int i, core.MdItem item) in items.indexed) {
            final String id = notes ? ' id="$_notesAs${start + i}"' : '';
            out.write(item.checked == null ? '<li$id>' : '<li$id class="fl-task">');
            if (item.checked != null) {
              // Said as a tick box, drawn as Featherline's, and not for changing.
              out.write('<input type="checkbox" class="fl-check" disabled${item.checked! ? ' checked' : ''}> ');
            }
            _blocks(out, item.blocks);
            out.write('</li>');
          }
          out.write(ordered ? '</ol>' : '</ul>');
        case core.MdRule():
          out.write('<hr>');
        case core.MdDetails(:final List<core.MdSpan> summary, :final List<core.MdBlock> blocks, :final bool open):
          out.write('<details${open ? ' open' : ''}><summary>');
          _spans(out, summary);
          out.write('</summary>');
          _blocks(out, blocks);
          out.write('</details>');
        case core.MdTable(:final List<List<core.MdSpan>> header, :final List<List<List<core.MdSpan>>> rows):
          out.write('<table><thead><tr>');
          for (final List<core.MdSpan> cell in header) {
            out.write('<th>');
            _spans(out, cell);
            out.write('</th>');
          }
          out.write('</tr></thead><tbody>');
          for (final List<List<core.MdSpan>> row in rows) {
            out.write('<tr>');
            for (final List<core.MdSpan> cell in row) {
              out.write('<td>');
              _spans(out, cell);
              out.write('</td>');
            }
            out.write('</tr>');
          }
          out.write('</tbody></table>');
      }
    }
  }
}

// ---------------------------------------------------------------------------
// Screens.

/// The address each "open this screen" tap leads to. `go` makes the tap,
/// so it can be remembered here and found again when a component is given
/// it: a closure cannot be read, but it can be recognised.
final Expando<String> _leadsTo = Expando<String>('where a tap leads');

/// How a live page goes to another address: the browser's, given by
/// `runLive`. Nothing while a page is being written.
void Function(String address)? _goer;

void Function() _tapTo(String address) {
  // As a link the browser follows it. Called from code, as after a drawer
  // closes, it goes there itself.
  void tap() => _goer?.call(address);
  _leadsTo[tap] = address;
  return tap;
}

final List<_Screen> _screens = <_Screen>[];

abstract class _Screen {
  _Screen(this.path, [this.requires]) {
    _screens.add(this);
  }

  final String path;

  /// What the screen needs before it shows, as in Featherline: while the
  /// guard does not allow it, the guard's other screen is written in its
  /// place, at the same address.
  final Guard? requires;

  /// Whether [address] is one of this screen's.
  bool claims(String address);

  /// The page at [address], if it is one of this screen's.
  View? at(String address);
}

/// One state of a screen, as Featherline's `example`. A page is written
/// from what the app is given, not from its examples: they are taken so
/// that a screen's declaration is the same here, and are the check tool's.
class Example {
  const Example(this.name, {this.overrides = const <core.Override>[], this.arg});

  final String name;
  final List<core.Override> overrides;
  final Object? arg;
}

/// Declares an example of a screen, as in Featherline.
Example example(String name, [List<core.Override> overrides = const <core.Override>[], Object? arg]) =>
    Example(name, overrides: overrides, arg: arg);

/// A condition a screen needs, and the screen to show while it is not met,
/// as Featherline's `Guard`.
///
/// On a page a guard decides what is written, as in the app. It hides; it
/// does not protect: what only a signed-in reader may have is the
/// server's to refuse. A site is built signed out, so a guarded page is
/// written as the guard's other screen, and becomes itself in the browser
/// once the app there says the reader may see it.
class Guard {
  Guard(this.allows, this.orElse)
    : assert(orElse.requires == null, 'The screen a guard falls back to cannot be guarded itself.');

  final bool Function() allows;
  final Screen0 orElse;
}

/// Declares a condition for screens, typically "signed in".
Guard guard(bool Function() allows, {required Screen0 orElse}) => Guard(allows, orElse);

/// A screen with no argument, as Featherline's `screen`.
final class Screen0 extends _Screen {
  Screen0._(super.path, this._build, [super.requires]);

  final View Function() _build;

  /// The tabs this screen is one of, or is the whole of: see `tabs`.
  List<TabItem>? _tabs;

  /// A tap that opens the screen, as in Featherline: `onTap: home.go()`.
  void Function() go() => _tapTo(path);

  /// Opens the screen now: on a live page the browser goes to it.
  Future<void> open() async => _goer?.call(path);

  @override
  bool claims(String address) => address == path;

  @override
  View? at(String address) => address == path ? _build() : null;
}

/// A screen that takes one argument from its path, as Featherline's
/// `screenOf`.
final class Screen1<A> extends _Screen {
  Screen1._(super.path, this._build, this._parse, this._format, [super.requires]);

  final View Function(A arg) _build;
  final A Function(String text)? _parse;
  final String Function(A arg)? _format;

  late final RegExp _pattern = RegExp('^${path.replaceAll(RegExp(r':\w+'), '([^/]+)')}\$');

  /// A tap that opens the screen for [arg]: `onTap: kiteScreen.go(id)`.
  void Function() go(A arg) {
    final String text = _format?.call(arg) ?? '$arg';
    return _tapTo(path.replaceFirst(RegExp(r':\w+'), Uri.encodeComponent(text)));
  }

  /// Opens the screen for [arg] now. A page of HTML has nothing to open it in.
  Future<void> open(A arg) async {}

  @override
  bool claims(String address) => _pattern.hasMatch(address);

  @override
  View? at(String address) {
    final RegExpMatch? match = _pattern.firstMatch(address);
    if (match == null) {
      return null;
    }
    final String text = Uri.decodeComponent(match[1]!);
    final A arg = switch (A) {
      const (int) => int.parse(text) as A,
      const (double) => double.parse(text) as A,
      const (bool) => (text == 'true') as A,
      const (String) => text as A,
      _ => _parse!(text),
    };
    return _build(arg);
  }
}

/// Declares a screen, as in Featherline. [examples] are the check tool's;
/// [requires] is a guard. [detail] is the screen its items open, which the
/// app shows beside it on a wide screen; on a page each is its own page.
Screen0 screen(
  String path,
  View Function() build, {
  List<Example> examples = const <Example>[],
  Guard? requires,
  Screen1<Object?>? detail,
}) => Screen0._(path, build, requires);

/// Declares a screen that takes one argument from its path, as in
/// Featherline.
Screen1<A> screenOf<A>(
  String path,
  View Function(A arg) build, {
  List<Example> examples = const <Example>[],
  Guard? requires,
  A Function(String text)? parse,
  String Function(A arg)? format,
}) => Screen1<A>._(path, build, parse, format, requires);

// ---------------------------------------------------------------------------
// The site.

/// The pages of a site, by address.
typedef Site = Map<String, String>;

/// One page's body as written: its title, its HTML, the taps in it by
/// number, and the addresses its links lead to.
class Body {
  Body(
    this.title,
    this.html,
    this.taps,
    this.links,
    this.waiting,
    this.inputs,
    this.checks,
    this.shown, {
    this.sets = const <void Function(String text)>[],
  });

  /// The browser's own controls for choosing, by number: each is given
  /// what was chosen or typed, as text.
  final List<void Function(String text)> sets;

  /// Everything fetched that the page showed: how to fetch each again.
  final List<Future<void> Function()> shown;

  /// The boxes that are ticked or not, by number.
  final List<void Function(bool value)> checks;

  /// The text fields in the page, by number.
  final List<Input> inputs;

  /// What the page showed as still being fetched: how to wait for each.
  final List<Future<void> Function()> waiting;

  final String title;
  final String html;
  final List<void Function()> taps;
  final List<String> links;
}

/// Writes the body of the page at [address], or null when no screen is
/// there.
///
/// A tap made by a screen's `go` is a link to that screen. Any other tap is
/// code. With [live] it is numbered, for the script in the page to call;
/// without, it is marked as needing the app. It is never called here, so
/// nothing it does can happen while a page is written.
/// The site's name, which heads its pages in a wide window. The site's
/// build sets it; a live page reads it back from the page it is on.
String? siteName;

/// The tabs that head every page of the site, when its home is tabs.
List<TabItem>? _siteTabs;

/// Says which screens the site is made of, home first: the first of them
/// that is tabs gives every page its header.
void siteOf(Iterable<Object> screens) {
  _siteTabs = null;
  for (final Object one in screens) {
    if (one is Screen0 && one._tabs != null) {
      _siteTabs = one._tabs;
      return;
    }
  }
}

Body? writeBody(String address, {String base = '', bool live = false}) {
  // What a screen keeps is told apart by its address.
  _keepAt = address;
  _keepScope = '';
  View? view;
  _Screen? found;
  for (final _Screen one in _screens) {
    if (!one.claims(address)) {
      continue;
    }
    // A screen that needs something it has not got is not built: the
    // guard's other screen is written in its place.
    final Guard? needs = one.requires;
    if (needs != null && !needs.allows()) {
      found = needs.orElse;
      view = needs.orElse._build();
    } else {
      found = one;
      view = one.at(address);
    }
    break;
  }
  if (view == null) {
    return null;
  }
  final _Page page = _Page();
  view._write(page);
  final int end = page.out.length;
  if (found is Screen0 && found._tabs != null) {
    _writeTabs(page, found._tabs!, found);
  } else {
    // A page that is not a tab still has the site's header in a wide
    // window: its name, and the way to every tab.
    final List<TabItem>? all = _siteTabs;
    if (all != null) {
      _writeTabs(page, all, null);
    }
  }
  if (live) {
    _writeSheets(page);
  }
  String html = page.out.toString();
  if (html.length > end) {
    // A sheet is inside the page's own element, last, so that the page is
    // still one piece to put in place.
    final int close = html.lastIndexOf('</', end);
    html = html.substring(0, close) + html.substring(end) + html.substring(close, end);
  }
  if (found is Screen0 && found._tabs != null) {
    // A tab is a place to be, not one arrived at: it has no way back.
    html = html.replaceFirst('\u0000back\u0000', '');
  }
  final List<String> links = <String>[];
  for (int i = 0; i < page.taps.length; i++) {
    final String? leads = _leadsTo[page.taps[i]];
    final String mark = '\u0000tap$i\u0000';
    final String bare = '\u0000tapn$i\u0000';
    if (leads != null) {
      html = html.replaceFirst(mark, 'href="${_a('$base$leads')}"').replaceFirst(bare, 'href="${_a('$base$leads')}"');
      links.add(leads);
    } else if (live) {
      html = html.replaceFirst(mark, 'role="button" tabindex="0" data-tap="$i"');
      html = html.replaceFirst(bare, 'tabindex="0" data-tap="$i"');
    } else {
      html = html.replaceFirst(mark, 'role="button" aria-disabled="true" data-needs-app');
      html = html.replaceFirst(bare, 'aria-disabled="true" data-needs-app');
    }
  }
  html = html.replaceFirst(
    '\u0000looks\u0000',
    page.looks.isEmpty && page.motions.isEmpty && page.bases.isEmpty ? '' : '<style>${page.lookCss}</style>',
  );
  return Body(page.title, html, page.taps, links, page.waiting, page.inputs, page.checks, page.shown, sets: page.sets);
}

/// Writes the body of the page at [address] once nothing in it is still
/// being fetched: writes it, waits for what it showed as loading, and
/// writes it again, until it is whole or [rounds] have passed (one thing
/// fetched may lead to another).
Future<Body?> settledBody(String address, {String base = '', bool live = false, int rounds = 20}) async {
  Body? body = writeBody(address, base: base, live: live);
  for (int round = 0; body != null && body.waiting.isNotEmpty && round < rounds; round++) {
    await Future.wait(<Future<void>>[for (final Future<void> Function() wait in body.waiting) wait()]);
    body = writeBody(address, base: base, live: live);
  }
  return body;
}

/// The answers the server has given, by request, kept so that what is
/// asked twice while a site is built is fetched once and is the same on
/// every page; and which of them the page being written has used.
final Map<String, Object?> _kept = <String, Object?>{};
final Set<String> _used = <String>{};

String _request(core.Request request) => '${request.method} ${request.url}';

/// [inner] with every answer it gives to a GET kept: a page being written
/// carries the answers it used, so the browser need not ask again, and a
/// request made again for another page is answered from what was kept.
///
/// ```dart
/// shop.use(recorded(server.answer));
/// ```
core.Transport recorded(core.Transport inner) => (core.Request request) async {
  if (request.method != 'GET') {
    return inner(request);
  }
  final String key = _request(request);
  final Object? kept = _kept[key];
  if (kept is Map<String, Object?>) {
    _used.add(key);
    return core.Reply(kept['status']! as int, kept['body']);
  }
  final core.Reply reply = await inner(request);
  _kept[key] = <String, Object?>{'status': reply.status, 'body': reply.body};
  _used.add(key);
  return reply;
};

/// A transport that gives each of the [answers] a page carries once, and
/// asks the network for everything else: what the page was written with
/// is not fetched again, and from then on the app talks to its server.
core.Transport answered(Map<String, Object?> answers, {core.Transport otherwise = core.overNetwork}) =>
    (core.Request request) async {
      final Object? known = answers.remove(_request(request));
      if (known is Map<String, Object?>) {
        return core.Reply(known['status']! as int, known['body']);
      }
      return otherwise(request);
    };

/// Writes the page at [address] as a complete HTML document once it is
/// whole, or null when no screen is there. Also gives where its links lead.
///
/// [from] is the page this one was reached from, for its way back.
/// [light] and [dark] are the app's themes; without them, Featherline's
/// default ones. With [afresh], nothing fetched before is trusted: every
/// thing the page shows is fetched again, as a server does for a request.
Future<(String document, List<String> links)?> writeDocument(
  String address, {
  String base = '',
  String? name,
  String? script,
  String? from,
  Tokens light = Tokens.light,
  Tokens dark = Tokens.dark,
  bool afresh = false,
  SiteInfo info = const SiteInfo(),
}) async {
  siteName = name;
  // The pages are in the site's language: the app's own texts, and
  // Featherline's.
  core.setSystemLocale(info.language);
  if (afresh) {
    _kept.clear();
    // One visitor's page keeps nothing of another's.
    _keptThings.clear();
  }
  _siteTokens = light;
  _used.clear();
  Body? body = await settledBody(address, base: base, live: script != null);
  if (body == null) {
    return null;
  }
  if (body.shown.isNotEmpty) {
    // What the page shows may have been fetched before it was written: for
    // another page, or for an earlier request. Fetching each thing again
    // says which answers this page stands on (from what was kept, if they
    // were already fetched for this build), and for a request that starts
    // afresh brings them up to date. Then the page is written from them.
    await Future.wait(<Future<void>>[for (final Future<void> Function() again in body.shown) again()]);
    body = (await settledBody(address, base: base, live: script != null))!;
  }
  // What the page stands on goes with it, for the browser.
  final Map<String, Object?> answers = <String, Object?>{for (final String key in _used) key: _kept[key]};
  final String carried = script == null || answers.isEmpty
      ? ''
      : '<script type="application/json" id="fl-answers">'
            '${jsonEncode(answers).replaceAll('<', r'\u003c')}</script>';
  final String html = body.html.replaceFirst(
    '\u0000back\u0000',
    from == null ? '' : '<a class="fl-back" href="${_a('$base$from')}" aria-label="${_a(strings.back)}">&#8249;</a>',
  );
  final String title = name == null || name == body.title ? body.title : '${body.title} · $name';
  final String named = name == null ? '' : '<meta name="application-name" content="${_a(name)}">';
  return (
    '<!doctype html>\n<html lang="${_a(info.language)}"${core.isRightToLeft(info.language) ? ' dir="rtl"' : ''} data-back="${_a(strings.back)}"><head><meta charset="utf-8">'
        '<meta name="viewport" content="width=device-width, initial-scale=1">'
        '<title>${_e(title)}</title>$named'
        '${info._head(address, title, html, base)}'
        '<style>${info._fontFaces(base)}${themeCss(light, dark, base: _style)}</style>'
        '${script == null ? (html.contains('fl-fit') ? '<script>$_fitScript</script>' : '') : '<script>$_liveScript</script>${_start('$base$script')}'}'
        '</head><body>$html$carried</body></html>\n',
    body.links,
  );
}

/// Writes every page that can be reached from [home] by taps that open a
/// screen, as complete HTML documents.
///
/// [base] is put before every address, for a site that is not at the root
/// of its host. A page waits for what it fetches, so it is written with
/// its data. With [script], the address of the app compiled for the
/// browser (`app.js`, or `app.wasm`), the pages are live: taps that are
/// code work, and what reads a state follows it. [light] and [dark] are
/// the app's own themes, the `Tokens` it gives its `App`.
///
/// [also] are screens to write though no link leads to them when the site
/// is written: a page reached only once something is in a cart, or one
/// that is behind a sign-in (written as what its guard shows instead). A
/// screen that takes an argument has a page for each argument a link
/// leads to, and no others.
///
/// [home] is the app's home screen. It is taken as an [Object] because
/// where this is written the name `Screen0` means Featherline's, and where
/// it runs it means the one here.
Future<Site> renderSite(
  Object home, {
  List<Object> also = const <Object>[],
  String base = '',
  String? name,
  String? script,
  Object? light,
  Object? dark,
  SiteInfo info = const SiteInfo(),
}) async {
  if (home is! Screen0) {
    throw ArgumentError(
      'renderSite has to run through `dart run featherline_html:site`, which builds against the HTML twins.',
    );
  }
  siteOf(<Object>[home]);
  // One build: what is fetched for one page is the same on the next.
  _kept.clear();
  _keptThings.clear();
  final Site site = <String, String>{};
  // The home, and the screens no link leads to at the time the site is
  // written: the checkout of an empty cart, a page behind a sign-in.
  final List<String> waiting = <String>[
    home.path,
    for (final Object one in also)
      if (one is Screen0) one.path,
  ];
  final Map<String, String> cameFrom = <String, String>{};
  while (waiting.isNotEmpty) {
    final String address = waiting.removeAt(0);
    if (site.containsKey(address)) {
      continue;
    }
    final (String, List<String>)? page = await writeDocument(
      address,
      base: base,
      name: name,
      script: script,
      from: cameFrom[address],
      light: light as Tokens? ?? Tokens.light,
      dark: dark as Tokens? ?? Tokens.dark,
      info: info,
    );
    if (page == null) {
      continue;
    }
    for (final String leads in page.$2) {
      cameFrom.putIfAbsent(leads, () => address);
      waiting.add(leads);
    }
    site[address] = page.$1;
  }
  // Beside each page of a live site, what the app needs to show it without
  // loading it: a few hundred bytes, in place of the whole page.
  final Map<String, String> beside = <String, String>{
    if (script != null)
      for (final MapEntry<String, String> page in site.entries)
        '${page.key == '/' ? '' : page.key}/page.json': pageData(page.value),
  };
  final String? url = info.url;
  if (url != null) {
    // For those that read a site without opening it: every page there is,
    // and that all of it may be read. An address that ends in a file's
    // name is a file, to be written as it is.
    final String root = url.endsWith('/') ? url.substring(0, url.length - 1) : url;
    site['/sitemap.xml'] =
        '<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n'
        '${site.keys.map((String address) => '  <url><loc>${_e('$root$base${address == '/' ? '/' : address}')}</loc></url>\n').join()}'
        '</urlset>\n';
    site['/robots.txt'] = 'User-agent: *\nAllow: /\nSitemap: $root$base/sitemap.xml\n';
  }
  site.addAll(beside);
  return site;
}

/// What a live page needs of another page to show it without loading it,
/// taken from that page's [document]: its title, what it says of itself,
/// and the answers it was written with. Written beside each page as
/// `page.json`, which the page's script asks for in place of the page.
String pageData(String document) {
  String plain(String text) => text
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&amp;', '&');
  String? found(String pattern) {
    final String? text = RegExp(pattern, dotAll: true).firstMatch(document)?.group(1);
    return text == null ? null : plain(text);
  }

  final String? answers = RegExp(
    r'<script type="application/json" id="fl-answers">(.*?)</script>',
    dotAll: true,
  ).firstMatch(document)?.group(1);
  return jsonEncode(<String, Object?>{
    'title': found(r'<title>(.*?)</title>') ?? '',
    'description': found(r'<meta name="description" content="(.*?)">'),
    'canonical': found(r'<link rel="canonical" href="(.*?)">'),
    'answers': answers == null ? null : jsonDecode(answers),
  });
}

/// The tag that starts the app: a script for JavaScript; for WebAssembly
/// (`app.wasm`) a module that loads it with the `.mjs` Dart writes beside it.
String _start(String script) {
  if (!script.endsWith('.wasm')) {
    return '<script defer src="${_a(script)}"></script>';
  }
  final String loader = '${script.substring(0, script.length - 5)}.mjs';
  return '<script type="module">import{compileStreaming}from${jsonEncode(loader)};'
      'const app=await compileStreaming(fetch(${jsonEncode(script)}));'
      '(await app.instantiate({})).invokeMain();</script>';
}

/// What a live page needs from the browser, in its own language: put a
/// newly written body in place of the old by changing only what differs
/// (so a field keeps its caret and the page its scroll), and pass taps on.
/// For a page with no script of its own that has something to shrink to
/// fit: the measuring alone.
const String _fitScript =
    "function flFit(){for(const e of document.querySelectorAll('.fl-fit')){const c=e.firstElementChild;if(!c)continue;"
    "const s=getComputedStyle(e),w=e.clientWidth-parseFloat(s.paddingLeft)-parseFloat(s.paddingRight),h=e.clientHeight-parseFloat(s.paddingTop)-parseFloat(s.paddingBottom);"
    "const k=Math.min(1,w/c.offsetWidth,h/c.offsetHeight),t=k<1&&k>0?'scale('+k.toFixed(4)+')':'';if(c.style.transform!==t)c.style.transform=t}}"
    "addEventListener('DOMContentLoaded',flFit);addEventListener('resize',flFit);";

const String _liveScript = r"""
function flSame(a,b){return a.nodeType===b.nodeType&&a.nodeName===b.nodeName}
function flPatch(old,now){
  flPatch0(old,now);
  // What a select shows is not its options' attributes once it has been used.
  if(old.nodeName==='SELECT'){const at=[...old.options].findIndex(o=>o.hasAttribute('selected'));if(at>=0&&old.selectedIndex!==at)old.selectedIndex=at}
}
function flPatch0(old,now){
  if(old.nodeType===3){if(old.data!==now.data)old.data=now.data;return}
  // Whether a part is open is the reader's, unless a state says (data-open).
  // So is the size a thing was shrunk to (flFit), which the page measured.
  // A sheet is open because the page opened it.
  const mine=(old.nodeName==='DETAILS'&&!now.hasAttribute('data-open'))||old.nodeName==='DIALOG'?'open':old.className==='fl-fit-in'?'style':'';
  // Where a floating panel sits was measured by the page (flPanels): its side and its shift stay.
  const placed=old.classList&&old.classList.contains('fl-panel');
  if(!placed){
  for(const a of [...old.attributes])if(a.name!==mine&&!now.hasAttribute(a.name))old.removeAttribute(a.name);
  for(const a of [...now.attributes])if(a.name!==mine&&old.getAttribute(a.name)!==a.value)old.setAttribute(a.name,a.value);
  }
  // What a field holds is not its attribute once it has been typed in. It
  // is set only when the state says something other than what is there,
  // so typing, which made the state say it, leaves the caret alone.
  if(old.nodeName==='INPUT'&&(old.type==='checkbox'||old.type==='radio')){const c=now.hasAttribute('checked');if(old.checked!==c)old.checked=c;return}
  if(old.nodeName==='INPUT'){const v=now.getAttribute('value')??'';if(old.value!==v)old.value=v;return}
  if(old.nodeName==='TEXTAREA'){if(old.value!==now.value)old.value=now.value;return}
  const o=[...old.childNodes],n=[...now.childNodes];
  // Children that say what they are (rows) are matched by that: one that
  // stays is moved into place and patched, not rewritten as its neighbour.
  // A row is known by its own key, or by where the pressable inside it leads or what it says.
  const said=c=>{const p=c.querySelector('.fl-press[href],.fl-press[aria-label]');return p?(p.getAttribute('href')||p.getAttribute('aria-label')):undefined};
  const key=c=>c.dataset?(c.dataset.key||(c.classList&&c.classList.contains('fl-tile-look')?said(c):undefined)):undefined;
  if(n.some(c=>key(c))){
    const had=new Map();for(const c of o)if(key(c)&&!had.has(key(c)))had.set(key(c),c);
    const wanted=new Set(n.map(key).filter(Boolean));
    let at=old.firstChild;
    // A row that is gone is taken out as it is come to, so that what
    // follows it is compared with what followed it.
    const skip=()=>{while(at&&key(at)&&!wanted.has(key(at))){const next=at.nextSibling;old.removeChild(at);at=next}};
    for(const c of n){
      skip();
      const mine=key(c)?had.get(key(c)):null;
      if(mine&&flSame(mine,c)){had.delete(key(c));flPatch(mine,c);if(mine!==at)old.insertBefore(mine,at);else at=at.nextSibling}
      else if(!key(c)&&at&&!key(at)&&flSame(at,c)){flPatch(at,c);at=at.nextSibling}
      else old.insertBefore(c,at);
    }
    while(at){const next=at.nextSibling;old.removeChild(at);at=next}
    return;
  }
  for(let i=0;i<n.length;i++){
    if(i>=o.length)old.appendChild(n[i]);
    else if(flSame(o[i],n[i]))flPatch(o[i],n[i]);
    else old.replaceChild(n[i],o[i]);
  }
  for(let i=n.length;i<o.length;i++)old.removeChild(o[i]);
}
function flMorph(html){
  const t=document.createElement('template');t.innerHTML=html;
  // The way back is the page's own; on arriving at another page (flVisit) it is the one that page was reached by.
  const back=flBack!==undefined?flBack:document.querySelector('.fl-back');
  for(const keep of t.content.querySelectorAll('[data-back]')){back?keep.replaceWith(back.cloneNode(true)):keep.remove()}
  const now=t.content.firstElementChild,old=document.body.firstElementChild;
  // Another page is put in whole: nothing of the page before it is kept.
  if(flBack===undefined&&old&&now&&flSame(old,now))flPatch(old,now);else document.body.replaceChildren(...t.content.childNodes);
  flFit();flSheets();flPanels();flPagers();flScrub();
}
// Going to another page of the site without loading it. The page is asked
// for, as a browser would; what it was written with (its answers) is
// handed to the app, which writes the page here. The address, the title,
// the way back, Back and Forward and where the reader had scrolled to are
// as they would be had the page been loaded. Whatever goes wrong, or an
// address the app has no screen for, and the browser loads the page.
let flBack,flTurn=0;
// What another page is, for showing it here: its title, what it says of itself and what it was written with.
// A live site has that beside each page as page.json, a few hundred bytes; where it is not, the page itself is
// asked for and read. It is asked for once the pointer is on a link, or a finger, or the keyboard, so that it
// is often here by the time the link is pressed; what was asked for is kept half a minute.
const flAsked=new Map();
function flPage(url){
  const key=url.origin+url.pathname+url.search,had=flAsked.get(key);
  if(had&&Date.now()-had.at<30000)return had.page;
  const page=(async()=>{
    try{
      const r=await fetch(url.origin+url.pathname.replace(/\/$/,'')+'/page.json',{headers:{accept:'application/json'}});
      if(r.ok&&(r.headers.get('content-type')||'').includes('json')){const d=await r.json();
        return {title:d.title||'',description:d.description,canonical:d.canonical,answers:d.answers==null?null:JSON.stringify(d.answers)}}
    }catch(_){}
    const r=await fetch(url.href,{headers:{accept:'text/html'}});
    if(!r.ok||!(r.headers.get('content-type')||'').includes('html'))return null;
    const doc=new DOMParser().parseFromString(await r.text(),'text/html'),carried=doc.getElementById('fl-answers');
    if(!doc.querySelector('main.fl-page'))return null;
    const of=s=>{const e=doc.head.querySelector(s);return e?(e.getAttribute('content')||e.getAttribute('href')):null};
    return {title:doc.title,description:of('meta[name=description]'),canonical:of('link[rel=canonical]'),answers:carried?carried.textContent:null};
  })();
  flAsked.set(key,{at:Date.now(),page});
  page.then(p=>{if(!p)flAsked.delete(key)},()=>flAsked.delete(key));
  return page;
}
const flWarm=e=>{
  if(!window.flGo||(navigator.connection&&navigator.connection.saveData))return;
  const a=e.target.closest&&e.target.closest('a[href]');if(!a||a.target||a.hasAttribute('download')||a.dataset.tap!==undefined)return;
  const url=new URL(a.href);if(url.origin!==location.origin||url.hash||url.pathname===location.pathname)return;
  flPage(url);
};
document.addEventListener('pointerover',flWarm,{passive:true});document.addEventListener('touchstart',flWarm,{passive:true});document.addEventListener('focusin',flWarm);
async function flVisit(url,state){
  if(!window.flGo)return false;
  const turn=++flTurn;
  try{
    const doc=await flPage(url);
    // What a page was written with is handed over once: the next visit asks again.
    flAsked.delete(url.origin+url.pathname+url.search);
    // A page the host has no file for may still be one the app has a screen for: an order's own page, say.
    if(!await window.flGo(url.pathname,doc?doc.answers:null))return false;
    if(turn!==flTurn)return true;
    const from=state?state.from:location.pathname+location.search;
    if(!state){
      history.replaceState({...history.state,y:scrollY},'');
      history.pushState({fl:1,n:((history.state||{}).n||0)+1,from},'',url.href);
    }
    const show=()=>{
      flBack=null;
      if(from){flBack=document.createElement('a');flBack.className='fl-back';flBack.href=from;flBack.setAttribute('aria-label',document.documentElement.dataset.back||'Back');flBack.textContent='\u2039'}
      try{window.flShow()}finally{flBack=undefined}
      // The title is the app's to say (it follows what the page shows). What the page says of itself goes with it: its description and its own address, and the same for a card.
      const say=(s,make,attr,v)=>{let e=document.head.querySelector(s);if(v==null){if(e)e.remove();return}
        if(!e){e=document.createElement(make[0]);e.setAttribute(make[1],make[2]);document.head.append(e)}e.setAttribute(attr,v)};
      if(doc){
      say('meta[name=description]',['meta','name','description'],'content',doc.description);
      say('link[rel=canonical]',['link','rel','canonical'],'href',doc.canonical);
      say('meta[property="og:url"]',['meta','property','og:url'],'content',doc.canonical);
      say('meta[property="og:title"]',['meta','property','og:title'],'content',doc.title);
      say('meta[property="og:description"]',['meta','property','og:description'],'content',doc.description);
      }
      scrollTo(0,state&&state.y||0);
      // The keyboard, and a screen reader, start from the top of the new page.
      const main=document.querySelector('main');if(main){main.tabIndex=-1;main.focus({preventScroll:true})}
    };
    if(document.startViewTransition&&!matchMedia('(prefers-reduced-motion: reduce)').matches)document.startViewTransition(show);else show();
    return true;
  }catch(_){return false}
}
function flOpen(href){const url=new URL(href,location.href);flVisit(url).then(ok=>{if(!ok)location.assign(url.href)})}
addEventListener('DOMContentLoaded',()=>{
  const back=document.querySelector('.fl-back');
  if(!history.state||!history.state.fl)history.replaceState({fl:1,n:0,from:back?back.getAttribute('href'):null},'');
  if('scrollRestoration' in history)history.scrollRestoration='manual';
});
addEventListener('pagehide',()=>{if(history.state&&history.state.fl)history.replaceState({...history.state,y:scrollY},'')});
addEventListener('pageshow',()=>{const s=history.state;if(s&&s.y)scrollTo(0,s.y)});
document.addEventListener('click',e=>{
  if(e.defaultPrevented||e.button||e.metaKey||e.ctrlKey||e.shiftKey||e.altKey||!window.flGo)return;
  const a=e.target.closest&&e.target.closest('a[href]');
  if(!a||a.target||a.hasAttribute('download')||a.dataset.tap!==undefined)return;
  const url=new URL(a.href);
  if(url.origin!==location.origin||url.hash)return;
  e.preventDefault();
  if(url.pathname===location.pathname&&url.search===location.search){scrollTo(0,0);return}
  // The way back is the browser's Back, where this page was come to from the one it leads to.
  if(a.classList.contains('fl-back')&&history.state&&history.state.n>0&&history.state.from===a.getAttribute('href')){history.back();return}
  flOpen(url.href);
});
addEventListener('popstate',e=>{
  if(!e.state||!e.state.fl){location.reload();return}
  flVisit(new URL(location.href),e.state).then(ok=>{if(!ok)location.reload()});
});
// A sheet is the browser's dialog: shown over the page, closed by Escape or by a press beside it.
// A panel beside its anchor goes to the other side where it has no room, and stays in the window.
function flPanels(){for(const p of document.querySelectorAll('.fl-panel')){
  const below=p.classList.contains('fl-side-below'),above=p.classList.contains('fl-side-above');
  let r=p.getBoundingClientRect();const a=p.parentElement.getBoundingClientRect();
  if(below&&r.bottom>innerHeight-8&&a.top-r.height>8)p.classList.replace('fl-side-below','fl-side-above');
  else if(above&&r.top<8&&a.bottom+r.height<innerHeight-8)p.classList.replace('fl-side-above','fl-side-below');
  r=p.getBoundingClientRect();const was=p.flShift||0,left=r.left-was,right=r.right-was;
  const dx=left<8?8-left:right>innerWidth-8?innerWidth-8-right:0;
  if(dx!==was){p.flShift=dx;p.style.transform=dx?'translateX('+dx+'px)':''}
  // Opened from the keyboard, the first thing to press in it has the keyboard.
  if(p.hasAttribute('data-keys')&&!p.flMet){p.flMet=true;const on=document.activeElement;
    if(on&&p.parentElement.contains(on)&&on.matches(':focus-visible')){const first=p.querySelector('.fl-press:not([aria-disabled])');if(first)first.focus()}}}}
addEventListener('DOMContentLoaded',flPanels);addEventListener('resize',flPanels);
// A press outside an open panel and its anchor closes it, and so does Escape.
addEventListener('click',e=>{if(!window.flTap)return;for(const a of document.querySelectorAll('.fl-anchored[data-close]'))if(!a.contains(e.target))window.flTap(+a.dataset.close)},true);
addEventListener('keydown',e=>{if(!window.flTap)return;
  if(e.key==='Escape'){const open=[...document.querySelectorAll('.fl-anchored[data-close]')].pop();if(open){e.preventDefault();const back=open.querySelector('.fl-press');window.flTap(+open.dataset.close);if(back)back.focus()}return}
  if(e.key!=='ArrowDown'&&e.key!=='ArrowUp')return;
  const open=e.target.closest&&e.target.closest('.fl-anchored.fl-open');const within=open&&open.querySelector('.fl-panel[data-keys]');if(!within)return;
  const all=[...within.querySelectorAll('.fl-press:not([aria-disabled])')];if(!all.length)return;e.preventDefault();
  const at=all.indexOf(document.activeElement);all[(at+(e.key==='ArrowDown'?1:-1)+all.length)%all.length].focus()});
// What is under a row's mark closes once one of its things is chosen, or on a press elsewhere.
addEventListener('click',e=>{for(const d of document.querySelectorAll('.fl-swipe-more[open]'))if(!d.contains(e.target)||e.target.closest('.fl-swipe-action'))d.open=false});
// A carousel says which of its things is in sight, and goes to the one the app names (data-at).
function flSlideAt(p){
  // At the end of the strip the last is in sight, though it cannot reach the start when the one before it peeks.
  if(p.children.length&&p.scrollLeft>0&&Math.abs(p.scrollLeft)+p.clientWidth>=p.scrollWidth-2)return p.children.length-1;
  const x=p.getBoundingClientRect().left;let best=0,far=Infinity;
  [...p.children].forEach((e,i)=>{const d=Math.abs(e.getBoundingClientRect().left-x);if(d<far){far=d;best=i}});return best}
function flPagers(){for(const p of document.querySelectorAll('.fl-pager[data-at]')){
  const at=+p.dataset.at;if(p.flAt===at)continue;
  const first=p.flAt===undefined;p.flAt=at;
  if(flSlideAt(p)===at)continue;
  const s=p.children[at];if(s)p.scrollTo({left:p.scrollLeft+s.getBoundingClientRect().left-p.getBoundingClientRect().left,behavior:first||matchMedia('(prefers-reduced-motion: reduce)').matches?'auto':'smooth'})}}
addEventListener('DOMContentLoaded',flPagers);
// A motion that follows the scroll, in a browser that has no scroll-driven
// animations: its keyframes stand paused (html.fl-scrub) and each is set
// to where the scroll is. For one that follows its own way into sight, that
// is how much of it has come over the foot of the window.
function flScrub(){
  const root=document.documentElement;
  if(!root.classList.contains('fl-scrub')){if(CSS.supports('animation-timeline:scroll()'))return;root.classList.add('fl-scrub')}
  for(const e of document.querySelectorAll('[data-follow]')){
    const f=e.dataset.follow;let at;
    if(f==='e'){
      // Where it lies, not where its pose has moved it to.
      let y=0;for(let n=e;n;n=n.offsetParent)y+=n.offsetTop;
      const whole=Math.min(e.offsetHeight,innerHeight)||1;at=(scrollY+innerHeight-y)/whole;
    }else{
      const[from,over]=f.split(',').map(Number);
      let s=e.parentElement;
      while(s&&s!==document.body){const o=getComputedStyle(s).overflowY;if((o==='auto'||o==='scroll')&&s.scrollHeight>s.clientHeight)break;s=s.parentElement}
      const top=!s||s===document.body?scrollY:s.scrollTop;at=over>0?(top-from)/over:(top>=from?1:0);
    }
    // Its keyframes are a second long: the time is how far along it is.
    const t=Math.max(0,Math.min(1,at))*1000;
    for(const a of e.getAnimations())if(a.currentTime!==t)a.currentTime=t;
  }
}
addEventListener('DOMContentLoaded',flScrub);addEventListener('resize',flScrub);addEventListener('scroll',flScrub,{capture:true,passive:true});
document.addEventListener('scroll',e=>{const p=e.target;if(!p.classList||!p.classList.contains('fl-pager')||p.dataset.page===undefined)return;
  clearTimeout(p.flWait);p.flWait=setTimeout(()=>{const at=flSlideAt(p);
    // The dots follow at once; the app is told, and says the same back.
    const dots=p.nextElementSibling;if(dots&&dots.classList.contains('fl-dots'))[...dots.children].forEach((d,i)=>d.classList.toggle('fl-on',i===at));
    if(at!==p.flAt){p.flAt=at;if(window.flSet)window.flSet(+p.dataset.page,''+at)}},90)},true);
function flSheets(){for(const d of document.querySelectorAll('dialog.fl-sheet'))if(!d.open)d.showModal()}
addEventListener('cancel',e=>{if(e.target.matches&&e.target.matches('dialog.fl-sheet')){e.preventDefault();window.flCloseSheet&&window.flCloseSheet()}},true);
addEventListener('click',e=>{if(e.target.matches&&e.target.matches('dialog.fl-sheet'))window.flCloseSheet&&window.flCloseSheet()});
// What is too large for its room is drawn smaller: nothing in CSS says so.
function flFit(){for(const e of document.querySelectorAll('.fl-fit')){const c=e.firstElementChild;if(!c)continue;
  const s=getComputedStyle(e),w=e.clientWidth-parseFloat(s.paddingLeft)-parseFloat(s.paddingRight),h=e.clientHeight-parseFloat(s.paddingTop)-parseFloat(s.paddingBottom);
  const k=Math.min(1,w/c.offsetWidth,h/c.offsetHeight),t=k<1&&k>0?'scale('+k.toFixed(4)+')':'';if(c.style.transform!==t)c.style.transform=t}}
addEventListener('DOMContentLoaded',flFit);addEventListener('resize',flFit);
// A number to step takes the arrow keys.
addEventListener('keydown',e=>{const el=e.target.closest&&e.target.closest('.fl-adjust');if(!el||!window.flTap)return;
  const n=e.key==='ArrowUp'||e.key==='ArrowRight'?el.dataset.raise:e.key==='ArrowDown'||e.key==='ArrowLeft'?el.dataset.lower:null;
  if(n!=null){e.preventDefault();window.flTap(+n)}});
function flTapped(e){const el=e.target.closest('[data-tap]');if(el&&window.flTap){e.preventDefault();window.flTap(+el.dataset.tap)}}
// A question, a notice and a passing word: each made of plain elements
// and the browser's own dialog, and each answered to the app as a promise.
window.flAsk=(title,detail,action,cancel,danger)=>new Promise(done=>{
  const d=document.createElement('dialog');d.className='fl-dialog';
  const h=document.createElement('p');h.className='fl-text fl-heading';h.textContent=title;d.append(h);
  if(detail){const p=document.createElement('p');p.className='fl-text fl-body';p.textContent=detail;d.append(p)}
  const row=document.createElement('div');row.className='fl-dialog-actions';
  const end=v=>{d.close();d.remove();done(v)};
  const add=(label,kind,v)=>{const b=document.createElement('button');b.type='button';b.className='fl-dialog-button fl-'+kind;b.textContent=label;b.onclick=()=>end(v);row.append(b);return b};
  if(cancel)add(cancel,'secondary',false);
  const yes=add(action,danger?'danger':'primary',true);d.append(row);
  d.addEventListener('cancel',e=>{e.preventDefault();end(false)});
  document.body.append(d);d.showModal();yes.focus()});
window.flToast=(text,action,ms)=>new Promise(done=>{
  const t=document.createElement('div');t.className='fl-toast';t.setAttribute('role','status');
  const s=document.createElement('span');s.textContent=text;t.append(s);
  let over=false;const end=v=>{if(over)return;over=true;t.remove();done(v)};
  if(action){const b=document.createElement('button');b.type='button';b.textContent=action;b.onclick=()=>end(true);t.append(b)}
  document.body.append(t);setTimeout(()=>end(false),ms)});
document.addEventListener('click',flTapped);
document.addEventListener('keydown',e=>{
  const field=e.target.closest('[data-input]');
  if(field){if(e.key==='Enter'&&field.nodeName==='INPUT'&&window.flField){e.preventDefault();window.flField(+field.dataset.input,'submit','')}return}
  if(e.key==='Enter'||e.key===' ')flTapped(e);
});
document.addEventListener('toggle',e=>{const d=e.target;if(d.dataset&&d.dataset.open&&window.flCheck)window.flCheck(+d.dataset.open,d.open)},true);
// A choice made in one of the browser's own controls: a select, a radio, a date. A range says so as it moves.
document.addEventListener('change',e=>{const s=e.target.closest&&e.target.closest('[data-set]');if(s&&window.flSet&&s.type!=='range')window.flSet(+s.dataset.set,s.value)});
document.addEventListener('input',e=>{const s=e.target;if(s.dataset&&s.dataset.set&&s.type==='range'&&window.flSet)window.flSet(+s.dataset.set,s.value)});
// A number that follows a drag (Pull): the pointer's, along the axis it was asked for, once it has gone a little way.
// The app is told where the drag began, how far it has come, and how fast it was going when let go.
let flPulls=null;
document.addEventListener('pointerdown',e=>{
  const el=e.target.closest&&e.target.closest('[data-pull]');
  if(!el||!window.flSet||e.button||e.target.closest('input,textarea,select,[contenteditable]'))return;
  flPulls={el,x:el.classList.contains('fl-pull-x'),from:[e.clientX,e.clientY],id:e.pointerId,on:false,last:[0,e.timeStamp],speed:0};
});
document.addEventListener('pointermove',e=>{
  const p=flPulls;if(!p||e.pointerId!==p.id)return;
  const dx=e.clientX-p.from[0],dy=e.clientY-p.from[1],along=p.x?dx:dy,across=p.x?dy:dx;
  if(!p.on){
    if(Math.abs(across)>8&&Math.abs(across)>Math.abs(along)){flPulls=null;return}
    if(Math.abs(along)<6)return;
    p.on=true;try{p.el.setPointerCapture(p.id)}catch(_){}
    window.flSet(+p.el.dataset.pull,'start:0');
  }
  e.preventDefault();
  const dt=e.timeStamp-p.last[1];if(dt>0)p.speed=(along-p.last[0])/dt*1000;p.last=[along,e.timeStamp];
  window.flSet(+p.el.dataset.pull,'by:'+along);
},{passive:false});
const flPulled=e=>{const p=flPulls;if(!p||e.pointerId!==p.id)return;flPulls=null;
  if(p.on){window.flSet(+p.el.dataset.pull,'end:'+(e.type==='pointercancel'||e.timeStamp-p.last[1]>120?0:p.speed));
    // What was dragged is not also pressed.
    const stop=c=>{c.stopPropagation();c.preventDefault()};addEventListener('click',stop,{capture:true,once:true});setTimeout(()=>removeEventListener('click',stop,true),60)}};
document.addEventListener('pointerup',flPulled);document.addEventListener('pointercancel',flPulled);
// A row put elsewhere in its list (onMove), by the grip at its end: dragged with the pointer, past the middle of the
// row before or after it, or moved one place with the up and down arrow keys. The app is told where it was and where
// it is now; the row is the same element after, so the pointer and the keyboard stay with it.
const flRows=r=>[...r.parentElement.querySelectorAll(':scope>.fl-move-row')];
let flMoving=null;
document.addEventListener('keydown',e=>{
  const g=e.target.closest&&e.target.closest('[data-move]');if(!g||!window.flSet)return;
  const d=e.key==='ArrowUp'?-1:e.key==='ArrowDown'?1:0;if(!d)return;
  e.preventDefault();
  const row=g.closest('.fl-move-row'),rows=flRows(row),at=rows.indexOf(row),to=at+d;
  if(to<0||to>=rows.length)return;
  window.flSet(+g.dataset.move,at+':'+to);
  const again=row.isConnected&&row.querySelector('[data-move]');if(again)again.focus();
});
document.addEventListener('pointerdown',e=>{
  const g=e.target.closest&&e.target.closest('[data-move]');if(!g||!window.flSet||e.button)return;
  e.preventDefault();
  flMoving={row:g.closest('.fl-move-row'),grip:g,id:e.pointerId};
  try{g.setPointerCapture(e.pointerId)}catch(_){}
  flMoving.row.classList.add('fl-moving');
});
document.addEventListener('pointermove',e=>{
  const m=flMoving;if(!m||e.pointerId!==m.id)return;
  e.preventDefault();
  const rows=flRows(m.row),at=rows.indexOf(m.row),mid=r=>{const b=r.getBoundingClientRect();return b.top+b.height/2};
  const to=at>0&&e.clientY<mid(rows[at-1])?at-1:at<rows.length-1&&e.clientY>mid(rows[at+1])?at+1:at;
  if(to!==at){window.flSet(+m.grip.dataset.move,at+':'+to);m.row.classList.add('fl-moving')}
},{passive:false});
const flMoved=e=>{const m=flMoving;if(!m||e.pointerId!==m.id)return;flMoving=null;m.row.classList.remove('fl-moving')};
document.addEventListener('pointerup',flMoved);document.addEventListener('pointercancel',flMoved);
document.addEventListener('change',e=>{const c=e.target.closest('[data-check]');if(c&&window.flCheck)window.flCheck(+c.dataset.check,c.checked)});
document.addEventListener('input',e=>{const f=e.target.closest('[data-input]');if(f&&window.flField)window.flField(+f.dataset.input,'input',f.value)});
document.addEventListener('focusout',e=>{const f=e.target.closest&&e.target.closest('[data-input]');if(f&&window.flField)window.flField(+f.dataset.input,'left','')});
""";

/// The default tokens, light and dark, and each component's look. The
/// numbers are Featherline's own: its colours, its text sizes, its unit.
const String _style = '''
:root{color-scheme:light dark}
*{box-sizing:border-box}
body{margin:0;background:var(--background);color:var(--text);font:16px/1.3 var(--font,system-ui),system-ui,-apple-system,"Segoe UI",Roboto,sans-serif;-webkit-text-size-adjust:100%}
.fl-page{max-width:var(--content);margin:0 auto;padding:calc(var(--unit)*2) calc(var(--unit)*4) calc(var(--unit)*6)}
.fl-page.fl-wide{max-width:none}
.fl-page-top{display:flex;align-items:center;gap:calc(var(--unit)*2);min-height:48px;margin-bottom:calc(var(--unit)*4)}
.fl-page-top .fl-title{flex:1;min-width:0}
.fl-back{display:inline-flex;align-items:center;justify-content:center;width:48px;height:48px;margin-inline:calc(var(--unit)*-3) calc(var(--unit)*-1);font-size:34px;line-height:1;text-decoration:none;color:var(--text);border-radius:var(--radius)}
.fl-actions{display:flex;gap:calc(var(--unit)*2)}
.fl-column{display:flex;flex-direction:column;gap:calc(var(--unit)*var(--gap));min-width:0}
.fl-text{margin:0}
.fl-move-row{display:flex;align-items:center;background:var(--background)}
.fl-move-what{flex:1;min-width:0}
.fl-grip{display:inline-flex;align-items:center;justify-content:center;min-width:44px;min-height:44px;border:0;background:none;color:var(--muted);cursor:grab;touch-action:none;border-radius:var(--radius)}
.fl-grip:focus-visible{outline:2px solid var(--text);outline-offset:-2px}
.fl-moving{position:relative;z-index:1;margin-inline:calc(var(--unit)*-3);padding-inline:calc(var(--unit)*3);border-radius:var(--radius);background:var(--surface);box-shadow:0 1px 2px rgb(0 0 0/.12),0 8px 24px rgb(0 0 0/.18)}
.fl-moving .fl-grip{cursor:grabbing}
.fl-pull-x{touch-action:pan-y}
.fl-pull-y{touch-action:pan-x}
.fl-pull[data-pull]{user-select:none;-webkit-user-select:none}
main:focus{outline:none}
::view-transition-group(root){animation-duration:.15s}
.fl-title{font-size:28px;font-weight:700}
.fl-heading{font-size:20px;font-weight:600}
.fl-caption{font-size:13px;color:var(--muted)}
[data-clamp]{display:-webkit-box;-webkit-box-orient:vertical;overflow:hidden}
.fl-button{padding:calc(var(--unit)*2) calc(var(--unit)*4);font-weight:600;white-space:nowrap;transition:background-color var(--motion),box-shadow var(--motion)}
.fl-button.fl-primary{background:var(--primary);color:var(--on-primary)}
.fl-button.fl-secondary{background:var(--surface);color:var(--text)}
.fl-button.fl-danger{background:var(--danger);color:var(--background)}
.fl-back:focus-visible{outline:2px solid var(--text);outline-offset:0}
.fl-tile-subtitle{font-size:13px;color:var(--muted)}
.fl-field{display:flex;flex-direction:column;gap:var(--unit)}
.fl-label{font-size:13px;color:var(--muted)}
.fl-field input,.fl-field textarea{width:100%;min-height:48px;padding:0 calc(var(--unit)*4);font:inherit;color:inherit;background:var(--surface);border:1px solid var(--border);border-radius:var(--radius);outline:none;transition:border-color var(--motion)}
.fl-field textarea{padding-block:calc(var(--unit)*3);resize:vertical}
.fl-field input:focus-visible,.fl-field textarea:focus-visible{border-color:var(--primary);box-shadow:inset 0 0 0 1px var(--primary)}
.fl-field [aria-invalid],.fl-field [aria-invalid]:focus-visible{border-color:var(--danger);box-shadow:inset 0 0 0 1px var(--danger)}
.fl-field ::placeholder{color:var(--muted);opacity:1}
.fl-error{font-size:13px;color:var(--danger)}
.fl-check{appearance:none;flex:none;display:inline-grid;place-content:center;width:24px;height:24px;margin:0;background:var(--background);color:var(--on-primary);border:2px solid var(--muted);border-radius:6px;cursor:pointer;transition:background-color var(--motion),border-color var(--motion)}
.fl-check::before{content:"";width:6px;height:11px;margin-top:-2px;border:solid currentColor;border-width:0 2.5px 2.5px 0;transform:rotate(45deg) scale(0)}
.fl-check:checked{background:var(--primary);border-color:var(--primary)}
.fl-check:checked::before{transform:rotate(45deg) scale(1)}
.fl-check:focus-visible{border-color:var(--text);outline:none}
.fl-check[disabled]{opacity:.45;cursor:default}
.fl-row{display:flex;flex-direction:row;gap:calc(var(--unit)*var(--gap));min-width:0}
.fl-expanded{min-width:0;display:flex;flex-direction:column}
.fl-grid{display:grid;gap:calc(var(--unit)*var(--gap))}
.fl-box{display:flex;flex-direction:column;align-items:flex-start;gap:calc(var(--unit)*var(--gap));padding:calc(var(--unit)*var(--pad));border-radius:var(--radius)}
.fl-box.fl-center{align-items:center;justify-content:center;text-align:center}
.fl-box-surface{background:var(--surface)}
.fl-box-background{background:var(--background)}
.fl-box-primary{background:var(--primary);color:var(--on-primary)}
.fl-box.fl-outlined{border:1px solid var(--border)}
.fl-image{display:block;max-width:100%}
.fl-dialog{border:0;border-radius:var(--radius);padding:calc(var(--unit)*6);background:var(--background);color:var(--text);width:min(420px,calc(100vw - 32px));box-sizing:border-box;box-shadow:0 12px 40px rgb(0 0 0/.3)}
.fl-dialog::backdrop{background:rgb(0 0 0/.4)}
.fl-dialog .fl-text{margin:0 0 calc(var(--unit)*2)}
.fl-dialog-actions{display:flex;justify-content:flex-end;gap:calc(var(--unit)*2);margin-top:calc(var(--unit)*4)}
.fl-dialog-button,.fl-toast button{font:inherit;font-weight:600;border:0;border-radius:var(--radius);min-height:48px;padding:0 calc(var(--unit)*4);cursor:pointer}
.fl-dialog-button.fl-primary{background:var(--primary);color:var(--on-primary)}
.fl-dialog-button.fl-secondary{background:var(--surface);color:var(--text)}
.fl-dialog-button.fl-danger{background:var(--danger);color:var(--background)}
.fl-dialog-button:focus-visible,.fl-toast button:focus-visible{outline:2px solid var(--text);outline-offset:2px}
.fl-toast{position:fixed;left:50%;bottom:calc(var(--unit)*6);transform:translateX(-50%);display:flex;align-items:center;gap:calc(var(--unit)*3);max-width:calc(100vw - 32px);box-sizing:border-box;padding:calc(var(--unit)*3) calc(var(--unit)*4);border-radius:var(--radius);background:var(--text);color:var(--background);box-shadow:0 6px 24px rgb(0 0 0/.25);z-index:10}
.fl-toast button{background:transparent;color:inherit;text-decoration:underline;min-height:0;padding:0}
.fl-icon{display:inline-flex;align-items:center;justify-content:center;flex:none;line-height:1;font-style:normal;font-weight:normal;-webkit-font-smoothing:antialiased}
.fl-styled{display:flex;flex-direction:column;box-sizing:border-box;min-width:0}
:where(.fl-styled){border-radius:var(--radius)}
.fl-styled.fl-center{align-items:center;justify-content:center}
.fl-styled>.fl-row:only-child{flex:1 0 auto}
.fl-meaning{display:contents}
[dir=rtl]{--dir:-1}
.fl-press{display:flex;flex-direction:column;min-width:48px;min-height:48px;color:inherit;text-decoration:none;cursor:pointer;border-radius:var(--radius);-webkit-tap-highlight-color:transparent;transition:opacity 90ms}
.fl-press>.fl-styled,.fl-press>.fl-box{flex:1 0 auto}
.fl-press:active{opacity:.6}
.fl-press[aria-disabled]{opacity:.45;cursor:default}
.fl-press:focus-visible{outline:2px solid var(--text);outline-offset:2px}
.fl-draw{display:block;flex:none;max-width:100%}
.fl-motion{display:flex;flex-direction:column}
@media (prefers-reduced-motion:reduce){.fl-motion{animation:none!important}}
.fl-layers{position:relative;display:flex;flex-direction:column}
.fl-layers>:first-child{max-width:100%}
.fl-layer{position:absolute;inset:0;display:flex;padding:calc(var(--unit)*var(--inset));pointer-events:none}
.fl-layer>*{pointer-events:auto}
.fl-layer.fl-fill>*{flex:1;align-self:stretch}
.fl-adaptive{container-type:inline-size;display:flex;flex-direction:column}
.fl-layout{display:flex;flex-direction:column}
.fl-from-medium,.fl-from-expanded{display:none}
.fl-panes{container-type:inline-size;display:flex;flex-direction:column}
.fl-panes>.fl-layout.fl-from-expanded{flex-direction:row;align-items:flex-start;gap:calc(var(--unit)*var(--gap))}
.fl-panes>.fl-layout.fl-from-expanded>*{min-width:0;display:flex;flex-direction:column}
.fl-field select,.fl-field input[type=date],.fl-field input[type=time],.fl-field input[type=datetime-local]{width:100%;min-height:48px;padding:0 calc(var(--unit)*4);font:inherit;color:inherit;background:var(--surface);border:1px solid var(--border);border-radius:var(--radius);outline:none}
.fl-select{position:relative;display:block}
.fl-field select{appearance:none;-webkit-appearance:none;padding-inline-end:calc(var(--unit)*11);cursor:pointer}
.fl-select::after{content:"";position:absolute;inset-inline-end:calc(var(--unit)*4 + 2px);top:50%;width:8px;height:8px;border:solid var(--muted);border-width:0 2px 2px 0;transform:translateY(-70%) rotate(45deg);pointer-events:none}
.fl-field select:focus-visible{border-color:var(--primary);box-shadow:inset 0 0 0 1px var(--primary)}
.fl-field select:disabled,.fl-field input:disabled,.fl-choose:disabled{opacity:.45}
.fl-error{font-size:13px;color:var(--danger)}
.fl-choose{border:0;margin:0;padding:0;min-width:0;display:flex;flex-direction:column}
.fl-choose legend{padding:0;margin-bottom:var(--unit)}
.fl-choice{display:flex;align-items:center;gap:calc(var(--unit)*3);min-height:48px;cursor:pointer}
.fl-radio{appearance:none;flex:none;width:24px;height:24px;margin:0;border:2px solid var(--muted);border-radius:50%;display:inline-grid;place-content:center;cursor:pointer}
.fl-radio::before{content:"";width:12px;height:12px;border-radius:50%;background:var(--primary);transform:scale(0);transition:transform var(--motion)}
.fl-radio:checked{border-color:var(--primary)}
.fl-radio:checked::before{transform:scale(1)}
.fl-radio:focus-visible{outline:2px solid var(--text);outline-offset:2px}
.fl-segments{display:flex;gap:var(--unit);padding:var(--unit);background:var(--surface);border-radius:var(--radius)}
.fl-segment{flex:1;display:flex;align-items:center;justify-content:center;min-height:40px;padding:0 calc(var(--unit)*3);border-radius:calc(var(--radius) - 2px);color:var(--text);text-decoration:none;font-weight:600;cursor:pointer}
.fl-segment[aria-checked=true]{background:var(--primary);color:var(--on-primary)}
.fl-slider-top{display:flex;justify-content:space-between}
.fl-slider input[type=range]{width:100%;min-height:32px;padding:0;margin:0;background:none;border:0;accent-color:var(--primary)}
.fl-list-empty{padding:calc(var(--unit)*6) 0;text-align:center}
.fl-section{position:sticky;top:0;margin:0;padding:calc(var(--unit)*2) 0;background:var(--background);font-weight:600;z-index:1}
.fl-pager{display:flex;gap:calc(var(--unit)*var(--gap));overflow-x:auto;scroll-snap-type:x mandatory;scrollbar-width:none;box-sizing:border-box}
.fl-pager::-webkit-scrollbar{display:none}
.fl-pager-box{display:flex;flex-direction:column;gap:calc(var(--unit)*2);min-width:0}
.fl-dots{display:flex;justify-content:center;gap:6px}
.fl-dot{width:6px;height:6px;border-radius:50%;background:var(--border)}
.fl-dot.fl-on{background:var(--primary)}
.fl-pager:focus-visible{outline:2px solid var(--text);outline-offset:2px;border-radius:var(--radius)}
.fl-slide{flex:0 0 var(--each);scroll-snap-align:start;min-width:0;display:flex;flex-direction:column}
.fl-slide>*{flex:1;min-height:0}
.fl-swipe{display:flex;align-items:center;gap:calc(var(--unit)*2)}
.fl-swipe-row{flex:1;min-width:0;display:flex;flex-direction:column}
.fl-swipe-more{position:relative}
.fl-swipe-more>summary{list-style:none;display:flex;align-items:center;justify-content:center;width:48px;height:48px;border-radius:var(--radius);cursor:pointer;color:var(--muted);font-size:20px}
.fl-swipe-more>summary::-webkit-details-marker{display:none}
.fl-swipe-more>summary:focus-visible{outline:2px solid var(--text)}
.fl-swipe-actions{position:absolute;inset-inline-end:0;top:100%;z-index:20;display:flex;flex-direction:column;min-width:160px;padding:var(--unit);background:var(--surface);border:1px solid var(--border);border-radius:12px;box-shadow:0 6px 24px rgb(0 0 0/.2)}
.fl-swipe-action{display:flex;flex-direction:row;align-items:center;justify-content:flex-start;min-height:48px;padding:0 calc(var(--unit)*4);border-radius:8px;color:var(--text);text-decoration:none}
.fl-swipe-action:hover{background:var(--background)}
.fl-swipe-action.fl-danger{color:var(--danger)}
.fl-range{border:0;margin:0;padding:0;min-width:0}
.fl-range legend{padding:0;margin-bottom:var(--unit)}
.fl-range-ends{display:flex;gap:calc(var(--unit)*2)}
.fl-range-ends input{flex:1;min-width:0}
.fl-table-wrap{overflow-x:auto}
.fl-table{width:100%;border-collapse:collapse;font-size:15px}
.fl-table th{text-align:start;font-size:13px;font-weight:600;color:var(--muted);padding:calc(var(--unit)*2) calc(var(--unit)*3);border-bottom:1px solid var(--border);white-space:nowrap}
.fl-table td{padding:calc(var(--unit)*3);border-bottom:1px solid var(--border);vertical-align:middle}
.fl-table .fl-end{text-align:end}
.fl-table .fl-sort{display:inline-flex;flex-direction:row;align-items:baseline;white-space:nowrap;min-height:0;min-width:0;color:inherit;cursor:pointer}
.fl-table-empty{text-align:center;color:var(--muted);padding:calc(var(--unit)*6)}
.fl-row-tap{position:relative}
.fl-row-tap:hover{background:var(--surface)}
.fl-row-link{color:inherit;text-decoration:none}
.fl-row-link::after{content:"";position:absolute;inset:0}
.fl-page:has(>.fl-tabs){display:flex;flex-direction:column;box-sizing:border-box;min-height:100dvh}
.fl-tabs{position:sticky;bottom:0;z-index:5;display:flex;justify-content:space-around;margin:auto calc(var(--unit)*-4) calc(var(--unit)*-6);padding:var(--unit) 0;background:var(--background);border-top:1px solid var(--border)}
.fl-tab{display:flex;flex-direction:column;align-items:center;justify-content:center;gap:2px;min-width:64px;min-height:48px;padding:0 calc(var(--unit)*3);color:var(--muted);text-decoration:none;font-size:13px}
.fl-tab[aria-current]{color:var(--primary);font-weight:600}
.fl-brand,.fl-tabs-wide{display:none}
@media(min-width:600px){.fl-page:has(>.fl-tabs-wide){display:flex;flex-direction:column;box-sizing:border-box}}
.fl-tab:focus-visible{outline:2px solid var(--text);outline-offset:-2px;border-radius:var(--radius)}
@media(min-width:600px){.fl-tabs,.fl-tabs-wide{position:sticky;top:0;bottom:auto;order:-1;display:flex;justify-content:flex-end;align-items:center;gap:calc(var(--unit)*2);margin:calc(var(--unit)*-2) 0 calc(var(--unit)*4);padding:calc(var(--unit)*2) 0;border-top:0;border-bottom:1px solid var(--border);background:color-mix(in srgb,var(--background) 82%,transparent);-webkit-backdrop-filter:blur(14px);backdrop-filter:blur(14px)}.fl-tab{flex-direction:row;gap:calc(var(--unit)*2);font-size:15px}.fl-brand{display:block;margin-right:auto;color:var(--text);text-decoration:none;font-size:19px;font-weight:800;letter-spacing:-.02em}.fl-brand:focus-visible{outline:2px solid var(--text);outline-offset:2px;border-radius:var(--radius)}.fl-page:has(>.fl-named)>.fl-page-top:not(:has(.fl-actions,.fl-back)){position:absolute;width:1px;height:1px;overflow:hidden;clip-path:inset(50%)}}
.fl-sheet.fl-drawer{margin:0 auto 0 0;height:100vh;max-height:100vh;width:min(320px,85vw);border-radius:0 calc(var(--radius)*2) calc(var(--radius)*2) 0}
.fl-anchored{position:relative;display:flex;flex-direction:column}
.fl-panel{position:absolute;z-index:20;width:max-content;max-width:calc(100vw - 16px);max-height:calc(100vh - 16px);display:flex;flex-direction:column}
.fl-panel.fl-match{min-width:100%}
.fl-side-below{top:100%;margin-top:calc(var(--unit)*var(--gap))}
.fl-side-above{bottom:100%;margin-bottom:calc(var(--unit)*var(--gap))}
.fl-side-below.fl-align-start,.fl-side-above.fl-align-start{inset-inline-start:0}
.fl-side-below.fl-align-end,.fl-side-above.fl-align-end{inset-inline-end:0}
.fl-side-below.fl-align-center,.fl-side-above.fl-align-center{left:50%;translate:-50% 0}
.fl-side-start{inset-inline-end:100%;margin-inline-end:calc(var(--unit)*var(--gap))}
.fl-side-end{inset-inline-start:100%;margin-inline-start:calc(var(--unit)*var(--gap))}
.fl-side-start.fl-align-start,.fl-side-end.fl-align-start{top:0}
.fl-side-start.fl-align-end,.fl-side-end.fl-align-end{bottom:0}
.fl-side-start.fl-align-center,.fl-side-end.fl-align-center{top:50%;translate:0 -50%}
.fl-rest>.fl-panel{opacity:0;visibility:hidden;pointer-events:none;transition:opacity .15s,visibility 0s .15s}
.fl-rest:hover>.fl-panel,.fl-rest:has(:focus-visible)>.fl-panel{opacity:1;visibility:visible;transition-delay:.5s}
.fl-rest:has(:focus-visible)>.fl-panel{transition-delay:0s}
.fl-scroll-fit{overflow-y:auto;min-height:0}
.fl-sheet{border:0;margin:auto auto 0;padding:calc(var(--unit)*6);width:min(560px,100vw);max-width:100vw;max-height:85vh;box-sizing:border-box;background:var(--background);color:var(--text);border-radius:calc(var(--radius)*2) calc(var(--radius)*2) 0 0;box-shadow:0 -8px 40px rgb(0 0 0/.25)}
.fl-sheet::backdrop{background:rgb(0 0 0/.4)}
@media(min-width:600px){.fl-sheet{margin:auto;border-radius:calc(var(--radius)*2)}}
.fl-fit{display:flex;align-items:center;justify-content:center;overflow:hidden;min-width:0;min-height:0}
.fl-fit-in{flex:none;width:max-content}
.fl-meaning.fl-adjust{display:block}
.fl-adjust:focus-visible{outline:2px solid var(--text);outline-offset:2px;border-radius:var(--radius)}
.fl-scroll-center{flex:1 0 auto;justify-content:center;align-items:center}
.fl-spinner{display:inline-block;width:24px;height:24px;border:3px solid var(--border);border-top-color:var(--primary);border-radius:50%;animation:fl-spin .9s linear infinite}
.fl-loading{display:flex;justify-content:center;padding:calc(var(--unit)*6)}
@keyframes fl-spin{to{transform:rotate(360deg)}}
.fl-accordion>summary{display:flex;flex-direction:column;justify-content:center;min-height:48px;padding-right:calc(var(--unit)*8);position:relative;cursor:pointer;list-style:none}
.fl-accordion>summary::-webkit-details-marker{display:none}
.fl-accordion>summary::after{content:"";position:absolute;right:calc(var(--unit)*2);top:50%;width:8px;height:8px;margin-top:-6px;border:solid var(--muted);border-width:0 2px 2px 0;transform:rotate(45deg);transition:transform var(--motion)}
.fl-accordion[open]>summary::after{transform:rotate(225deg);margin-top:-2px}
.fl-accordion-title{font-weight:600}
.fl-accordion>.fl-column{padding-bottom:calc(var(--unit)*3)}
@media (prefers-reduced-motion:reduce){.fl-spinner{animation-duration:4s}*{transition:none!important}}
.fl-failed{display:flex;flex-direction:column;gap:calc(var(--unit)*3);align-items:flex-start}
.fl-markdown>*{margin:0 0 calc(var(--unit)*3)}
.fl-markdown>:last-child{margin-bottom:0}
.fl-markdown h2,.fl-markdown h3,.fl-markdown h4{font-size:20px;font-weight:600;margin-top:calc(var(--unit)*2)}
.fl-markdown h3{font-size:18px}
.fl-markdown h4{font-size:16px}
.fl-markdown a{color:var(--primary)}
.fl-markdown ul,.fl-markdown ol{padding-left:1.4em}
.fl-markdown li{margin:calc(var(--unit)*1.5) 0}
.fl-markdown li>p{margin:0}
.fl-markdown li.fl-task{list-style:none;margin-left:-1.4em}
.fl-markdown li.fl-task>p:first-of-type{display:inline}
.fl-markdown li.fl-task .fl-check{width:18px;height:18px;margin:0 calc(var(--unit)*1) 0 0;vertical-align:-3px;border-radius:5px;opacity:1;cursor:default}
.fl-markdown li.fl-task .fl-check::before{width:5px;height:9px;border-width:0 2px 2px 0}
.fl-markdown pre{background:var(--surface);padding:calc(var(--unit)*3);border-radius:var(--radius);overflow-x:auto}
.fl-markdown code{font-family:ui-monospace,Menlo,Consolas,monospace;font-size:.9em}
.fl-markdown :not(pre)>code{background:var(--surface);padding:1px 5px;border-radius:5px}
.fl-markdown blockquote{margin-inline:0;padding-left:calc(var(--unit)*3);border-left:3px solid var(--border);color:var(--muted)}
.fl-markdown blockquote>p{margin:0}
.fl-markdown table{border-collapse:collapse}
.fl-markdown th,.fl-markdown td{border:1px solid var(--border);padding:calc(var(--unit)*2) calc(var(--unit)*3);text-align:left}
.fl-markdown th{font-weight:600}
.fl-markdown hr{border:0;border-top:1px solid var(--border)}
.fl-markdown img{max-width:100%}
.fl-markdown summary{font-weight:600;cursor:pointer}
.fl-markdown details>:not(summary){margin:calc(var(--unit)*3) 0 0 calc(var(--unit)*5)}
''';

/// A button written by the twins themselves, for "Try again" and "Show
/// more": the same elements a `Button` is, where it is built from
/// Featherline's primitives.
void _writeButton(_Page page, String label, void Function()? onTap, ButtonKind kind) {
  page.out.write(
    '<a class="fl-press" ${onTap == null ? 'role="button" aria-disabled="true"' : page.tap(onTap)}'
    ' aria-label="${_a(label)}"><div class="fl-styled fl-center fl-button fl-${kind.name}">'
    '<p class="fl-text fl-body" style="-webkit-line-clamp:1;" data-clamp>${_e(label)}</p></div></a>',
  );
}

/// A font the site's pages use: the family as the app names it, and where
/// its file is.
class SiteFont {
  const SiteFont(this.family, this.src, {this.weight, this.italic = false});

  /// The family: what the theme's `fontFamily`, a `TextLook`'s `font` or an
  /// icon's `IconData.family` says.
  final String family;

  /// The address of the font's file, on the site or elsewhere.
  final String src;

  /// The weight this file is, such as `700` or, for a font of many weights,
  /// `100 900`. Left out, the browser takes it for every weight.
  final String? weight;

  /// Whether this file is the slanted letters.
  final bool italic;
}

/// What a site says of itself to those who do not open it: search engines,
/// and a chat or feed that shows a link as a card.
///
/// ```dart
/// renderSite(
///   home,
///   info: SiteInfo(
///     url: 'https://kites.example',
///     description: 'Kites for light wind, made to order.',
///     image: '/share.png',
///     descriptions: {'/about': 'Who makes the kites, and how.'},
///     fonts: [SiteFont('Inter', '/fonts/inter.woff2', weight: '100 900')],
///   ),
/// )
/// ```
class SiteInfo {
  const SiteInfo({
    this.url,
    this.description,
    this.descriptions = const <String, String>{},
    this.image,
    this.fonts = const <SiteFont>[],
    this.language = 'en',
  });

  /// Where the site is, such as `https://kites.example`. With it each page
  /// says its own address, and the site gains `sitemap.xml` and
  /// `robots.txt`.
  final String? url;

  /// What the site is, in a sentence: a page's description, where
  /// [descriptions] has none for it. Left out, a page is described by its
  /// own first words.
  final String? description;

  /// A description for a page, by its address.
  final Map<String, String> descriptions;

  /// The picture shown with a link to the site: an address on the site
  /// (`/share.png`) or a whole one.
  final String? image;

  /// The fonts the pages use.
  final List<SiteFont> fonts;

  /// The language the pages are written in, as a browser names it.
  final String language;

  String _fontFaces(String base) => fonts
      .map(
        (SiteFont font) =>
            '@font-face{font-family:${jsonEncode(font.family)};src:url(${jsonEncode(_at(font.src, base))});'
            '${font.weight == null ? '' : 'font-weight:${font.weight};'}'
            '${font.italic ? 'font-style:italic;' : ''}font-display:swap}',
      )
      .join();

  static String _at(String address, String base) => address.startsWith('/') ? '$base$address' : address;

  /// The first words of a page, for a description nobody wrote.
  static String _firstWords(String html) {
    final int from = html.indexOf('</header>');
    String text = (from < 0 ? html : html.substring(from))
        .replaceAll(RegExp(r'<style>.*?</style>', dotAll: true), ' ')
        .replaceAll(RegExp(r'<svg.*?</svg>', dotAll: true), ' ')
        // The links to the site's other pages are not what this one says.
        .replaceAll(RegExp(r'<nav class="fl-tabs.*?</nav>', dotAll: true), ' ')
        .replaceAll(RegExp(r'<[^>]*>'), ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (text.length > 155) {
      text = text.substring(0, 155);
      final int space = text.lastIndexOf(' ');
      text = '${text.substring(0, space > 80 ? space : 155)}…';
    }
    return text;
  }

  String _head(String address, String title, String html, String base) {
    final String said = descriptions[address] ?? description ?? _firstWords(html);
    final String? url = this.url;
    final String? root = url == null ? null : (url.endsWith('/') ? url.substring(0, url.length - 1) : url);
    final String? here = root == null ? null : '$root$base${address == '/' ? '/' : address}';
    final String? image = this.image;
    final String? picture = image == null ? null : (image.startsWith('/') && root != null ? '$root$base$image' : image);
    return '${said.isEmpty ? '' : '<meta name="description" content="${_a(said)}">'}'
        '${here == null ? '' : '<link rel="canonical" href="${_a(here)}"><meta property="og:url" content="${_a(here)}">'}'
        '<meta property="og:type" content="website"><meta property="og:title" content="${_a(title)}">'
        '${said.isEmpty ? '' : '<meta property="og:description" content="${_a(said)}">'}'
        '${picture == null ? '' : '<meta property="og:image" content="${_a(picture)}"><meta name="twitter:card" content="summary_large_image">'}'
        '${fonts.map((SiteFont font) => '<link rel="preload" as="font" crossorigin href="${_a(_at(font.src, base))}">').join()}';
  }
}
