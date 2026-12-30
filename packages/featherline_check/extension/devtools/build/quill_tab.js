// Quill's tab: the page Flutter DevTools shows, which also works by itself
// in a browser when given the address of a running app.
//
// Copyright 2026 The Featherline Authors. BSD 3-Clause; see LICENSE.
import { mountPreen } from './preen_ui.js';
import { Quill, QuillProblem } from './quill_client.js';

const $ = (id) => document.getElementById(id);
const query = new URLSearchParams(location.search);
const embedded = window.parent !== window;

let quill = null;
let showing = 'state';
let busy = false;
let lastState = {};

// ---- Theme ---------------------------------------------------------------

function theme(name) {
  document.documentElement.dataset.theme = name === 'dark' ? 'dark' : 'light';
}
theme(query.get('theme') ?? (matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light'));

// ---- Talking to DevTools ---------------------------------------------------
// DevTools shows this page in a frame and sends it events as messages:
// a ping to answer, the address of the app, and changes of theme.

function toDevTools(type, data) {
  if (embedded) window.parent.postMessage(data ? { type, data } : { type }, '*');
}

window.addEventListener('message', (event) => {
  if (event.source !== window.parent) return;
  const message = event.data;
  if (!message || typeof message.type !== 'string') return;
  if (message.type === 'ping') toDevTools('pong');
  if (message.type === 'themeUpdate') theme(message.data?.theme);
  if (message.type === 'forceReload') location.reload();
  if (message.type === 'vmServiceConnection') {
    const uri = message.data?.uri;
    if (typeof uri === 'string' && uri) connect(uri);
    else disconnected('The app is not connected.');
  }
});

// ---- Connecting ------------------------------------------------------------

function problem(text) {
  $('problem').textContent = text ?? '';
  $('problem').hidden = !text;
}

function disconnected(text) {
  quill?.close();
  quill = null;
  $('status').textContent = text;
  $('connect').hidden = embedded;
}

async function connect(address) {
  problem(null);
  $('status').textContent = 'Connecting…';
  try {
    quill?.close();
    quill = await Quill.connect(address);
    // For whoever drives the page with a script and not a mouse: an agent
    // in a browser can `await quill.see()`, `quill.tap('Save')`,
    // `quill.scrollTo('Markdown')`, `quill.look('dark')`, `quill.picture()`,
    // `quill.enter('Search', 'melos')` from the page's console.
    window.quill = quill;
    quill.onClose = () => {
      if (quill) disconnected('The app went away.');
    };
    $('status').textContent = `Connected to ${quill.prefix.replace(/^package:|\/$/g, '')}`;
    $('connect').hidden = true;
    await refresh();
  } catch (error) {
    disconnected('Not connected');
    problem(error.message);
  }
}

$('connect').addEventListener('submit', (event) => {
  event.preventDefault();
  connect($('address').value);
});

// ---- Drawing ---------------------------------------------------------------

function cell(text, className) {
  const td = document.createElement('td');
  if (className) td.className = className;
  td.textContent = text ?? '';
  return td;
}

function button(text, onClick) {
  const made = document.createElement('button');
  made.type = 'button';
  made.textContent = text;
  made.addEventListener('click', () => doing(onClick));
  return made;
}

function written(value) {
  if (value === undefined) return '';
  const text = JSON.stringify(value);
  return text.length > 600 ? `${text.slice(0, 600)}…` : text;
}

/** A file as the app imports it, without its package, or its name alone. */
function shortFile(uri) {
  return uri.startsWith('package:') ? uri.replace(/^package:[^/]+\//, '') : uri.slice(uri.lastIndexOf('/') + 1);
}

function valueOf(known) {
  if (known.kind === 'secret') return known.set ? 'secret, set' : 'secret, not set';
  if ('status' in known) {
    return [known.status, known.error, 'data' in known ? written(known.data) : null].filter((part) => part != null).join(' · ');
  }
  if (known.hidden) return '(hidden)';
  if ('value' in known) return written(known.value);
  const rest = Object.entries(known).filter(([key]) => !['kind', 'in', 'keptBy'].includes(key));
  return rest.map(([key, value]) => `${key}: ${written(value)}`).join(', ');
}

function drawState() {
  const wanted = $('filter').value.trim().toLowerCase();
  const rows = $('state-rows');
  // An input someone is typing in keeps its text across a redraw.
  const typed = new Map([...rows.querySelectorAll('input')].map((input) => [input.dataset.name, input.value]));
  const focused = document.activeElement?.dataset?.name;
  rows.replaceChildren();
  const names = Object.keys(lastState).filter((name) => name.toLowerCase().includes(wanted));
  for (const name of names) {
    const known = lastState[name];
    const tr = document.createElement('tr');
    tr.append(cell(name, 'name'), cell(known.kind), cell(valueOf(known), 'value'));
    const where = cell(known.keptBy ? `kept by ${known.keptBy}` : shortFile(known.in ?? ''), 'where');
    where.title = known.in ?? '';
    tr.append(where);
    const actions = cell('', 'actions');
    if (['state', 'stored', 'field'].includes(known.kind)) {
      const input = document.createElement('input');
      input.placeholder = 'Dart value';
      input.setAttribute('aria-label', `A new value for ${name}, written as Dart`);
      input.dataset.name = name;
      input.value = typed.get(name) ?? '';
      const set = () => doing(async () => {
        if (!input.value.trim()) return;
        await quill.set(name, input.value);
        input.value = '';
        await refresh();
      });
      input.addEventListener('keydown', (event) => {
        if (event.key === 'Enter') set();
      });
      const go = document.createElement('button');
      go.type = 'button';
      go.textContent = 'Set';
      go.addEventListener('click', set);
      actions.append(input, ' ', go);
    }
    if (['resource', 'paged'].includes(known.kind)) {
      actions.append(button('Fetch again', async () => {
        await quill.reload(name);
        await refresh();
      }));
    }
    tr.append(actions);
    rows.append(tr);
  }
  if (focused) rows.querySelector(`input[data-name="${CSS.escape(focused)}"]`)?.focus();
  $('state-empty').hidden = Object.keys(lastState).length > 0;
}

function drawCalls(calls) {
  const rows = $('call-rows');
  rows.replaceChildren();
  for (const call of [...calls].reverse()) {
    const address = new URL(call.url);
    const failed = call.error != null || (call.status != null && call.status >= 400);
    const tr = document.createElement('tr');
    tr.append(
      cell(new Date(call.at).toLocaleTimeString(), 'quiet'),
      cell(`${call.method} ${address.pathname}${address.search}\n${address.host}`, 'value'),
      cell(call.waiting ? 'waiting' : `${call.status ?? 'failed'}`, failed ? 'bad' : ''),
      cell(call.ms == null ? '' : `${call.ms} ms`, 'end'),
      cell(call.error ?? '', failed ? 'bad' : ''),
    );
    rows.append(tr);
  }
  $('calls-empty').hidden = calls.length > 0;
}

function drawScreen(where, seen) {
  $('where').textContent = `At ${where.path ?? 'the first screen'}`;
  $('back').disabled = !where.canGoBack;
  const rows = $('screen-rows');
  rows.replaceChildren();
  for (const one of seen) {
    const tr = document.createElement('tr');
    const state = [
      one.value, one.hint ? `hint: ${one.hint}` : null,
      'checked' in one ? (one.checked ? 'checked' : 'not checked') : null,
      'on' in one ? (one.on ? 'on' : 'off') : null,
      one.selected ? 'selected' : null, one.disabled ? 'disabled' : null,
    ].filter((part) => part != null).join(' · ');
    tr.append(cell(one.role, 'quiet'), cell(one.label ?? ''), cell(state, 'value'));
    const actions = cell('', 'actions');
    if (one.role === 'field' && one.label) {
      const input = document.createElement('input');
      input.placeholder = 'Text to type';
      input.setAttribute('aria-label', `Text to type into ${one.label}`);
      actions.append(input, ' ', button('Type', async () => {
        await quill.enter(one.label, input.value);
        await refresh(true);
      }));
    } else if (one.tap && !one.disabled && one.label) {
      actions.append(button('Press', async () => {
        await quill.tap(one.label);
        await refresh(true);
      }));
    }
    tr.append(actions);
    rows.append(tr);
  }
}

// ---- Refreshing ------------------------------------------------------------

async function doing(work) {
  if (!quill || busy) return;
  busy = true;
  problem(null);
  try {
    await work();
  } catch (error) {
    problem(error instanceof QuillProblem ? error.message : `${error.message ?? error}`);
  } finally {
    busy = false;
  }
}

/** Reads what the open tab shows. `picture` also draws the screen again. */
async function refresh(picture = false) {
  if (!quill) return;
  if (showing === 'state') {
    lastState = (await quill.state()).state;
    drawState();
  } else if (showing === 'calls') {
    drawCalls(await quill.calls());
  } else if (showing === 'theme') {
    // Preen draws itself; there is nothing to read from the app.
  } else {
    drawScreen(await quill.where(), await quill.see());
    if (picture || !$('picture').src) $('picture').src = `data:image/png;base64,${await quill.picture()}`;
  }
}

$('refresh').addEventListener('click', () => doing(() => refresh(true)));
$('filter').addEventListener('input', drawState);
$('forget').addEventListener('click', () => doing(async () => {
  await quill.clearCalls();
  await refresh();
}));
$('back').addEventListener('click', () => doing(async () => {
  await quill.back();
  await refresh(true);
}));
$('go').addEventListener('submit', (event) => {
  event.preventDefault();
  doing(async () => {
    await quill.go($('path').value);
    await refresh(true);
  });
});

const tabs = ['state', 'calls', 'screen', 'theme'];
for (const name of tabs) {
  $(`tab-${name}`).addEventListener('click', () => {
    showing = name;
    for (const other of tabs) {
      $(`tab-${other}`).setAttribute('aria-selected', `${other === name}`);
      $(`panel-${other}`).hidden = other !== name;
    }
    doing(() => refresh(true));
  });
}

// Preen, the theme designer, with a switch that shows the theme on the app.
mountPreen($('preen'), {
  apply: (design) => doing(() => quill.theme(design)),
});

// While following, the open tab is read again every two seconds. The
// screen's picture is left alone: drawing it over and over would be heavy.
setInterval(() => {
  if ($('follow').checked && !document.hidden) doing(() => refresh(false));
}, 2000);

// ---- Starting --------------------------------------------------------------

if (query.get('uri')) {
  connect(query.get('uri'));
} else if (embedded) {
  $('status').textContent = 'Waiting for DevTools…';
  toDevTools('vmServiceConnection');
} else {
  $('connect').hidden = false;
}
