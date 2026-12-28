import 'package:featherline/featherline.dart';

// Every way to type or choose a value.

// --- Text fields -----------------------------------------------------------

final Cell<String> beanName = state('Kestrel');
final Cell<String> search = state('');
final Field<String> contact = field('', [required(), validEmail()]);
final Cell<String> kilos = state('12');
final Cell<String> phone = state('');
final Cell<String> site = state('');
final Cell<String> passcode = state('');
final Cell<String> cupping = state('');

final Screen0 fieldsScreen = screen(
  '/fields',
  fieldsView,
  examples: [
    example('as it starts'),
    example('filled', [
      search.withValue('washed'),
      phone.withValue('+52 55 1234 5678'),
      site.withValue('https://kestrel.example'),
      cupping.withValue('Orange, honey.\nA long, clean finish.'),
    ]),
    example('typing')
        .then([.enter('Search', 'heron'), .see('Looking for heron')]),
  ],
);

Widget fieldsView() => Page(title: 'Text fields', [
  Input(beanName, label: 'Name'),
  Input(search, label: 'Search', hint: 'A bean, a farm, a process'),
  Text(
    search().isEmpty ? 'Type to search' : 'Looking for ${search()}',
    kind: .caption,
  ),
  Input(
    contact,
    label: 'Email',
    kind: .email,
    hint: 'Shows a problem when wrong',
  ),
  Input(kilos, label: 'Kilos', kind: .number),
  Input(phone, label: 'Phone', kind: .phone),
  Input(site, label: 'Website', kind: .url),
  Input(passcode, label: 'Passcode', kind: .password),
  Input(cupping, label: 'Cupping notes', lines: 4, hint: 'Grows with its text'),
  Input(
    search,
    label: 'Underlined',
    hint: 'One field with its own style',
    style: const Style(fill: .none, underline: true),
  ),
]);

// --- Choosing ----------------------------------------------------------------

enum Grind { whole, filter, espresso }

final Cell<Grind> grind = state(Grind.whole);
final Cell<String> origin = state('co');
final Cell<String?> farm = state<String?>(null);
final Cell<DateTime?> roastDay = state<DateTime?>(null);
final Cell<Time?> opens = state<Time?>(const Time(9, 0));

const Map<String, String> origins = {
  'br': 'Brazil',
  'co': 'Colombia',
  'cr': 'Costa Rica',
  'et': 'Ethiopia',
  'gt': 'Guatemala',
  'hn': 'Honduras',
  'id': 'Indonesia',
  'ke': 'Kenya',
  'mx': 'Mexico',
  'pe': 'Peru',
  'rw': 'Rwanda',
};

final Screen0 choosingScreen = screen(
  '/choosing',
  choosingView,
  examples: [
    example('as it starts'),
    example('chosen', [
      grind.withValue(Grind.espresso),
      origin.withValue('ke'),
      farm.withValue('b'),
      roastDay.withValue(DateTime(2026, 3, 14)),
      opens.withValue(const Time(7, 30)),
    ]),
    example('the list open').then([.tap('Colombia'), .see('Rwanda')]),
  ],
);

Widget choosingView() => Page(title: 'Choosing', [
  Choose(
    grind,
    label: 'Grind',
    options: const {
      Grind.whole: 'Whole bean',
      Grind.filter: 'Ground for filter',
      Grind.espresso: 'Ground for espresso',
    },
  ),
  Select(origin, label: 'Origin, with a field to narrow it', options: origins),
  Select<String?>(
    farm,
    label: 'Farm',
    hint: 'No farm chosen',
    options: const {'a': 'La Palma', 'b': 'El Mirador', 'c': 'Santa Clara'},
  ),
  DateInput(roastDay, label: 'Roast day', hint: 'No day', clearable: true),
  TimeInput(opens, label: 'Shop opens at', step: 15),
  const Text('Switched off', kind: .heading),
  Choose(
    grind,
    label: 'Grind (switched off)',
    enabled: false,
    options: const {Grind.whole: 'Whole bean', Grind.filter: 'Filter'},
  ),
  Select(
    origin,
    label: 'Origin (switched off)',
    options: origins,
    enabled: false,
  ),
  DateInput(roastDay, label: 'Roast day (switched off)', enabled: false),
]);
