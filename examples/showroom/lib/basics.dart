import 'package:featherline/featherline.dart';

// Text, buttons, rows, and the states a list can be in.

// --- Text and buttons -----------------------------------------------------

final Cell<int> pressed = state(0);

final Screen0 textScreen = screen(
  '/text',
  textView,
  examples: [
    example('as it starts'),
    example('pressed').then([.tap('Save the batch'), .see('Pressed 1 time')]),
  ],
);

Widget textView() => Page(title: 'Text and buttons', [
  const Text('Kestrel', kind: .title),
  const Text('Washed, from Huila', kind: .heading),
  const Text(
    'Roasted light, to keep the orange and the honey. Rest it a week '
    'before opening the bag.',
  ),
  const Text('Batch 12, roasted on Monday', kind: .caption),
  const Text(
    'A long note cut to two lines: the first crack came early, at seven '
    'minutes, so the heat was taken down sooner than planned and the '
    'batch dropped at 204 degrees with an even colour throughout.',
    maxLines: 2,
  ),
  Text(pressed() == 1 ? 'Pressed 1 time' : 'Pressed ${pressed()} times'),
  Button('Save the batch', onTap: () => pressed.update((int n) => n + 1)),
  Button('Cancel', kind: .secondary, onTap: () => pressed.set(0)),
  Button('Delete the batch', kind: .danger, onTap: () => pressed.set(0)),
  const Button('Not ready', onTap: null),
  const Button('Not ready', kind: .secondary, onTap: null),
]);

// --- Rows -----------------------------------------------------------------

abstract final class Icons {
  static const String _font = 'CupertinoIcons';
  static const String _package = 'cupertino_icons';

  static const IconData inbox = IconData(
    0xf871,
    fontFamily: _font,
    fontPackage: _package,
  );
  static const IconData folder = IconData(
    0xf434,
    fontFamily: _font,
    fontPackage: _package,
  );
  static const IconData person = IconData(
    0xf419,
    fontFamily: _font,
    fontPackage: _package,
  );
  static const IconData comments = IconData(
    0xf3fb,
    fontFamily: _font,
    fontPackage: _package,
  );
}

final Cell<String> openedOrder = state('Order 1042');
final Cell<bool> decaf = state(false);
final Cell<bool> ground = state(true);
final Cell<bool> reminders = state(true);
final Cell<bool> wholesale = state(false);

final Screen0 rowsScreen = screen(
  '/rows',
  rowsView,
  examples: [
    example('as it starts'),
    example('all on', [
      decaf.withValue(true),
      wholesale.withValue(true),
      openedOrder.withValue('Order 1044'),
    ]),
  ],
);

Widget rowsView() => Page(title: 'Rows, checks and switches', [
  const Text('Tiles', kind: .heading),
  const Tile('A title alone'),
  const Tile('With a second line', subtitle: 'Two bags, whole bean'),
  for (final (String order, String detail, String total) in const [
    ('Order 1042', 'Kestrel, two bags', '\$36'),
    ('Order 1043', 'Heron, one bag', '\$19'),
    ('Order 1044', 'Wren, five bags, ground for filter', '\$88'),
  ])
    Tile(
      order,
      subtitle: detail,
      leading: const Icon(Icons.inbox, label: null),
      trailing: Text(total, kind: .caption),
      selected: openedOrder() == order,
      onTap: () => openedOrder.set(order),
    ),
  const Text('Checks', kind: .heading),
  Check(decaf(), label: 'Decaf', onChanged: decaf.set),
  Check(ground(), label: 'Ground for filter', onChanged: ground.set),
  const Check(true, label: 'Paid (cannot be changed)', onChanged: null),
  const Text('Switches', kind: .heading),
  Switch(
    reminders(),
    label: 'Remind me to rest a batch',
    onChanged: reminders.set,
  ),
  Switch(wholesale(), label: 'Wholesale prices', onChanged: wholesale.set),
  const Switch(false, label: 'Sync (not available)', onChanged: null),
]);

// --- Lists and their states ------------------------------------------------

enum Shelf { stocked, empty, loading }

final Cell<Shelf> shelf = state(Shelf.stocked);

const List<(String, String)> beans = [
  ('Kestrel', 'Huila, washed'),
  ('Heron', 'Yirgacheffe, natural'),
  ('Wren', 'Antigua, honey'),
  ('Dipper', 'Nyeri, washed'),
  ('Plover', 'Cerrado, natural'),
];

final Screen0 listsScreen = screen(
  '/lists',
  listsView,
  examples: [
    example('stocked'),
    example('empty', [shelf.withValue(Shelf.empty)]),
    example('loading', [shelf.withValue(Shelf.loading)]),
  ],
);

Widget listsView() => Page(title: 'Lists and their states', [
  Segments(
    shelf,
    label: 'Shelf',
    options: const {
      Shelf.stocked: 'Stocked',
      Shelf.empty: 'Empty',
      Shelf.loading: 'Loading',
    },
  ),
  switch (shelf()) {
    Shelf.stocked => ListOf(
      beans,
      ((String, String) bean) => Tile(bean.$1, subtitle: bean.$2),
    ),
    Shelf.empty => Message(
      'The shelf is empty',
      detail: 'Green coffee arrives on Thursday.',
      action: 'Show the stocked shelf',
      onAction: () => shelf.set(Shelf.stocked),
    ),
    Shelf.loading => const Box([Spinner()], fill: .none, center: true),
  },
]);

// --- Questions and sheets --------------------------------------------------

final Cell<String> lastAnswer = state('Nothing asked yet');

final Screen0 questionsScreen = screen(
  '/questions',
  questionsView,
  examples: [
    example('as it starts'),
    example('asking')
        .then([.tap('Ask before deleting'), .see('Delete batch 12?')]),
    example('a sheet')
        .then([.tap('Open a sheet'), .see('Share the roast log')]),
  ],
);

Widget questionsView() => Page(title: 'Questions and sheets', [
  Text(lastAnswer()),
  Button(
    'Ask before deleting',
    kind: .danger,
    onTap: () async {
      final bool yes = await confirm(
        'Delete batch 12?',
        detail: 'Its notes go with it.',
        action: 'Delete',
        danger: true,
      );
      lastAnswer.set(yes ? 'Deleted' : 'Kept');
    },
  ),
  Button(
    'Ask a plain question',
    kind: .secondary,
    onTap: () async {
      final bool yes = await confirm('Roast another batch today?');
      lastAnswer.set(yes ? 'Another batch' : 'Done for today');
    },
  ),
  Button(
    'Say something happened',
    kind: .secondary,
    onTap: () => alert(
      'The roaster is cooling',
      detail: 'It is ready again in ten minutes.',
    ),
  ),
  Button(
    'Open a sheet',
    kind: .secondary,
    onTap: () => sheet<void>(shareSheet),
  ),
]);

Widget shareSheet() => Column([
  const Text('Share the roast log', kind: .heading),
  for (final String way in const ['Copy as text', 'Send by mail', 'Print'])
    Tile(
      way,
      onTap: () {
        lastAnswer.set(way);
        close();
      },
    ),
]);
