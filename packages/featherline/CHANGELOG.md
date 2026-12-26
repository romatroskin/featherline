# Changelog

## 0.3.0

* Saved state: `stored('key', initial)` is state that is saved when it
  changes and restored on the next start. `App` opens the device's storage
  by itself; tests and previews stay in memory.
* Secrets: `secret('token')` is text kept in the keychain on iOS and macOS
  and in encrypted storage on Android.
* Permissions: `permission(.camera)` is state that says where the app
  stands, with `request()` and `openSettings()`.
* Offline: `resource(..., cache: 'name')` keeps the last value for the next
  start, and `queued` declares writes that wait for a connection. `outbox`
  says how many are waiting.
* Notifications: `notify`, `cancelNotice`, `scheduledNotices`. The device
  side is in the `featherline_notifications` package.
* Serialization: `shape` describes a type once for writing and reading
  JSON, with `listOf`, `mapOf`, `date`, `decimal` and `oneOf`. `stored`,
  `resource` and `queued` take `shape:`.
* Your own components: `Component` (a class with one `build()` method),
  `Pressable`, `Box`, and `tokens` while building.
* `Style`: one value for any look, with different looks while hovered,
  pressed, focused, selected, invalid or disabled. `Tokens.styles` restyles
  the built-in components; `Button` and `Input` take `style:`.
* `keep` gives a screen or a component state of its own that is let go when
  it closes.
* `tabs` for a tabbed home screen; `confirm`, `alert` and `sheet` for
  dialogs and sheets.
* `scope` declares what belongs to the signed-in user: fetched only while
  signed in, and reset on sign-out. `resetAll` for a one-off reset.
* `paged` takes `cache:`; `resource` and `paged` take `when:`.
* New components: `Switch`, `Choose` (one of a few options), `Icon` and
  `Image`. `Input` takes `lines:` for several lines and `kind:` for email,
  number, phone, URL and password fields.
* Hot reload: screen bodies are written as named functions, and texts as a
  function with `byLanguage`. The check tool reports an inline screen body.
* `Box(center:)`, `Pressable(selected:)`, `ListOf(header:)`,
  `paged.list(header:, where:)`, `Image(radius:)`, `Disposable`.
* `shape` reaches into nested JSON with dotted names; `present`.
* `screenOf(fromPath:, toPath:)` for paths with several parameters.
* `Pager`: items swiped through sideways that snap into place, for a
  carousel or a strip of cards, with dots, a peek of the next item, and
  arrows where there is a mouse.
* A page's Back is an arrow beside the title. `paged.showEnd()` scrolls
  a list to its end, for something the user has just added there.
* A page's Back is an arrow beside the title. `reveal<T>()` asks a list to scroll
  to any of its items or its end, also rows not built yet; a paged list
  has `show(item)` and `showEnd()`.
* The device's status bar and Android's navigation bar follow the theme,
  so the clock and battery show on a light background.
* `Select` (one of many, in a sheet) and `DateInput` (a calendar that
  follows the language), with `calendarWeeks` and friends in the core.
* `Input` has selection handles and a menu with Cut, Copy, Paste and
  Select all, drawn in the app's colours, on every platform.
* `queued(onRejected:)` tells the app when the server refuses a write, so
  it can put back what it showed.
* `Row(wrap: true)` puts children that do not fit on further lines.
* `Markdown` shows markdown text in the app's type and colours;
  `parseMarkdown` and `plainText` read it without any UI.
* `api` declares a server: typed calls through shapes, errors that the
  outbox and resources understand, paging, and `stub`, a stand-in server
  for examples and tests.
* `ListOf` rows follow the state they read.
* Text in a `Row` wraps instead of overflowing.

## 0.2.0

First release.

* State: `state`, `computed`, `effect`, `batch`, and a journal that undoes changes.
* Async data: `resource`, and `paged` for lists that load page by page.
* Screens: `screen`, `screenOf`, typed navigation, deep links, guards, examples with walk-through steps.
* Forms: `field`, `form` and validation rules.
* Languages: `localized`, `setLocale`, built-in English and Spanish texts, right-to-left layout.
* Components: `Page`, `Column`, `Row`, `Text`, `Input`, `Button`, `Check`, `Tile`, `ListOf`, `Message`, `Spinner`.
* Design tokens with light and dark themes and a readable content width on wide screens.
* `Preview`, for showing one screen outside its app.
