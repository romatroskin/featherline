// What a site says of itself, and what a page gained for 0.6: scrolling,
// icons, what a component keeps, and questions put to the reader.
import 'dart:async';
import 'dart:convert';

import 'package:featherline/core.dart' as core;
import 'package:featherline_html/src/twins.dart';
import 'package:flutter_test/flutter_test.dart';

int _made = 0;

class _Tally extends Component {
  const _Tally(this.name);

  final String name;

  @override
  Widget build() {
    final core.Cell<int> count = keep('count', () => core.state(0));
    return Pressable(label: name, onTap: () => count.set(count() + 1), builder: (_, _) => Text('$name ${count()}'));
  }
}

void main() {
  test('a scroll is a column, and an icon is a glyph of its font', () async {
    final Screen0 only = screen(
      '/web/${_made++}',
      () => const Page(title: 'T', <View>[
        Scroll(<View>[Text('a'), Text('b')], gap: Gap.sm),
        Icon(
          IconData(0xf871, fontFamily: 'Phosphor', fontPackage: 'icons'),
          label: 'Inbox',
          size: 20,
        ),
        Icon(IconData(0x41), color: Color(0xFF112233)),
      ]),
    );
    final String html = (await settledBody(only.path))!.html;
    expect(html, contains('<div class="fl-column" style="--gap:2"><p class="fl-text fl-body">a</p>'));
    expect(
      html,
      contains(
        '<span class="fl-icon" role="img" aria-label="Inbox" '
        'style="font-size:20px;width:20px;height:20px;font-family:&quot;packages/icons/Phosphor&quot;">&#xf871;</span>',
      ),
    );
    expect(
      html,
      contains(
        '<span class="fl-icon" aria-hidden="true" style="font-size:24px;width:24px;height:24px;color:#112233">&#x41;</span>',
      ),
    );
  });

  test('what a component keeps is its own, and is there the next time the page is written', () async {
    final Screen0 only = screen(
      '/web/${_made++}',
      () => const Page(title: 'T', <View>[_Tally('First'), _Tally('Second')]),
    );
    Body page = (await settledBody(only.path, live: true))!;
    expect(page.html, contains('First 0'));
    page.taps[1]();
    page.taps[1]();
    page.taps[0]();
    page = (await settledBody(only.path, live: true))!;
    expect(page.html, contains('First 1'));
    expect(page.html, contains('Second 2'));
  });

  test('a screen keeps things too, and the theme\'s measures can be asked for', () async {
    final Screen0 only = screen('/web/${_made++}', () {
      final core.Cell<String> note = keep('note', () => core.state('kept'));
      return Page(title: 'T', <View>[Text('${note()} ${tokens.size(Gap.md)}')]);
    });
    expect((await settledBody(only.path))!.html, contains('kept 16.0'));
  });

  test('a site says what it is: a description, its address, a picture, its fonts', () async {
    final Screen0 home = screen(
      '/said',
      () => const Page(title: 'Kites', <View>[
        Text('Kites for light wind, made to order in a small workshop by the sea.'),
      ]),
    );
    final Screen0 about = screen('/said/about', () => const Page(title: 'About', <View>[Text('Who we are.')]));
    final Screen0 start = screen(
      '/said/start',
      () => Page(title: 'Start', <View>[
        Pressable(label: 'Kites', onTap: home.go(), builder: (_, _) => const Text('Kites')),
        Pressable(label: 'About', onTap: about.go(), builder: (_, _) => const Text('About')),
      ]),
    );
    final Site site = await renderSite(
      start,
      name: 'Kite shop',
      info: const SiteInfo(
        url: 'https://kites.example/',
        image: '/share.png',
        descriptions: <String, String>{'/said/about': 'Who makes the kites, & how.'},
        fonts: <SiteFont>[SiteFont('Inter', '/fonts/inter.woff2', weight: '100 900')],
        language: 'en-GB',
      ),
    );
    final String kites = site['/said']!;
    expect(kites, contains('<html lang="en-GB" data-back="Back">'));
    // Nobody wrote a description for this page: its own first words.
    expect(
      kites,
      contains(
        '<meta name="description" content="Kites for light wind, made to order in a small workshop by the sea.">',
      ),
    );
    expect(
      kites,
      contains(
        '<link rel="canonical" href="https://kites.example/said"><meta property="og:url" content="https://kites.example/said">',
      ),
    );
    expect(kites, contains('<meta property="og:title" content="Kites · Kite shop">'));
    expect(
      kites,
      contains(
        '<meta property="og:image" content="https://kites.example/share.png"><meta name="twitter:card" content="summary_large_image">',
      ),
    );
    expect(kites, contains('<link rel="preload" as="font" crossorigin href="/fonts/inter.woff2">'));
    expect(
      kites,
      contains('@font-face{font-family:"Inter";src:url("/fonts/inter.woff2");font-weight:100 900;font-display:swap}'),
    );
    expect(site['/said/about'], contains('<meta name="description" content="Who makes the kites, &amp; how.">'));
    // For those that read a site without opening it.
    expect(site['/sitemap.xml'], contains('<url><loc>https://kites.example/said/about</loc></url>'));
    expect('<url>'.allMatches(site['/sitemap.xml']!), hasLength(3));
    expect(site['/robots.txt'], 'User-agent: *\nAllow: /\nSitemap: https://kites.example/sitemap.xml\n');
  });

  test('with no address of its own a site writes no sitemap, and a long page is described by its start', () async {
    final Screen0 long = screen(
      '/long',
      () => Page(title: 'Long', <View>[Text(List<String>.filled(60, 'word').join(' '))]),
    );
    final Site site = await renderSite(long);
    expect(site.keys, <String>['/long']);
    final String said = RegExp(r'name="description" content="([^"]*)"').firstMatch(site['/long']!)!.group(1)!;
    expect(said.length, lessThanOrEqualTo(156));
    expect(said, endsWith('word…'));
  });

  test('a sheet is nothing until a page is live', () async {
    expect(await sheet<String>(() => const Text('Never shown')), isNull);
  });

  test('a question is the browser\'s to ask; until a page is live the answer is no', () async {
    expect(await confirm('Delete it?'), isFalse);
    final List<String> asked = <String>[];
    useDialogs(
      ask: (String title, String? detail, String action, String? cancel, bool danger) async {
        asked.add('$title|$detail|$action|$cancel|$danger');
        return true;
      },
      toast: (String text, String? action, Duration duration) async {
        asked.add('$text|$action|${duration.inSeconds}');
        return true;
      },
    );
    expect(await confirm('Delete it?', detail: 'For good.', action: 'Delete', danger: true), isTrue);
    await alert('Saved');
    int undone = 0;
    toast('Removed', action: 'Undo', onAction: () => undone++);
    await Future<void>.delayed(Duration.zero);
    expect(asked, <String>['Delete it?|For good.|Delete|Cancel|true', 'Saved|null|OK|null|false', 'Removed|Undo|4']);
    expect(undone, 1);
  });

  test('on a live page a sheet is a dialog in the page, and closing it answers', () async {
    // The test before gave the twins a way to ask, as a live page does.
    final Screen0 only = screen('/web/${_made++}', () => const Page(title: 'T', <View>[Text('Under')]));
    String? answer = 'unset';
    unawaited(
      sheet<String>(
        () => Column(<View>[
          const Text('Pick'),
          Pressable(label: 'One', onTap: () => close('one'), builder: (_, _) => const Text('One')),
        ]),
      ).then((String? value) => answer = value),
    );
    Body page = (await settledBody(only.path, live: true))!;
    expect(
      page.html,
      contains(
        '<p class="fl-text fl-body">Under</p></div><dialog class="fl-sheet"><div class="fl-column" style="--gap:4">',
      ),
    );
    expect(page.html, endsWith('</dialog></main>'));
    // A page that is not live has no sheet in it.
    expect((await settledBody(only.path))!.html, isNot(contains('fl-sheet')));
    page.taps.last();
    await Future<void>.delayed(Duration.zero);
    expect(answer, 'one');
    expect((await settledBody(only.path, live: true))!.html, isNot(contains('fl-sheet')));
    // Closed with nothing, as by Escape: no answer.
    unawaited(sheet<String>(() => const Text('Pick')).then((String? value) => answer = value));
    close<Object?>();
    await Future<void>.delayed(Duration.zero);
    expect(answer, isNull);
  });

  test('a panel beside its anchor is in the page while open, and a hint always', () async {
    int closed = 0;
    final Screen0 only = screen(
      '/web/${_made++}',
      () => Page(title: 'T', <View>[
        Anchored(open: false, panel: () => const Text('Shut'), child: const Text('A')),
        Anchored(
          open: true,
          onClose: () => closed++,
          side: AnchorSide.above,
          align: AnchorAlign.end,
          matchWidth: true,
          takesKeys: true,
          panel: () => const Text('Open'),
          child: const Text('B'),
        ),
        Anchored.onRest(
          panel: () => const Text('Hint'),
          child: const Meaning(tip: 'Hint', child: Text('C')),
        ),
        const Meaning(
          label: 'Things',
          group: true,
          child: Scroll(fit: true, gap: Gap.none, <View>[Text('One')]),
        ),
      ]),
    );
    final Body page = (await settledBody(only.path, live: true))!;
    expect(page.html, isNot(contains('Shut')));
    expect(page.html, contains('<div class="fl-anchored"><p class="fl-text fl-body">A</p></div>'));
    expect(
      page.html,
      contains(
        '<div class="fl-anchored fl-open" data-close="0"><p class="fl-text fl-body">B</p>'
        '<div class="fl-panel fl-side-above fl-align-end fl-match" data-keys style="--gap:1"><p class="fl-text fl-body">Open</p></div></div>',
      ),
    );
    expect(
      page.html,
      contains(
        '<div class="fl-anchored fl-rest"><div class="fl-meaning" role="group" aria-description="Hint"><p class="fl-text fl-body">C</p></div>'
        '<div class="fl-panel fl-side-above fl-align-center" role="tooltip" style="--gap:1"><p class="fl-text fl-body">Hint</p></div></div>',
      ),
    );
    expect(
      page.html,
      contains(
        '<div class="fl-meaning" role="group" aria-label="Things"><div class="fl-column fl-scroll-fit" style="--gap:0">',
      ),
    );
    page.taps[0]();
    expect(closed, 1);
  });

  test('choosing is the browser\'s own controls, each bound to its state', () async {
    final core.Cell<String> size = core.state('m');
    final core.Cell<String?> none = core.state<String?>(null);
    final core.Cell<String> sail = core.state('silk');
    final core.Cell<String> shown = core.state('list');
    final core.Cell<double> line = core.state(30.0);
    final core.Cell<DateTime?> day = core.state<DateTime?>(DateTime(2027, 1, 9));
    final core.Cell<core.Time?> at = core.state<core.Time?>(null);
    final core.Cell<DateTime?> both = core.state<DateTime?>(null);
    final Screen0 only = screen(
      '/web/${_made++}',
      () => Page(title: 'T', <View>[
        Select<String>(size, label: 'Size', options: const <String, String>{'s': 'Small', 'm': 'Medium'}),
        Select<String?>(
          none,
          label: 'Wind',
          hint: 'Pick one',
          options: const <String?, String>{'l': 'Light'},
          enabled: false,
        ),
        Choose<String>(sail, label: 'Sail', options: const <String, String>{'ripstop': 'Ripstop', 'silk': 'Silk'}),
        Segments<String>(shown, label: 'Show as', options: const <String, String>{'list': 'List', 'grid': 'Grid'}),
        Slider(line, label: 'Line', min: 10, max: 60, step: 5, format: (double m) => '${m.round()} m'),
        DateInput(day, label: 'Fly on', first: DateTime(2027), clearable: true),
        TimeInput(at, label: 'At', step: 15),
        DateTimeInput(both, label: 'Back by'),
      ]),
    );
    Body page = (await settledBody(only.path, live: true))!;
    expect(
      page.html,
      contains(
        '<label class="fl-field"><span class="fl-label">Size</span><span class="fl-select"><select data-set="0">'
        '<option value="0">Small</option><option value="1" selected>Medium</option></select></span></label>',
      ),
    );
    expect(
      page.html,
      contains('<select data-set="1" disabled><option value="" selected disabled hidden>Pick one</option>'),
    );
    expect(
      page.html,
      contains(
        '<fieldset class="fl-choose"><legend class="fl-label">Sail</legend>'
        '<label class="fl-choice"><input type="radio" class="fl-radio" name="fl-choose-2" value="0" data-set="2"><span>Ripstop</span></label>'
        '<label class="fl-choice"><input type="radio" class="fl-radio" name="fl-choose-2" value="1" data-set="2" checked><span>Silk</span></label></fieldset>',
      ),
    );
    expect(
      page.html,
      contains(
        '<div class="fl-segments" role="radiogroup" aria-label="Show as"><a class="fl-press fl-segment" role="radio" aria-checked="true"',
      ),
    );
    expect(
      page.html,
      contains(
        '<output>30 m</output></span><input type="range" min="10" max="60" step="5" value="30" aria-valuetext="30 m" data-set="3">',
      ),
    );
    expect(page.html, contains('<input type="date" value="2027-01-09" min="2027-01-01" data-set="4">'));
    expect(page.html, contains('<input type="time" value="" step="900" required data-set="5">'));
    expect(page.html, contains('<input type="datetime-local" value="" step="300" required data-set="6">'));

    // What the browser says was chosen reaches each state.
    page.sets[0]('0');
    page.sets[2]('0');
    page.sets[3]('45');
    page.sets[4]('');
    page.sets[5]('07:45');
    page.sets[5](''); // Not clearable: stays.
    page.sets[6]('2027-02-03T18:30');
    page.sets[0]('9'); // No such option: nothing happens.
    page.taps.last();
    expect((size(), sail(), shown(), line(), day()), ('s', 'ripstop', 'grid', 45.0, null));
    expect((at()!.hour, at()!.minute, both()), (7, 45, DateTime(2027, 2, 3, 18, 30)));
    page = (await settledBody(only.path, live: true))!;
    expect(page.html, contains('<option value="0" selected>Small</option>'));
    expect(page.html, contains('value="07:45"'));
  });

  test('a table is a table: a heading puts it in order, and a row can be a link', () async {
    final Screen0 kite = screen('/web/kite${_made++}', () => const Page(title: 'Kite', <View>[Text('A kite')]));
    final Screen0 only = screen(
      '/web/${_made++}',
      () => Page(title: 'T', <View>[
        DataTable<(String, int)>(
          const <(String, int)>[('Kestrel', 12), ('Heron', 3)],
          label: 'Stock',
          onTap: (_) => kite.go()(),
          columns: <DataColumn<(String, int)>>[
            DataColumn<(String, int)>(
              'Kite',
              ((String, int) row) => Text(row.$1),
              sortBy: ((String, int) row) => row.$1,
            ),
            DataColumn<(String, int)>('Left', ((String, int) row) => Text('${row.$2}'), end: true),
          ],
        ),
        const DataTable<int>(<int>[], label: 'None', columns: <DataColumn<int>>[], empty: 'Nothing in stock'),
      ]),
    );
    Body page = (await settledBody(only.path, live: true))!;
    expect(
      page.html,
      contains(
        '<table class="fl-table" aria-label="Stock"><thead><tr><th scope="col"><a class="fl-press fl-sort" role="button"',
      ),
    );
    expect(page.html, contains('<th scope="col" class="fl-end">Left</th>'));
    expect(page.html.indexOf('Kestrel'), lessThan(page.html.indexOf('Heron')));
    expect(page.html, contains('<td class="fl-table-empty" colspan="0">Nothing in stock</td>'));
    page.taps.first();
    page = (await settledBody(only.path, live: true))!;
    expect(page.html, contains('<th scope="col" aria-sort="ascending">'));
    expect(page.html.indexOf('Heron'), lessThan(page.html.indexOf('Kestrel')));
    page.taps.first();
    page = (await settledBody(only.path, live: true))!;
    expect(page.html, contains('aria-sort="descending"'));
    expect(page.html.indexOf('Kestrel'), lessThan(page.html.indexOf('Heron')));
  });

  test('tabs are pages that link to each other, and the one shown is marked', () async {
    final int n = _made++;
    final Screen0 inbox = screen('/web/inbox$n', () => const Page(title: 'Inbox', <View>[Text('Mail')]));
    final Screen0 search = screen('/web/search$n', () => const Page(title: 'Search', <View>[Text('Find')]));
    final Screen0 home = tabs('/web/tabs$n', <TabItem>[
      tab(inbox, label: () => 'Inbox'),
      tab(search, label: () => 'Search', icon: const IconData(0x41)),
    ]);
    final Body first = (await settledBody(home.path))!;
    expect(first.html, contains('<p class="fl-text fl-body">Mail</p>'));
    expect(
      first.html,
      contains(
        '<nav class="fl-tabs" aria-label="Tabs"><a class="fl-tab" href="/web/inbox$n" aria-current="page"><span>Inbox</span></a>',
      ),
    );
    expect(first.html, endsWith('</nav></main>'));
    // A tab has no way back, however it was reached.
    expect(first.html, isNot(contains('\u0000back\u0000')));
    expect((await settledBody(search.path))!.html, isNot(contains('\u0000back\u0000')));
    expect(first.links, containsAll(<String>['/web/inbox$n', '/web/search$n']));
    final Body second = (await settledBody(search.path))!;
    expect(second.html, contains('<a class="fl-tab" href="/web/search$n" aria-current="page"><span class="fl-icon"'));
    expect(second.html, isNot(contains('href="/web/inbox$n" aria-current')));
    // The whole site is found from the tabs.
    final Site site = await renderSite(home);
    expect(site.keys, containsAll(<String>['/web/tabs$n', '/web/inbox$n', '/web/search$n']));
  });

  test('a screen that needs something is written as its guard\'s screen until it has it', () async {
    final int n = _made++;
    final core.Cell<bool> known = core.Cell<bool>(false);
    int built = 0;
    final Screen0 signIn = screen('/web/guard$n/in', () => const Page(title: 'Sign in', <View>[Text('Who are you?')]));
    final Guard signedIn = guard(known.call, orElse: signIn);
    final Screen0 mine = screen('/web/guard$n/mine', requires: signedIn, examples: <Example>[example('signed in')], () {
      built++;
      return const Page(title: 'Mine', <View>[Text('Only for me')]);
    });
    final Screen1<int> one = screenOf<int>(
      '/web/guard$n/order/:id',
      requires: signedIn,
      (int id) => Page(title: 'Order $id', const <View>[Text('An order')]),
    );
    final Screen0 home = screen(
      '/web/guard$n',
      () => Page(title: 'Home', <View>[
        Pressable(label: 'Mine', onTap: mine.go(), builder: (_, _) => const Text('Mine')),
      ]),
    );
    // Not allowed: the guard's screen, at the guarded address, and the
    // guarded screen is not so much as built.
    Body page = (await settledBody(mine.path, live: true))!;
    expect(
      (page.title, page.html.contains('Who are you?'), page.html.contains('Only for me')),
      ('Sign in', true, false),
    );
    expect(built, 0);
    expect((await settledBody('/web/guard$n/order/7', live: true))!.title, 'Sign in');
    // Allowed: itself.
    known.set(true);
    page = (await settledBody(mine.path, live: true))!;
    expect((page.title, page.html.contains('Only for me')), ('Mine', true));
    expect((await settledBody('/web/guard$n/order/7', live: true))!.title, 'Order 7');
    known.set(false);
    // A site is written signed out: the guarded page is there, as the sign-in,
    // and a screen no link leads to is written when it is named.
    final Site site = await renderSite(home, also: <Object>[signIn]);
    expect(site['/web/guard$n/mine'], contains('Who are you?'));
    expect(site['/web/guard$n/mine'], isNot(contains('Only for me')));
    expect(site.keys, contains('/web/guard$n/in'));
    expect((await renderSite(home)).keys, isNot(contains('/web/guard$n/in')));
    expect(one.path, '/web/guard$n/order/:id');
  });

  test('a live site has, beside each page, the little another page needs to show it', () async {
    final int n = _made++;
    final core.Api api = core.api('https://shop$n.example');
    api.use(recorded((core.Request request) async => core.Reply(200, <String, Object?>{'name': 'Heron & "Wren"'})));
    final core.Resource<Map<String, Object?>> one = core.resource(() => api.get<Map<String, Object?>>('/one'));
    final Screen0 other = screen('/web/light$n/other', () => const Page(title: 'Other <b>', <View>[Text('There')]));
    final Screen0 home = screen(
      '/web/light$n',
      () => Page(title: 'Home', <View>[
        one.view((Map<String, Object?> data) => Text('${data['name']}')),
        Pressable(label: 'Other', onTap: other.go(), builder: (_, _) => const Text('Other')),
      ]),
    );
    final Site site = await renderSite(
      home,
      name: 'Shop',
      script: '/app.js',
      info: const SiteInfo(url: 'https://shop.example', description: 'A "shop" & more'),
    );
    final Map<String, Object?> first = jsonDecode(site['/web/light$n/page.json']!) as Map<String, Object?>;
    expect(first['title'], 'Home · Shop');
    expect(first['description'], 'A "shop" & more');
    expect(first['canonical'], 'https://shop.example/web/light$n');
    // What the page was written with, as the page itself carries it.
    expect((first['answers']! as Map<String, Object?>).keys.single, 'GET https://shop$n.example/one');
    final Map<String, Object?> second = jsonDecode(site['/web/light$n/other/page.json']!) as Map<String, Object?>;
    expect(second['title'], 'Other <b> · Shop');
    expect(second['answers'], isNull);
    // They are not pages: the sitemap does not list them.
    expect(site['/sitemap.xml'], isNot(contains('page.json')));
    // A site that is not live has none.
    expect((await renderSite(home, name: 'Shop')).keys.where((String k) => k.endsWith('.json')), isEmpty);
    siteName = null;
  });

  test('a named site has a header: its name, and the tabs, on every page', () async {
    final int n = _made++;
    final Screen0 about = screen('/web/about$n', () => const Page(title: 'About', <View>[Text('Us')]));
    final Screen0 shop = screen(
      '/web/shop$n',
      () => Page(title: 'Wind', <View>[
        Pressable(label: 'About', onTap: about.go(), builder: (_, _) => const Text('About')),
      ]),
    );
    final Screen0 cart = screen('/web/cart$n', () => const Page(title: 'Cart', <View>[Text('Empty')]));
    final Screen0 home = tabs('/web/named$n', <TabItem>[
      tab(shop, label: () => 'Shop'),
      tab(cart, label: () => 'Cart'),
    ]);
    final Site site = await renderSite(home, name: 'Wind');
    final String front = site['/web/named$n']!;
    expect(front, contains('<meta name="application-name" content="Wind">'));
    // The name leads home. The page headed by it is marked, so that a wide
    // window does not say it twice.
    expect(
      front,
      contains('<nav class="fl-tabs fl-named" aria-label="Tabs"><a class="fl-brand" href="/web/shop$n">Wind</a>'),
    );
    expect(site['/web/cart$n'], contains('<nav class="fl-tabs" aria-label="Tabs"><a class="fl-brand"'));
    // A page that is not a tab has the header for a wide window, with no
    // tab marked, and keeps its way back.
    final String other = site['/web/about$n']!;
    expect(
      other,
      contains('<nav class="fl-tabs-wide" aria-label="Tabs"><a class="fl-brand" href="/web/shop$n">Wind</a>'),
    );
    expect(other, isNot(contains('aria-current="page"')));
    // What a page says of itself is its own words, not the links around it.
    expect(other, contains('<meta name="description" content="Us">'));
    expect(other, contains('class="fl-back"'));
    siteName = null;
  });

  test('a drawer is a sheet at the side', () async {
    final Screen0 only = screen('/web/${_made++}', () => const Page(title: 'T', <View>[Text('Under')]));
    String? answer = 'unset';
    unawaited(drawer<String>(() => const Text('Places')).then((String? value) => answer = value));
    final Body page = (await settledBody(only.path, live: true))!;
    expect(page.html, contains('<dialog class="fl-sheet fl-drawer">'));
    close('inbox');
    await Future<void>.delayed(Duration.zero);
    expect(answer, 'inbox');
  });

  test('a list has its sections, a carousel its slides, and a swiped row its actions under a mark', () async {
    int archived = 0;
    final core.Cell<core.DateRange?> away = core.state<core.DateRange?>(null);
    final Screen0 only = screen(
      '/web/${_made++}',
      () => Page(title: 'T', <View>[
        ListOf<String>(
          const <String>['Ada', 'Alan', 'Barbara'],
          (String name) => Text(name),
          section: (String name) => name[0],
          header: const Text('People'),
        ),
        const ListOf<String>(<String>[], Text.new, empty: 'Nobody yet'),
        Watch(() => const Text('Watched')),
        const Unfold(<View>[Text('Shut')], open: false),
        const Unfold(<View>[Text('Opened')], open: true, gap: Gap.sm),
        Pager<String>(
          const <String>['One', 'Two'],
          (String name) => Text(name),
          label: 'Things',
          height: 80,
          peek: 0.25,
        ),
        Swipe(
          end: <SwipeAction>[
            SwipeAction('Archive', onTap: () => archived++),
            SwipeAction('Delete', tone: Tone.danger, onTap: () {}),
          ],
          child: const Text('Row'),
        ),
        DateRangeInput(away, label: 'Away', clearable: true),
      ]),
    );
    final Body page = (await settledBody(only.path, live: true))!;
    expect(
      page.html,
      contains(
        '<div class="fl-column fl-list" style="--gap:0"><p class="fl-text fl-body">People</p>'
        '<h3 class="fl-text fl-caption fl-section">A</h3><p class="fl-text fl-body">Ada</p><p class="fl-text fl-body">Alan</p>'
        '<h3 class="fl-text fl-caption fl-section">B</h3><p class="fl-text fl-body">Barbara</p></div>',
      ),
    );
    expect(page.html, contains('<p class="fl-text fl-caption fl-list-empty">Nobody yet</p>'));
    expect(page.html, contains('<p class="fl-text fl-body">Watched</p>'));
    expect(page.html, isNot(contains('Shut')));
    expect(page.html, contains('<div class="fl-column" style="--gap:2"><p class="fl-text fl-body">Opened</p></div>'));
    expect(
      page.html,
      contains(
        '<div class="fl-pager-box"><div class="fl-pager" role="group" aria-roledescription="carousel" aria-label="Things" tabindex="0" ',
      ),
    );
    expect(
      page.html,
      contains(
        'data-at="0" style="height:80px;--gap:2;--each:75%">'
        '<div class="fl-slide" role="group" aria-label="1 of 2"><p class="fl-text fl-body">One</p></div>',
      ),
    );
    // Its dots, with the one in sight marked.
    expect(
      page.html,
      contains(
        '<div class="fl-dots" aria-hidden="true"><span class="fl-dot fl-on"></span><span class="fl-dot"></span></div>',
      ),
    );
    expect(page.html, contains('<details class="fl-swipe-more"><summary aria-label="Actions">'));
    expect(page.html, contains('class="fl-press fl-swipe-action fl-danger"'));
    page.taps.first();
    expect(archived, 1);
    // A first day alone is a range of that day; the other end then moves on its own.
    final int from = page.sets.length - 2;
    page.sets[from]('2027-03-04');
    expect((away()!.start, away()!.end), (DateTime(2027, 3, 4), DateTime(2027, 3, 4)));
    page.sets[from + 1]('2027-03-09');
    expect((away()!.start, away()!.end), (DateTime(2027, 3, 4), DateTime(2027, 3, 9)));
    page.sets[from]('');
    expect(away(), isNull);
  });
}
