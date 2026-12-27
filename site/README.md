# The documentation site

The site at `featherline.puffpuff.dev`, built with
[Starlight](https://starlight.astro.build) and served by Cloudflare.

Its pages are not written here. `tool/content.mjs` builds them from the
Markdown in the repository: every file under `docs/` is a page, and the
agent guide, the migration guide, the tools' READMEs, the comparison and
the changelog are brought in as pages too. To change a page, change the
file it comes from; "Edit page" on the site leads there. Only the home
page and the start page are written by hand, in `pages/`.

A new file under `docs/` shows up last in its group until
`tool/content.mjs` is told where it goes; the build prints a warning
naming it. Links between documents are written as relative paths, so
they work on GitHub, and are turned into site addresses by the build.

## Run it

Needs Node 22.

```sh
cd site
npm install
npm run dev        # http://localhost:4321, rebuilt as pages/ changes
npm run build      # into dist/
```

After editing a README or a guide, run `npm run content` (or restart
`npm run dev`) to see it.

## Deploy it

The site is static files served by a Cloudflare Worker with no code of
its own (`wrangler.jsonc`).

**From a computer, once or any time:**

```sh
npx wrangler login
npm run deploy
```

**On every merge to main**, set up in the Cloudflare dashboard under
Workers & Pages, Create, Import a repository:

| Setting | Value |
|---|---|
| Repository | `romatroskin/featherline`, branch `main` |
| Root directory | `site` |
| Build command | `npm run build` |
| Deploy command | `npx wrangler deploy` |

The address `featherline.puffpuff.dev` is named in `wrangler.jsonc`, so
the first deploy creates its DNS record and certificate, as long as
`puffpuff.dev` is a zone in the same Cloudflare account.

Also served, for tools and agents: `/agents.md` (the agent guide as
plain Markdown) and `/llms.txt`.

## The mark and the share picture

`brand/featherline-mark.svg` is the feather. `src/assets/logo-*.svg` are
the same mark for the site's header in light and dark, and
`public/favicon.svg` the one in a browser tab. `public/og.png` is the
picture shown when a link is shared; it is a screenshot of
`brand/og.html` at 1200 by 630:

```sh
google-chrome --headless=new --hide-scrollbars --window-size=1200,630 \
  --screenshot=public/og.png "file://$PWD/brand/og.html"
```

