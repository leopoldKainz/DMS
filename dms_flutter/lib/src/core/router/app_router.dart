import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/auth_controller.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/register_screen.dart';
import '../../features/documents/presentation/dashboard_screen.dart';
import '../../features/documents/presentation/document_detail_screen.dart';
import '../theme/app_theme.dart';

class _RouterRefreshNotifier extends ChangeNotifier {
  void notify() => notifyListeners();
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final notifier = _RouterRefreshNotifier();
  ref.onDispose(notifier.dispose);
  ref.listen(authControllerProvider, (_, _) => notifier.notify());

  return GoRouter(
    initialLocation: '/',
    refreshListenable: notifier,
    redirect: (context, state) {
      final authState = ref.read(authControllerProvider);
      final location = state.matchedLocation;

      if (authState.isLoading && !authState.hasValue) {
        return location == '/loading' ? null : '/loading';
      }

      final isLoggedIn = authState.valueOrNull != null;
      final isAuthRoute = location == '/login' || location == '/register';

      if (!isLoggedIn) {
        return isAuthRoute ? null : '/login';
      }

      if (isAuthRoute || location == '/loading') {
        return '/';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/loading',
        builder: (_, _) => const _SessionLoadingScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (_, state) => LoginScreen(
          registeredUsername: state.uri.queryParameters['registered'],
        ),
      ),
      GoRoute(
        path: '/register',
        builder: (_, _) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/',
        builder: (_, _) => const DashboardScreen(),
      ),
      GoRoute(
        path: '/documents/:id',
        builder: (_, state) => DocumentDetailScreen(
          documentId: state.pathParameters['id']!,
        ),
      ),
    ],
  );
});

class _SessionLoadingScreen extends StatelessWidget {
  const _SessionLoadingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: CircularProgressIndicator(color: AppColors.mappe),
      ),
    );
  }
}
