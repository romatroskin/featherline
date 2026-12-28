# Showroom

One screen for each kind of component, to look at on a device: text and
buttons, rows, lists and their states, text fields, every way to choose a
value, layout, pictures and carousels, questions and sheets, styles and a
component made from scratch, sliders and steppers, dates, a table, toast
and drawer, segments, and Markdown text that can be selected and copied.

The platform folders are not in the repository. Make them once, then run:

```sh
cd examples/showroom
flutter create . --platforms ios,android --project-name showroom_example
flutter run
```

`flutter test` runs the check tool over every screen.
