// The documentation site. Its pages are generated from the Markdown in the
// repository by tool/content.mjs; only the home and start pages are written
// here, in pages/.
import starlight from '@astrojs/starlight';
import { defineConfig } from 'astro/config';

const group = (label, directory) => ({ label, items: [{ autogenerate: { directory } }] });

export default defineConfig({
  site: 'https://featherline.puffpuff.dev',
  integrations: [
    starlight({
      title: 'Featherline',
      description:
        'A small, declarative layer on top of Flutter. Whole apps with little code, one way to do each thing, and a tool that says what is wrong.',
      favicon: '/favicon.svg',
      customCss: ['./src/styles/custom.css'],
      social: [{ icon: 'github', label: 'GitHub', href: 'https://github.com/romatroskin/featherline' }],
      lastUpdated: false,
      pagefind: true,
      sidebar: [
        { label: 'Start', items: ['start', 'tutorial', 'gallery', 'overview', 'project-structure'] },
        group('State and data', 'state'),
        group('Screens', 'screens'),
        group('Components', 'components'),
        group('Server and device', 'device'),
        group('Languages', 'languages'),
        group('Testing and checking', 'check'),
        group('For AI agents', 'agents'),
        group('Moving an existing app', 'moving'),
        group('Project', 'project'),
      ],
    }),
  ],
});
