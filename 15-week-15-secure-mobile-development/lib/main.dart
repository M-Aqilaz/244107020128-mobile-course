import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'features/ai_assistant/presentation/pages/ai_chat_page.dart';
import 'features/ai_assistant/presentation/widgets/api_key_dialog.dart';
import 'features/tasks/data/repositories/in_memory_task_repository.dart';
import 'features/tasks/presentation/pages/task_page.dart';
import 'features/tasks/presentation/providers/task_providers.dart';
import 'features/announcements/presentation/pages/announcement_page.dart';
import 'features/auth/presentation/pages/login_page.dart';
import 'features/auth/presentation/providers/auth_providers.dart';
import 'features/home/presentation/pages/home_page.dart';
import 'features/monitoring/telemetry_service.dart';
import 'features/notification/messaging/push_service.dart';
import 'features/notification/presentation/providers/push_providers.dart';
import 'routes.dart';

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>(
  debugLabel: 'rootNav',
);

final routerProvider = Provider<GoRouter>((ref) {
  final authAsync = ref.watch(authStateProvider);

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: AppRoutes.home,
    redirect: (context, state) {
      if (authAsync.isLoading) return null;

      final isAuth = authAsync.asData?.value ?? false;
      final isLoggingIn = state.matchedLocation == AppRoutes.login;

      // Skenario khusus via URL query parameter (pengujian/screenshot)
      final uri = state.uri.toString();
      if (uri.contains('auth=false')) {
        return isLoggingIn ? null : AppRoutes.login;
      }
      if (uri.contains('auth=true') || uri.contains('scenario=')) {
        if (isLoggingIn) return AppRoutes.home;
        return null;
      }

      if (!isAuth) {
        return isLoggingIn ? null : AppRoutes.login;
      }

      if (isLoggingIn) {
        return AppRoutes.home;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const HomePage(),
      ),
      GoRoute(
        path: AppRoutes.announcementPattern,
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '1';
          return AnnouncementPage(id: id);
        },
      ),
      GoRoute(
        path: AppRoutes.aiChat,
        builder: (context, state) => const AiChatPage(),
      ),
      GoRoute(
        path: AppRoutes.aiKey,
        builder: (context, state) => Scaffold(
          backgroundColor: Colors.black.withValues(alpha: 0.5),
          body: const Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(24),
              child: ApiKeyDialog(),
            ),
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.tasks,
        builder: (context, state) => const TaskPage(),
      ),
      GoRoute(
        path: '/tasks-empty',
        builder: (context, state) => ProviderScope(
          overrides: [
            taskRepositoryProvider.overrideWithValue(
              InMemoryTaskRepository(initialTasks: []),
            ),
            taskListNotifierProvider.overrideWith(TaskListNotifier.new),
          ],
          child: const TaskPage(),
        ),
      ),
    ],
  );
});

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final pushService = PushService();
  await pushService.initFirebaseSafe();

  final telemetryService = TelemetryService();
  telemetryService.initCrashlytics(
    isFirebaseReady: pushService.isFirebaseReady,
  );

  runApp(
    ProviderScope(
      overrides: [
        pushServiceProvider.overrideWithValue(pushService),
        telemetryServiceProvider.overrideWithValue(telemetryService),
      ],
      child: const CampusNotifyApp(),
    ),
  );
}

class CampusNotifyApp extends ConsumerStatefulWidget {
  const CampusNotifyApp({super.key});

  @override
  ConsumerState<CampusNotifyApp> createState() => _CampusNotifyAppState();
}

class _CampusNotifyAppState extends ConsumerState<CampusNotifyApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initPushNotifications();
    });
  }

  Future<void> _initPushNotifications() async {
    final push = ref.read(pushServiceProvider);
    final router = ref.read(routerProvider);

    await push.requestNotificationPermission();

    await push.initLocalNotifications(
      onSelectNotification: (route) {
        router.go(route);
      },
    );

    await push.initFcmToken(
      onToken: (token) async {
        ref.read(fcmTokenProvider.notifier).updateToken(token);
      },
    );

    push.listenForeground((route) {
      router.go(route);
    });

    await push.handleTerminated((route) {
      router.go(route);
    });
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'Campus Notify - Clean Architecture',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1E3A8A), // Biru Navy Polinema
          brightness: Brightness.light,
        ),
        appBarTheme: const AppBarTheme(
          centerTitle: false,
          elevation: 0,
          backgroundColor: Color(0xFF1E3A8A),
          foregroundColor: Colors.white,
        ),
        cardTheme: CardThemeData(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          filled: true,
          fillColor: Colors.grey.shade50,
        ),
      ),
      routerConfig: router,
    );
  }
}
