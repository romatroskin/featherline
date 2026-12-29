import 'package:featherline/core.dart';

/// Every text the app shows. A language that leaves one out does not
/// compile.
class const Texts({
  // Tabs
  required final String inbox,
  required final String repositories,
  required final String profile,
  // Sign in
  required final String signInTitle,
  required final String signInHelp,
  required final String tokenLabel,
  required final String tokenHint,
  required final String signIn,
  required final String pasteYourToken,
  required final String tokenNotAccepted,
  required final String noConnection,
  // Inbox
  required final String unreadOnly,
  required final String inboxEmpty,
  required final String nothingUnread,
  required final String Function(String reason) reason,
  required final String cannotOpenHere,
  required final String cannotOpenDetail,
  // Repositories
  required final String filter,
  required final String filterHint,
  required final String noRepositories,
  required final String private,
  required final String Function(int count) openIssues,
  required final String star,
  required final String unstar,
  // Issues
  required final String issues,
  required final String show,
  required final String open,
  required final String closed,
  required final String all,
  required final String merged,
  required final String noIssues,
  required final String searchIssues,
  required final String searchIssuesHint,
  required final String noMatchingIssues,
  required final String Function(String author, String when) openedBy,
  required final String Function(int count) comments,
  required final String noDescription,
  required final String noComments,
  required final String writeAComment,
  required final String comment,
  required final String waitingToSend,
  // Profile
  required final String Function(int repos, int followers) counts,
  required final String language,
  required final String followDevice,
  required final String Function(int count) waitingToSync,
  required final String allSynced,
  required final String couldNotSend,
  required final String discard,
  required final String signOut,
  required final String signOutQuestion,
  required final String signOutDetail,
  // Time
  required final String justNow,
  required final String today,
  required final String yesterday,
  required final String earlier,
  required final String Function(int minutes) minutesAgo,
  required final String Function(int hours) hoursAgo,
  required final String Function(int days) daysAgo,
});

// A function, not a value, so that editing a text shows on hot reload.
Texts texts() => byLanguage<Texts>({
  'en': Texts(
    inbox: 'Inbox',
    repositories: 'Repositories',
    profile: 'Profile',
    signInTitle: 'Triage',
    signInHelp: 'Sign in with a GitHub personal access token. It is kept in the keychain of this device and sent only to GitHub.',
    tokenLabel: 'Personal access token',
    tokenHint: 'ghp_… or github_pat_…',
    signIn: 'Sign in',
    pasteYourToken: 'Paste your token',
    tokenNotAccepted: 'GitHub did not accept that token.',
    noConnection: 'No connection. Try again in a moment.',
    unreadOnly: 'Unread only',
    inboxEmpty: 'No notifications',
    nothingUnread: 'Nothing unread',
    reason: (reason) => switch (reason) {
      'assign' => 'Assigned',
      'author' => 'Author',
      'comment' => 'Commented',
      'mention' => 'Mentioned',
      'review_requested' => 'Review requested',
      'subscribed' => 'Watching',
      'state_change' => 'State changed',
      'ci_activity' => 'CI',
      _ => 'Update',
    },
    cannotOpenHere: 'This opens on GitHub',
    cannotOpenDetail: 'Only issues and pull requests can be read here for now.',
    filter: 'Filter',
    filterHint: 'Name or description',
    noRepositories: 'No repositories',
    private: 'Private',
    openIssues: (count) => count == 1 ? '1 open' : '$count open',
    star: 'Star',
    unstar: 'Unstar',
    issues: 'Issues and pull requests',
    show: 'Show',
    open: 'Open',
    closed: 'Closed',
    all: 'All',
    merged: 'Merged',
    noIssues: 'Nothing here',
    searchIssues: 'Search',
    searchIssuesHint: 'Words in the title',
    noMatchingIssues: 'No title contains that text',
    openedBy: (author, when) => '$author · $when',
    comments: (count) => count == 1 ? '1 comment' : '$count comments',
    noDescription: 'No description.',
    noComments: 'No comments yet',
    writeAComment: 'Write a comment',
    comment: 'Comment',
    waitingToSend: 'Waiting to send',
    counts: (repos, followers) =>
        '$repos public repositories · $followers followers',
    language: 'Language',
    followDevice: 'Same as the device',
    waitingToSync: (count) => count == 1
        ? '1 change waiting to sync'
        : '$count changes waiting to sync',
    allSynced: 'Everything is synced',
    couldNotSend: 'Could not be sent',
    discard: 'Discard',
    signOut: 'Sign out',
    signOutQuestion: 'Sign out?',
    signOutDetail: 'What is kept on this device for your account is removed.',
    justNow: 'now',
    today: 'Today',
    yesterday: 'Yesterday',
    earlier: 'Earlier',
    minutesAgo: (minutes) => '${minutes}m',
    hoursAgo: (hours) => '${hours}h',
    daysAgo: (days) => '${days}d',
  ),
  'es': Texts(
    inbox: 'Bandeja',
    repositories: 'Repositorios',
    profile: 'Perfil',
    signInTitle: 'Triage',
    signInHelp: 'Entra con un token de acceso personal de GitHub. Se guarda en el llavero de este dispositivo y solo se envía a GitHub.',
    tokenLabel: 'Token de acceso personal',
    tokenHint: 'ghp_… o github_pat_…',
    signIn: 'Entrar',
    pasteYourToken: 'Pega tu token',
    tokenNotAccepted: 'GitHub no aceptó ese token.',
    noConnection: 'Sin conexión. Inténtalo en un momento.',
    unreadOnly: 'Solo sin leer',
    inboxEmpty: 'Sin notificaciones',
    nothingUnread: 'Nada sin leer',
    reason: (reason) => switch (reason) {
      'assign' => 'Asignado',
      'author' => 'Autor',
      'comment' => 'Comentario',
      'mention' => 'Mención',
      'review_requested' => 'Revisión pedida',
      'subscribed' => 'Siguiendo',
      'state_change' => 'Cambio de estado',
      'ci_activity' => 'CI',
      _ => 'Novedad',
    },
    cannotOpenHere: 'Esto se abre en GitHub',
    cannotOpenDetail:
        'Por ahora aquí solo se leen incidencias y pull requests.',
    filter: 'Filtrar',
    filterHint: 'Nombre o descripción',
    noRepositories: 'Sin repositorios',
    private: 'Privado',
    openIssues: (count) => count == 1 ? '1 abierta' : '$count abiertas',
    star: 'Destacar',
    unstar: 'Quitar estrella',
    issues: 'Incidencias y pull requests',
    show: 'Mostrar',
    open: 'Abiertas',
    closed: 'Cerradas',
    all: 'Todas',
    merged: 'Fusionada',
    noIssues: 'Nada por aquí',
    searchIssues: 'Buscar',
    searchIssuesHint: 'Palabras del título',
    noMatchingIssues: 'Ningún título contiene ese texto',
    openedBy: (author, when) => '$author · $when',
    comments: (count) => count == 1 ? '1 comentario' : '$count comentarios',
    noDescription: 'Sin descripción.',
    noComments: 'Aún no hay comentarios',
    writeAComment: 'Escribe un comentario',
    comment: 'Comentar',
    waitingToSend: 'Pendiente de enviar',
    counts: (repos, followers) =>
        '$repos repositorios públicos · $followers seguidores',
    language: 'Idioma',
    followDevice: 'El del dispositivo',
    waitingToSync: (count) => count == 1
        ? '1 cambio por sincronizar'
        : '$count cambios por sincronizar',
    allSynced: 'Todo está sincronizado',
    couldNotSend: 'No se pudo enviar',
    discard: 'Descartar',
    signOut: 'Salir',
    signOutQuestion: '¿Salir?',
    signOutDetail: 'Se borra lo guardado en este dispositivo para tu cuenta.',
    justNow: 'ahora',
    today: 'Hoy',
    yesterday: 'Ayer',
    earlier: 'Antes',
    minutesAgo: (minutes) => '$minutes min',
    hoursAgo: (hours) => '$hours h',
    daysAgo: (days) => '$days d',
  ),
});

/// The languages the app is written in.
const List<String> appLocales = <String>['en', 'es'];

/// How long ago [moment] was, in a few characters: `now`, `5m`, `3h`, `12d`.
String ago(DateTime moment, {DateTime? now}) {
  final Duration passed = (now ?? DateTime.now()).difference(moment);
  if (passed.inMinutes < 1) {
    return texts().justNow;
  }
  if (passed.inHours < 1) {
    return texts().minutesAgo(passed.inMinutes);
  }
  if (passed.inDays < 1) {
    return texts().hoursAgo(passed.inHours);
  }
  return texts().daysAgo(passed.inDays);
}

/// The part of the past [moment] falls in, for a list in sections: today,
/// yesterday or earlier.
String dayOf(DateTime moment, {DateTime? now}) {
  final DateTime at = now ?? DateTime.now();
  final int days = DateTime(
    at.year,
    at.month,
    at.day,
  ).difference(DateTime(moment.year, moment.month, moment.day)).inDays;
  return days <= 0
      ? texts().today
      : (days == 1 ? texts().yesterday : texts().earlier);
}
