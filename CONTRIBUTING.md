# Contributing to Featherline

Thanks for helping. This page says how the repository works and what a
change needs before it can be merged.

Taking part is under the [code of conduct](CODE_OF_CONDUCT.md). Security
problems are reported privately: see [SECURITY.md](SECURITY.md).

## Set up

You need Flutter 3.50.4 (pinned in `.fvmrc`; with [fvm](https://fvm.app) put
`fvm` in front of the commands below).

```sh
flutter pub get                 # once, at the repository root
dart run melos run analyze      # must report no issues
dart run melos run test         # every package's tests
dart run melos run check        # the check tool on the example app
```

To see the example app in Plume, the gallery:

```sh
cd examples/todo
flutter run -t lib/plume.dart
```

## Where things are

Read these first; they are short.

* [`README.md`](README.md): the layout of the repository.
* [`DESIGN.md`](DESIGN.md): why the API looks the way it does. A change that
  goes against a decision recorded there needs to argue the decision, not
  only the code.
* [`STATUS.md`](STATUS.md): what is built, what has been run and what has
  not.

## What a change needs

1. **Tests.** Logic gets a test in `packages/featherline/test/core_test.dart`
   or a file beside it. Anything on screen gets a widget test. A new
   component or screen state gets an example, so the check tool covers it.
2. **No analyzer issues**, and all three Melos scripts passing.
3. **Docs in the same change.** The page under `docs/` if the API changed
   (the website is built from those files), the agent guide if a rule or
   recipe changed, `DESIGN.md` if a decision changed, `STATUS.md` if what
   is verified changed.
4. **A commit message in the
   [Conventional Commits](https://www.conventionalcommits.org) form**:
   `feat: ...`, `fix: ...`, `docs: ...`, `refactor: ...`, with `!` and a
   `BREAKING CHANGE:` footer for breaking changes. Melos builds versions and
   changelogs from these.

## Say what you ran

`STATUS.md` separates what has been run from what only type-checks, and pull
requests should do the same. In the description, say what you ran and on
which Flutter version, and say plainly what you did not run. "Type-checked
only" is an acceptable thing to write; leaving it out is not.

## Design rules

These keep the framework small enough to hold in one's head, and in a
prompt.

* **One way to do each thing.** Before adding an option or a second
  component, check whether an existing one can cover the case.
* **The default must be correct.** App code should be needed only where an
  app differs from the default.
* **No code generation.** Plain functions, primary constructors and dot
  shorthands.
* **Only the `widgets` layer.** No dependency on Material or Cupertino.
* **Accessible by construction.** Controls need labels to compile, touch
  targets are at least 48 by 48, and the check tool must stay clean.
* **Tools use the public API.** If the check tool or Plume needs something,
  it becomes public and documented, so app authors can use it too.

## Using AI assistants

Much of Featherline was written with an AI assistant, and contributions made
with one are welcome on the same terms as any other:

* You have read and understood every line you submit, and can discuss it in
  review.
* You have run it, or you say that you have not.
* The description is yours and matches the change.

## Authors and licence

Add your name to [`AUTHORS`](AUTHORS) in your first pull request. By
contributing you agree that your contribution is released under the
BSD 3-Clause licence in [`LICENSE`](LICENSE).

## Changelog notes

Do not edit a package's `CHANGELOG.md` in a pull request. Add a small file
to its `changes/` folder instead, with the lines the changelog should gain.
They are gathered at release, and two pull requests never collide.

## Formatting

The packages are formatted with `dart format packages`, at the width set in
each package's `analysis_options.yaml`, and CI fails when they are not.
pub.dev scores the published packages the same way.

## Releasing

A release is a version in a `pubspec.yaml`, its notes in the
`CHANGELOG.md`, and a tag. Pushing the tag publishes the package.

1. In a pull request: raise `version:` in the package's `pubspec.yaml`,
   run `python3 tool/gather_changes.py` to move the waiting notes into
   the changelogs, and put the new version's heading above them.
2. Merge it, and wait for CI on `main`.
3. Tag `main` and push the tag:

   ```sh
   git tag featherline-v0.6.0
   git push origin featherline-v0.6.0
   ```

The tag is `<package>-v<version>`, and the `Publish` workflow refuses a
tag whose version is not the one in the `pubspec.yaml`.

**One tag in each push.** GitHub starts no workflow for tags when more
than three arrive in one push, and says nothing about it. For several
packages:

```sh
for t in featherline_check-v0.4.0 featherline_plume-v0.2.1; do
  git tag "$t"
  git push origin "$t"
done
```

If tags were pushed together and nothing started, take each off GitHub
and push it again by itself: `git push origin ":refs/tags/$t"`, then
`git push origin "$t"`.

**The framework first.** When another package needs its new version,
tag the framework, wait until that version shows on pub.dev, then tag
the rest.

**A new minor version of the framework** (0.7 after 0.6) is not accepted
by packages that ask for `^0.6.x`. Each of them needs its constraint
raised and a release of its own in the same pull request: the check tool,
notifications, Plume, the web pages, work in the background and the push
carriers.

**A package's first version** cannot be published by tag. That one is
`dart pub publish` from a computer. Afterwards, in the package's Admin
tab on pub.dev, move it to the publisher and turn on automated
publishing with the repository `romatroskin/featherline` and the tag
pattern `<package>-v{{version}}`.

