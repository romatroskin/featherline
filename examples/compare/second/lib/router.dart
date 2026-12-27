import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'auth.dart';
import 'screens/repo_screen.dart';
import 'screens/repos_screen.dart';
import 'screens/sign_in_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  // The router asks again where to go whenever the user signs in or out.
  final refresh = ValueNotifier<int>(0);
  ref.listen(authProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  final router = GoRouter(
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authProvider);
      if (auth.isLoading) {
        return null;
      }
      final signedIn = auth.value != null;
      final atSignIn = state.matchedLocation == '/sign-in';
      if (!signedIn) {
        // Remember where the user was going, to go there after signing in.
        return atSignIn ? null : Uri(path: '/sign-in', queryParameters: {'from': state.uri.toString()}).toString();
      }
      if (atSignIn) {
        return state.uri.queryParameters['from'] ?? '/';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/sign-in', builder: (context, state) => const SignInScreen()),
      GoRoute(
        path: '/',
        builder: (context, state) => const ReposScreen(),
        routes: [
          GoRoute(
            path: 'repos/:owner/:name',
            builder: (context, state) =>
                RepoScreen(path: '${state.pathParameters['owner']}/${state.pathParameters['name']}'),
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
