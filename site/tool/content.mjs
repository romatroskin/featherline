// Builds the site's pages from the Markdown in the repository, so the docs
// are written once, where the code is.
//
// docs/<group>/<page>.md is the manual: one file per page, its title the
// file's `# ` heading. The lists below give each group its order; a file
// they do not name goes last, with a warning. Documents that live beside
// the code they describe (the agent guide, the tools' READMEs, the
// comparison) are brought in as pages too.
import { cpSync, existsSync, mkdirSync, readdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { dirname, join, posix } from 'node:path';
import { fileURLToPath } from 'node:url';

const site = join(dirname(fileURLToPath(import.meta.url)), '..');
const repo = join(site, '..');
const out = join(site, 'src/content/docs');
const github = 'https://github.com/romatroskin/featherline/blob/main/';

/** The pages of each group of docs/, in the order of the sidebar. */
const order = {
  start: ['tutorial', 'overview', 'project-structure'],
  state: [
    'state',
    'resources',
    'lists-that-load-page-by-page',
    'lists-in-sections',
    'different-content-in-one-scroll',
    'scrolling-a-list-to-an-item',
    'lists-put-in-order-by-hand',
    'forms',
    'how-long-state-lives',
    'the-signed-in-user',
    'state-that-belongs-to-a-screen-or-a-component',
    'saved-state',
    'secrets',
  ],
  screens: ['screens-and-navigation', 'tabs', 'dialogs-and-sheets', 'guards', 'hot-reload', 'wide-screens', 'a-list-beside-its-detail'],
  components: [
    'layout',
    'text-buttons-and-rows',
    'inputs',
    'choosing-from-many-a-date-or-a-time',
    'sliders-and-steppers',
    'tables',
    'carousels-and-strips-of-cards',
    'tooltips-and-menus',
    'badges-avatars-and-callouts',
    'swipe-and-drag',
    'drawing',
    'pictures-and-icons',
    'markdown',
    'theming',
    'styles-any-look-in-one-value',
    'your-own-components',
    'cookbook',
    'motion',
    'reaching-raw-flutter',
  ],
  device: ['shapes-json-without-writing-it-twice', 'talking-to-a-server', 'working-offline', 'permissions', 'notifications', 'push-notifications'],
  languages: ['languages', 'dates-numbers-and-money'],
  check: ['testing', 'examples-and-the-check-tool', 'quill', 'accessibility'],
  project: ['is-it-right-for-your-app', 'performance', 'faq', 'web-pages', 'primitives', 'known-gaps', 'roadmap'],
};

/** Documents kept beside the code they describe, and `##` sections of them, that become a page. */
const documents = [
  { from: 'packages/featherline_check/README.md', group: 'check', title: 'The check tool', until: '## Licence', order: 20 },
  { from: 'packages/featherline_check/README.md', section: 'Pictures of every screen', group: 'check', order: 21 },
  { from: 'packages/featherline_check/README.md', section: 'Checking a component of your own', group: 'check', order: 21.5 },
  { from: 'packages/featherline_check/README.md', section: 'Keeping the rules of the guide', group: 'check', order: 22 },
  { from: 'packages/featherline_check/README.md', section: 'A map of the app', group: 'check', order: 23 },
  { from: 'packages/featherline_check/README.md', section: 'Checking the platform files', group: 'check', order: 26 },
  { from: 'packages/featherline_plume/README.md', group: 'check', title: 'Plume, the gallery', until: '## Licence', order: 25 },
  { from: 'packages/featherline_notifications/README.md', group: 'device', title: 'Notifications on the device', until: '## Licence', order: 20 },
  { from: 'packages/featherline_background/README.md', group: 'device', title: 'Work in the background', order: 21 },
  { from: 'packages/featherline/AGENTS.md', group: 'agents', title: 'The agent guide', order: 1 },
  { from: 'docs/agent-runs/star.md', group: 'agents', order: 2 },
  { from: 'docs/agent-runs/migrate.md', group: 'agents', order: 3 },
  { from: 'docs/agent-runs/quill.md', group: 'agents', order: 4 },
  { from: 'MIGRATING.md', group: 'moving', title: 'Moving an app to Featherline', order: 1 },
  { from: 'packages/featherline_check/README.md', section: 'Sizing a move from another stack', group: 'moving', order: 2 },
  { from: 'examples/compare/README.md', group: 'moving', order: 3 },
];

/** Where a file of the repository is on the site, for links between pages. Filled as pages are written. */
const address = new Map();

const slug = (text) =>
  text
    .toLowerCase()
    .replace(/[`'’]/g, '')
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-+|-+$/g, '');

const read = (path) => readFileSync(join(repo, path), 'utf8');

/** Cuts [text] at its headings of [level], giving [title, body] pairs. Headings inside code are left alone. */
function sections(text, level) {
  const mark = '#'.repeat(level) + ' ';
  const found = [];
  let current = null;
  let inCode = false;
  for (const line of text.split('\n')) {
    if (line.startsWith('```')) inCode = !inCode;
    const higher = !inCode && /^#{1,6} /.test(line) && line.indexOf(' ') < level;
    if (!inCode && line.startsWith(mark)) {
      current = { title: line.slice(mark.length).trim(), lines: [] };
      found.push(current);
    } else if (higher) {
      current = null;
    } else if (current) {
      current.lines.push(line);
    }
  }
  return found.map((s) => [s.title, s.lines.join('\n').trim() + '\n']);
}

/**
 * Rewrites links that lead to files of the repository: to the page on the
 * site when the file is one, and to GitHub otherwise.
 */
function relink(body, from) {
  return body.replace(/\]\((?!https?:|#|mailto:|\/)([^)\s]+)\)/g, (_, target) => {
    const [path, anchor] = target.split('#');
    const full = posix.normalize(posix.join(posix.dirname(from), path));
    const here = address.get(full);
    return `](${here ?? github + full}${anchor && !here ? '#' + anchor : ''})`;
  });
}

/** Raises headings so that a page cut from inside a document starts at `##`. */
function raise(body, by) {
  if (by <= 0) return body;
  let inCode = false;
  return body
    .split('\n')
    .map((line) => {
      if (line.startsWith('```')) inCode = !inCode;
      return !inCode && /^#{3,6} /.test(line) ? line.slice(by) : line;
    })
    .join('\n');
}

function firstSentence(body) {
  const paragraph = body
    .split('\n\n')
    .map((p) => p.trim())
    .find((p) => p && !/^[`|#>*\-!\[]/.test(p));
  if (!paragraph) return undefined;
  const plain = paragraph.replace(/\s+/g, ' ').replace(/\[([^\]]+)\]\([^)]+\)/g, '$1').replace(/[`*]/g, '');
  const end = plain.search(/\.(\s|$)/);
  return (end > 0 ? plain.slice(0, end + 1) : plain).slice(0, 200);
}

/** The pages to write, gathered first so that links between them can be resolved. */
const pages = [];
function page(group, name, title, body, at, from) {
  const path = posix.join(group, name);
  if (pages.some((p) => p.path === path)) throw new Error(`Two pages would be written to ${path}`);
  pages.push({ path, title, body, at, from });
  return `/${path}/`;
}

// The manual: docs/<group>/<page>.md.
for (const [group, names] of Object.entries(order)) {
  const folder = join(repo, 'docs', group);
  const files = existsSync(folder) ? readdirSync(folder).filter((f) => f.endsWith('.md')).map((f) => f.slice(0, -3)) : [];
  for (const name of names.filter((n) => !files.includes(n))) {
    console.warn(`content: tool/content.mjs names docs/${group}/${name}.md, which is not there.`);
  }
  for (const name of files) {
    const from = `docs/${group}/${name}.md`;
    const text = read(from);
    const heading = text.match(/^# (.+)$/m);
    let at = names.indexOf(name) + 1;
    if (at === 0) {
      console.warn(`content: ${from} is not in the order of tool/content.mjs; put last in its group.`);
      at = 90;
    }
    const where = group === 'start' ? page('', name, heading?.[1].trim() ?? name, text.replace(/^# .+\n/m, ''), at + 1, from) : page(group, name, heading?.[1].trim() ?? name, text.replace(/^# .+\n/m, ''), at, from);
    address.set(from, where);
  }
}
address.set('site/pages/start.md', '/start/');

// Documents beside the code.
for (const doc of documents) {
  if (!existsSync(join(repo, doc.from))) {
    console.warn(`content: ${doc.from} is missing.`);
    continue;
  }
  const text = read(doc.from);
  let title = doc.title;
  let body;
  if (doc.section) {
    const found = sections(text, 2).find(([name]) => name === doc.section);
    if (!found) {
      console.warn(`content: ${doc.from} has no section "${doc.section}".`);
      continue;
    }
    title ??= found[0];
    body = raise(found[1], 1);
  } else {
    const heading = text.match(/^# (.+)$/m);
    title ??= heading ? heading[1].trim() : doc.from;
    body = text.replace(/^# .+\n/m, '');
    if (doc.until) {
      const stop = body.indexOf('\n' + doc.until);
      if (stop >= 0) {
        // Sections after the stop that are pages of their own are left out; the rest is kept.
        const own = new Set(documents.filter((d) => d.from === doc.from && d.section).map((d) => d.section));
        const rest = sections(body.slice(stop), 2)
          .filter(([name]) => name !== doc.until.replace(/^#+ /, '') && !own.has(name))
          .map(([name, part]) => `## ${name}\n\n${part}`)
          .join('\n');
        body = body.slice(0, stop) + '\n' + rest;
      }
    }
  }
  const where = page(doc.group, slug(title), title, body, doc.order, doc.from);
  if (!doc.section && !address.has(doc.from)) address.set(doc.from, where);
}

// What changed: what waits for the next release, then the releases so far.
{
  const waiting = [];
  for (const pkg of ['featherline', 'featherline_background', 'featherline_check', 'featherline_notifications', 'featherline_plume']) {
    const folder = join(repo, 'packages', pkg, 'changes');
    if (!existsSync(folder)) continue;
    for (const file of readdirSync(folder).sort()) {
      if (file.endsWith('.md') && file !== 'README.md') waiting.push(read(`packages/${pkg}/changes/${file}`).trim());
    }
  }
  const released = read('packages/featherline/CHANGELOG.md').replace(/^# .+\n/m, '').trim();
  const body = [
    'What changed in each version of the framework.',
    '',
    ...(waiting.length ? ['## Not yet released', '', waiting.join('\n'), ''] : []),
    released,
    '',
  ].join('\n');
  page('project', 'changelog', 'Changelog', body, 10, 'packages/featherline/CHANGELOG.md');
}

rmSync(out, { recursive: true, force: true });
mkdirSync(out, { recursive: true });
cpSync(join(site, 'pages'), out, { recursive: true });
for (const p of pages) {
  const file = join(out, p.path + '.md');
  mkdirSync(dirname(file), { recursive: true });
  const description = firstSentence(p.body);
  const front = [
    '---',
    `title: ${JSON.stringify(p.title)}`,
    ...(description ? [`description: ${JSON.stringify(description)}`] : []),
    'sidebar:',
    `  order: ${p.at}`,
    `editUrl: ${JSON.stringify(github.replace('/blob/', '/edit/') + p.from)}`,
    '---',
    '',
  ].join('\n');
  writeFileSync(file, front + relink(p.body, p.from));
}

// Preen, the theme designer, is plain files kept with the tools; the site
// serves the same ones at /preen/.
const preenFrom = join(repo, 'packages/featherline_check/extension/devtools/build');
const preenTo = join(site, 'public/preen');
rmSync(preenTo, { recursive: true, force: true });
mkdirSync(preenTo, { recursive: true });
cpSync(join(preenFrom, 'preen.html'), join(preenTo, 'index.html'));
for (const file of ['preen.js', 'preen_ui.js', 'quill.css']) cpSync(join(preenFrom, file), join(preenTo, file));

// For agents: the guide as plain text, where tools look for it.
mkdirSync(join(site, 'public'), { recursive: true });
writeFileSync(join(site, 'public/agents.md'), read('packages/featherline/AGENTS.md'));
writeFileSync(
  join(site, 'public/llms.txt'),
  [
    '# Featherline',
    '',
    '> A small, declarative layer on top of Flutter. Whole apps with little code, one way to do each thing, and a tool that says what is wrong.',
    '',
    '## For an agent building or changing a Featherline app',
    '',
    '- [The agent guide](https://featherline.puffpuff.dev/agents.md): the loop, where code goes, the rules, and a recipe for each common task. Read this first.',
    '- [Moving an existing app](https://featherline.puffpuff.dev/moving/moving-an-app-to-featherline/): from Riverpod, Bloc, dio, go_router and Material.',
    '',
    '## Reference',
    '',
    '- [The whole API in brief](https://featherline.puffpuff.dev/overview/)',
    '- [Testing an app](https://featherline.puffpuff.dev/check/testing/)',
    '- [Known gaps](https://featherline.puffpuff.dev/project/known-gaps/)',
    '',
  ].join('\n'),
);

console.log(`content: ${pages.length} pages written to src/content/docs.`);
