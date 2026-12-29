import 'package:featherline/featherline.dart';
import 'package:flutter/widgets.dart' hide Column, Page, Row, Text;
import 'package:flutter/widgets.dart' as fl;

/// A sheet that shows components of your own in every state at once.
///
/// Give it the same map as `checkComponents`: each entry is one way a
/// component can look, under a name.
///
/// ```dart
/// // lib/states.dart
/// void main() => runApp(PlumeStates({
///   'Chip': () => Chip('Honey', onTap: () {}),
///   'Chip, chosen': () => Chip('Honey', chosen: true, onTap: () {}),
///   'Chip, switched off': () => const Chip('Honey', onTap: null),
/// }));
/// ```
///
/// ```sh
/// flutter run -t lib/states.dart
/// ```
///
/// Every entry is shown at rest, under the pointer, held down and focused
/// from the keyboard, in light and in dark, side by side, at a text size
/// chosen at the top. The check tool says whether those states pass; this
/// shows what they look like.
///
/// The copies are live: they can be tapped, and a real pointer or key adds
/// its own state to the one being shown.
class PlumeStates extends StatefulWidget {
  /// A sheet of [components].
  const PlumeStates(
    this.components, {
    super.key,
    this.light = Tokens.light,
    this.dark = Tokens.dark,
    this.textScales = const <double>[1, 1.3, 2],
  });

  /// The components to show, each under a name.
  final Map<String, Widget Function()> components;

  /// The light theme the components are shown in.
  final Tokens light;

  /// The dark theme the components are shown in.
  final Tokens dark;

  /// The text sizes offered at the top, as multiples of the normal size.
  final List<double> textScales;

  @override
  State<PlumeStates> createState() => _PlumeStatesState();
}

/// One state a component is shown in.
class _Shown {
  const _Shown(this.name, {this.hovered = false, this.pressed = false, this.focused = false});

  final String name;
  final bool hovered;
  final bool pressed;
  final bool focused;

  static const List<_Shown> all = <_Shown>[
    _Shown('Rest'),
    _Shown('Hovered', hovered: true),
    _Shown('Pressed', pressed: true),
    _Shown('Focused', focused: true),
  ];
}

class _PlumeStatesState extends State<PlumeStates> {
  /// Which of the text sizes is chosen.
  final Cell<int> _scale = state(0);

  // Components that float something, such as a menu, need an overlay to
  // float it in.
  late final OverlayEntry _sheet = OverlayEntry(builder: _build);

  @override
  void didUpdateWidget(PlumeStates old) {
    super.didUpdateWidget(old);
    _sheet.markNeedsBuild();
  }

  @override
  void dispose() {
    // The overlay it was in may already be gone; it still has to be taken
    // out of it before it can be let go.
    _sheet
      ..remove()
      ..dispose();
    super.dispose();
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
          child: SafeArea(child: Overlay(initialEntries: <OverlayEntry>[_sheet])),
        );
      },
    );
  }

  Widget _build(BuildContext context) {
    final Tokens chrome = TokenTheme.of(context);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool wide = constraints.maxWidth >= 700;
        return Watch(() {
          final double scale = widget.textScales[_scale().clamp(0, widget.textScales.length - 1)];
          return ListView(
            padding: EdgeInsets.all(chrome.size(.md)),
            children: <Widget>[
              Semantics(header: true, child: const Text('Plume: states', kind: .title)),
              SizedBox(height: chrome.size(.sm)),
              if (widget.textScales.length > 1)
                Segments(
                  _scale,
                  label: 'Text size',
                  options: <int, String>{
                    for (final (int index, double value) in widget.textScales.indexed) index: _scaleName(value),
                  },
                ),
              for (final MapEntry<String, Widget Function()> component in widget.components.entries) ...<Widget>[
                SizedBox(height: chrome.size(.lg)),
                Semantics(header: true, child: Text(component.key, kind: .heading)),
                SizedBox(height: chrome.size(.sm)),
                if (wide) _table(chrome, component.value, scale) else _stack(chrome, component.value, scale),
              ],
            ],
          );
        });
      },
    );
  }

  static String _scaleName(double value) => value == 1 ? 'Normal' : '${value}x';

  /// States down the side, light and dark across: for a wide window.
  Widget _table(Tokens chrome, Widget Function() build, double scale) {
    return fl.Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        fl.Row(
          children: <Widget>[
            const SizedBox(width: 96),
            const Expanded(child: Text('Light', kind: .caption)),
            SizedBox(width: chrome.size(.sm)),
            const Expanded(child: Text('Dark', kind: .caption)),
          ],
        ),
        for (final _Shown shown in _Shown.all) ...<Widget>[
          SizedBox(height: chrome.size(.sm)),
          fl.Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SizedBox(width: 96, child: Text(shown.name, kind: .caption)),
              Expanded(child: _cell(chrome, widget.light, shown, build, scale)),
              SizedBox(width: chrome.size(.sm)),
              Expanded(child: _cell(chrome, widget.dark, shown, build, scale)),
            ],
          ),
        ],
      ],
    );
  }

  /// One state after another, light over dark: for a narrow window.
  Widget _stack(Tokens chrome, Widget Function() build, double scale) {
    return fl.Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final _Shown shown in _Shown.all) ...<Widget>[
          Text(shown.name, kind: .caption),
          SizedBox(height: chrome.size(.xs)),
          _cell(chrome, widget.light, shown, build, scale),
          SizedBox(height: chrome.size(.xs)),
          _cell(chrome, widget.dark, shown, build, scale),
          SizedBox(height: chrome.size(.md)),
        ],
      ],
    );
  }

  /// One copy of the component, in one theme and one state.
  Widget _cell(Tokens chrome, Tokens tokens, _Shown shown, Widget Function() build, double scale) {
    Widget content;
    try {
      content = build();
    } catch (error) {
      content = Text('$error', color: tokens.danger);
    }
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(chrome.radius),
        border: Border.all(color: chrome.border),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(chrome.radius),
        child: TokenSurface(
          tokens: tokens,
          child: Padding(
            padding: EdgeInsets.all(tokens.size(.md)),
            child: MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
              child: PressPreview(
                hovered: shown.hovered,
                pressed: shown.pressed,
                focused: shown.focused,
                child: Align(alignment: AlignmentDirectional.topStart, child: content),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
