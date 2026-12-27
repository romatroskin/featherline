# The whole API in brief

Three primitives:

| Primitive | What it is | Example |
|---|---|---|
| `state(v)` | A value the UI reacts to | `final query = state('');` |
| `resource(fn)` | Async data with loading, error, retry, refresh. `paged(fn)` is the same for lists that load page by page. | `final todos = resource(fetchTodos);` |
| `screen(path, build)` | A destination with a path and examples | `final home = screen('/', homeView);` |

Supporting functions: `computed`, `effect`, `batch`, `untracked`,
`keep` (state for one screen or component), `shape` (JSON for your types), `stored` (state that survives restarts), `secret` (the same, encrypted),
`permission` (what the user has allowed), `queued` (writes that wait for
a connection), `notify` (local notifications),
`screenOf<A>` (a screen with one argument), `tabs`, `confirm`, `alert`,
`sheet`, `guard`, `example`, `back`, `scope` (the signed-in user),
`resetAll`, `api` and `stub` (a server and its stand-in),
`byLanguage` and `setLocale` for languages, `formatDate`, `formatNumber` and
`formatMoney` for values, and for
forms `field`, `form` and the rules `required`, `minLength`, `maxLength`,
`validEmail`, `pattern`, `rule`.

Components: `Page`, `Column`, `Row`, `Text`, `Input`, `Button`, `Check`,
`Switch`, `Choose`, `Segments`, `Select`, `DateInput`, `TimeInput`, `Slider`, `Stepper`, `Pager`, `Scroll`, `Tile`, `ListOf`, `DataTable`, `Message`, `Spinner`, `Grid`,
`Adaptive`, `Box`, `Icon`, `Image`. Your own are made with `Component`,
`Pressable`, `Box` and `Style`. Also `Watch` for a narrow
rebuild and `App` as the root.
