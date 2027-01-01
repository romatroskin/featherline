// What the shop's server would answer. The app's tests and the site's
// build use it; the program compiled for the browser does not import it.
import 'package:featherline/core.dart';

/// The kites, which a test may change to stand for a day's edits.
final List<Map<String, Object?>> shopKites = <Map<String, Object?>>[
  <String, Object?>{
    'id': 'heron',
    'name': 'Heron',
    'line': 'A light-wind delta, 2.1 m',
    'light': true,
    'price': 180,
    'notes': '''
Flies from **6 km/h**. The spars are carbon; the sail is ripstop.

- Wingspan: 2.1 m
- Line: 25 kg, 60 m
- [x] Folds to 90 cm

> Keep the bridle dry. It stretches when wet.

| Wind | Tail |
|---|---|
| Under 10 km/h | None |
| Over 20 km/h | 3 m |

<details><summary>Assembly</summary>

Slide the spreader in last, and never force it.

</details>
''',
  },
  <String, Object?>{
    'id': 'kestrel',
    'name': 'Kestrel',
    'line': 'A stunt kite with two lines',
    'light': false,
    'price': 240,
    'notes': '''
For winds of 12 to 35 km/h. Two lines of 30 m, with straps.

Start with the kite *on its back*, lines taut, and step backwards.
''',
  },
  <String, Object?>{
    'id': 'wren',
    'name': 'Wren',
    'line': 'A pocket sled for children',
    'light': false,
    'price': 45,
    'notes': 'No spars and nothing to break. It packs into its own tail.\n',
  },
];

const List<(String, String)> _reviews = <(String, String)>[
  ('Ada', 'The Heron flies when nothing else will.'),
  ('Grace', 'Kestrel pulls hard over 25 km/h. Wear gloves.'),
  ('Linus', 'My daughter flew the Wren on her own at four.'),
  ('Margaret', 'Bridle stretched after rain, as the notes say.'),
  ('Alan', 'Folds smaller than my umbrella.'),
  ('Katherine', 'Two seasons on the same sail.'),
  ('Edsger', 'Shorter lines made the Kestrel easier to learn.'),
];

/// How many times the server was asked.
int asked = 0;

final Stub server = stub({
  'GET /kites': (StubCall call) {
    asked++;
    // The list does not carry the notes; a kite's own page fetches them.
    return <Map<String, Object?>>[
      for (final Map<String, Object?> one in shopKites) <String, Object?>{...one, 'notes': ''},
    ];
  },
  'GET /reviews': (StubCall call) {
    asked++;
    final int after = int.parse(call.query('after') ?? '0');
    return <String, Object?>{
      'items': <Map<String, Object?>>[
        for (int i = after; i < after + 3 && i < _reviews.length; i++)
          <String, Object?>{'who': _reviews[i].$1, 'said': _reviews[i].$2},
      ],
      'next': after + 3 < _reviews.length ? after + 3 : null,
    };
  },
  'POST /orders': (StubCall call) {
    asked++;
    return <String, Object?>{'number': 1000 + asked};
  },
  // Signing in: any name and address are taken, and a token comes back.
  'POST /session': (StubCall call) {
    asked++;
    return <String, Object?>{'token': 'kites-demo'};
  },
  // The checkout: the order's number comes back. A real server keeps
  // its own count. This one forgets with the app (and with a page, when
  // it is loaded again), so it is told the newest number the customer
  // has, and numbers after it: two orders never share a number.
  'POST /checkout': (StubCall call) {
    asked++;
    final Object? body = call.body;
    final Object? after = body is Map<String, Object?> ? body['after'] : null;
    final int next = 2000 + asked;
    return <String, Object?>{'number': after is int && after >= next ? after + 1 : next};
  },
  'POST /questions': (StubCall call) {
    asked++;
    return <String, Object?>{'ok': true};
  },
  'GET /kites/:id': (StubCall call) {
    asked++;
    return shopKites.firstWhere((Map<String, Object?> one) => one['id'] == call.path['id']);
  },
});
