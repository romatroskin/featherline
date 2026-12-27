# The documentation site

The site at `featherline.puffpuff.dev`, built with
[Starlight](https://starlight.astro.build) and served by Cloudflare.

Its pages are not written here. `tool/content.mjs` builds them from the
Markdown in the repository: the framework's README is split into one page
per subject, and the guides, the tools' READMEs and the write-ups of the
agent runs become a page each. To change a page, change the document it
comes from; "Edit page" on the site leads there. Only the home page and
the start page are written by hand, in `pages/`.

A new `###` section in the framework's README shows up under "Project"
until `tool/content.mjs` is told which group it belongs to; the build
prints a warning naming it.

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
