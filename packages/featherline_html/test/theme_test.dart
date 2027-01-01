// A theme and a look, as the stylesheet they become.
import 'package:featherline_html/src/twins.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('tokens are variables, light and dark', () {
    final String css = themeCss(
      Tokens.light.copyWith(primary: const Color(0xFF0B7A75), radius: 14, unit: 5, fontFamily: 'Inter'),
      Tokens.dark,
    );
    expect(css, startsWith(':root{--background:#ffffff;'));
    expect(css, contains('--primary:#0b7a75;'));
    expect(css, contains('--unit:5px;--radius:14px;--content:640px;--motion:200ms;--font:"Inter"}'));
    expect(css, contains('@media (prefers-color-scheme:dark){:root{--background:#101216;'));
    // A colour that can be read on each page, when the theme names none.
    expect(css, contains('--success:#176f3a;'));
    expect(css, contains('--success:#7ee2a8;'));
  });

  test('a theme from a brand colour is the one the core makes', () {
    final Tokens light = Tokens.from(const Color(0xFF7A3EF0));
    final Tokens dark = Tokens.from(const Color(0xFF7A3EF0), dark: true);
    expect(light.primary, const Color(0xFF7A3EF0));
    expect(dark.background.value & 0xFFFFFF, lessThan(0x404040));
    expect(light.copyWith(radius: 2).primary, light.primary);
  });

  test('a colour is written as CSS writes it', () {
    expect(const Color(0xFF0B7A75).css, '#0b7a75');
    expect(const Color(0x800B7A75).css, '#0b7a7580');
    expect(const Color.fromARGB(255, 1, 2, 3).css, '#010203');
    expect(Tint.primary.css, 'var(--primary)');
    expect(Tint.onPrimary.css, 'var(--on-primary)');
    expect(Tint.none.css, 'transparent');
    expect(const Tint.color(Color(0xFF000000)).css, '#000000');
  });

  test('a style is declarations, and its states are selectors', () {
    const Style style = Style(
      fill: Tint.surface,
      ink: Tint.text,
      border: Tint.border,
      borderWidth: 2,
      radius: 8,
      padX: Gap.lg,
      padY: Gap.sm,
      shadow: 6,
      opacity: 0.9,
      uppercase: true,
      minHeight: 44,
      hovered: Style(fill: Tint.primary, ink: Tint.onPrimary),
      focused: Style(border: Tint.primary),
      pressed: Style(opacity: 0.7),
      disabled: Style(opacity: 0.4),
      invalid: Style(border: Tint.danger),
      selected: Style(fill: Tint.primary),
    );
    // Several shadows are a stylesheet's own list, and one inside is `inset`.
    expect(
      const Style(
        shadows: <Shade>[
          Shade(2, y: 1),
          Shade(24, y: 12, spread: 2, tint: Tint.primary),
          Shade(4, x: 1.5, inner: true),
        ],
      ).rules('.s'),
      startsWith(
        '.s{box-shadow:0px 1px 2px 0px rgb(0 0 0/.16),0px 12px 24px 2px var(--primary),inset 1.5px 0px 4px 0px rgb(0 0 0/.16);}',
      ),
    );
    expect(const Style(shadow: 6, shadows: <Shade>[]).rules('.n'), startsWith('.n{box-shadow:none;}'));
    final String css = style.rules('.x');
    expect(
      css,
      startsWith(
        '.x{background:var(--surface);color:var(--text);--muted:var(--text);border:2px solid var(--border);border-radius:8px;'
        'padding-inline:calc(var(--unit)*6);padding-block:calc(var(--unit)*2);box-shadow:0 3px 12px rgb(0 0 0/.16);'
        'opacity:0.9;text-transform:uppercase;min-height:44px;}',
      ),
    );
    expect(css, contains('.x:hover{background:var(--primary);color:var(--on-primary);--muted:var(--on-primary);}'));
    expect(css, contains('.x:focus-visible{border:1px solid var(--primary);}'));
    expect(css, contains('.x:active{opacity:0.7;}'));
    expect(css, contains('.x[disabled],.x[aria-disabled]{opacity:0.4;}'));
    expect(css, contains('.x[aria-invalid]{border:1px solid var(--danger);}'));
    expect(css, contains('.x[aria-current],.x[aria-checked=true],.x:checked{background:var(--primary);}'));
  });

  test('an underline is a line under and nothing round; a gradient runs across', () {
    expect(
      const Style(underline: true, radius: 8).rules('.u'),
      '.u{border-style:solid;border-width:0 0 1px 0;border-color:var(--border);border-radius:0;}',
    );
    expect(
      const Style(gradient: <Tint>[Tint.primary, Tint.surface]).rules('.g'),
      '.g{background:linear-gradient(to bottom right,var(--primary),var(--surface));}',
    );
    expect(
      const Style(
        gradient: <Tint>[Tint.primary, Tint.surface],
        gradientRound: true,
        gradientStops: <double>[0.2, 1],
      ).rules('.r'),
      '.r{background:radial-gradient(circle closest-side,var(--primary) 20%,var(--surface) 100%);}',
    );
    expect(const Style().rules('.e'), isEmpty);
  });

  test('the theme\'s styles reach each kind of component, with every selector carrying the state', () {
    final String css = themeCss(
      Tokens.light.copyWith(
        styles: const Styles(
          button: Style(radius: 999),
          secondaryButton: Style(
            fill: Tint.none,
            hovered: Style(fill: Tint.surface),
          ),
          input: Style(radius: 8, focused: Style(border: Tint.primary)),
          tile: Style(hovered: Style(fill: Tint.surface)),
        ),
      ),
      Tokens.dark,
    );
    expect(css, contains('.fl-button{border-radius:999px;}'));
    expect(css, contains('.fl-button.fl-secondary{background:transparent;}'));
    expect(css, contains('.fl-press:hover .fl-button.fl-secondary{background:var(--surface);}'));
    expect(
      css,
      contains('.fl-field input:focus-visible,.fl-field textarea:focus-visible{border:1px solid var(--primary);}'),
    );
    expect(css, contains('.fl-tile-look:hover{background:var(--surface);}'));
    // The dark theme has no styles of its own here: nothing is said twice.
    expect('fl-tile-look:hover'.allMatches(css).length, 1);
  });

  test('the theme is applied in the app\'s order: variables, the components\' own looks, then the theme\'s', () {
    final String css = themeCss(
      Tokens.light.copyWith(styles: const Styles(button: Style(radius: 999))),
      Tokens.dark,
      base: '.fl-button{border-radius:var(--radius)}',
    );
    expect(css.indexOf(':root{'), lessThan(css.indexOf('.fl-button{border-radius:var(--radius)}')));
    // The theme's rule is written after the component's own, so it wins.
    expect(
      css.indexOf('.fl-button{border-radius:var(--radius)}'),
      lessThan(css.indexOf('.fl-button{border-radius:999px;}')),
    );
  });

  test('a look drawn wider than its content is not, once it has side padding of its own', () {
    expect(
      const Style(bleed: Gap.sm, fill: Tint.surface).rules('.fl-tile', tile: true),
      '.fl-tile{background:var(--surface);margin-inline:calc(var(--unit)*-2);padding-inline:calc(var(--unit)*2);}',
    );
    expect(const Style(fill: Tint.surface).rules('.fl-tile', tile: true), '.fl-tile{background:var(--surface);}');
    expect(
      const Style(fill: Tint.surface, padX: Gap.md).rules('.fl-tile', tile: true),
      '.fl-tile{background:var(--surface);padding-inline:calc(var(--unit)*4);margin-inline:0;}',
    );
  });

  test('a look for one use is a class of its own, and the same look is one class', () async {
    final Screen0 looks = screen(
      '/looks',
      () => const Page(title: 'L', <View>[
        Styled(
          slots: <StyleSlot>[StyleSlot.button, StyleSlot.primaryButton],
          style: Style(radius: 4),
          child: Text('A'),
        ),
        Styled(
          slots: <StyleSlot>[StyleSlot.button, StyleSlot.primaryButton],
          style: Style(radius: 4),
          child: Text('B'),
        ),
        Styled(
          base: Style(bleed: Gap.sm),
          slots: <StyleSlot>[StyleSlot.tile],
          press: Press(selected: true),
          style: Style(
            fill: Tint.surface,
            hovered: Style(fill: Tint.primary),
          ),
          child: Text('C'),
        ),
        Styled(slots: <StyleSlot>[StyleSlot.button, StyleSlot.primaryButton], child: Text('D')),
      ]),
    );
    final String html = (await settledBody(looks.path))!.html;
    expect(
      html,
      contains(
        '<style>:where(.b1){margin-inline:calc(var(--unit)*-2);padding-inline:calc(var(--unit)*2);}'
        '.s1.s1{border-radius:4px;}.s2.s2{background:var(--surface);}.s2.s2:hover{background:var(--primary);}</style>',
      ),
    );
    expect(html, contains('<div class="fl-styled fl-button fl-primary s1"><p class="fl-text fl-body">A</p></div>'));
    expect(html, contains('<div class="fl-styled fl-button fl-primary s1"><p class="fl-text fl-body">B</p></div>'));
    expect(
      html,
      contains('<div class="fl-styled fl-tile-look b1 s2" aria-current="true"><p class="fl-text fl-body">C</p></div>'),
    );
    expect(html, contains('<div class="fl-styled fl-button fl-primary"><p class="fl-text fl-body">D</p></div>'));
  });
}
