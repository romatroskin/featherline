// Builds the site's pages from the Markdown in the repository, so the docs
// are written once: in the READMEs and guides, where the code is.
//
// The framework's README is split at its `###` headings into one page per
// subject; other documents become one page each. Each page is put in a
// group of the sidebar by the tables below. A README section no table
// names lands under "Project" with a warning, so nothing new goes missing.
import { cpSync, existsSync, mkdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { dirname, join, normalize, posix } from 'node:path';
import { fileURLToPath } from 'node:url';

const site = join(dirname(fileURLToPath(import.meta.url)), '..');
const repo = join(site, '..');
const out = join(site, 'src/content/docs');
const github = 'https://github.com/romatroskin/featherline/blob/main/';

/** Sections of packages/featherline/README.md, by the group they go in. */
const readmeGroups = {
  state: [
    'State',
    'Resources',
    'Lists that load page by page',
    'Lists in sections',
    'Different content in one scroll',
    'Scrolling a list to an item',
    'Forms',
    'How long state lives',
    'The signed-in user',
    'State that belongs to a screen or a component',
    'Saved state',
    'Secrets',
  ],
  screens: [
    'Screens and navigation',
    'Tabs',
    'Dialogs and sheets',
    'Guards',
    'Hot reload',
    'Wide screens',
    'A list beside its detail',
  ],
  components: [
    'Inputs',
    'Choosing from many, a date, or a time',
    'Carousels and strips of cards',
    'Pictures and icons',
    'Markdown',
    'Styles: any look, in one value',
    'Your own components',
    'Theming',
    'Motion',
    'Reaching raw Flutter',
  ],
  device: ['Shapes: JSON without writing it twice', 'Talking to a server', 'Working offline', 'Permissions', 'Notifications'],
  languages: ['Languages', 'Dates, numbers and money'],
  check: ['Examples and the check tool'],
};

/** Whole documents, and `##` sections of documents, that become a page. */
const documents = [
  { from: 'packages/featherline_check/README.md', group: 'check', title: 'The check tool', until: '## Licence', order: 2 },
  { from: 'packages/featherline_check/README.md', section: 'Pictures of every screen', group: 'check', order: 3 },
  { from: 'packages/featherline_check/README.md', section: 'Keeping the rules of the guide', group: 'check', order: 4 },
  { from: 'packages/featherline_check/README.md', section: 'A map of the app', group: 'check', order: 5 },
  { from: 'packages/featherline_check/README.md', section: 'Checking the platform files', group: 'check', order: 6 },
  { from: 'packages/featherline_plume/README.md', group: 'check', title: 'Plume, the gallery', until: '## Licence', order: 7 },
  { from: 'packages/featherline_notifications/README.md', group: 'device', title: 'Notifications on the device', until: '## Licence', order: 20 },
  { from: 'packages/featherline/AGENTS.md', group: 'agents', title: 'The agent guide', order: 1 },
  { from: 'docs/agent-runs/star.md', group: 'agents', order: 2 },
  { from: 'docs/agent-runs/migrate.md', group: 'agents', order: 3 },
  { from: 'MIGRATING.md', group: 'moving', title: 'Moving an app to Featherline', order: 1 },
  { from: 'packages/featherline_check/README.md', section: 'Sizing a move from another stack', group: 'moving', order: 2 },
  { from: 'examples/compare/README.md', group: 'moving', order: 3 },
  { from: 'packages/featherline/README.md', section: 'Known gaps in this version', group: 'project', title: 'Known gaps', order: 1 },
  { from: 'DESIGN.md', group: 'project', title: 'Why it looks this way', order: 2 },
];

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

/** Points links that lead into the repository at GitHub, since the site holds only some of its files. */
function relink(body, from) {
  return body.replace(/\]\((?!https?:|#|mailto:|\/)([^)\s]+)\)/g, (_, target) => {
    const [path, anchor] = target.split('#');
    const full = posix.normalize(posix.join(posix.dirname(from), path));
    return `](${github}${full}${anchor ? '#' + anchor : ''})`;
  });
}

/** Raises headings so that a page cut from deep in a document starts at `##`. */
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
    .find((p) => p && !/^[`|#>*\-!\[]/.test(p) && !p.startsWith('```'));
  if (!paragraph) return undefined;
  const plain = paragraph.replace(/\s+/g, ' ').replace(/\[([^\]]+)\]\([^)]+\)/g, '$1').replace(/[`*]/g, '');
  const end = plain.search(/\.(\s|$)/);
  return (end > 0 ? plain.slice(0, end + 1) : plain).slice(0, 200);
}

const written = new Set();
function page(group, title, body, order, from) {
  const path = join(out, group, slug(title) + '.md');
  if (written.has(path)) throw new Error(`Two pages would be written to ${path}`);
  written.add(path);
  mkdirSync(dirname(path), { recursive: true });
  const description = firstSentence(body);
  const front = [
    '---',
    `title: ${JSON.stringify(title)}`,
    ...(description ? [`description: ${JSON.stringify(description)}`] : []),
    'sidebar:',
    `  order: ${order}`,
    `editUrl: ${JSON.stringify(github.replace('/blob/', '/edit/') + from)}`,
    '---',
    '',
  ].join('\n');
  writeFileSync(path, front + relink(body, from));
}

rmSync(out, { recursive: true, force: true });
mkdirSync(out, { recursive: true });

// The pages written by hand.
cpSync(join(site, 'pages'), out, { recursive: true });

// The framework's README, one page per subject.
const readmePath = 'packages/featherline/README.md';
const readme = read(readmePath);
const api = sections(readme, 2).find(([title]) => title === 'The whole API')[1];
const overview = api.split(/^### /m)[0];
page('', 'The whole API in brief', overview, 2, readmePath);
renameOverview();

const placed = new Map();
for (const [group, titles] of Object.entries(readmeGroups)) {
  titles.forEach((title, index) => placed.set(title, [group, index + 1]));
}
for (const [title, body] of sections(api, 3)) {
  const [group, order] = placed.get(title) ?? ['project', 50];
  if (!placed.has(title)) {
    console.warn(`content: the README section "${title}" is in no group of tool/content.mjs; put under Project.`);
  }
  placed.delete(title);
  page(group, title, raise(body, 2), order, readmePath);
}
for (const missing of placed.keys()) {
  console.warn(`content: tool/content.mjs names a README section that is gone: "${missing}".`);
}

// Other documents.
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
  page(doc.group, title, body, doc.order, doc.from);
}

// For agents: the guide as plain text, where tools look for it.
const guide = read('packages/featherline/AGENTS.md');
mkdirSync(join(site, 'public'), { recursive: true });
writeFileSync(join(site, 'public/agents.md'), guide);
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
    '- [Known gaps](https://featherline.puffpuff.dev/project/known-gaps/)',
    '',
  ].join('\n'),
);

console.log(`content: ${written.size} pages written to src/content/docs.`);

/** The overview sits at /overview, beside /start, not in a group. */
function renameOverview() {
  const from = join(out, 'the-whole-api-in-brief.md');
  const to = join(out, 'overview.md');
  writeFileSync(to, readFileSync(from));
  rmSync(from);
}
