import 'package:featherline_check/featherline_check.dart';
import 'package:showroom_example/looks.dart';

// The Showroom's own component, checked by itself.
void main() {
  checkComponents({
    'Chip': () => Chip('Honey', onTap: () {}),
    'Chip, chosen': () => Chip('Honey', chosen: true, onTap: () {}),
    'Chip, switched off': () => const Chip('Honey', onTap: null),
  });
}
