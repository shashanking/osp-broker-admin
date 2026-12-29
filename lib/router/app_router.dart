import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:osp_broker_admin/core/utils/go_router_refresh_stream.dart';
import 'package:osp_broker_admin/core/widgets/layout/dashboard_layout.dart';
import 'package:osp_broker_admin/features/auction/presentation/auction_screen.dart';
import 'package:osp_broker_admin/features/auth/application/auth_notifier.dart';
import 'package:osp_broker_admin/features/auth/domain/auth_state.dart';
import 'package:osp_broker_admin/features/auth/presentation/login_page.dart';
import 'package:osp_broker_admin/features/bd_scraper/presentation/bd_scraper_page.dart';
import 'package:osp_broker_admin/features/business_directories/presentation/pages/business_directories.dart';
import 'package:osp_broker_admin/features/chat/presentation/pages/all_chats_screen.dart';
import 'package:osp_broker_admin/features/chat/presentation/pages/chat_list_screen.dart';
import 'package:osp_broker_admin/features/chat/presentation/pages/chat_screen.dart';
import 'package:osp_broker_admin/features/cms/presentation/pages/cms_page.dart';
import 'package:osp_broker_admin/features/dashboard/presentation/dashboard_page.dart';
import 'package:osp_broker_admin/features/forums/presentation/pages/forums_page.dart';
import 'package:osp_broker_admin/features/membership/presentation/pages/membership_page.dart';
import 'package:osp_broker_admin/features/profile_visibility/profile_visibility_page.dart';
import 'package:osp_broker_admin/features/categories/presentation/pages/categories_page.dart';
import 'package:osp_broker_admin/features/directory_order/presentation/directory_order_page.dart';
import 'package:osp_broker_admin/features/rfp/presentation/pages/rfp_detail_page.dart';
import 'package:osp_broker_admin/features/rfp/presentation/pages/rfps_page.dart';
import 'package:osp_broker_admin/features/settings/presentation/settings_page.dart';
import 'package:osp_broker_admin/features/shop/presentation/pages/shop_page.dart';
import 'package:osp_broker_admin/features/game_cosmetics/presentation/pages/game_cosmetics_page.dart';
import 'package:osp_broker_admin/features/orders/presentation/pages/orders_page.dart';
import 'package:osp_broker_admin/features/splash/presentation/splash_page.dart';
import 'package:osp_broker_admin/features/users/presentation/pages/memberships_page.dart';
import 'package:osp_broker_admin/features/users/presentation/pages/users_page.dart';

enum AppRoute {
  splash('/splash'),
  login('/login'),
  dashboard('/dashboard'),
  forums('/forums'),
  auctions('/auctions'),
  chat('/chat'),
  users('/users'),
  memberships('/memberships'),
  businessDirectories('/business-directories'),
  rfps('/rfps'),
  settings('/settings');

  final String path;
  const AppRoute(this.path);
}

class RoutePaths {
  static const String splash = '/splash';
  static const String login = '/login';
  static const String dashboard = '/dashboard';
  static const String forums = '/forums';
  static const String auctions = '/auctions';
  static const String chat = '/chat';
  static const String users = '/users';
  static const String memberships = '/memberships';
  static const String businessDirectories = '/business-directories';
  static const String rfps = '/rfps';
  static const String settings = '/settings';
}

final routerProvider = Provider<GoRouter>((ref) {
  // Create a stream controller for auth state changes
  final authStreamController = StreamController<AuthState>.broadcast();

  // Listen to auth state changes and add them to our stream
  ref.listen<AuthState>(
    authNotifierProvider,
    (_, next) => authStreamController.add(next),
  );

  final router = GoRouter(
    initialLocation: AppRoute.splash.path,
    debugLogDiagnostics: true,
    refreshListenable: GoRouterRefreshStream(authStreamController.stream),
    routes: [
      // Public routes
      GoRoute(
        path: AppRoute.splash.path,
        name: AppRoute.splash.name,
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: const SplashPage(),
        ),
      ),
      GoRoute(
        path: AppRoute.login.path,
        name: AppRoute.login.name,
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: const LoginPage(),
        ),
      ),

      // Dashboard shell with nested routes
      ShellRoute(
        pageBuilder: (context, state, child) {
          return MaterialPage(
            key: state.pageKey,
            child: DashboardLayout(
              currentRoute: state.uri.path,
              title: state.uri.path,
              onLogout: () async {
                final container = ProviderScope.containerOf(context);
                await container.read(authNotifierProvider.notifier).logout();
              },
              child: child,
            ),
          );
        },
        routes: [
          // Dashboard home
          GoRoute(
            path: AppRoute.dashboard.path,
            name: AppRoute.dashboard.name,
            pageBuilder: (context, state) => NoTransitionPage(
              child: DashboardPage(),
            ),
          ),

          // Forums section
          GoRoute(
            path: AppRoute.forums.path,
            name: AppRoute.forums.name,
            pageBuilder: (context, state) => const NoTransitionPage(
              child: ForumsPage(),
            ),
          ),

          // Auctions section
          GoRoute(
            path: AppRoute.auctions.path,
            name: AppRoute.auctions.name,
            pageBuilder: (context, state) => const NoTransitionPage(
              child: AuctionScreen(),
            ),
          ),

          // Chat section
          GoRoute(
            path: AppRoute.chat.path,
            name: AppRoute.chat.name,
            pageBuilder: (context, state) => const NoTransitionPage(
              child: ChatListScreen(),
            ),
          ),
          GoRoute(
            path: '/chat/:recipientId',
            pageBuilder: (context, state) {
              final recipientId = state.pathParameters['recipientId']!;
              final recipientName =
                  state.uri.queryParameters['recipientName'] ?? 'User';
              return NoTransitionPage(
                child: ChatScreen(
                  recipientId: recipientId,
                  recipientName: recipientName,
                ),
              );
            },
          ),
          // All chats (admin view)
          GoRoute(
            path: '/all-chats',
            name: 'all-chats',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: AllChatsScreen(),
            ),
          ),

          // Users section
          GoRoute(
            path: AppRoute.users.path,
            name: AppRoute.users.name,
            pageBuilder: (context, state) => NoTransitionPage(
              child: const UsersPage(),
            ),
          ),

          // Memberships section
          GoRoute(
            path: AppRoute.memberships.path,
            name: AppRoute.memberships.name,
            pageBuilder: (context, state) => NoTransitionPage(
              child: const MembershipsPage(),
            ),
          ),

          GoRoute(
            path: '/profile-visibility',
            name: 'profile-visibility',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: ProfileVisibilityPage(),
            ),
          ),

          // Membership Plans section
          GoRoute(
            path: '/plans',
            name: 'plans',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: MembershipPage(),
            ),
          ),

          // The ONE category/industry list — forum, auctions and directory
          // all draw from it.
          GoRoute(
            path: '/categories',
            name: 'categories',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: CategoriesPage(),
            ),
          ),

          // Which businesses lead each landing-page row, and in what order.
          GoRoute(
            path: '/directory-order',
            name: 'directory-order',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: DirectoryOrderPage(),
            ),
          ),

          // Business Directories section
          goRouteBusinessDirectories,

          // BD Scraper (admin tool to discover + import US businesses)
          goRouteBdScraper,

          // Shop section
          goRouteShop,

          // Orders & receipts section
          GoRoute(
            path: '/game-cosmetics',
            name: 'game-cosmetics',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: GameCosmeticsPage(),
            ),
          ),
          GoRoute(
            path: '/orders',
            name: 'orders',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: OrdersPage(),
            ),
          ),

          // Website content (CMS) section
          GoRoute(
            path: '/cms',
            name: 'cms',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: CmsPage(),
            ),
          ),

          // RFPs section
          GoRoute(
            path: AppRoute.rfps.path,
            name: AppRoute.rfps.name,
            pageBuilder: (context, state) => const NoTransitionPage(
              child: RfpsPage(),
            ),
            routes: [
              GoRoute(
                path: ':id',
                name: 'rfp-detail',
                pageBuilder: (context, state) {
                  final id = state.pathParameters['id'] ?? '';
                  return NoTransitionPage(child: RfpDetailPage(rfpId: id));
                },
              ),
            ],
          ),

          // Settings section
          GoRoute(
            path: AppRoute.settings.path,
            name: AppRoute.settings.name,
            pageBuilder: (context, state) => const NoTransitionPage(
              child: SettingsPage(),
            ),
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(child: Text('Page not found: ${state.uri.path}')),
    ),
    redirect: (BuildContext context, GoRouterState state) {
      final authState = ref.read(authNotifierProvider);
      final isSplash = state.matchedLocation == AppRoute.splash.path;
      final isLogin = state.matchedLocation == AppRoute.login.path;
      final isAuthenticatedRoute =
          state.matchedLocation.startsWith('/dashboard') ||
              state.matchedLocation.startsWith('/forums') ||
              state.matchedLocation.startsWith('/users') ||
              state.matchedLocation.startsWith('/business-directories') ||
              state.matchedLocation.startsWith('/bd-scraper') ||
              state.matchedLocation.startsWith('/auctions') ||
              state.matchedLocation.startsWith('/chat') ||
              state.matchedLocation.startsWith('/all-chats') ||
              state.matchedLocation.startsWith('/rfps') ||
              state.matchedLocation.startsWith('/shop') ||
              state.matchedLocation.startsWith('/orders') ||
              state.matchedLocation.startsWith('/game-cosmetics') ||
              state.matchedLocation.startsWith('/cms') ||
              state.matchedLocation.startsWith('/settings') ||
              state.matchedLocation.startsWith('/profile-visibility');

      debugPrint(
          'Router: Current route: ${state.matchedLocation}, Auth state: $authState');

      return authState.when(
        // If we're on splash and authenticated, go to dashboard
        authenticated: (token, user) {
          if (isSplash || isLogin) {
            return AppRoute.dashboard.path;
          }
          return null;
        },
        // If we're on splash and unauthenticated, go to login
        unauthenticated: () {
          if (isSplash) return AppRoute.login.path;
          if (isAuthenticatedRoute) return AppRoute.login.path;
          return null;
        },
        // For any other state, stay on splash
        initial: () => isSplash ? null : AppRoute.splash.path,
        loading: () => isSplash ? null : AppRoute.splash.path,
        error: (message) => isLogin ? null : AppRoute.login.path,
      );
    },
  );
  // Close the stream when the provider is disposed
  ref.onDispose(() {
    authStreamController.close();
  });

  return router;
});
