import 'package:flutter/widgets.dart';

import '../core/locale.dart';
import 'watch.dart';

/// The texts Featherline's own components show, such as the Back button and
/// the error message of a failed load. English and Spanish are built in;
/// pass more to the app root.
class FeatherlineStrings {
  const FeatherlineStrings({
    required this.back,
    required this.tryAgain,
    required this.loading,
    required this.somethingWentWrong,
    required this.nothingHere,
    required this.couldNotLoadMore,
    required this.refresh,
    required this.nothingSelected,
    required this.cancel,
    required this.ok,
    required this.close,
    this.cut = 'Cut',
    this.copy = 'Copy',
    this.paste = 'Paste',
    this.selectAll = 'Select all',
    this.previousMonth = 'Previous month',
    this.nextMonth = 'Next month',
    this.clear = 'Clear',
    this.previous = 'Previous',
    this.next = 'Next',
    this.hour = 'Hour',
    this.minute = 'Minute',
    this.search = 'Search',
  });

  /// The two parts of choosing a time.
  final String hour;
  final String minute;

  /// The field that narrows a long list of options.
  final String search;


  /// The arrows of a pager, for a screen reader.
  final String previous;
  final String next;


  /// The buttons of a calendar.
  final String previousMonth;
  final String nextMonth;

  /// The button that empties a field that holds a choice.
  final String clear;


  /// The actions in the menu over selected text.
  final String cut;
  final String copy;
  final String paste;
  final String selectAll;


  /// The button that declines a question.
  final String cancel;

  /// The button that accepts or dismisses a message.
  final String ok;

  /// What a screen reader announces for the area that closes a dialog or
  /// sheet when tapped.
  final String close;

  /// The button that returns to the previous screen.
  final String back;

  /// The button that retries a failed load.
  final String tryAgain;

  /// What a screen reader announces for an activity indicator.
  final String loading;

  /// The heading shown when a load fails.
  final String somethingWentWrong;

  /// What an empty list shows unless told otherwise.
  final String nothingHere;

  /// Shown at the end of a list when the next page fails to load.
  final String couldNotLoadMore;

  /// The button that reloads an empty list.
  final String refresh;

  /// Shown beside a list on a wide screen before an item is picked.
  final String nothingSelected;

  static const FeatherlineStrings en = FeatherlineStrings(
    back: 'Back',
    tryAgain: 'Try again',
    loading: 'Loading',
    somethingWentWrong: 'Something went wrong',
    nothingHere: 'Nothing here yet',
    couldNotLoadMore: 'Could not load more',
    refresh: 'Refresh',
    nothingSelected: 'Nothing selected',
    cancel: 'Cancel',
    ok: 'OK',
    close: 'Close',
  );

  static const FeatherlineStrings es = FeatherlineStrings(
    back: 'Atrás',
    tryAgain: 'Reintentar',
    loading: 'Cargando',
    somethingWentWrong: 'Algo salió mal',
    nothingHere: 'Aún no hay nada',
    couldNotLoadMore: 'No se pudo cargar más',
    refresh: 'Actualizar',
    nothingSelected: 'Nada seleccionado',
    cancel: 'Cancelar',
    ok: 'Aceptar',
    close: 'Cerrar',
    cut: 'Cortar',
    copy: 'Copiar',
    paste: 'Pegar',
    selectAll: 'Seleccionar todo',
    previousMonth: 'Mes anterior',
    nextMonth: 'Mes siguiente',
    clear: 'Borrar',
    previous: 'Anterior',
    next: 'Siguiente',
    hour: 'Hora',
    minute: 'Minuto',
    search: 'Buscar',
  );

  /// The built-in languages.
  static const Map<String, FeatherlineStrings> builtIn = <String, FeatherlineStrings>{
    'en': en,
    'es': es,
  };

  /// The component texts for the language in effect at [context].
  static FeatherlineStrings of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LocaleScope>()?.strings ?? en;
}

/// Carries the language in effect, and the component texts for it, to the
/// components below. The app root and [LanguageScope] provide it.
class LocaleScope extends InheritedWidget {
  const LocaleScope({super.key, required this.locale, required this.strings, required super.child});

  /// The language tag in effect, such as `es` or `es-MX`.
  final String locale;
  final FeatherlineStrings strings;

  @override
  bool updateShouldNotify(LocaleScope oldWidget) =>
      locale != oldWidget.locale || strings != oldWidget.strings;
}

/// Follows the language in effect: provides the component texts for it and
/// sets the text direction, so right-to-left languages lay out mirrored.
/// Rebuilds what is below when the language changes.
class LanguageScope extends StatelessWidget {
  const LanguageScope({super.key, this.strings = const <String, FeatherlineStrings>{}, required this.child});

  /// Component texts for languages beyond the built-in ones, or replacements
  /// for those, by language tag.
  final Map<String, FeatherlineStrings> strings;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final texts = Localized<FeatherlineStrings>(<String, FeatherlineStrings>{
      ...FeatherlineStrings.builtIn,
      ...strings,
    });
    return Watch(() {
      final String locale = currentLocale();
      return LocaleScope(
        locale: locale,
        strings: texts.resolve(locale),
        child: Directionality(
          textDirection: isRightToLeft(locale) ? TextDirection.rtl : TextDirection.ltr,
          child: child,
        ),
      );
    });
  }
}

/// Keeps Featherline informed of the device's language.
class SystemLocaleSync extends StatefulWidget {
  const SystemLocaleSync({super.key, required this.child});

  final Widget child;

  @override
  State<SystemLocaleSync> createState() => _SystemLocaleSyncState();
}

class _SystemLocaleSyncState extends State<SystemLocaleSync> with WidgetsBindingObserver {
  void _read() =>
      setSystemLocale(WidgetsBinding.instance.platformDispatcher.locale.toLanguageTag());

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _read();
  }

  @override
  void didChangeLocales(List<Locale>? locales) => _read();

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
