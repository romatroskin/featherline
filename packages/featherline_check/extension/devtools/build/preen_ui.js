// Preen's page: pick a brand colour, see the whole theme on a small made-up
// screen in light and dark, adjust it, and take the Dart that makes it.
// Used by itself (preen.html) and as the Theme tab of Quill, where it can
// also show the theme on the running app.
//
// Copyright 2026 The Featherline Authors. BSD 3-Clause; see LICENSE.
import { colourNames, contrastProblems, dartFor, designed, hex, parseHex } from './preen.js';

const labels = {
  background: 'Page', surface: 'Surface', text: 'Text', muted: 'Quiet text',
  primary: 'Brand', onPrimary: 'On the brand', danger: 'Danger', border: 'Border',
  success: 'Success', warning: 'Warning',
};

function el(tag, attributes = {}, ...children) {
  const made = document.createElement(tag);
  for (const [name, value] of Object.entries(attributes)) {
    if (name === 'class') made.className = value;
    else if (name === 'text') made.textContent = value;
    else if (name.startsWith('on')) made.addEventListener(name.slice(2), value);
    else if (value !== false && value != null) made.setAttribute(name, value === true ? '' : value);
  }
  made.append(...children);
  return made;
}

/** A small made-up screen drawn with a theme's colours and sizes. */
function preview(title) {
  const screen = el('div', { class: 'preen-screen', role: 'img', 'aria-label': `${title} theme on a sample screen` },
    el('div', { class: 'p-title', text: 'Roastery' }),
    el('div', { class: 'p-body', text: 'Thirty-eight batches this week, four of them today.' }),
    el('div', { class: 'p-caption', text: 'Updated a minute ago' }),
    el('div', { class: 'p-segments' },
      el('span', { class: 'p-segment on', text: 'Week' }), el('span', { class: 'p-segment', text: 'Month' })),
    el('div', { class: 'p-label', text: 'Name' }),
    el('div', { class: 'p-field', text: 'Night Heron' }),
    el('div', { class: 'p-tile' },
      el('div', {}, el('div', { class: 'p-body', text: 'Kestrel' }), el('div', { class: 'p-caption', text: 'Nyeri, Kenya' })),
      el('span', { class: 'p-switch' }, el('span', {}))),
    el('div', { class: 'p-badges' },
      el('span', { class: 'p-badge success', text: 'Paid' }), el('span', { class: 'p-badge warning', text: 'Due soon' }),
      el('span', { class: 'p-badge danger', text: 'Overdue' })),
    el('div', { class: 'p-danger', text: 'Could not save. Try again.' }),
    el('div', { class: 'p-button', text: 'Save' }),
    el('div', { class: 'p-button second', text: 'Cancel' }),
  );
  return el('figure', { class: 'preen-preview' }, el('figcaption', { text: title }), screen);
}

function paint(screen, theme, design) {
  for (const name of colourNames) screen.style.setProperty(`--${name}`, hex(theme[name]));
  screen.style.setProperty('--radius', `${design.radius}px`);
  screen.style.setProperty('--unit', `${design.unit}px`);
}

/**
 * Puts Preen into `container`. With `apply`, a switch shows the theme on
 * the running app: `apply(design)` is called on every change while it is
 * on, and `apply(null)` when it is turned off.
 */
export function mountPreen(container, { apply = null, start = 0x2456e6 } = {}) {
  const design = { brand: start, radius: 12, unit: 4, light: {}, dark: {} };
  let live = false;

  const picker = el('input', { type: 'color', id: 'preen-brand', 'aria-label': 'Brand colour' });
  const typed = el('input', { type: 'text', id: 'preen-hex', 'aria-label': 'Brand colour as hex', size: 8, spellcheck: 'false' });
  const radius = el('input', { type: 'range', min: 0, max: 24, step: 1, id: 'preen-radius' });
  const unit = el('input', { type: 'range', min: 3, max: 6, step: 0.5, id: 'preen-unit' });
  const radiusNow = el('output', { for: 'preen-radius' });
  const unitNow = el('output', { for: 'preen-unit' });
  const light = preview('Light');
  const dark = preview('Dark');
  const problems = el('ul', { class: 'preen-problems', 'aria-live': 'polite' });
  const code = el('pre', { class: 'preen-code', tabindex: 0 });
  const copied = el('span', { class: 'quiet', role: 'status' });
  const adjust = el('div', { class: 'preen-adjust' });
  const onApp = el('input', { type: 'checkbox', id: 'preen-live' });

  // One colour box per colour and theme; a changed one can be put back.
  const boxes = {};
  for (const mode of ['light', 'dark']) {
    const column = el('div', {}, el('h3', { text: mode === 'light' ? 'Light' : 'Dark' }));
    for (const name of colourNames) {
      const box = el('input', { type: 'color', 'aria-label': `${labels[name]}, ${mode}` });
      const back = el('button', { type: 'button', class: 'preen-back', text: 'Put back', hidden: true });
      box.addEventListener('input', () => {
        design[mode][name] = parseHex(box.value);
        draw();
      });
      back.addEventListener('click', () => {
        delete design[mode][name];
        draw();
      });
      boxes[`${mode}.${name}`] = { box, back };
      column.append(el('label', { class: 'preen-colour' }, box, el('span', { text: labels[name] }), back));
    }
    adjust.append(column);
  }

  function draw() {
    picker.value = hex(design.brand);
    if (document.activeElement !== typed) typed.value = hex(design.brand);
    radius.value = design.radius;
    unit.value = design.unit;
    radiusNow.textContent = `${design.radius}`;
    unitNow.textContent = `${design.unit}`;
    const themes = { light: designed(design, false), dark: designed(design, true) };
    paint(light.querySelector('.preen-screen'), themes.light, design);
    paint(dark.querySelector('.preen-screen'), themes.dark, design);
    for (const mode of ['light', 'dark']) {
      for (const name of colourNames) {
        const { box, back } = boxes[`${mode}.${name}`];
        box.value = hex(themes[mode][name]);
        back.hidden = design[mode][name] == null;
      }
    }
    problems.replaceChildren();
    for (const mode of ['light', 'dark']) {
      for (const pair of contrastProblems(themes[mode])) {
        problems.append(el('li', {
          text: `${mode === 'light' ? 'Light' : 'Dark'}: ${labels[pair.a]} on ${labels[pair.b]} has contrast ` +
            `${pair.ratio.toFixed(2)}, and text needs 4.5. The check tool will report it.`,
        }));
      }
    }
    if (!problems.hasChildNodes()) {
      problems.append(el('li', { class: 'fine', text: 'Every pair of colours that text is written with passes contrast, in light and dark.' }));
    }
    code.textContent = dartFor(design);
    copied.textContent = '';
    if (live && apply) apply(sent());
  }

  /** The design as the running app takes it: every colour, opaque. */
  function sent() {
    const one = (isDark) => {
      const theme = designed(design, isDark);
      return {
        ...Object.fromEntries(colourNames.map((name) => [name, (0xff000000 + theme[name])])),
        radius: design.radius,
        unit: design.unit,
      };
    };
    return { light: one(false), dark: one(true) };
  }

  picker.addEventListener('input', () => {
    design.brand = parseHex(picker.value);
    draw();
  });
  typed.addEventListener('input', () => {
    const colour = parseHex(typed.value);
    typed.setAttribute('aria-invalid', `${colour == null}`);
    if (colour != null) {
      design.brand = colour;
      draw();
    }
  });
  radius.addEventListener('input', () => {
    design.radius = Number(radius.value);
    draw();
  });
  unit.addEventListener('input', () => {
    design.unit = Number(unit.value);
    draw();
  });
  onApp.addEventListener('change', () => {
    live = onApp.checked;
    if (apply) apply(live ? sent() : null);
  });

  container.classList.add('preen');
  container.replaceChildren(
    el('div', { class: 'preen-controls' },
      el('label', { class: 'preen-brand' }, el('span', { text: 'Brand colour' }), picker, typed),
      el('label', {}, el('span', { text: 'Corners' }), radius, radiusNow),
      el('label', {}, el('span', { text: 'Spacing' }), unit, unitNow),
      apply ? el('label', { class: 'check' }, onApp, el('span', { text: 'Show it on the running app' })) : '',
    ),
    el('div', { class: 'preen-previews' }, light, dark),
    problems,
    el('details', { class: 'preen-more' }, el('summary', { text: 'Adjust single colours' }), adjust),
    el('h2', { text: 'The Dart for it' }),
    el('p', { class: 'quiet', text: 'Paste this where the app is made, and pass the two to App(light:, dark:).' }),
    code,
    el('div', { class: 'row' },
      el('button', {
        type: 'button', text: 'Copy',
        onclick: async () => {
          try {
            await navigator.clipboard.writeText(code.textContent);
            copied.textContent = 'Copied.';
          } catch (error) {
            copied.textContent = 'Could not copy; select the text above.';
          }
        },
      }),
      copied),
  );
  draw();
  return { design, redraw: draw };
}
