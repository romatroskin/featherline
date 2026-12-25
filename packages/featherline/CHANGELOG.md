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
* Building blocks for your own components: `Pressable`, `Box` and
  `Tokens.focusRing`.
* `Tokens.button` and `Tokens.input` restyle every button and field in one
  place.
* New components: `Switch`, `Choose` (one of a few options), `Icon` and
  `Image`. `Input` takes `lines:` for several lines and `kind:` for email,
  number, phone, URL and password fields.
* Hot reload: screen bodies are written as named functions, and texts as a
  function with `byLanguage`. The check tool reports an inline screen body.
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
