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
      logo: { light: './src/assets/logo-light.svg', dark: './src/assets/logo-dark.svg' },
      head: [
        // The picture shown when a link to the site is shared. Drawn from brand/og.html.
        { tag: 'meta', attrs: { property: 'og:image', content: 'https://featherline.puffpuff.dev/og.png' } },
        { tag: 'meta', attrs: { property: 'og:image:width', content: '1200' } },
        { tag: 'meta', attrs: { property: 'og:image:height', content: '630' } },
        { tag: 'meta', attrs: { name: 'twitter:card', content: 'summary_large_image' } },
        { tag: 'meta', attrs: { name: 'twitter:image', content: 'https://featherline.puffpuff.dev/og.png' } },
      ],
      customCss: ['./src/styles/custom.css'],
      social: [{ icon: 'github', label: 'GitHub', href: 'https://github.com/romatroskin/featherline' }],
      lastUpdated: false,
      pagefind: true,
      sidebar: [
        { label: 'Start', items: ['start', 'tutorial', 'gallery', 'overview', 'project-structure'] },
        { label: 'Tools', items: [{ label: 'Preen: design a theme', link: '/preen/' }] },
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
