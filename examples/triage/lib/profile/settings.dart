/// Choices that belong to the device, not to the user. Logic only.
library;

import 'package:featherline/core.dart';

/// The language the user picked, or null to follow the device.
final language = stored<String?>('language', null);

/// Makes the app use the saved language. Run inside an effect at start, so
/// it applies again whenever the choice changes.
void applyLanguage() => setLocale(language());
