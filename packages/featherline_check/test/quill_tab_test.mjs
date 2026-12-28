// Runs the browser client of Quill's tab against a live program, in Node.
// Started by quill_test.dart with the program's address; exits with 1 and
// a message when something is not as it should be.
import assert from 'node:assert/strict';

import { Quill, QuillProblem, serviceSocket } from '../extension/devtools/build/quill_client.js';

assert.equal(serviceSocket('http://127.0.0.1:53211/AbCd=/'), 'ws://127.0.0.1:53211/AbCd=/ws');
assert.equal(serviceSocket('http://127.0.0.1:53211/AbCd='), 'ws://127.0.0.1:53211/AbCd=/ws');

const quill = await Quill.connect(process.argv[2]);
try {
  let { state } = await quill.state();
  // The Dart tests before this one may have changed the period.
  assert.ok(['week', 'month'].includes(state.period.value));
  assert.equal(state.doubled.kind, 'computed');
  assert.equal(state.roasts.status, 'ready');
  assert.equal(state['board.counts[closed]'].value, 1);
  assert.equal(state['board.tabs[0].query'].value, 'heron');
  assert.deepEqual(state.favourite.value, { name: 'Kestrel', kilos: 22 });

  // Nothing that should stay private is in what the page would show.
  assert.equal(state.session.kind, 'secret');
  assert.equal(state.session.set, true);
  assert.equal(state.tokenField.value, '(hidden)');
  const everything = JSON.stringify(state);
  assert.ok(!everything.includes('ghp_do_not_print_me'));
  assert.ok(!everything.includes('typed-but-private'));

  await quill.set('filters.onlyDark', 'true');
  await quill.set('board.counts[closed]', '5');
  ({ state } = await quill.state());
  assert.equal(state['filters.onlyDark'].value, true);
  assert.equal(state['board.counts[closed]'].value, 5);

  const before = (await quill.calls()).length;
  await quill.reload('roasts');
  const calls = await quill.calls();
  assert.equal(calls.length, before + 1);
  assert.equal(calls.at(-1).status, 200);

  await assert.rejects(quill.set('period', "'not a period'"), QuillProblem);
  await assert.rejects(quill.set('nothing', '1'), QuillProblem);
  console.log('QUILL_TAB_OK');
} finally {
  quill.close();
}
