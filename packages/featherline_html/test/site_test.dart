// Whole pages: what is fetched is waited for, a site is every page that
// can be reached, and a page carries what it was written with.
import 'dart:convert';

import 'package:featherline/core.dart' as core;
import 'package:featherline_html/src/twins.dart';
import 'package:flutter_test/flutter_test.dart';

class Bird {
  const Bird(this.id, this.name);
  final String id;
  final String name;
}

final core.Shape<Bird> birdShape = core.shape<Bird>(Bird.new, {'id': (Bird b) => b.id, 'name': (Bird b) => b.name});

void main() {
  final core.Api api = core.api('https://birds.example');
  int asked = 0;
  final core.Stub server = core.stub({
    'GET /birds': (core.StubCall call) {
      asked++;
      return <Map<String, Object?>>[
        <String, Object?>{'id': 'a', 'name': 'Avocet'},
        <String, Object?>{'id': 'b', 'name': 'Bittern <i>'},
      ];
    },
    'GET /birds/:id': (core.StubCall call) {
      asked++;
      return <String, Object?>{'id': call.path['id'], 'name': 'Bird ${call.path['id']}'};
    },
    'GET /log': (core.StubCall call) {
      asked++;
      final int after = int.parse(call.query('after') ?? '0');
      return <String, Object?>{
        'items': <String>[for (int i = after; i < after + 2 && i < 5; i++) 'Entry $i'],
        'next': after + 2 < 5 ? after + 2 : null,
      };
    },
  });
  final core.Resource<List<Bird>> birds = core.resource(() => api.get('/birds', shape: birdShape.list));
  final core.Resources<String, Bird> bird = core.resources((String id) => api.get('/birds/$id', shape: birdShape));
  final core.Paged<String, int> log = core.paged((int? after) async {
    final Map<String, Object?> answer = await api.get<Map<String, Object?>>('/log', query: {'after': after ?? 0});
    return core.Chunk<String>((answer['items']! as List<Object?>).cast<String>(), next: answer['next'] as int?);
  });

  late final Screen1<String> birdScreen;
  final Screen0 home = screen(
    '/site',
    () => Page(title: 'Birds', <View>[
      birds.view(
        (List<Bird> all) => Column(<View>[
          for (final Bird b in all)
            Pressable(label: b.name, onTap: birdScreen.go(b.id), builder: (_, _) => Text(b.name)),
        ]),
      ),
    ]),
  );
  birdScreen = screenOf<String>(
    '/site/birds/:id',
    (String id) => Page(title: bird(id).data?.name ?? 'Bird', <View>[bird(id).view((Bird b) => Text(b.name))]),
  );
  final Screen0 logScreen = screen('/site/log', () => Page(title: 'Log', <View>[log.list((String e) => Text(e))]));

  setUp(() {
    asked = 0;
    core.resetAll(<Object>[birds, bird, log]);
    api.use(recorded(server.answer));
  });

  test('a page is written with what it fetches, once', () async {
    final Body body = (await settledBody(home.path))!;
    expect(body.html, contains('Avocet'));
    expect(body.html, contains('Bittern &lt;i&gt;'));
    expect(body.html, isNot(contains('fl-loading')));
    expect(body.waiting, isEmpty);
    expect(asked, 1);
    // Written again, it asks nothing.
    await settledBody(home.path);
    expect(asked, 1);
  });

  test('a title that is fetched is the document\'s title', () async {
    final (String, List<String>) page = (await writeDocument('/site/birds/a', name: 'Field guide', from: '/site'))!;
    expect(page.$1, contains('<title>Bird a · Field guide</title>'));
    expect(page.$1, contains('<a class="fl-back" href="/site" aria-label="Back">'));
    expect(page.$1, startsWith('<!doctype html>'));
  });

  test('a site is every page a tap leads to, each with its way back', () async {
    final Site site = await renderSite(home, name: 'Field guide');
    expect(site.keys, <String>['/site', '/site/birds/a', '/site/birds/b']);
    expect(site['/site'], isNot(contains('class="fl-back"')));
    expect(site['/site/birds/b'], contains('<a class="fl-back" href="/site"'));
    expect(asked, 3, reason: 'one request for each thing shown');
    // No script was asked for: the pages have none, and carry nothing.
    expect(site.values.any((String page) => page.contains('<script')), isFalse);
  });

  test('a live page carries the answers it was written with, and only those', () async {
    final Site site = await renderSite(home, script: '/app.js');
    final String page = site['/site/birds/a']!;
    expect(page, contains('<script defer src="/app.js"></script>'));
    final String carried = RegExp(r'<script type="application/json" id="fl-answers">(.*?)</script>')
        .firstMatch(page)![1]!;
    final Map<String, Object?> answers = jsonDecode(carried) as Map<String, Object?>;
    expect(answers.keys, <String>['GET https://birds.example/birds/a']);
    // What is carried cannot end the script it is carried in.
    expect(site['/site'], contains(r'Bittern \u003ci>'));
  });

  test('carried answers are given once, and then the network is asked', () async {
    final Site site = await renderSite(home, script: '/app.js');
    final String carried = RegExp(r'id="fl-answers">(.*?)</script>').firstMatch(site['/site']!)![1]!;
    int overTheNetwork = 0;
    final core.Transport browser = answered(
      jsonDecode(carried) as Map<String, Object?>,
      otherwise: (core.Request request) async {
        overTheNetwork++;
        return const core.Reply(200, <Object?>[]);
      },
    );
    final core.Request request = core.Request('GET', Uri.parse('https://birds.example/birds'));
    final core.Reply first = await browser(request);
    expect(first.status, 200);
    expect((first.body! as List<Object?>).length, 2);
    expect(overTheNetwork, 0);
    // The second time it is not in the page: the network is asked.
    expect(((await browser(request)).body! as List<Object?>), isEmpty);
    expect(overTheNetwork, 1);
  });

  test('a paged list is written with its first page and offers the next', () async {
    final Body body = (await settledBody(logScreen.path, live: true))!;
    expect(body.html, contains('Entry 0'));
    expect(body.html, contains('Entry 1'));
    expect(body.html, isNot(contains('Entry 2')));
    expect(body.html, contains('data-clamp>Show more</p></div></a>'));
    await log.loadMore();
    await log.loadMore();
    final String all = (await settledBody(logScreen.path, live: true))!.html;
    expect(all, contains('Entry 4'));
    expect(all, isNot(contains('Show more')));
  });

  test('wasm is started as a module beside its loader', () async {
    final Site site = await renderSite(home, script: '/app.wasm', base: '/shop');
    expect(site['/site'], contains('import{compileStreaming}from"/shop/app.mjs";'));
    expect(site['/site'], contains('fetch("/shop/app.wasm")'));
    expect(site['/site'], contains('href="/shop/site/birds/a"'));
  });
}
