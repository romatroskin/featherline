import 'package:flutter/widgets.dart';

import '../core/locale.dart';
import 'watch.dart';

/// The texts Featherline's own components show, such as the Back button and
/// the error message of a failed load. English and Spanish are built in;
/// pass more to the app root.
class FeatherlineStrings {
  /// The texts of the built-in components in one language. Every one has an
  /// English default, so give only those that differ.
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
    this.ascending = 'Ascending',
    this.descending = 'Descending',
    this.nothingFoundSoFar = 'Nothing found so far',
    this.searchFurther = 'Search further',
    this.moveUp = 'Move up',
    this.moveDown = 'Move down',
  });

  /// Shown by a filtered list when nothing loaded so far passes the filter
  /// and there are pages left.
  final String nothingFoundSoFar;

  /// The button under [nothingFoundSoFar] that loads further pages.
  final String searchFurther;

  /// Said for a table column that is sorted from low to high.
  final String ascending;

  /// Said for a table column that is sorted from high to low.
  final String descending;

  /// The two parts of choosing a time.
  final String hour;

  /// The label of the minute wheel when choosing a time.
  final String minute;

  /// The field that narrows a long list of options.
  final String search;

  /// The arrows of a pager, for a screen reader.
  final String previous;

  /// The label of a pager's forward arrow.
  final String next;

  /// The buttons of a calendar.
  final String previousMonth;

  /// The label of a calendar's next-month arrow.
  final String nextMonth;

  /// The button that empties a field that holds a choice.
  final String clear;

  /// The actions in the menu over selected text.
  final String cut;

  /// Copies the selected text.
  final String copy;

  /// Inserts what was copied.
  final String paste;

  /// Selects all the text of the field.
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

  /// What a screen reader is offered on a row of a list that can be
  /// reordered, to move it one place earlier.
  final String moveUp;

  /// The same, one place later.
  final String moveDown;

  /// The texts in English.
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

  /// The texts in Spanish.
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
    ascending: 'Ascendente',
    descending: 'Descendente',
    nothingFoundSoFar: 'Nada encontrado hasta ahora',
    searchFurther: 'Seguir buscando',
    moveUp: 'Subir',
    moveDown: 'Bajar',
  );

  /// The texts in French.
  static const FeatherlineStrings fr = FeatherlineStrings(
    back: 'Retour',
    tryAgain: 'Réessayer',
    loading: 'Chargement',
    somethingWentWrong: 'Une erreur est survenue',
    nothingHere: 'Rien pour le moment',
    couldNotLoadMore: 'Impossible de charger la suite',
    refresh: 'Actualiser',
    nothingSelected: 'Aucune sélection',
    cancel: 'Annuler',
    ok: 'OK',
    close: 'Fermer',
    cut: 'Couper',
    copy: 'Copier',
    paste: 'Coller',
    selectAll: 'Tout sélectionner',
    previousMonth: 'Mois précédent',
    nextMonth: 'Mois suivant',
    clear: 'Effacer',
    previous: 'Précédent',
    next: 'Suivant',
    hour: 'Heure',
    minute: 'Minute',
    search: 'Rechercher',
    ascending: 'Croissant',
    descending: 'Décroissant',
    nothingFoundSoFar: 'Rien trouvé pour le moment',
    searchFurther: 'Chercher plus loin',
    moveUp: 'Monter',
    moveDown: 'Descendre',
  );

  /// The texts in German.
  static const FeatherlineStrings de = FeatherlineStrings(
    back: 'Zurück',
    tryAgain: 'Erneut versuchen',
    loading: 'Wird geladen',
    somethingWentWrong: 'Etwas ist schiefgelaufen',
    nothingHere: 'Noch nichts hier',
    couldNotLoadMore: 'Weitere konnten nicht geladen werden',
    refresh: 'Aktualisieren',
    nothingSelected: 'Nichts ausgewählt',
    cancel: 'Abbrechen',
    ok: 'OK',
    close: 'Schließen',
    cut: 'Ausschneiden',
    copy: 'Kopieren',
    paste: 'Einfügen',
    selectAll: 'Alles auswählen',
    previousMonth: 'Vorheriger Monat',
    nextMonth: 'Nächster Monat',
    clear: 'Löschen',
    previous: 'Zurück',
    next: 'Weiter',
    hour: 'Stunde',
    minute: 'Minute',
    search: 'Suchen',
    ascending: 'Aufsteigend',
    descending: 'Absteigend',
    nothingFoundSoFar: 'Bisher nichts gefunden',
    searchFurther: 'Weitersuchen',
    moveUp: 'Nach oben',
    moveDown: 'Nach unten',
  );

  /// The texts in Portuguese.
  static const FeatherlineStrings pt = FeatherlineStrings(
    back: 'Voltar',
    tryAgain: 'Tentar novamente',
    loading: 'Carregando',
    somethingWentWrong: 'Algo deu errado',
    nothingHere: 'Nada aqui ainda',
    couldNotLoadMore: 'Não foi possível carregar mais',
    refresh: 'Atualizar',
    nothingSelected: 'Nada selecionado',
    cancel: 'Cancelar',
    ok: 'OK',
    close: 'Fechar',
    cut: 'Recortar',
    copy: 'Copiar',
    paste: 'Colar',
    selectAll: 'Selecionar tudo',
    previousMonth: 'Mês anterior',
    nextMonth: 'Próximo mês',
    clear: 'Limpar',
    previous: 'Anterior',
    next: 'Próximo',
    hour: 'Hora',
    minute: 'Minuto',
    search: 'Buscar',
    ascending: 'Crescente',
    descending: 'Decrescente',
    nothingFoundSoFar: 'Nada encontrado até agora',
    searchFurther: 'Continuar buscando',
    moveUp: 'Mover para cima',
    moveDown: 'Mover para baixo',
  );

  /// The texts in Italian.
  static const FeatherlineStrings it = FeatherlineStrings(
    back: 'Indietro',
    tryAgain: 'Riprova',
    loading: 'Caricamento',
    somethingWentWrong: 'Qualcosa è andato storto',
    nothingHere: 'Ancora niente qui',
    couldNotLoadMore: 'Impossibile caricare altro',
    refresh: 'Aggiorna',
    nothingSelected: 'Nessuna selezione',
    cancel: 'Annulla',
    ok: 'OK',
    close: 'Chiudi',
    cut: 'Taglia',
    copy: 'Copia',
    paste: 'Incolla',
    selectAll: 'Seleziona tutto',
    previousMonth: 'Mese precedente',
    nextMonth: 'Mese successivo',
    clear: 'Cancella',
    previous: 'Precedente',
    next: 'Successivo',
    hour: 'Ora',
    minute: 'Minuto',
    search: 'Cerca',
    ascending: 'Crescente',
    descending: 'Decrescente',
    nothingFoundSoFar: 'Nessun risultato finora',
    searchFurther: 'Continua a cercare',
    moveUp: 'Sposta su',
    moveDown: 'Sposta giù',
  );

  /// The built-in languages.
  static const Map<String, FeatherlineStrings> builtIn = <String, FeatherlineStrings>{
    'en': en,
    'es': es,
    'fr': fr,
    'de': de,
    'pt': pt,
    'it': it,
  };

  /// The component texts for the language in effect at [context].
  static FeatherlineStrings of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LocaleScope>()?.strings ?? en;
}

/// Carries the language in effect, and the component texts for it, to the
/// components below. The app root and [LanguageScope] provide it.
class LocaleScope extends InheritedWidget {
  /// Provides [locale] and its [strings] to [child].
  const LocaleScope({super.key, required this.locale, required this.strings, required super.child});

  /// The language tag in effect, such as `es` or `es-MX`.
  final String locale;

  /// The component texts for [locale].
  final FeatherlineStrings strings;

  @override
  bool updateShouldNotify(LocaleScope oldWidget) => locale != oldWidget.locale || strings != oldWidget.strings;
}

/// Follows the language in effect: provides the component texts for it and
/// sets the text direction, so right-to-left languages lay out mirrored.
/// Rebuilds what is below when the language changes.
class LanguageScope extends StatelessWidget {
  /// Follows the language in effect for everything in [child].
  const LanguageScope({super.key, this.strings = const <String, FeatherlineStrings>{}, required this.child});

  /// Component texts for languages beyond the built-in ones, or replacements
  /// for those, by language tag.
  final Map<String, FeatherlineStrings> strings;

  /// What the language applies to.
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
  /// Keeps the language in step with the device for everything in [child].
  const SystemLocaleSync({super.key, required this.child});

  /// The app below.
  final Widget child;

  @override
  State<SystemLocaleSync> createState() => _SystemLocaleSyncState();
}

class _SystemLocaleSyncState extends State<SystemLocaleSync> with WidgetsBindingObserver {
  void _read() => setSystemLocale(WidgetsBinding.instance.platformDispatcher.locale.toLanguageTag());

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

/// Featherline's own words, in the language in effect where the screen
/// body or [Component] being built sits: `strings.loading`,
/// `strings.close`. For a component of your own that says what a built-in
/// one says.
FeatherlineStrings get strings => FeatherlineStrings.of(buildContext);
