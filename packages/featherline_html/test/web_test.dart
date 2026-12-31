// What a site says of itself, and what a page gained for 0.6: scrolling,
// icons, what a component keeps, and questions put to the reader.
import 'dart:async';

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
    expect(kites, contains('<html lang="en-GB">'));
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
}
