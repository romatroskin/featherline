/// Plume, the Featherline gallery.
///
/// Give it an app's screens and it shows every example of every screen, at
/// a chosen device size, in light or dark, at a chosen text size. The screen
/// in the frame is live: it can be tapped, typed into and navigated.
///
/// Add a second entry point next to `main.dart`:
///
/// ```dart
/// // lib/plume.dart
/// import 'package:featherline/featherline.dart';
/// import 'package:featherline_plume/featherline_plume.dart';
/// import 'main.dart';
///
/// void main() => runApp(Plume(allScreens));
/// ```
///
/// and run it with `flutter run -t lib/plume.dart`.
library;

import 'package:featherline/featherline.dart';
import 'package:flutter/widgets.dart' hide Column, Page, Row, Text;
import 'package:flutter/widgets.dart' as fl;

export 'src/states.dart';

/// A device size to preview at. A null [size] fills the available space.
class PlumeSize {
  /// A size called [name]; without [size], the screen fills the window.
  const PlumeSize(this.name, [this.size, this.fold, this.hinge = 0]);

  /// Which way the screen is folded through its middle, held half open,
  /// or null for one that is not.
  final FoldWay? fold;

  /// How wide the hinge is, for two screens joined by one.
  final double hinge;

  /// What the size is called in the gallery.
  final String name;

  /// The width and height in logical pixels, or null to fill the window.
  final Size? size;

  /// A current phone, 390 by 844.
  static const PlumeSize phone = PlumeSize('Phone', Size(390, 844));

  /// A small phone, 360 by 640.
  static const PlumeSize small = PlumeSize('Small', Size(360, 640));

  /// A tablet held upright, 820 by 1180.
  static const PlumeSize tablet = PlumeSize('Tablet', Size(820, 1180));

  /// A phone that opens like a book, held half open: 720 by 840, folded
  /// down the middle.
  static const PlumeSize book = PlumeSize('Book', Size(720, 840), FoldWay.down);

  /// A phone that folds across, stood half open on a table: 412 by 900.
  static const PlumeSize tabletop = PlumeSize('Tabletop', Size(412, 900), FoldWay.across);

  /// The whole window.
  static const PlumeSize fill = PlumeSize('Fill');
}

/// The gallery. Use it as the root widget of its own entry point.
class Plume extends StatefulWidget {
  /// A gallery of the given screens.
  const Plume(
    this.screens, {
    super.key,
    this.light = Tokens.light,
    this.dark = Tokens.dark,
    this.sizes = const <PlumeSize>[PlumeSize.phone, PlumeSize.small, PlumeSize.tablet, PlumeSize.book, PlumeSize.fill],
    this.textScales = const <double>[1, 1.3, 2],
    this.locales = const <String>[],
  });

  /// The screens to browse, usually every screen of the app.
  final List<Screen> screens;

  /// The app's design tokens for light mode.
  final Tokens light;

  /// The app's design tokens for dark mode.
  final Tokens dark;

  /// The device sizes offered.
  final List<PlumeSize> sizes;

  /// The text sizes offered, as multiples of the normal size.
  final List<double> textScales;

  /// The languages offered, as tags such as `en` and `es`. With none, the
  /// preview uses the language in effect and no language control shows.
  final List<String> locales;

  @override
  State<Plume> createState() => _PlumeState();
}

class _PlumeState extends State<Plume> {
  // Plume keeps its own choices in plain fields, not in Featherline state:
  // the journal below undoes every Featherline state change when the example
  // changes, and Plume's own choices must survive that.
  Screen? _screen;
  Example? _example;
  Journal? _journal;
  bool _dark = false;

  /// The chosen size, or null until the user picks one. Until then a wide
  /// window shows the first size and a narrow one fills its space, since a
  /// phone frame drawn inside a phone is too small to read.
  int? _size;
  int _textScale = 0;
  int _locale = 0;
  bool _browsing = false;

  /// Changes whenever the preview should start over from scratch.
  int _epoch = 0;

  /// Whether the window is wide enough for the list beside the preview.
  bool _wide = true;

  int get _sizeIndex {
    final int? chosen = _size;
    if (chosen != null) {
      return chosen;
    }
    if (_wide) {
      return 0;
    }
    final int fill = widget.sizes.indexWhere((PlumeSize s) => s.size == null);
    return fill < 0 ? 0 : fill;
  }

  @override
  void initState() {
    super.initState();
    for (final Screen screen in widget.screens) {
      final List<Example> examples = screen.effectiveExamples;
      if (examples.isNotEmpty) {
        _enter(screen, examples.first);
        break;
      }
    }
  }

  @override
  void dispose() {
    _leave();
    super.dispose();
  }

  /// Puts back everything the current example changed: its overrides, and
  /// anything typed, tapped or loaded while it was shown.
  void _leave() {
    final Example? example = _example;
    if (example != null) {
      for (final Override override in example.overrides.reversed) {
        override.restore();
      }
    }
    _journal?.rollback();
    _journal = null;
  }

  void _enter(Screen screen, Example example) {
    _journal = openJournal();
    // Inside the journal, so leaving the example puts the language back too.
    if (widget.locales.isNotEmpty) {
      setLocale(widget.locales[_locale]);
    }
    for (final Override override in example.overrides) {
      override.apply();
    }
    _screen = screen;
    _example = example;
    _epoch++;
  }

  void _show(Screen screen, Example example) {
    setState(() {
      _leave();
      _enter(screen, example);
      _browsing = false;
    });
  }

  void _reset() {
    final Screen? screen = _screen;
    final Example? example = _example;
    if (screen != null && example != null) {
      _show(screen, example);
    }
  }

  @override
  Widget build(BuildContext context) {
    return WidgetsApp(
      title: 'Plume',
      color: widget.light.primary,
      debugShowCheckedModeBanner: false,
      builder: (BuildContext context, _) {
        final Tokens chrome = MediaQuery.platformBrightnessOf(context) == Brightness.dark ? Tokens.dark : Tokens.light;
        return TokenSurface(
          tokens: chrome,
          child: SafeArea(
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final bool wide = constraints.maxWidth >= 760;
                _wide = wide;
                if (wide) {
                  return fl.Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      SizedBox(width: 280, child: _sidebar(chrome)),
                      SizedBox(width: 1, child: ColoredBox(color: chrome.border)),
                      Expanded(child: _stage(chrome, showBrowse: false)),
                    ],
                  );
                }
                return _browsing ? _sidebar(chrome) : _stage(chrome, showBrowse: true);
              },
            ),
          ),
        );
      },
    );
  }

  Widget _sidebar(Tokens chrome) {
    return ListView(
      padding: EdgeInsets.all(chrome.size(.md)),
      children: <Widget>[
        Semantics(header: true, child: const Text('Plume', kind: .title)),
        SizedBox(height: chrome.size(.md)),
        for (final Screen screen in widget.screens) ...<Widget>[
          Text(screen.path, kind: .caption),
          if (screen.effectiveExamples.isEmpty)
            const Text('No examples', kind: .caption)
          else
            for (final Example example in screen.effectiveExamples)
              _ExampleTile(
                name: example.name,
                steps: example.steps.length,
                selected: identical(screen, _screen) && identical(example, _example),
                onTap: () => _show(screen, example),
              ),
          SizedBox(height: chrome.size(.md)),
        ],
      ],
    );
  }

  Widget _stage(Tokens chrome, {required bool showBrowse}) {
    final Screen? screen = _screen;
    final Example? example = _example;
    final PlumeSize size = widget.sizes[_sizeIndex];
    return Padding(
      padding: EdgeInsets.all(chrome.size(.md)),
      child: fl.Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _toolbar(chrome, showBrowse: showBrowse),
          SizedBox(height: chrome.size(.sm)),
          if (screen != null && example != null) ...<Widget>[
            Text('${screen.path}  ·  ${example.name}', kind: .caption),
            if (example.steps.isNotEmpty)
              Text('Walk-through: ${example.steps.map((Step s) => s.description).join(', then ')}', kind: .caption),
          ],
          SizedBox(height: chrome.size(.sm)),
          Expanded(
            child: screen == null || example == null
                ? const Message('No screens to show')
                : _frame(chrome, screen, example, size),
          ),
        ],
      ),
    );
  }

  /// The controls above the preview. On a wide window they wrap; on a narrow
  /// one they sit in a single row that scrolls sideways, leaving the height
  /// to the preview.
  Widget _toolbar(Tokens chrome, {required bool showBrowse}) {
    final List<Widget> controls = <Widget>[
      if (showBrowse) Button('Screens', kind: .secondary, onTap: () => setState(() => _browsing = true)),
      for (var i = 0; i < widget.sizes.length; i++)
        _Toggle(widget.sizes[i].name, selected: i == _sizeIndex, onTap: () => setState(() => _size = i)),
      _Toggle('Light', selected: !_dark, onTap: () => setState(() => _dark = false)),
      _Toggle('Dark', selected: _dark, onTap: () => setState(() => _dark = true)),
      for (var i = 0; i < widget.textScales.length; i++)
        _Toggle(
          'Text ×${_trim(widget.textScales[i])}',
          selected: i == _textScale,
          onTap: () => setState(() => _textScale = i),
        ),
      for (var i = 0; i < widget.locales.length; i++)
        _Toggle(
          widget.locales[i].toUpperCase(),
          selected: i == _locale,
          onTap: () => setState(() {
            _locale = i;
            setLocale(widget.locales[i]);
          }),
        ),
      Button('Reset', kind: .secondary, onTap: _reset),
    ];
    if (_wide) {
      return Wrap(
        spacing: chrome.size(.sm),
        runSpacing: chrome.size(.sm),
        crossAxisAlignment: WrapCrossAlignment.center,
        children: controls,
      );
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: fl.Row(
        children: <Widget>[
          for (final Widget control in controls) ...<Widget>[control, SizedBox(width: chrome.size(.sm))],
        ],
      ),
    );
  }

  Widget _frame(Tokens chrome, Screen screen, Example example, PlumeSize size) {
    final Size? box = size.size;
    final FoldWay? way = size.fold;
    final Fold? fold = box == null || way == null ? null : Fold.middle(way, box, width: size.hinge);
    Widget content;
    try {
      content = screen.preview(example);
    } catch (error) {
      content = Message('This example cannot be shown', detail: '$error');
    }
    // The preview gets its own place in the accessibility tree. Without it,
    // the screen inside, being a full route, hides everything drawn before
    // it from screen readers, including this gallery's own controls.
    final Widget live = Semantics(
      container: true,
      explicitChildNodes: true,
      child: KeyedSubtree(
        key: ValueKey<int>(_epoch),
        child: Preview(
          tokens: _dark ? widget.dark : widget.light,
          textScale: widget.textScales[_textScale],
          framed: true,
          fold: fold,
          child: content,
        ),
      ),
    );
    final Widget bordered = DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(border: Border.all(color: chrome.border)),
      child: ClipRect(
        child: fold == null
            ? live
            : fl.Stack(
                children: <Widget>[
                  Positioned.fill(child: live),
                  // Where it folds: a line, or the hinge itself.
                  Positioned.fromRect(
                    rect: fold.isHinge ? fold.bounds : fold.bounds.inflate(0.5),
                    child: IgnorePointer(child: ColoredBox(color: chrome.border)),
                  ),
                ],
              ),
      ),
    );
    if (box == null) {
      return bordered;
    }
    // A fixed-size device, scaled down when the window is smaller than it.
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: SizedBox(width: box.width, height: box.height, child: bordered),
    );
  }

  static String _trim(double value) => value == value.roundToDouble() ? value.toStringAsFixed(0) : value.toString();
}

/// One of a set of choices in the toolbar.
class _Toggle extends StatelessWidget {
  const _Toggle(this.label, {required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      child: Button(label, kind: selected ? .primary : .secondary, onTap: onTap),
    );
  }
}

class _ExampleTile extends StatelessWidget {
  const _ExampleTile({required this.name, required this.steps, required this.selected, required this.onTap});

  final String name;
  final int steps;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Tokens tokens = TokenTheme.of(context);
    return Semantics(
      selected: selected,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: selected ? tokens.surface : null,
          borderRadius: BorderRadius.circular(tokens.radius),
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: tokens.size(.sm)),
          child: Tile(name, subtitle: steps == 0 ? null : '$steps ${steps == 1 ? 'step' : 'steps'}', onTap: onTap),
        ),
      ),
    );
  }
}
