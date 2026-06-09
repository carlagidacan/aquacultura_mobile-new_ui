import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
// import 'package:video_player/video_player.dart'; // Removed
import 'login.dart';
import 'home.dart';
// import 'app_splash_screen.dart'; // Removed as file was deleted
import '../providers/auth_provider.dart';
import '../providers/transplant_provider.dart';
import '../providers/batch_provider.dart';
import '../providers/task_provider.dart';
import '../providers/seedling_provider.dart';
import '../providers/due_items_notification_provider.dart';
import '../providers/main_screen_tab_provider.dart';
import '../config/theme.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (ctx) => AuthProvider()),
        ChangeNotifierProvider(create: (ctx) => TransplantProvider()),
        ChangeNotifierProvider(create: (_) => BatchProvider()),
        ChangeNotifierProvider(create: (_) => TaskProvider()),
        ChangeNotifierProvider(create: (_) => SeedlingProvider()),
        ChangeNotifierProvider(create: (ctx) => DueItemsNotificationProvider()),
        ChangeNotifierProvider(create: (ctx) => MainScreenTabProvider()),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'AquaCultura App',
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        home: const LoginPage(), 
        routes: {
          // '/': (context) => const LoginPage(), // Define '/' if needed for navigation, but home handles start
          '/login': (context) => const LoginPage(),
          '/home': (context) => HomeScreen(),
          // Define other routes if needed
        },
      ),
    );
  }
}

// Old video SplashScreen removed
