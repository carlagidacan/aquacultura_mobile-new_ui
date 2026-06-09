import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'services/auth_storage.dart';
import 'providers/auth_provider.dart';
import 'providers/batch_provider.dart';
import 'providers/task_provider.dart';
import 'providers/seedling_provider.dart';
import 'providers/transplant_provider.dart';
import 'providers/theme_provider.dart';
import 'providers/due_items_notification_provider.dart';
import 'providers/main_screen_tab_provider.dart';
import 'providers/general_notification_provider.dart';
import 'screens/login.dart';
import 'screens/main_screen.dart';
import 'screens/calendar_screen.dart';
import 'screens/tasks_screen.dart';
import 'screens/seedling_insights.dart';
import 'screens/transplant_insights_screen.dart';
import 'screens/transplant_details_screen.dart';
import 'screens/settings_screen.dart';

class AppState {
  static String themeMode = 'light';
  static bool isInitialized = false;
}

Future<void> _initializeApp() async {
  if (AppState.isInitialized) return;
  
  try {
    // Wait a bit to ensure platform channels are ready
    await Future.delayed(const Duration(milliseconds: 100));
    
    // Try to initialize SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    AppState.themeMode = prefs.getString('themeMode') ?? 'light';
    
    // Initialize AuthStorage after SharedPreferences
    await AuthStorage.init();
    
    AppState.isInitialized = true;
  } catch (error) {
    debugPrint('App initialization error: $error');
  }
}

Future<void> main() async {
  // Ensure Flutter bindings are initialized first
  WidgetsFlutterBinding.ensureInitialized();
  
  // Configure time dilation for smoother animations
  timeDilation = 1.0;

  // Start initialization process in background
  _initializeApp();

  try {
    // Configure system UI
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
      ),
    );
    
    await Future.wait([
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]),
      SystemChrome.setEnabledSystemUIMode(
        SystemUiMode.edgeToEdge,
        overlays: [SystemUiOverlay.top],
      ),
    ]);
  } catch (error) {
    debugPrint('System UI configuration error: $error');
  }

  // Run the app
  runApp(MyApp(initialThemeMode: AppState.themeMode));
}

class MyApp extends StatelessWidget {
  final String initialThemeMode;
  
  const MyApp({super.key, this.initialThemeMode = 'light'});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (ctx) {
            final provider = ThemeProvider();
            WidgetsBinding.instance.addPostFrameCallback((_) {
              provider.setThemeMode(
                AppState.themeMode == 'dark' ? ThemeMode.dark : ThemeMode.light
              );
            });
            return provider;
          },
        ),
        ChangeNotifierProvider(create: (ctx) => AuthProvider()),
        ChangeNotifierProvider(create: (ctx) => TransplantProvider()),
        ChangeNotifierProvider(create: (_) => BatchProvider()),
        ChangeNotifierProvider(create: (_) => TaskProvider()),
        ChangeNotifierProvider(create: (_) => SeedlingProvider()),
        ChangeNotifierProvider(create: (ctx) => DueItemsNotificationProvider()),
        ChangeNotifierProvider(create: (ctx) => MainScreenTabProvider()),
        ChangeNotifierProxyProvider<AuthProvider, GeneralNotificationProvider>(
          create: (ctx) => GeneralNotificationProvider(null),
          update: (ctx, auth, previousGeneralNotifications) =>
              GeneralNotificationProvider(auth),
        ),
      ],
      child: Consumer<AuthProvider>(
        builder: (ctx, auth, _) {
          // Try auto-login when the app starts (only if still initializing)
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (auth.isInitializing) {
              auth.tryAutoLogin();
            }
          });
          
          return Consumer<ThemeProvider>(
            builder: (context, themeProvider, _) => MaterialApp(
              title: 'AquaCultura',
              debugShowCheckedModeBanner: false,
              theme: themeProvider.currentLightTheme,
              darkTheme: themeProvider.currentDarkTheme,
              themeMode: themeProvider.themeMode,
              home: auth.isInitializing
                  ? const Scaffold(
                      body: Center(
                        child: CircularProgressIndicator(),
                      ),
                    )
                  : auth.isAuth 
                      ? const MainScreen()
                      : const LoginPage(),
              routes: {
                '/login': (context) => const LoginPage(),
                '/home': (context) => const MainScreen(),
                '/calendar': (context) => const CalendarScreen(),
                '/tasks': (context) => const TasksScreen(),
                '/seedling-insights': (context) => const SeedlingsInsightsScreen(),
                '/transplant-insights': (context) => const TransplantInsightsScreen(),
                '/transplant-details': (context) => const TransplantDetailsScreen(transplantId: '1'),
                '/settings': (context) => const SettingsScreen(),
              },
            ),
          );
        },
      ),
    );
  }
}
