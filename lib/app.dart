import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/theme/app_theme.dart';
import 'presentation/providers/auth_provider.dart';
import 'presentation/providers/game_provider.dart';
import 'presentation/providers/stats_provider.dart';
import 'presentation/screens/splash_screen.dart';

final routeObserver = RouteObserver<PageRoute<dynamic>>();

class RallyWorldTourApp extends StatelessWidget {
  const RallyWorldTourApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProxyProvider<AuthProvider, GameProvider>(
          create: (ctx) =>
              GameProvider(authProvider: ctx.read<AuthProvider>()),
          update: (_, auth, prev) =>
              prev ?? GameProvider(authProvider: auth),
        ),
        ChangeNotifierProxyProvider<AuthProvider, StatsProvider>(
          create: (ctx) =>
              StatsProvider(authProvider: ctx.read<AuthProvider>()),
          update: (_, auth, prev) =>
              prev ?? StatsProvider(authProvider: auth),
        ),
      ],
      child: MaterialApp(
        title: 'Rally World Tour',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        navigatorObservers: [routeObserver],
        home: const SplashScreen(),
      ),
    );
  }
}
