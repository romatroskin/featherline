import 'package:featherline/featherline.dart';

/// Who someone is, as a circle: their picture, or their initials until it
/// is there, and if it never comes.
///
/// ```dart
/// Avatar('Ada Lovelace')
/// Avatar('Ada Lovelace', image: 'https://example.com/ada.jpg', size: 56)
/// ```
///
/// A screen reader says the name, as a picture.
class Avatar extends Component {
  /// The avatar of someone called [name].
  const Avatar(this.name, {super.key, this.image, this.size = 40});

  /// Whose it is: said by a screen reader, and where the initials come from.
  final String name;

  /// Where their picture is: an address on the web, or an asset.
  final String? image;

  /// How wide and tall the circle is.
  final double size;

  /// The first letters of the first and last words of [name].
  static String initialsOf(String name) {
    final List<String> words = name.trim().split(RegExp(r'\s+')).where((String word) => word.isNotEmpty).toList();
    if (words.isEmpty) {
      return '';
    }
    String first(String word) => String.fromCharCode(word.runes.first).toUpperCase();
    return words.length == 1 ? first(words.first) : first(words.first) + first(words.last);
  }

  @override
  Widget build() {
    final String? image = this.image;
    return Meaning(
      label: name,
      image: true,
      child: Layers([
        Styled(
          style: Style(fill: Tint.surface, border: Tint.border, radius: 999, width: size, height: size),
        ),
        // The circle does not grow with the device's text size, so neither
        // do the letters inside it.
        Text(
          initialsOf(name),
          maxLines: 1,
          look: TextLook(size: size * 0.4, weight: FontWeight.w600, height: 1, scales: false),
        ),
        // Nothing is drawn until the picture is there, so the initials show
        // through, and stay if it never comes.
        if (image != null)
          Layer.fill(
            child: Image(image, label: null, width: size, height: size, radius: 999, placeholder: false),
          ),
      ]),
    );
  }
}
