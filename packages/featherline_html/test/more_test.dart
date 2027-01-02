// What the second batch of twins writes.
import 'package:featherline/core.dart' as core;
import 'package:featherline_html/src/twins.dart';
import 'package:flutter_test/flutter_test.dart';

int _made = 0;

Future<Body> body(List<View> children, {bool live = false}) async {
  final Screen0 only = screen('/more/${_made++}', () => Page(title: 'T', children));
  return (await settledBody(only.path, live: live))!;
}

Future<String> written(List<View> children, {bool live = false}) async => (await body(children, live: live)).html;

void main() {
  test('a number follows a drag, rests on a stop, and goes where the app sends it', () async {
    final core.Cell<double> tray = core.Cell<double>(0);
    Future<Body> now(String path) async => (await settledBody(path, live: true))!;
    final Screen0 only = screen(
      '/more/pull${_made++}',
      () => Page(title: 'T', <View>[
        Pull(
          axis: Axis.horizontal,
          stops: const <double>[0, 120],
          at: tray,
          builder: (double pulled) => Text('at ${pulled.round()}'),
        ),
        Pull(
          axis: Axis.vertical,
          stops: const <double>[0, 50],
          enabled: false,
          builder: (double pulled) => const Text('still'),
        ),
      ]),
    );
    Body page = await now(only.path);
    expect(
      page.html,
      contains('<div class="fl-pull fl-pull-x" data-pull="0"><p class="fl-text fl-body">at 0</p></div>'),
    );
    // One that is not enabled takes no drag.
    expect(page.html, contains('<div class="fl-pull fl-pull-y"><p class="fl-text fl-body">still</p></div>'));
    // Dragged: it follows, and does not pass the last stop.
    page.sets[0]('start:0');
    page.sets[0]('by:40');
    page = await now(only.path);
    expect(page.html, contains('at 40'));
    page.sets[0]('by:400');
    expect((await now(only.path)).html, contains('at 120'));
    // Let go slowly near the start: back to the nearest stop, which the app is told.
    page.sets[0]('by:30');
    page.sets[0]('end:0');
    page = await now(only.path);
    expect((page.html.contains('at 0'), tray()), (true, 0));
    // A flick carries on to the next stop that way.
    page.sets[0]('start:0');
    page.sets[0]('by:20');
    page.sets[0]('end:900');
    page = await now(only.path);
    expect((page.html.contains('at 120'), tray()), (true, 120));
    // Sent back by the app.
    tray.set(0);
    expect((await now(only.path)).html, contains('at 0'));
  });

  test('a list put in order by hand has a grip on each row, and the app is told of a move', () async {
    final core.Cell<List<String>> things = core.Cell<List<String>>(const <String>['Kite', 'Line', 'Tape']);
    final List<(int, int)> moves = <(int, int)>[];
    final Screen0 only = screen(
      '/more/move${_made++}',
      () => Page(title: 'T', <View>[
        ListOf<String>(
          things(),
          Text.new,
          onMove: (int from, int to) {
            moves.add((from, to));
            final List<String> all = <String>[...things()];
            all.insert(to, all.removeAt(from));
            things.set(all);
          },
        ),
      ]),
    );
    Body page = (await settledBody(only.path, live: true))!;
    expect(RegExp('class="fl-move-row"').allMatches(page.html), hasLength(3));
    expect(
      page.html,
      contains(
        '<div class="fl-move-row" data-key="m${'Kite'.hashCode}"><div class="fl-move-what"><p class="fl-text fl-body">Kite</p></div>'
        '<button type="button" class="fl-grip" data-move="0" aria-label="Move: drag, or use the up and down arrow keys"',
      ),
    );
    // The first row to the end: where it was, and where it is in the new order.
    page.sets[0]('0:2');
    expect(moves, <(int, int)>[(0, 2)]);
    expect(things(), <String>['Line', 'Tape', 'Kite']);
    page = (await settledBody(only.path, live: true))!;
    expect(page.html.indexOf('>Line<'), lessThan(page.html.indexOf('>Kite<')));
    // A row keeps its key wherever it goes, so it is the same row in the page.
    expect(page.html, contains('data-key="m${'Kite'.hashCode}"'));
    // What makes no sense is not passed on.
    for (final String bad in <String>['1:1', '0:9', '-1:0', 'x', '1:']) {
      page.sets[0](bad);
    }
    expect(moves, hasLength(1));
    // A list that cannot be reordered has no grips.
    expect(
      await written(const <View>[
        ListOf<String>(<String>['a'], Text.new),
      ]),
      isNot(contains('fl-grip')),
    );
  });

  test('a carousel says which of its things is in sight, and follows the app', () async {
    final core.Cell<int> shown = core.Cell<int>(1);
    final Screen0 only = screen(
      '/more/pager${_made++}',
      () => Page(title: 'T', <View>[
        Pager<String>(const <String>['a', 'b', 'c'], Text.new, label: 'Letters', height: 40, page: shown),
        Pager<String>(const <String>['x'], Text.new, label: 'One', height: 40),
        Pager<String>(const <String>['p', 'q'], Text.new, label: 'No dots', height: 40, dots: false),
      ]),
    );
    Body page = (await settledBody(only.path, live: true))!;
    // The one the app names is marked for the page to go to, and on the dots.
    expect(page.html, contains('aria-label="Letters" tabindex="0" data-page="0" data-at="1"'));
    expect(
      page.html,
      contains('<span class="fl-dot"></span><span class="fl-dot fl-on"></span><span class="fl-dot"></span>'),
    );
    // One thing has no dots, and neither has a carousel told to have none.
    expect(RegExp('class="fl-dots"').allMatches(page.html), hasLength(1));
    // Scrolled by the reader: the app is told.
    page.sets[0]('2');
    expect(shown(), 2);
    page = (await settledBody(only.path, live: true))!;
    expect(page.html, contains('data-page="0" data-at="2"'));
    // What is no place in it is not passed on.
    page.sets[0]('7');
    page.sets[0]('x');
    expect(shown(), 2);
  });

  test('the built-in words are in six languages, the same ones as the app', () async {
    expect(FeatherlineStrings.builtIn.keys, <String>['en', 'es', 'fr', 'de', 'pt', 'it']);
    final Screen0 only = screen(
      '/more/langs${_made++}',
      () => Page(title: 'T', <View>[Text(strings.tryAgain), const ListOf<String>(<String>[], Text.new)]),
    );
    for (final (String tag, String again, String empty, String back) in <(String, String, String, String)>[
      ('fr', 'Réessayer', 'Rien ici.', 'Retour'),
      ('de', 'Erneut versuchen', 'Nichts hier.', 'Zurück'),
      ('pt-BR', 'Tentar novamente', 'Nada aqui.', 'Voltar'),
      ('it', 'Riprova', 'Niente qui.', 'Indietro'),
    ]) {
      final String html = (await renderSite(only, info: SiteInfo(language: tag)))[only.path]!;
      expect(html, contains('<html lang="$tag" data-back="$back">'));
      expect(html, contains(again));
      expect(html, contains(empty));
    }
    core.setSystemLocale('en');
  });

  test('a page in Spanish says its own words in Spanish', () async {
    final Screen0 only = screen(
      '/more/es${_made++}',
      () => Page(title: 'T', <View>[Text(strings.tryAgain), const ListOf<String>(<String>[], Text.new)]),
    );
    final String es = (await renderSite(only, info: const SiteInfo(language: 'es')))[only.path]!;
    expect(es, contains('<html lang="es" data-back="Atrás">'));
    expect(es, contains('Reintentar'));
    expect(es, contains('No hay nada.'));
    final String ar = (await renderSite(only, info: const SiteInfo(language: 'ar')))[only.path]!;
    // A language that runs from the right says so; its built-in words are English for now.
    expect(ar, contains('<html lang="ar" dir="rtl" data-back="Back">'));
    expect(ar, contains('Try again'));
    final String en = (await renderSite(only))[only.path]!;
    expect(en, contains('Try again'));
    expect(en, contains('Nothing here.'));
  });

  test('a row lays its children side by side, and a grid in as many columns as fit', () async {
    final String html = await written(const <View>[
      Row(<View>[Text('a'), Spacer(), Expanded(child: Text('b')), SizedBox(width: 8, height: 4)]),
      Row(<View>[Text('c')], gap: Gap.lg, align: CrossAxisAlignment.start, wrap: true),
      Grid(<View>[Text('1'), Text('2')], minItemWidth: 120, gap: Gap.sm),
    ]);
    expect(html, contains('<div class="fl-row" style="--gap:2;align-items:center">'));
    expect(html, contains('<div style="flex:1 1 0"></div>'));
    expect(html, contains('<div class="fl-expanded" style="flex:1 1 0"><p'));
    expect(html, contains('<div style="flex:none;width:8px;height:4px"></div>'));
    expect(html, contains('<div class="fl-row" style="--gap:6;align-items:flex-start;flex-wrap:wrap">'));
    expect(
      html,
      contains(
        '<div class="fl-grid" style="--gap:2;grid-template-columns:repeat(auto-fill,minmax(min(100%,120px),1fr))">',
      ),
    );
  });

  test('a grid that fills leaves no column empty', () async {
    final String html = await written(const <View>[
      Grid(minItemWidth: 300, fill: true, <View>[Text('a'), Text('b')]),
    ]);
    expect(html, contains('grid-template-columns:repeat(auto-fit,minmax(min(100%,300px),1fr))'));
  });

  test('a box says its fill, its edge, its padding, and takes a look', () async {
    final String html = await written(const <View>[
      Box(<View>[Text('a')]),
      Box(<View>[Text('b')], fill: BoxFill.primary, outlined: true, padding: Gap.lg, gap: Gap.none, center: true),
      Box(<View>[Text('c')], fill: BoxFill.none, style: Style(radius: 0, shadow: 4)),
    ]);
    expect(html, contains('<div class="fl-box fl-box-surface" style="--pad:4;--gap:2">'));
    expect(html, contains('<div class="fl-box fl-box-primary fl-outlined fl-center" style="--pad:6;--gap:0">'));
    expect(html, contains('<div class="fl-box fl-box-none s1" style="--pad:4;--gap:2">'));
    expect(html, contains('.s1.s1{border-radius:0px;box-shadow:0 2px 8px rgb(0 0 0/.16);}'));
  });

  test('a picture says what it shows, and one that is only decoration says so', () async {
    final String html = await written(const <View>[
      Image('https://x.test/kite "one".png', label: 'A red kite', width: 120, height: 80),
      Image('assets/dot.png', label: null, fit: BoxFit.contain, rounded: false),
      Image('a.png', label: 'A', radius: 4),
    ]);
    expect(
      html,
      contains(
        '<img class="fl-image" src="https://x.test/kite &quot;one&quot;.png" alt="A red kite" loading="lazy" '
        'style="object-fit:cover;border-radius:var(--radius);width:120px;height:80px">',
      ),
    );
    expect(html, contains('alt="" loading="lazy" role="presentation" style="object-fit:contain;border-radius:0">'));
    expect(html, contains('border-radius:4px">'));
  });

  test('a style alone draws a child, says who hugs, and shifts by a share of its own size', () async {
    final String html = await written(const <View>[
      Styled(
        style: Style(fill: Tint.primary, radius: 999, pad: Edges.symmetric(x: 7, y: 2), hug: true),
        child: Text('New'),
      ),
      Styled(style: Style(width: 10, height: 10, shiftX: 0.5, shiftY: -0.5, moveY: 2)),
    ]);
    expect(
      html,
      contains('<div class="fl-styled s1"><p class="fl-text fl-body">New</p></div><div class="fl-styled s2"></div>'),
    );
    expect(
      html,
      contains('.s1.s1{background:var(--primary);border-radius:999px;width:fit-content;padding:2px 7px 2px 7px;}'),
    );
    expect(html, contains('translate:calc(50%*var(--dir,1)) calc(-50% + 2px);'));
    expect(
      const Style(
        fill: Tint.primary,
        hovered: Style(scale: 2),
      ).merge(const Style(radius: 4, hovered: Style(opacity: 0.5))).rules('.x'),
      contains('.x:hover{scale:2.0;opacity:0.5;}'),
    );
  });

  test('a meaning says what a part is, or that it is not to be said', () async {
    final String html = await written(const <View>[
      Meaning(label: '3 unread', child: Text('3')),
      Meaning(label: 'Ada', image: true, child: Text('A')),
      Meaning(hidden: true, child: Text('deco')),
      Meaning(live: true, child: Text('Saved')),
      Meaning(child: Text('plain')),
    ]);
    expect(html, contains('<div class="fl-meaning" role="img" aria-label="3 unread"><p'));
    expect(html, contains('<div class="fl-meaning" role="img" aria-label="Ada"><p'));
    expect(html, contains('<div class="fl-meaning" aria-hidden="true"><p'));
    expect(html, contains('<div class="fl-meaning" aria-live="polite"><p'));
    expect(html, contains('</div><p class="fl-text fl-body">plain</p>'));
  });

  test('a scroll that centres is a column in the middle of its room', () async {
    final String html = await written(const <View>[
      Scroll(center: true, <View>[Text('Nothing yet')]),
    ]);
    expect(
      html,
      contains(
        '<div class="fl-column fl-scroll-center" style="--gap:4"><p class="fl-text fl-body">Nothing yet</p></div>',
      ),
    );
  });

  test('the pieces Featherline\'s own components are made of', () async {
    final String html = await written(const <View>[
      Meaning(label: 'Roasting', value: '40%', child: Text('bar')),
      Styled(style: Style(), center: true, child: Text('mid')),
      Motion(steps: <Pose>[Pose(shiftX: -1), Pose(shiftX: 3, moveX: 2)], repeat: true, child: Text('travels')),
      Image('a.png', label: null, placeholder: false),
    ]);
    expect(html, contains('<div class="fl-meaning" role="progressbar" aria-valuetext="40%" aria-label="Roasting">'));
    expect(html, contains('<div class="fl-styled fl-center">'));
    expect(html, contains('0%{opacity:1;translate:calc(-100%*var(--dir,1)) 0px;'));
    expect(html, contains('100%{opacity:1;translate:calc(calc(300%*var(--dir,1)) + 2px) 0px;'));
    expect(html, contains('''onerror="this.style.display='none'"'''));
    expect(strings.loading, 'Loading');
  });

  test('an accordion is the reader\'s, or follows a state', () async {
    final core.Cell<bool> open = core.state(false);
    final Body page = await body(<View>[
      const Accordion('Shipping', <View>[Text('Two days.')], subtitle: 'Within Mexico', startOpen: true),
      Accordion('Returns', const <View>[Text('Thirty days.')], open: open),
    ], live: true);
    expect(
      page.html,
      contains(
        '<details class="fl-accordion" open><summary><span class="fl-accordion-title">Shipping</span><span class="fl-tile-subtitle">Within Mexico</span></summary>',
      ),
    );
    expect(
      page.html,
      contains('<details class="fl-accordion" data-open="0"><summary><span class="fl-accordion-title">Returns</span>'),
    );
    // The browser says it was opened; the state follows, and the page with it.
    page.checks.single(true);
    expect(open(), isTrue);
    expect(
      (await settledBody('/more/${_made - 1}', live: true))!.html,
      contains('<details class="fl-accordion" open data-open="0">'),
    );
  });

  test('the theme\'s box style reaches every box', () {
    expect(
      themeCss(
        Tokens.light.copyWith(
          styles: const Styles(box: Style(radius: 20, border: Tint.border)),
        ),
        Tokens.dark,
      ),
      contains('.fl-box{border:1px solid var(--border);border-radius:20px;}'),
    );
  });

  test('every layout an Adaptive is given is written, each for the widths it is for', () async {
    final String html = await written(<View>[
      Adaptive(compact: () => const Text('narrow'), expanded: () => const Text('wide')),
      Adaptive(compact: () => const Text('one'), medium: () => const Text('two'), expanded: () => const Text('three')),
      Adaptive(compact: () => const Text('only')),
    ]);
    expect(
      html,
      contains(
        '<div class="fl-adaptive"><div class="fl-layout fl-until-expanded"><p class="fl-text fl-body">narrow</p></div><div class="fl-layout fl-from-expanded"><p',
      ),
    );
    expect(
      html,
      contains(
        '<div class="fl-layout fl-until-medium"><p class="fl-text fl-body">one</p></div><div class="fl-layout fl-from-medium fl-until-expanded"><p',
      ),
    );
    expect(
      html,
      contains('<div class="fl-adaptive"><div class="fl-layout"><p class="fl-text fl-body">only</p></div></div>'),
    );
  });

  test('layers put the first child under the others, each where it is placed', () async {
    final String html = await written(const <View>[
      Layers(<View>[
        Image('kite.jpg', label: 'A kite', height: 200),
        Layer.fill(child: Box(<View>[], fill: BoxFill.none)),
        Layer(at: Place.bottomLeft, inset: Gap.md, child: Text('Heron')),
        Text('New'),
      ]),
      Layer(at: Place.top, child: Text('Alone')),
    ]);
    expect(html, contains('<div class="fl-layers"><img class="fl-image"'));
    expect(html, contains('<div class="fl-layer fl-fill" style="--inset:0"><div class="fl-box fl-box-none"'));
    expect(
      html,
      contains(
        '<div class="fl-layer" style="--inset:4;align-items:flex-end;justify-content:flex-start"><p class="fl-text fl-body">Heron</p></div>',
      ),
    );
    expect(
      html,
      contains(
        '<div class="fl-layer" style="--inset:0;align-items:center;justify-content:center"><p class="fl-text fl-body">New</p>',
      ),
    );
    expect(html, contains('</div></div><p class="fl-text fl-body">Alone</p>'));
  });

  test('a look says its corners, its cut, its blur and how it is moved', () {
    expect(
      const Style(corners: Corners.top(20), clip: true).rules('.x'),
      '.x{border-radius:20px 20px 0px 0px;overflow:hidden;}',
    );
    expect(
      const Style(blur: 12).rules('.x'),
      '.x{-webkit-backdrop-filter:blur(12px);backdrop-filter:blur(12px);overflow:hidden;}',
    );
    final String moved = const Style(rotate: -3, moveY: 4, pressed: Style(scale: 0.96)).rules('.x');
    expect(moved, startsWith('.x{translate:0px 4px;rotate:-3deg;}.x{transition:translate var(--motion),'));
    // A state says only what it changes; the turn and the move stay.
    expect(moved, endsWith('.x:active{scale:0.96;}'));
    expect(const Style(fill: Tint.surface).rules('.x'), isNot(contains('transition')));
  });

  test('a look says its measures, its gradient, its shadow and its sides', () {
    expect(
      const Style(pad: Edges(left: 12, top: 6, right: 3, bottom: 10), width: 80, aspect: 2).rules('.x'),
      '.x{padding:6px 3px 10px 12px;width:80px;aspect-ratio:2;box-sizing:border-box;}',
    );
    expect(
      const Style(gradient: <Tint>[Tint.primary, Tint.surface]).rules('.x'),
      '.x{background:linear-gradient(to bottom right,var(--primary),var(--surface));}',
    );
    expect(
      const Style(
        gradient: <Tint>[Tint.primary, Tint.surface],
        gradientAngle: 180,
        gradientStops: <double>[0, 0.25],
      ).rules('.x'),
      '.x{background:linear-gradient(180deg,var(--primary) 0%,var(--surface) 25%);}',
    );
    expect(
      const Style(shadow: 8, shadowTint: Tint.primary, shadowX: 3, shadowY: 0).rules('.x'),
      '.x{box-shadow:3px 0px 16px var(--primary);}',
    );
    expect(
      const Style(border: Tint.border, borderEdges: Edges(top: 1, bottom: 3)).rules('.x'),
      '.x{border-style:solid;border-width:1px 0px 3px 0px;border-color:var(--border);}',
    );
    expect(
      const Style(fill: Tint.pair(Color(0xFF7A3EF0), Color(0xFFC9B2FF))).rules('.x'),
      '.x{background:light-dark(#7a3ef0,#c9b2ff);}',
    );
  });

  test('text takes a look of the app\'s own, and the theme gives each kind one', () async {
    final String html = await written(const <View>[
      Text(
        'Fly further',
        look: TextLook(size: 44, weight: FontWeight.w800, spacing: -1, height: 1.05, ink: Tint.primary),
      ),
      Text(
        'eyebrow',
        look: TextLook(uppercase: true, font: 'Space Mono'),
        align: TextAlign.center,
        color: Color(0xFF112233),
      ),
    ]);
    expect(
      html,
      contains(
        '<p class="fl-text fl-body" style="font-size:44px;font-weight:800;line-height:1.05;letter-spacing:-1px;color:var(--primary);">Fly further</p>',
      ),
    );
    expect(
      html,
      contains(
        'style="font-family:&quot;Space Mono&quot;,var(--font,system-ui),sans-serif;text-transform:uppercase;color:#112233;text-align:center;">eyebrow</p>',
      ),
    );
    final String css = themeCss(
      Tokens.light.copyWith(
        texts: const Texts(title: TextLook(size: 34, spacing: -0.5), caption: TextLook(uppercase: true)),
      ),
      Tokens.dark,
    );
    expect(css, contains('.fl-title{font-size:34px;letter-spacing:-0.5px;}.fl-caption{text-transform:uppercase;}'));
  });

  test('on a live page a number let go eases to its stop, and a new drag takes it from where it is', () async {
    final List<void Function(double)> asked = <void Function(double)>[];
    nextFrame = asked.add;
    addTearDown(() => nextFrame = null);
    final Screen0 only = screen(
      '/more/glide${_made++}',
      () => Page(title: 'T', <View>[
        Pull(
          axis: Axis.horizontal,
          stops: const <double>[0, 120],
          builder: (double pulled) => Text('at ${pulled.round()}'),
        ),
      ]),
    );
    Future<Body> now() async => (await settledBody(only.path, live: true))!;
    Body page = await now();
    page.sets[0]('start:0');
    page.sets[0]('by:100');
    page.sets[0]('end:0');
    // Let go at 100: still there, on its way to 120.
    page = await now();
    expect(page.html, contains('at 100'));
    asked.removeAt(0)(0);
    asked.removeAt(0)(100);
    page = await now();
    // Half the time gone, easing out: 100 + 20 * 0.75.
    expect(page.html, contains('at 115'));
    // Caught on the way: the drag goes on from where it is.
    page.sets[0]('start:0');
    page.sets[0]('by:-15');
    page = await now();
    expect(page.html, contains('at 100'));
    // The ease that was under way does nothing more.
    asked.removeAt(0)(200);
    expect((await now()).html, contains('at 100'));
    expect(asked, isEmpty);
  });

  test('a motion that follows the scroll is the browser\'s own scroll-driven animation', () async {
    final Body page = await body(const <View>[
      Motion(
        steps: <Pose>[Pose.rest, Pose(opacity: 0)],
        follow: Follow.scroll(from: 40, over: 200),
        child: Text('Hero'),
      ),
      Motion(from: Pose(opacity: 0, moveY: 24), follow: Follow.entering(), child: Text('Late')),
    ]);
    // How far the page is scrolled: from 40 pixels to 240, at a steady pace.
    expect(
      page.html,
      contains(
        '@supports (animation-timeline:scroll()){.m1{animation:m1 linear both;'
        'animation-timeline:scroll(nearest);animation-range:40px 240px}}'
        // For a browser that cannot: the same keyframes, paused, set by the page's script.
        'html.fl-scrub .m1{animation:m1 1s linear both paused;animation-timeline:auto}',
      ),
    );
    // Its own way into sight, and simply there with reduced motion.
    expect(
      page.html,
      contains(
        '@supports (animation-timeline:scroll()){.m2{animation:m2 linear both;'
        'animation-timeline:view();animation-range:entry 0% entry 100%}}'
        'html.fl-scrub .m2{animation:m2 1s linear both paused;animation-timeline:auto}'
        '@media (prefers-reduced-motion:reduce){.m2{animation:none;opacity:1;translate:0px 0px;rotate:0deg;scale:1}}',
      ),
    );
    expect(page.html, contains('<div class="fl-motion m1" data-follow="40,200">'));
    expect(page.html, contains('<div class="fl-motion m2" data-follow="e">'));
  });

  test('a motion told where it stands is written in that pose', () async {
    final Body page = await body(const <View>[
      Motion(steps: <Pose>[Pose.rest, Pose(opacity: 0, moveX: 160)], at: 0.25, child: Text('Led')),
      Motion(steps: <Pose>[Pose.rest, Pose(opacity: 0), Pose(opacity: 0, scale: 2)], at: 0.75, child: Text('Two')),
    ]);
    expect(page.html, contains('<div class="fl-motion" style="opacity:0.75;translate:40px 0px;rotate:0deg;scale:1">'));
    // Three poses: three quarters of the way is half way along the second stretch.
    expect(page.html, contains('<div class="fl-motion" style="opacity:0;translate:0px 0px;rotate:0deg;scale:1.5">'));
    expect(page.html, isNot(contains('@keyframes')));
  });

  test('a motion is keyframes the browser runs, and the same one is written once', () async {
    final Body page = await body(const <View>[
      Motion(from: Pose(opacity: 0, moveY: 16), child: Text('In')),
      Motion(from: Pose(opacity: 0, moveY: 16), child: Text('Also in')),
      Motion(
        steps: <Pose>[Pose.rest, Pose(scale: 1.08), Pose.rest],
        repeat: true,
        ease: Ease.smooth,
        duration: Duration(seconds: 2),
        delay: Duration(milliseconds: 120),
        child: Text('Pulse'),
      ),
      Motion(steps: <Pose>[Pose(rotate: 8)], child: Text('Only turned')),
    ]);
    expect(
      page.html,
      contains(
        '@keyframes m1{0%{opacity:0;translate:0px 16px;rotate:0deg;scale:1}100%{opacity:1;translate:0px 0px;rotate:0deg;scale:1}}'
        '.m1{animation:m1 calc(var(--motion)*2) ease-out 0ms 1 both}',
      ),
    );
    expect('@keyframes m1{'.allMatches(page.html), hasLength(1));
    expect(page.html, contains('50%{opacity:1;translate:0px 0px;rotate:0deg;scale:1.08}'));
    expect(page.html, contains('.m2{animation:m2 2000ms ease-in-out 120ms infinite both}'));
    expect(
      page.html,
      contains('<div class="fl-motion m1"><p class="fl-text fl-body">In</p></div><div class="fl-motion m1">'),
    );
    expect(page.html, contains('<div class="fl-motion" style="opacity:1;translate:0px 0px;rotate:8deg;scale:1">'));
  });

  test('rich text is one run whose parts each have their look', () async {
    final String html = await written(const <View>[
      Text.rich(<Span>[
        Span('Fly '),
        Span(
          'further',
          look: TextLook(weight: FontWeight.w800, ink: Tint.primary),
        ),
        Span(' <now>'),
      ], kind: TextKind.heading),
    ]);
    expect(
      html,
      contains(
        '<h2 class="fl-text fl-heading">Fly <span style="font-weight:800;color:var(--primary);">further</span> &lt;now&gt;</h2>',
      ),
    );
  });

  test('a component of the app\'s own is what it builds, and what is pressable is a button', () async {
    int pressed = 0;
    final Body page = await body(<View>[
      const _Stat('182 kg', 'Roasted'),
      _Chip('Orange', chosen: true, onTap: () => pressed++),
      const _Chip('Off', onTap: null),
    ], live: true);
    expect(
      page.html,
      contains('<div class="fl-box fl-box-surface" style="--pad:4;--gap:2"><h2 class="fl-text fl-heading">182 kg</h2>'),
    );
    expect(
      page.html,
      contains(
        '<a class="fl-press" role="button" tabindex="0" data-tap="0" aria-label="Orange" aria-current="true"><div class="fl-box fl-box-surface fl-center s1"',
      ),
    );
    expect(page.html, contains('<a class="fl-press" role="button" aria-disabled="true" aria-label="Off">'));
    // The box's states are those of what it is inside.
    expect(page.html, contains('.s1.s1{border:1px solid var(--border);border-radius:999px;}'));
    expect(page.html, contains('.fl-press:hover .s1.s1{background:var(--surface);}'));
    expect(
      page.html,
      contains(
        '.fl-press[aria-current] .s1.s1,.fl-press[aria-checked=true] .s1.s1,.fl-press:checked .s1.s1{background:var(--primary);color:var(--on-primary);--muted:var(--on-primary);}',
      ),
    );
    page.taps.single();
    expect(pressed, 1);
  });
  test('the theme says where layouts change, and panes are written both ways', () async {
    final String css = themeCss(Tokens.light.copyWith(mediumFrom: 500, expandedFrom: 700), Tokens.dark);
    expect(css, contains('@container (min-width:500px){.fl-from-medium{display:flex}.fl-until-medium{display:none}}'));
    expect(css, contains('@container (min-width:700px){.fl-from-expanded{display:flex}'));
    final String html = await written(<View>[
      Panes(start: () => const Text('the list'), end: () => const Text('the order'), show: PanesShow.end),
    ]);
    expect(
      html,
      contains(
        '<div class="fl-panes"><div class="fl-layout fl-until-expanded"><p class="fl-text fl-body">the order</p></div>'
        '<div class="fl-layout fl-from-expanded" style="--gap:4"><div style="flex:400 1 0"><p class="fl-text fl-body">the list</p>',
      ),
    );
  });
}

class _Stat extends Component {
  const _Stat(this.value, this.label);

  final String value;
  final String label;

  @override
  Widget build() => Box(<View>[Text(value, kind: TextKind.heading), Text(label, kind: TextKind.caption)]);
}

class _Chip extends Component {
  const _Chip(this.label, {required this.onTap, this.chosen = false});

  final String label;
  final void Function()? onTap;
  final bool chosen;

  @override
  Widget build() => Pressable(
    label: label,
    selected: chosen,
    onTap: onTap,
    builder: (BuildContext context, Press press) => Box(
      press: press,
      padding: Gap.sm,
      center: true,
      style: const Style(
        radius: 999,
        border: Tint.border,
        hovered: Style(fill: Tint.surface),
        selected: Style(fill: Tint.primary, ink: Tint.onPrimary),
      ),
      <View>[Text(label, kind: TextKind.caption)],
    ),
  );
}
