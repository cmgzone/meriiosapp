import 'package:go_router/go_router.dart';
import '../services/auth_service.dart';
import '../screens/auth/login_screen.dart';
import '../screens/mail/home_shell.dart';
import '../screens/mail/message_list_screen.dart';
import '../screens/mail/message_detail_screen.dart';
import '../screens/mail/compose_screen.dart';
import '../screens/mail/global_search_screen.dart';
import '../screens/mail/outbox_screen.dart';
import '../screens/admin/admin_home_screen.dart';
import '../screens/admin/admin_domains_screen.dart';
import '../screens/admin/admin_mailboxes_screen.dart';
import '../screens/admin/admin_aliases_screen.dart';

GoRouter buildRouter() {
  return GoRouter(
    refreshListenable: AuthService.instance,
    redirect: (context, state) {
      final authed = AuthService.instance.isAuthenticated;
      final isAdmin = AuthService.instance.user?.isAdmin == true;
      final onAuthRoute =
          state.matchedLocation == '/login' ||
          state.matchedLocation == '/register';
      if (!authed && !onAuthRoute) return '/login';
      if (authed && onAuthRoute) return isAdmin ? '/admin' : '/mail';
      if (authed && state.matchedLocation.startsWith('/admin') && !isAdmin) {
        return '/mail';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/',
        redirect: (context, state) => AuthService.instance.isAuthenticated
            ? (AuthService.instance.user?.isAdmin == true ? '/admin' : '/mail')
            : '/login',
      ),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(path: '/register', redirect: (context, state) => '/login'),
      ShellRoute(
        builder: (context, state, child) => HomeShell(child: child),
        routes: [
          GoRoute(
            path: '/mail',
            builder: (context, state) => const MessageListScreen(),
            routes: [
              GoRoute(
                path: 'compose',
                builder: (context, state) => const ComposeScreen(),
              ),
              GoRoute(
                path: 'search',
                builder: (context, state) => const GlobalSearchScreen(),
              ),
            ],
          ),
          GoRoute(
            path: '/mail/folder/:folder',
            builder: (context, state) => MessageListScreen(
              folder: Uri.decodeComponent(state.pathParameters['folder']!),
            ),
            routes: [
              GoRoute(
                path: 'message/:uid',
                builder: (context, state) => MessageDetailScreen(
                  uid: int.parse(state.pathParameters['uid']!),
                  folder: Uri.decodeComponent(state.pathParameters['folder']!),
                ),
              ),
            ],
          ),
          GoRoute(
            path: '/mail/outbox',
            builder: (context, state) => const OutboxScreen(),
          ),
          GoRoute(
            path: '/admin',
            builder: (context, state) => const AdminHomeScreen(),
            routes: [
              GoRoute(
                path: 'domains',
                builder: (context, state) => const AdminDomainsScreen(),
              ),
              GoRoute(
                path: 'mailboxes',
                builder: (context, state) => const AdminMailboxesScreen(),
              ),
              GoRoute(
                path: 'aliases',
                builder: (context, state) => const AdminAliasesScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
