// Holds Preen's colour steps to the examples the framework's own steps are
// held to, so that what Preen shows is what `Tokens.from` gives. Run by
// preen_test.dart with the path of the examples.
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

import {
  brandTheme, colourNames, contrastProblems, dartFor, designed, hex, hsl, hslOf, parseHex,
} from '../extension/devtools/build/preen.js';

const examples = JSON.parse(readFileSync(process.argv[2], 'utf8'));
let tried = 0;
for (const [brand, expected] of Object.entries(examples)) {
  for (const dark of [false, true]) {
    const made = brandTheme(parseHex(brand), dark);
    const written = Object.fromEntries(colourNames.map((name) => [name, hex(made[name])]));
    assert.deepEqual(written, expected[dark ? 'dark' : 'light'], `${brand} ${dark ? 'dark' : 'light'}`);
    tried++;
  }
}
assert.ok(tried >= 100);

// Every brand on a grid gives a theme that passes contrast, as in Dart.
for (let r = 0; r <= 255; r += 17) {
  for (let g = 0; g <= 255; g += 17) {
    for (let b = 0; b <= 255; b += 17) {
      for (const dark of [false, true]) {
        assert.deepEqual(contrastProblems(brandTheme((r << 16) | (g << 8) | b, dark)), []);
      }
    }
  }
}

assert.equal(hex(hsl(...hslOf(0x123456))), '#123456');
assert.equal(parseHex('#7A3EF0'), 0x7a3ef0);
assert.equal(parseHex('7a3ef0'), 0x7a3ef0);
assert.equal(parseHex('purple'), null);

// The Dart it writes: as short as the design allows.
assert.equal(
  dartFor({ brand: 0x7a3ef0, radius: 12, unit: 4, light: {}, dark: {} }),
  'final lightTheme = Tokens.from(const Color(0xFF7A3EF0));\n' +
    'final darkTheme = Tokens.from(const Color(0xFF7A3EF0), dark: true);\n',
);
assert.equal(
  dartFor({ brand: 0x7a3ef0, radius: 8, unit: 4, light: { muted: 0x445566 }, dark: {} }),
  'final lightTheme = Tokens.from(const Color(0xFF7A3EF0)).copyWith(\n' +
    '  muted: const Color(0xFF445566),\n  radius: 8,\n);\n' +
    'final darkTheme = Tokens.from(const Color(0xFF7A3EF0), dark: true).copyWith(\n  radius: 8,\n);\n',
);
// A colour changed by hand takes the place of the generated one.
assert.equal(designed({ brand: 0x7a3ef0, light: { muted: 0x445566 }, dark: {} }, false).muted, 0x445566);
// And a hand-picked colour that is too faint is reported.
const faint = designed({ brand: 0x7a3ef0, light: { muted: 0xdddddd }, dark: {} }, false);
assert.deepEqual(contrastProblems(faint).map((pair) => `${pair.a} on ${pair.b}`), ['muted on background', 'muted on surface']);

// Success and warning follow the page, also one changed by hand, unless
// they were changed themselves.
const night = designed({ brand: 0x7a3ef0, light: { background: 0x101216 }, dark: {} }, false);
assert.equal(night.success, 0x7ee2a8);
assert.equal(night.warning, 0xffd479);
assert.equal(designed({ brand: 0x7a3ef0, light: { success: 0x0b6b4f }, dark: {} }, false).success, 0x0b6b4f);
assert.equal(
  dartFor({ brand: 0x7a3ef0, radius: 12, unit: 4, light: { success: 0x0b6b4f }, dark: {} }),
  'final lightTheme = Tokens.from(const Color(0xFF7A3EF0)).copyWith(\n  success: const Color(0xFF0B6B4F),\n);\n' +
    'final darkTheme = Tokens.from(const Color(0xFF7A3EF0), dark: true);\n',
);

console.log(`PREEN_OK ${tried}`);
