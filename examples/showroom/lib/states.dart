import 'package:featherline/featherline.dart';
import 'package:featherline_plume/featherline_plume.dart';

import 'looks.dart';

// Every state of a component, side by side, in light and dark:
//
//   flutter run -t lib/states.dart
//
// The same map goes to checkComponents in test/components_test.dart.

void main() => runApp(PlumeStates(components));

final Map<String, Widget Function()> components = {
  'Chip': () => Chip('Honey', onTap: () {}),
  'Chip, chosen': () => Chip('Honey', chosen: true, onTap: () {}),
  'Chip, switched off': () => const Chip('Honey', onTap: null),
  'Button': () => Button('Save the batch', onTap: () {}),
  'Button, secondary': () => Button('Cancel', kind: .secondary, onTap: () {}),
  'Button, danger': () =>
      Button('Delete the batch', kind: .danger, onTap: () {}),
  'Button, restyled': () =>
      Button('A pill with a shadow', style: pill, onTap: () {}),
  'Tile': () => Tile('Order 1042', subtitle: 'Two bags', onTap: () {}),
  'Tile, selected': () =>
      Tile('Order 1042', subtitle: 'Two bags', selected: true, onTap: () {}),
  'Check': () => Tile(
    'Decaf',
    leading: Check(true, label: 'Decaf', onChanged: (_) {}),
  ),
  'Switch': () => Tile(
    'Reminders',
    trailing: Switch(true, label: 'Reminders', onChanged: (_) {}),
  ),
  'Accordion': () => const Accordion('Shipping', [Text('Sent on Thursdays.')]),
  'Menu': () => Menu('More', items: [MenuItem('Rename', onTap: () {})]),
  'Callout': () => Callout(
    'Your trial ends on Friday.',
    title: 'Heads up',
    action: 'See the plans',
    onAction: () {},
    onDismiss: () {},
  ),
};
