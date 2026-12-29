// Preen's colour steps: a whole theme from one brand colour.
//
// These follow `packages/featherline/lib/src/core/brand.dart` step for
// step, so that what Preen shows is what `Tokens.from` gives. The examples
// in `packages/featherline/test/brand_vectors.json` hold both to the same
// answers; change one and the other must change with it.
//
// Copyright 2026 The Featherline Authors. BSD 3-Clause; see LICENSE.

/** The names of a theme's colours, in the order `Tokens` lists them. */
export const colourNames = [
  'background', 'surface', 'text', 'muted', 'primary', 'onPrimary', 'danger', 'border', 'success', 'warning',
];

/** `#rrggbb` as a number, or null when it is not a colour. */
export function parseHex(text) {
  const found = /^#?([0-9a-f]{6})$/i.exec(text.trim());
  return found ? parseInt(found[1], 16) : null;
}

/** A colour number as `#rrggbb`. */
export const hex = (rgb) => `#${(rgb & 0xffffff).toString(16).padStart(6, '0')}`;

const channel = (value) => {
  const c = value / 255;
  return c <= 0.04045 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4);
};

/** Relative luminance of a colour, as WCAG 2 defines it. */
export function luminance(rgb) {
  return 0.2126 * channel((rgb >> 16) & 0xff) + 0.7152 * channel((rgb >> 8) & 0xff) + 0.0722 * channel(rgb & 0xff);
}

/** Contrast between two colours, from 1 (none) to 21. */
export function contrastRatio(a, b) {
  const la = luminance(a);
  const lb = luminance(b);
  return (Math.max(la, lb) + 0.05) / (Math.min(la, lb) + 0.05);
}

/** The least contrast normal-size text needs under WCAG AA. */
export const minimumTextContrast = 4.5;

// Dart's % never gives a negative number; JavaScript's can.
const mod = (value, by) => ((value % by) + by) % by;

/** The hue (0 to 360), saturation and lightness (0 to 100) of a colour. */
export function hslOf(rgb) {
  const r = ((rgb >> 16) & 0xff) / 255;
  const g = ((rgb >> 8) & 0xff) / 255;
  const b = (rgb & 0xff) / 255;
  const most = Math.max(r, g, b);
  const least = Math.min(r, g, b);
  const lightness = (most + least) / 2;
  const spread = most - least;
  if (spread === 0) return [0, 0, lightness * 100];
  const saturation = spread / (1 - Math.abs(2 * lightness - 1));
  let hue;
  if (most === r) hue = mod((g - b) / spread, 6);
  else if (most === g) hue = (b - r) / spread + 2;
  else hue = (r - g) / spread + 4;
  return [hue * 60, saturation * 100, lightness * 100];
}

// Dart rounds a half away from zero; for the values here, which are never
// negative, that is Math.floor(value + 0.5).
const round = (value) => Math.floor(value + 0.5);

/** The colour with a hue (0 to 360), saturation and lightness (0 to 100). */
export function hsl(hue, saturation, lightness) {
  const s = saturation / 100;
  const l = lightness / 100;
  const chroma = (1 - Math.abs(2 * l - 1)) * s;
  const sector = mod(hue, 360) / 60;
  const second = chroma * (1 - Math.abs(mod(sector, 2) - 1));
  const [r, g, b] = [
    [chroma, second, 0], [second, chroma, 0], [0, chroma, second],
    [0, second, chroma], [second, 0, chroma], [chroma, 0, second],
  ][Math.min(Math.floor(sector), 5)];
  const lift = l - chroma / 2;
  const part = (value) => Math.min(255, Math.max(0, round((value + lift) * 255)));
  return (part(r) << 16) | (part(g) << 8) | part(b);
}

function readable(hue, saturation, from, step, against) {
  let lightness = from;
  while (lightness >= 0 && lightness <= 100) {
    if (contrastRatio(hsl(hue, saturation, lightness), against) >= minimumTextContrast) {
      return hsl(hue, saturation, lightness);
    }
    lightness += step;
  }
  return hsl(hue, saturation, lightness - step);
}

/** The theme for a brand colour: light, or with `dark` dark. */
/** Whichever of the two reads better on `page`. */
const better = (onLight, onDark, page) =>
  (contrastRatio(onLight, page) >= contrastRatio(onDark, page) ? onLight : onDark);

/** The green a theme gets for what went well when it names none. */
export const successFor = (page) => better(0x176f3a, 0x7ee2a8, page);

/** The amber a theme gets for what needs care when it names none. */
export const warningFor = (page) => better(0x8a5a00, 0xffd479, page);

export function brandTheme(brand, dark = false) {
  const [hue, saturation, lightness] = hslOf(brand);
  const trace = Math.min(saturation, 16);
  const given = brand & 0xffffff;
  const white = 0xffffff;
  if (!dark) {
    const background = 0xffffff;
    const surface = hsl(hue, trace, 96);
    const primary = contrastRatio(given, background) >= minimumTextContrast
      ? given
      : readable(hue, saturation, round(lightness), -1, background);
    const ink = hsl(hue, Math.min(saturation, 40), 10);
    return {
      background,
      surface,
      text: hsl(hue, trace, 10),
      muted: readable(hue, Math.min(saturation, 10), 42, -1, surface),
      primary,
      onPrimary: contrastRatio(white, primary) >= contrastRatio(ink, primary) ? white : ink,
      danger: 0xb3261e,
      border: hsl(hue, trace, 85),
      success: successFor(background),
      warning: warningFor(background),
    };
  }
  const background = hsl(hue, trace, 7);
  const surface = hsl(hue, trace, 12);
  const primary = lightness >= 70 && contrastRatio(given, background) >= minimumTextContrast
    ? given
    : readable(hue, saturation, Math.max(round(lightness), 70), 1, background);
  const ink = readable(hue, Math.min(saturation, 40), 10, -1, primary);
  return {
    background,
    surface,
    text: hsl(hue, trace, 95),
    muted: readable(hue, Math.min(saturation, 10), 66, 1, surface),
    primary,
    onPrimary: contrastRatio(ink, primary) >= contrastRatio(white, primary) ? ink : white,
    danger: 0xffb4ab,
    border: hsl(hue, trace, 26),
    success: successFor(background),
    warning: warningFor(background),
  };
}

/** The pairs of colours text is written with, as the check tool tries them. */
export const contrastPairs = [
  ['text', 'background'], ['text', 'surface'], ['muted', 'background'], ['muted', 'surface'],
  ['onPrimary', 'primary'], ['primary', 'background'], ['danger', 'background'],
  ['success', 'background'], ['warning', 'background'],
];

/** The pairs of a theme that fail contrast, each with its ratio. */
export function contrastProblems(theme) {
  return contrastPairs
    .map(([a, b]) => ({ a, b, ratio: contrastRatio(theme[a], theme[b]) }))
    .filter((pair) => pair.ratio < minimumTextContrast);
}

const dartColour = (rgb) => `const Color(0xFF${hex(rgb).slice(1).toUpperCase()})`;

/**
 * The Dart that makes the designed theme: `Tokens.from` for the brand, and
 * `copyWith` for whatever was changed by hand.
 *
 * `design` is `{brand, radius, unit, light: {name: colour}, dark: {...}}`,
 * where `light` and `dark` hold only the colours changed by hand.
 */
export function dartFor(design) {
  const one = (name, dark) => {
    const changed = [];
    for (const colour of colourNames) {
      const value = (dark ? design.dark : design.light)?.[colour];
      if (value != null) changed.push(`${colour}: ${dartColour(value)}`);
    }
    if (design.radius !== 12) changed.push(`radius: ${design.radius}`);
    if (design.unit !== 4) changed.push(`unit: ${design.unit}`);
    const from = `Tokens.from(${dartColour(design.brand)}${dark ? ', dark: true' : ''})`;
    if (changed.length === 0) return `final ${name} = ${from};`;
    return `final ${name} = ${from}.copyWith(\n${changed.map((line) => `  ${line},`).join('\n')}\n);`;
  };
  return `${one('lightTheme', false)}\n${one('darkTheme', true)}\n`;
}

/** The designed theme, light or dark: generated, then changed by hand. */
export function designed(design, dark) {
  const changed = (dark ? design.dark : design.light) ?? {};
  const theme = { ...brandTheme(design.brand, dark), ...changed };
  // As in the framework: left alone, the two follow the page, also a page
  // changed by hand.
  if (changed.success == null) theme.success = successFor(theme.background);
  if (changed.warning == null) theme.warning = warningFor(theme.background);
  return theme;
}
