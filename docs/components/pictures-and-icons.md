# Pictures and icons

```dart
Image('https://example.com/cover.jpg', label: 'Album cover', height: 180)
Icon(AppIcons.add, label: 'Add')
```

`Image` loads from the network when the source starts with `http`, and
from the app's assets otherwise. While loading or on failure it shows a
quiet placeholder of the same size. `label` must be given: a description,
or null for decoration.

Featherline ships no icon set. `Icon` draws icon data from any icon font in
the app's colours. With the `cupertino_icons` package an app names the
glyphs it uses:

```dart
const inbox = IconData(0xf871, fontFamily: 'CupertinoIcons', fontPackage: 'cupertino_icons');
```
