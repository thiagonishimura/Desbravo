import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'core/constants/app_colors.dart';
import 'core/constants/app_constants.dart';
import 'services/auth_service.dart';
import 'services/exploration_service.dart';
import 'services/friends_service.dart';
import 'services/gamification_service.dart';
import 'services/location_service.dart';
import 'services/photo_service.dart';
import 'services/theme_service.dart';
import 'ui/screens/login_screen.dart';
import 'ui/screens/map_screen.dart';

import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inicialização oficial do Firebase para Web e Mobile
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('Firebase initialization: $e');
  }

  // Ajusta a barra de status transparente com ícones claros
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
    ),
  );

  runApp(const MapaDescobertaApp());
}

class MapaDescobertaApp extends StatelessWidget {
  const MapaDescobertaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeService()..init()),
        ChangeNotifierProvider(create: (_) => AuthService()..init()),
        ChangeNotifierProvider(create: (_) => LocationService()),
        ChangeNotifierProvider(create: (_) => GamificationService()),
        ChangeNotifierProxyProvider<GamificationService, ExplorationService>(
          create: (ctx) => ExplorationService(
            Provider.of<GamificationService>(ctx, listen: false),
          ),
          update: (ctx, gamification, previous) =>
              previous ?? ExplorationService(gamification),
        ),
        ChangeNotifierProxyProvider<AuthService, FriendsService>(
          create: (ctx) => FriendsService(
            Provider.of<AuthService>(ctx, listen: false),
          )..init(),
          update: (ctx, auth, previous) =>
              previous ?? (FriendsService(auth)..init()),
        ),
        ChangeNotifierProxyProvider<AuthService, PhotoService>(
          create: (ctx) => PhotoService(
            Provider.of<AuthService>(ctx, listen: false),
          )..init(),
          update: (ctx, auth, previous) =>
              previous ?? (PhotoService(auth)..init()),
        ),
      ],
      child: Consumer<ThemeService>(
        builder: (context, themeService, _) {
          return MaterialApp(
            title: AppConstants.appName,
            debugShowCheckedModeBanner: false,
            themeMode:
                themeService.isDarkMode ? ThemeMode.dark : ThemeMode.light,
            theme: ThemeData(
              useMaterial3: true,
              brightness: Brightness.light,
              scaffoldBackgroundColor: const Color(0xFFF1F5F9),
              primaryColor: AppColors.primary,
              colorScheme: const ColorScheme.light(
                primary: AppColors.primary,
                secondary: AppColors.secondary,
                surface: Colors.white,
                background: Color(0xFFF1F5F9),
              ),
              fontFamily: 'Roboto',
            ),
            darkTheme: ThemeData(
              useMaterial3: true,
              brightness: Brightness.dark,
              scaffoldBackgroundColor: AppColors.darkBackground,
              primaryColor: AppColors.primary,
              colorScheme: const ColorScheme.dark(
                primary: AppColors.primary,
                secondary: AppColors.secondary,
                surface: AppColors.surfaceCard,
                background: AppColors.darkBackground,
              ),
              fontFamily: 'Roboto',
            ),
            home: const AuthGate(),
          );
        },
      ),
    );
  }
}

/// Portão de Autenticação: direciona para o Mapa se logado, ou Tela de Cadastro/Login se novo usuário
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context);

    if (auth.isLoading) {
      return const Scaffold(
        backgroundColor: AppColors.darkBackground,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('🧭', style: TextStyle(fontSize: 48)),
              SizedBox(height: 16),
              CircularProgressIndicator(color: AppColors.primary),
            ],
          ),
        ),
      );
    }

    if (auth.isAuthenticated) {
      return const MapScreen();
    }

    return const LoginScreen();
  }
}
