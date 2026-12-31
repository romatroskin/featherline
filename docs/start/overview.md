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
a connection), `notify` (local notifications), `push` (messages from a
server, with `usePush` to say who delivers them),
`screenOf<A>` (a screen with one argument), `tabs`, `confirm`, `alert`,
`sheet`, `guard`, `example`, `back`, `scope` (the signed-in user),
`resetAll`, `api` and `stub` (a server and its stand-in),
`byLanguage` and `setLocale` for languages, `formatDate`, `formatNumber` and
`formatMoney` for values, and for
forms `field`, `form` and the rules `required`, `minLength`, `maxLength`,
`validEmail`, `pattern`, `rule`.

Components: `Page`, `Column`, `Row`, `Text`, `Input`, `Button`, `Check`,
`Switch`, `Choose`, `Segments`, `Select`, `DateInput`, `TimeInput`, `Slider`, `Stepper`, `Pager`, `Scroll`, `Tile`, `ListOf`, `DataTable`, `Message`, `Spinner`, `Grid`,
`Adaptive`, `Box`, `Layers`, `Icon`, `Image`, `Markdown`, `Tooltip`, `Menu`,
`Swipe`, `Badge`, `Avatar`, `Callout`, `Accordion`, `Unfold`, `Progress`,
`Ring`, `Skeleton`.

Your own are made with `Component`, `Box` and `Style`, and these parts:
`Pressable` (touch, keyboard and screen reader), `Layers` (things on top of each other), `Motion` (movement said as
poses), `TextLook` (text styles of your own), `Anchored` (a panel that
floats beside a control), `Animated` (a number that eases), `Pull` (a
number that follows a finger) and `Draw` (a canvas in the theme's
colours). Also `Watch` for a narrow rebuild and `App` as the root.
