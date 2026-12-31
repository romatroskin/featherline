// What the shop's server would answer. The app's tests and the site's
// build use it; the program compiled for the browser does not import it.
import 'package:featherline/core.dart';

const List<Map<String, Object?>> _kites = <Map<String, Object?>>[
  <String, Object?>{
    'id': 'heron',
    'name': 'Heron',
    'line': 'A light-wind delta, 2.1 m',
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
    'notes': '''
For winds of 12 to 35 km/h. Two lines of 30 m, with straps.

Start with the kite *on its back*, lines taut, and step backwards.
''',
  },
  <String, Object?>{
    'id': 'wren',
    'name': 'Wren',
    'line': 'A pocket sled for children',
    'notes': 'No spars and nothing to break. It packs into its own tail.\n',
  },
];

/// How many times the server was asked.
int asked = 0;

final Stub server = stub({
  'GET /kites': (StubCall call) {
    asked++;
    // The list does not carry the notes; a kite's own page fetches them.
    return <Map<String, Object?>>[
      for (final Map<String, Object?> one in _kites) <String, Object?>{...one, 'notes': ''},
    ];
  },
  'POST /questions': (StubCall call) {
    asked++;
    return <String, Object?>{'ok': true};
  },
  'GET /kites/:id': (StubCall call) {
    asked++;
    return _kites.firstWhere((Map<String, Object?> one) => one['id'] == call.path['id']);
  },
});
