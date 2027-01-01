// Quill's client for a browser: talks to a running Featherline app over
// the Dart VM's service, as the `quill` command does. It has no
// dependencies and runs in a browser and in Node, where its test runs.
//
// Copyright 2026 The Featherline Authors. BSD 3-Clause; see LICENSE.

/** Something Quill could not do, with words for the person who asked. */
export class QuillProblem extends Error {}

/**
 * The web socket address of the VM service at `address`, which is any of
 * the addresses `flutter run` prints: the service's own, its web socket,
 * or the link to Flutter DevTools, which carries the service's address
 * inside it.
 */
export function serviceSocket(address) {
  let given = new URL(address.trim());
  const inside = given.searchParams.get('uri');
  if (inside) {
    given = new URL(inside);
  } else if (given.pathname.split('/').includes('devtools')) {
    given.pathname = given.pathname.slice(0, given.pathname.indexOf('/devtools')) + '/';
  }
  given.search = '';
  given.hash = '';
  if (given.protocol === 'ws:' || given.protocol === 'wss:') return given.toString();
  given.protocol = given.protocol === 'https:' ? 'wss:' : 'ws:';
  given.pathname = (given.pathname.endsWith('/') ? given.pathname : given.pathname + '/') + 'ws';
  return given.toString();
}

const stateTypes = ['Cell', 'Stored', 'Field', 'Computed', 'Resource', 'Paged', 'Resources', 'FormGroup', 'Scope', 'Api', 'Outbox'];
const isStateType = (type) => !!type && stateTypes.some((known) => type === known || type.startsWith(known + '<'));
const isPrivate = (name) => /password|passcode|secret|token(?!s)/i.test(name);
const literal = (text) => JSON.stringify(text).replaceAll('$', '\\$');
const wait = (ms) => new Promise((done) => setTimeout(done, ms));

const mostOfOne = 20;
const mostOpened = 150;

export class Quill {
  constructor(socket) {
    this.socket = socket;
    this.next = 1;
    this.waiting = new Map();
    this.handles = new Map();
    this.onClose = () => {};
    socket.addEventListener('message', (event) => {
      const message = JSON.parse(typeof event.data === 'string' ? event.data : '');
      const asked = this.waiting.get(message.id);
      if (!asked) return;
      this.waiting.delete(message.id);
      if (message.error) asked.fail(message.error);
      else asked.done(message.result);
    });
    socket.addEventListener('close', () => {
      for (const asked of this.waiting.values()) asked.fail({ message: 'The connection to the app closed.' });
      this.waiting.clear();
      this.onClose();
    });
  }

  /** Connects to the app whose VM service is at `address`. */
  static async connect(address, Socket = globalThis.WebSocket) {
    let socket;
    try {
      socket = new Socket(serviceSocket(address));
      await new Promise((done, fail) => {
        socket.addEventListener('open', done, { once: true });
        socket.addEventListener('error', () => fail(new Error('refused')), { once: true });
      });
    } catch (error) {
      throw new QuillProblem(`Could not reach an app at ${address}. Is \`flutter run\` still going?`);
    }
    const quill = new Quill(socket);
    await quill.load();
    return quill;
  }

  close() {
    this.socket.close();
  }

  rpc(method, params = {}) {
    const id = `${this.next++}`;
    return new Promise((done, fail) => {
      this.waiting.set(id, { done, fail });
      this.socket.send(JSON.stringify({ jsonrpc: '2.0', id, method, params }));
    });
  }

  async load() {
    const vm = await this.rpc('getVM');
    const isolates = vm.isolates ?? [];
    if (isolates.length === 0) throw new QuillProblem('The app has no running Dart code yet.');
    const main = isolates.find((one) => one.name === 'main') ?? isolates[0];
    this.isolate = main.id;
    let isolate = await this.rpc('getIsolate', { isolateId: this.isolate });
    for (let tries = 0; !isolate.rootLib && tries < 20; tries++) {
      await wait(250);
      isolate = await this.rpc('getIsolate', { isolateId: this.isolate });
    }
    this.libraries = new Map((isolate.libraries ?? []).map((one) => [one.uri, one.id]));
    const root = isolate.rootLib?.uri ?? '';
    this.prefix = root.startsWith('package:')
      ? `package:${root.slice('package:'.length).split('/')[0]}/`
      : root.slice(0, root.lastIndexOf('/') + 1);
    this.files = [...this.libraries.keys()].filter((uri) => uri.startsWith(this.prefix)).sort();
  }

  library(ending) {
    for (const [uri, id] of this.libraries) if (uri.endsWith(ending)) return id;
    throw new QuillProblem(`The app does not hold ${ending}. Quill needs Featherline 0.4.2 or later in the app, in a debug build.`);
  }
  get core() { return this.library('package:featherline/src/core/quill.dart'); }
  get screen() { return this.library('package:featherline/src/ui/quill.dart'); }
  get navigation() { return this.library('package:featherline/src/ui/screen.dart'); }
  get main() {
    return this.libraries.get(this.files.find((file) => file.endsWith('/main.dart')) ?? this.files[0]);
  }

  /** Whether the program Quill connected to is still the one running. */
  async stillThere() {
    try {
      const vm = await this.rpc('getVM', {});
      return (vm.isolates ?? []).some((one) => one.id === this.isolate);
    } catch (error) {
      return false;
    }
  }

  async evaluate(library, expression, scope) {
    let answer;
    try {
      answer = await this.rpc('evaluate', { isolateId: this.isolate, targetId: library, expression, ...(scope ? { scope } : {}) });
    } catch (error) {
      // After a hot restart the app is a new program: what Quill held of
      // the old one names nothing, and the failure says so in a long way.
      if (!(await this.stillThere())) {
        throw new QuillProblem('The app has restarted or stopped since Quill connected. Connect again.');
      }
      throw new QuillProblem(`The app could not run \`${expression}\`: ${error.data?.details ?? error.message}`);
    }
    if (answer.type === '@Error' || answer.type === 'Error') {
      throw new QuillProblem(`\`${expression}\` failed in the app: ${answer.message}`);
    }
    if (answer.type === 'Sentinel') {
      if (!(await this.stillThere())) {
        throw new QuillProblem('The app has restarted or stopped since Quill connected. Connect again.');
      }
      throw new QuillProblem(`\`${expression}\` gave no value.`);
    }
    return answer;
  }

  async text(value) {
    if (value.kind !== 'String') return value.valueAsString ?? value.class?.name ?? 'null';
    if (value.valueAsStringIsTruncated) {
      const whole = await this.rpc('getObject', { isolateId: this.isolate, objectId: value.id });
      return whole.valueAsString ?? '';
    }
    return value.valueAsString ?? '';
  }

  async json(library, expression, scope) {
    return JSON.parse(await this.text(await this.evaluate(library, expression, scope)));
  }

  /** Everything the app declares at the top level of its own files. */
  async declared() {
    const found = [];
    for (const uri of this.files) {
      const id = this.libraries.get(uri);
      const library = await this.rpc('getObject', { isolateId: this.isolate, objectId: id });
      for (const ref of library.variables ?? []) {
        const field = await this.rpc('getObject', { isolateId: this.isolate, objectId: ref.id });
        const value = field.staticValue;
        if (value?.type === '@Instance') {
          if (value.kind === 'PlainInstance') found.push({ name: ref.name, library: uri, libraryId: id, reference: value });
        } else if (isStateType(field.declaredType?.name)) {
          try {
            found.push({ name: ref.name, library: uri, libraryId: id, reference: await this.evaluate(id, ref.name) });
          } catch (error) {
            found.push({ name: ref.name, library: uri, libraryId: id, reference: null });
          }
        }
      }
    }
    return found;
  }

  async describeAll(ids) {
    if (ids.length === 0) return [];
    const scope = Object.fromEntries(ids.map((id, i) => [`x${i}`, id]));
    return this.json(this.core, `quillDescribeAll(<Object?>[${Object.keys(scope).join(', ')}])`, scope);
  }

  async kept() {
    let watch;
    try {
      watch = this.library('package:featherline/src/ui/watch.dart');
    } catch (error) {
      return [];
    }
    const list = await this.evaluate(watch, 'quillKept()');
    const whole = await this.rpc('getObject', { isolateId: this.isolate, objectId: list.id });
    const elements = whole.elements ?? [];
    const found = [];
    for (let i = 0; i + 2 < elements.length; i += 3) {
      const [name, owner, thing] = [elements[i], elements[i + 1], elements[i + 2]];
      if (thing?.kind === 'PlainInstance' && thing.id) {
        found.push({ name: name.valueAsString ?? '', owner: owner.valueAsString ?? '', reference: thing });
      }
    }
    return found;
  }

  isOurs(value) { return value.class?.library?.uri?.startsWith(this.prefix) ?? false; }
  static isCollection(value) { return ['List', 'Map', 'Set'].includes(value.kind); }
  static mayHoldState(value) {
    return value?.type === '@Instance' && !!value.id && (value.kind === 'PlainInstance' || Quill.isCollection(value));
  }

  async children(instance) {
    const whole = await this.rpc('getObject', { isolateId: this.isolate, objectId: instance.id, count: mostOfOne });
    const found = [];
    for (const field of whole.fields ?? []) {
      const name = typeof field.name === 'string' ? field.name : field.decl?.name;
      if (typeof name === 'string' && Quill.mayHoldState(field.value)) {
        found.push([`.${name.startsWith('_') ? name.slice(1) : name}`, field.value]);
      }
    }
    (whole.elements ?? []).slice(0, mostOfOne).forEach((value, i) => {
      if (Quill.mayHoldState(value)) found.push([`[${i}]`, value]);
    });
    (whole.associations ?? []).slice(0, mostOfOne).forEach((pair, i) => {
      if (Quill.mayHoldState(pair.value)) found.push([`[${pair.key?.valueAsString ?? i}]`, pair.value]);
    });
    return found;
  }

  /** The app's state by name, as the command's `state` gives it. */
  async state() {
    let level = [];
    const notReadYet = [];
    for (const named of await this.declared()) {
      if (!named.reference) notReadYet.push(named.name);
      else level.push({ name: named.name, where: { in: named.library }, reference: named.reference, libraryId: named.libraryId });
    }
    for (const kept of await this.kept()) {
      level.push({ name: kept.name, where: { keptBy: kept.owner }, reference: kept.reference });
    }
    this.handles.clear();
    const things = {};
    let opened = 0;
    for (let depth = 0; depth <= 3 && level.length > 0; depth++) {
      const described = await this.describeAll(level.map((entry) => entry.reference.id));
      const next = [];
      for (let i = 0; i < level.length; i++) {
        const { name, where, reference, libraryId } = level[i];
        const known = described[i];
        if (known) {
          const hidden = isPrivate(name) && typeof known.value === 'string' && known.value !== '';
          things[name] = { ...known, ...(hidden ? { value: '(hidden)', hidden: true } : {}), ...where };
          this.handles.set(name, { id: reference.id, libraryId: depth === 0 ? libraryId : undefined });
        } else if (depth < 3 && opened < mostOpened && (this.isOurs(reference) || (depth > 0 && Quill.isCollection(reference)))) {
          opened++;
          for (const [suffix, value] of await this.children(reference)) {
            next.push({ name: `${name}${suffix}`, where, reference: value });
          }
        }
      }
      level = next;
    }
    return { state: things, ...(notReadYet.length ? { notReadYet } : {}) };
  }

  calls() { return this.json(this.core, 'quillCalls()'); }
  clearCalls() { return this.json(this.core, 'quillClearCalls()'); }
  where() { return this.json(this.navigation, 'quillWhere()'); }

  async settle(ms = 400) {
    await this.evaluate(this.core, 'quillWake()');
    await wait(ms);
  }

  async see() {
    await this.evaluate(this.screen, 'quillLook()');
    await this.settle();
    return this.json(this.screen, 'quillSee()');
  }

  async act(expression) {
    await this.evaluate(this.screen, 'quillLook()');
    await this.settle();
    const done = await this.json(this.screen, expression);
    await this.settle();
    if (done && done.ok === false && !done.again) throw new QuillProblem(done.problem ?? 'The app could not do that.');
    return done;
  }

  tap(label) { return this.act(`quillTap(${literal(label)})`); }

  /** Swipes a finger across what is named `label`: left, right, up or down. */
  swipe(label, direction) { return this.gesture(`quillSwipe(${literal(label)}, ${literal(direction)})`); }
  /** Holds a finger on what is named `label`: a long press. */
  hold(label) { return this.gesture(`quillHold(${literal(label)})`); }
  /** Drags what is named `label` by so many pixels; with `held`, after resting on it. */
  drag(label, dx, dy, held = false) { return this.gesture(`quillDrag(${literal(label)}, ${Number(dx)}, ${Number(dy)}, ${held ? 'true' : 'false'})`); }
  /** Carries what is named `label`, held, and does not let go: look at it, then `letGo()`. Needs featherline 0.6.5 in the app. */
  carry(label, dx, dy) { return this.gesture(`quillDrag(${literal(label)}, ${Number(dx)}, ${Number(dy)}, true, true)`); }
  /** Lifts the finger `carry` left down. */
  letGo() { return this.gesture('quillLetGo()'); }
  /** A finger takes time: the app answers at once and says how long. */
  async gesture(expression) {
    let done;
    try {
      done = await this.act(expression);
    } catch (problem) {
      // An app from before 0.6.1 has no such function to run.
      if (/could not run|failed in the app/.test(problem.message)) {
        throw new QuillProblem(`${problem.message} (Swiping, holding and dragging need featherline 0.6.1 in the app.)`);
      }
      throw problem;
    }
    if (done && typeof done.takes === 'number') {
      await wait(done.takes + 300);
      await this.settle();
    }
    return done;
  }

  /** Raises the value named `label` a step: a stepper, a slider. */
  raise(label) { return this.step('quillRaise', label); }
  /** Lowers the value named `label` a step. */
  lower(label) { return this.step('quillLower', label); }
  async step(name, label) {
    try {
      return await this.act(`${name}(${literal(label)})`);
    } catch (problem) {
      // An app from before 0.6.1 has no such function to run.
      if (/could not run|failed in the app/.test(problem.message)) {
        throw new QuillProblem(`${problem.message} (Raising and lowering needs featherline 0.6.1 in the app.)`);
      }
      throw problem;
    }
  }

  async enter(label, text) {
    const ask = `quillEnter(${literal(label)}, ${literal(text)})`;
    const first = await this.act(ask);
    return first?.again ? this.act(ask) : first;
  }

  /** Scrolls the screen: `down` shows what is further down. */
  async scroll(direction) {
    try {
      return await this.act(`quillScroll(${literal(direction)})`);
    } catch (problem) {
      // An app from before 0.5.6 has no such function to run.
      if (/could not run|failed in the app/.test(problem.message)) {
        throw new QuillProblem(`The app could not scroll: ${problem.message} (An app older than featherline 0.5.6 cannot scroll for Quill at all.)`);
      }
      throw problem;
    }
  }

  /** Scrolls down, then up, until something named `label` is on screen. */
  async scrollTo(label) {
    for (const direction of ['down', 'up']) {
      let before = '';
      for (let tries = 0; tries < 40; tries++) {
        const screen = await this.see();
        if (screen.some((one) => `${one.label ?? ''}`.includes(label))) return { ok: true, label };
        const now = JSON.stringify(screen);
        if (now === before) break;
        before = now;
        try {
          await this.scroll(direction);
        } catch (problem) {
          if (/scrolls/.test(problem.message)) break;
          throw problem;
        }
      }
    }
    throw new QuillProblem(`Scrolled to both ends and found nothing named "${label}".`);
  }

  /**
   * Shows the app as on a phone set to `dark` or `light`, or `system` for
   * what the device says. Only this run of the app changes.
   */
  async look(look) {
    const value = { dark: 'Brightness.dark', light: 'Brightness.light', system: '' }[look];
    if (value === undefined) throw new QuillProblem(`The look is dark, light or system, not "${look}".`);
    await this.rpc('ext.flutter.brightnessOverride', { isolateId: this.isolate, value });
    await this.settle();
    return { look };
  }

  async go(path) {
    await this.evaluate(this.navigation, `quillGo(${literal(path)})`);
    await this.settle();
    return this.where();
  }

  async back() {
    await this.evaluate(this.navigation, 'quillBack()');
    await this.settle();
    return this.where();
  }

  async on(name, doing) {
    if (!this.handles.has(name)) await this.state();
    const handle = this.handles.get(name);
    if (!handle) throw new QuillProblem(`The app has no state called ${name}.`);
    if (handle.libraryId) {
      // As written in the file that declares it, so its own types are known.
      await this.evaluate(handle.libraryId, doing.replace('it.', `${name}.`));
    } else {
      await this.evaluate(this.main, doing, { it: handle.id });
    }
  }

  /** Sets the state called `name` to the value of `expression`, which is Dart. */
  async set(name, expression) {
    await this.on(name, `it.set(${expression})`);
    await this.settle();
  }

  /** Fetches the resource or list called `name` again. */
  async reload(name) {
    await this.on(name, 'it.reload()');
    await this.settle(800);
  }

  /**
   * Shows the app in a theme being designed: `{light, dark}`, each with
   * colour names as 0xAARRGGBB numbers and `radius` and `unit`. With null
   * the app goes back to its own theme.
   */
  async theme(design) {
    const done = await this.json(this.navigation, `quillTheme(${literal(JSON.stringify(design))})`);
    if (done !== true) throw new QuillProblem('The app could not take the theme. It needs Featherline 0.4.4 or later.');
    await this.settle(100);
  }

  /** A picture of the app's screen, as the base64 of a PNG. */
  async picture() {
    await this.evaluate(this.screen, 'quillPictureStart()');
    for (let tries = 0; tries < 40; tries++) {
      await wait(150);
      const answer = await this.json(this.screen, 'quillPictureResult()');
      if (answer?.png) return answer.png;
      if (answer?.problem) throw new QuillProblem(`The app could not take a picture of its screen: ${answer.problem}`);
    }
    throw new QuillProblem('The app did not finish a picture of its screen in six seconds.');
  }
}
