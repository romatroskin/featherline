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
  // Like a switch, a check is only the box: the words are the row's.
  Tile(
    'Decaf',
    leading: Check(decaf(), label: 'Decaf', onChanged: decaf.set),
    onTap: () => decaf.update((bool on) => !on),
  ),
  Tile(
    'Ground for filter',
    leading: Check(ground(), label: 'Ground for filter', onChanged: ground.set),
    onTap: () => ground.update((bool on) => !on),
  ),
  const Tile(
    'Paid',
    subtitle: 'Cannot be changed',
    leading: Check(true, label: 'Paid', onChanged: null),
  ),
  const Text('Switches', kind: .heading),
  // A switch is only the switch: its label is for screen readers, and the
  // words a person sees are the row it sits in.
  Tile(
    'Remind me to rest a batch',
    trailing: Switch(
      reminders(),
      label: 'Remind me to rest a batch',
      onChanged: reminders.set,
    ),
  ),
  Tile(
    'Wholesale prices',
    trailing: Switch(
      wholesale(),
      label: 'Wholesale prices',
      onChanged: wholesale.set,
    ),
  ),
  const Tile(
    'Sync',
    subtitle: 'Not available',
    trailing: Switch(false, label: 'Sync', onChanged: null),
  ),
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

// --- Tooltips and menus -----------------------------------------------------

final Cell<String> lastChoice = state('Nothing chosen yet');
final Cell<bool> showNote = state(false);

final Screen0 floatingScreen = screen(
  '/floating',
  floatingView,
  examples: [
    example('as it starts'),
    example('the menu open').then([.tap('More'), .see('Duplicate')]),
    example('chosen')
        .then([.tap('More'), .tap('Rename'), .see('Rename chosen')]),
    example('a panel of your own', [showNote.withValue(true)]),
  ],
);

Widget floatingView() => Page(title: 'Tooltips and menus', [
  const Text('Tooltip', kind: .heading),
  const Text('Rest the pointer on a button, or hold it down.', kind: .caption),
  Row([
    Tooltip(
      'Sends the roast log by mail',
      child: Button('Share', kind: .secondary, onTap: () => toast('Shared')),
    ),
    Tooltip(
      'Opens under the button',
      side: .below,
      child: Button('Print', kind: .secondary, onTap: () => toast('Printed')),
    ),
  ]),
  const Text('Menu', kind: .heading),
  Text(lastChoice()),
  Row([
    Menu(
      'More',
      items: [
        MenuItem('Rename', onTap: () => lastChoice.set('Rename chosen')),
        MenuItem('Duplicate', onTap: () => lastChoice.set('Duplicate chosen')),
        MenuItem(
          'Delete',
          danger: true,
          onTap: () => lastChoice.set('Delete chosen'),
        ),
        const MenuItem('Archive', onTap: null),
      ],
    ),
    Menu(
      'Sort by',
      kind: .primary,
      align: .end,
      items: [
        for (final String way in const ['Newest first', 'Oldest first', 'Name'])
          MenuItem(way, onTap: () => lastChoice.set('Sorted: $way')),
      ],
    ),
  ]),
  const Text('A panel of your own', kind: .heading),
  Anchored(
    open: showNote(),
    onClose: () => showNote.set(false),
    panel: () => const Box([
      Text('Why wait a week?', kind: .heading),
      Text('Fresh coffee gives off gas that spoils the first cups.'),
    ], style: Style(fill: .surface, border: .border, radius: 12, shadow: 6)),
    child: Button(
      'Why wait?',
      kind: .secondary,
      onTap: () => showNote.update((bool on) => !on),
    ),
  ),
  const Text('A menu in every row', kind: .heading),
  const Text(
    'Near the bottom of the screen a menu opens upward.',
    kind: .caption,
  ),
  for (final String order in const [
    'Order 1042',
    'Order 1043',
    'Order 1044',
    'Order 1045',
    'Order 1046',
    'Order 1047',
    'Order 1048',
  ])
    Tile(
      order,
      subtitle: 'Kestrel, two bags',
      trailing: Menu(
        'Actions for $order',
        align: .end,
        items: [
          MenuItem('Open', onTap: () => lastChoice.set('$order opened')),
          MenuItem('Archive', onTap: () => lastChoice.set('$order archived')),
          MenuItem(
            'Delete',
            danger: true,
            onTap: () => lastChoice.set('$order deleted'),
          ),
        ],
        // An opener of the row's own: three dots, named for screen readers.
        opener: (VoidCallback toggle, bool open) => Pressable(
          label: 'Actions for $order',
          selected: open,
          onTap: toggle,
          builder: (context, press) => Box(
            press: press,
            padding: .sm,
            center: true,
            fill: .none,
            style: const Style(
              radius: 999,
              hovered: Style(fill: .surface),
              selected: Style(fill: .surface),
            ),
            const [Text('•••', kind: .caption)],
          ),
        ),
      ),
    ),
]);

// --- Things that move --------------------------------------------------------

final Cell<double> roasted = state(0.4);
final Cell<bool> moreDetails = state(false);
final Cell<bool> loadingCard = state(true);

final Screen0 movingScreen = screen(
  '/moving',
  movingView,
  examples: [
    example('as it starts'),
    example('a section open')
        .then([.tap('Shipping'), .see('Sent on Thursdays, by post.')]),
    example('loaded and done', [
      roasted.withValue(1),
      moreDetails.withValue(true),
      loadingCard.withValue(false),
    ]),
  ],
);

Widget movingView() => Page(title: 'Things that move', [
  const Text('Accordion', kind: .heading),
  const Accordion('Shipping', [Text('Sent on Thursdays, by post.')]),
  const Accordion('Returns', subtitle: 'Within 30 days', [
    Text('Unopened bags can come back for a refund.'),
    Text('Opened ones cannot, but tell us what was wrong.'),
  ]),
  const Accordion('Grinding', startOpen: true, [
    Text('We grind on the day we send.'),
  ]),
  const Text('Unfold', kind: .heading),
  Button(
    moreDetails() ? 'Fewer details' : 'More details',
    kind: .secondary,
    onTap: () => moreDetails.update((bool on) => !on),
  ),
  Unfold(open: moreDetails(), const [
    Text('Roasted on Monday'),
    Text('Rest it a week before opening the bag.'),
  ]),
  const Text('Progress', kind: .heading),
  Progress(roasted(), label: 'Roasting'),
  Row([
    Button(
      'Roast more',
      kind: .secondary,
      onTap: () => roasted.update((double v) => v >= 1 ? 0 : v + 0.2),
    ),
    Text('${(roasted() * 100).round()}%', kind: .caption),
  ]),
  const Progress(null, label: 'Cooling'),
  const Text('Skeleton', kind: .heading),
  Tile(
    'Still loading',
    trailing: Switch(
      loadingCard(),
      label: 'Still loading',
      onChanged: loadingCard.set,
    ),
  ),
  if (loadingCard()) ...const [
    Row([
      Skeleton(width: 48, height: 48, radius: 24),
      Expanded(child: Skeleton.text(lines: 2)),
    ]),
    Skeleton(height: 120),
  ] else ...const [
    Tile('Kestrel', subtitle: 'Huila, washed'),
    Box([Text('Orange, honey, and a long clean finish.')], outlined: true),
  ],
]);

// --- Badges, avatars and callouts ---------------------------------------------

final Cell<int> unread = state(3);
final Cell<bool> trialSeen = state(false);

final Screen0 labelsScreen = screen(
  '/labels',
  labelsView,
  examples: [
    example('as it starts'),
    example('many unread, callout closed', [
      unread.withValue(250),
      trialSeen.withValue(true),
    ]),
    example('closing a callout').then([.tap('Close'), .see('Closed')]),
  ],
);

Widget labelsView() => Page(title: 'Badges, avatars and callouts', [
  const Text('Badge', kind: .heading),
  const Row(wrap: true, [
    Badge('Draft'),
    Badge('New', tone: .primary),
    Badge('Overdue', tone: .danger),
    Badge('Paid', tone: .success),
    Badge('Due soon', tone: .warning),
    Badge.dot(tone: .success, label: 'Online'),
    Badge.dot(tone: .danger, label: 'Offline'),
  ]),
  Row(wrap: true, [
    Badge.count(
      unread(),
      label: '${unread()} unread',
      child: const Icon(Icons.inbox, label: 'Inbox', size: 32),
    ),
    const SizedBox(width: 8),
    Button(
      'One more',
      kind: .secondary,
      onTap: () => unread.update((int n) => n + 1),
    ),
    Button('Read all', kind: .secondary, onTap: () => unread.set(0)),
  ]),
  const Text('Avatar', kind: .heading),
  const Row(wrap: true, [
    Avatar('Ada Lovelace'),
    Avatar('Grace Hopper', size: 56),
    Avatar('Plato', size: 72),
    Avatar('The farm', image: 'assets/farm_noon.png', size: 56),
    Avatar('No Picture', image: 'assets/missing.png', size: 56),
  ]),
  const Tile(
    'Ada Lovelace',
    subtitle: 'Roaster',
    leading: Avatar('Ada Lovelace'),
    trailing: Badge('Owner'),
  ),
  const Text('Callout', kind: .heading),
  const Callout('Orders placed today are roasted on Monday.', tone: .neutral),
  if (!trialSeen())
    Callout(
      'Your trial ends on Friday.',
      title: 'Heads up',
      action: 'See the plans',
      onAction: () => toast('Plans'),
      onDismiss: () => trialSeen.set(true),
    )
  else
    const Text('Closed', kind: .caption),
  Callout(
    'The card ending in 4242 was declined.',
    title: 'Payment failed',
    tone: .danger,
    action: 'Try another card',
    onAction: () => toast('Another card'),
  ),
  const Callout(
    'On this device and on the server.',
    title: 'Saved',
    tone: .success,
  ),
  const Callout(
    'Two days of the trial are left.',
    title: 'Almost over',
    tone: .warning,
  ),
]);

// --- Swipe and drag -----------------------------------------------------------

final Cell<List<String>> swipeOrders = state(const [
  'Order 1042',
  'Order 1043',
  'Order 1044',
  'Order 1045',
]);
final Cell<String> swipeDone = state('Pull a row to the left, or to the right');
final Cell<double> tray = state(0.0);

final Screen0 swipeScreen = screen(
  '/swipe',
  swipeView,
  examples: [
    example('as it starts'),
    example('the tray pulled out', [tray.withValue(-120)]),
    example('nothing left', [swipeOrders.withValue(const [])]),
  ],
);

Widget swipeView() => Page(title: 'Swipe and drag', [
  const Text('Swipe', kind: .heading),
  Text(swipeDone(), kind: .caption),
  for (final String order in swipeOrders())
    Swipe(
      start: [
        SwipeAction(
          'Pin',
          tone: .neutral,
          onTap: () => swipeDone.set('$order pinned'),
        ),
      ],
      end: [
        SwipeAction('Archive', onTap: () => swipeDone.set('$order archived')),
        SwipeAction(
          'Delete',
          tone: .danger,
          onTap: () {
            swipeOrders.update(
              (List<String> all) => [
                for (final String other in all)
                  if (other != order) other,
              ],
            );
            swipeDone.set('$order deleted');
          },
        ),
      ],
      child: Tile(
        order,
        subtitle: 'Kestrel, two bags',
        onTap: () => swipeDone.set('$order opened'),
      ),
    ),
  if (swipeOrders().isEmpty)
    Message(
      'No orders left',
      action: 'Bring them back',
      onAction: () => swipeOrders.set(const [
        'Order 1042',
        'Order 1043',
        'Order 1044',
        'Order 1045',
      ]),
    ),
  const Text('Pull: a number that follows a finger', kind: .heading),
  Text(tray() == 0 ? 'The tray is in' : 'The tray is out', kind: .caption),
  Pull(
    axis: Axis.horizontal,
    stops: const [-120, 0],
    at: tray,
    builder: (double pulled) => Box([
      Text('Pulled ${pulled.round().abs()} of 120'),
      Progress(pulled.abs() / 120, label: 'How far the tray is out'),
    ], outlined: true),
  ),
  Button(
    tray() == 0 ? 'Pull it out' : 'Push it back',
    kind: .secondary,
    onTap: () => tray.set(tray() == 0 ? -120 : 0),
  ),
]);

// --- Drawing --------------------------------------------------------------------

final Cell<double> filled = state(0.4);

final Screen0 drawingScreen = screen(
  '/drawing',
  drawingView,
  examples: [
    example('as it starts'),
    example('full', [filled.withValue(1)]),
    example('empty', [filled.withValue(0)]),
  ],
);

/// A drawing of the app's own: a bean hopper, filled to [amount].
Widget hopper(double amount) => Draw(
  width: 96,
  height: 72,
  label: 'Hopper, ${(amount * 100).round()}% full',
  (Canvas canvas, Size size, Paints paints) {
    final Path shape = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width * 0.62, size.height)
      ..lineTo(size.width * 0.38, size.height)
      ..close();
    canvas.drawPath(shape, paints.fill(.surface));
    canvas.save();
    canvas.clipPath(shape);
    final double level = size.height * (1 - amount);
    canvas.drawRect(
      Rect.fromLTRB(0, level, size.width, size.height),
      paints.fill(.primary),
    );
    canvas.restore();
    canvas.drawPath(shape, paints.stroke(.border, width: 2));
  },
);

Widget drawingView() => Page(title: 'Drawing', [
  const Text('Ring', kind: .heading),
  Row(wrap: true, [
    Ring(filled(), label: 'Roasting'),
    Ring(
      filled(),
      label: 'Roasting',
      size: 96,
      child: Text('${(filled() * 100).round()}%'),
    ),
    Ring(filled(), label: 'Roasting', size: 64, thickness: 12, tint: .danger),
    const Ring(null, label: 'Cooling'),
  ]),
  Row([
    Button(
      'More',
      kind: .secondary,
      onTap: () => filled.update((double v) => v >= 1 ? 0 : v + 0.2),
    ),
    Button('Empty', kind: .secondary, onTap: () => filled.set(0)),
  ]),
  const Text('Draw: a drawing of your own', kind: .heading),
  const Text('A hopper drawn with the theme\'s colours.', kind: .caption),
  Row([hopper(filled()), hopper(1), hopper(0.1)]),
]);
