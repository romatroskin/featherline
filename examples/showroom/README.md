# Showroom

One screen for each component that needs a look on a device: sliders and
steppers, the date range and date-time inputs, a table, toast and drawer,
segments, and Markdown text that can be selected and copied.

The platform folders are not in the repository. Make them once, then run:

```sh
cd examples/showroom
flutter create . --platforms ios,android --project-name showroom_example
flutter run
```

`flutter test` runs the check tool over every screen.
