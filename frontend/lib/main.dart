
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/home_screen.dart';
import 'screens/register_screen.dart';
import 'screens/login_screen.dart';
import 'services/hive_service.dart';
import 'services/prefs_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await HiveService.init();

  final isRegistered = await PrefsService.isRegistered();
  final userName = await PrefsService.getUserName();
  final backendUserId = await PrefsService.getBackendUserId();

  final isLoggedIn = isRegistered &&
      userName != null &&
      userName.trim().isNotEmpty &&
      backendUserId != null;

  if (isLoggedIn) {
    await HiveService.setActiveUser(userName);
  }

  final preferences = await SharedPreferences.getInstance();
  final isDarkMode = preferences.getBool('isDarkMode') ?? false;

  runApp(
    ExpenseTrackerApp(
      isLoggedIn: isLoggedIn,
      userName: userName,
      initialDarkMode: isDarkMode,
    ),
  );
}

class ExpenseTrackerApp extends StatefulWidget {
  final bool isLoggedIn;
  final String? userName;
  final bool initialDarkMode;

  const ExpenseTrackerApp({
    super.key,
    required this.isLoggedIn,
    required this.userName,
    required this.initialDarkMode,
  });

  @override
  State<ExpenseTrackerApp> createState() => _ExpenseTrackerAppState();
}

class _ExpenseTrackerAppState extends State<ExpenseTrackerApp> {
  late bool _isDarkMode = widget.initialDarkMode;

  Future<void> _toggleTheme() async {
    final newValue = !_isDarkMode;

    setState(() => _isDarkMode = newValue);

    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool('isDarkMode', newValue);
  }

  ThemeData _buildTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;

    final colors = ColorScheme.fromSeed(
      seedColor: Colors.indigo,
      brightness: brightness,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colors,
      scaffoldBackgroundColor:
      isDark ? const Color(0xFF121318) : const Color(0xFFF5F6FA),
      cardColor: isDark ? const Color(0xFF202127) : Colors.white,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor:
        isDark ? const Color(0xFF121318) : const Color(0xFFF5F6FA),
        foregroundColor: colors.onSurface,
        elevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? const Color(0xFF202127) : Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: isDark ? Colors.white12 : Colors.black12,
          ),
        ),
      ),
    );
  }

  Widget _buildHome(String name) {
    return HomeScreen(
      userName: name,
      isDarkMode: _isDarkMode,
      onToggleTheme: _toggleTheme,
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Expense Tracker',
      theme: _buildTheme(Brightness.light),
      darkTheme: _buildTheme(Brightness.dark),
      themeMode: _isDarkMode ? ThemeMode.dark : ThemeMode.light,

      home: widget.isLoggedIn && widget.userName != null
          ? _buildHome(widget.userName!)
          : const RegisterScreen(),

      routes: {
        '/register': (_) => const RegisterScreen(),
        '/login': (_) => const LoginScreen(),
        '/home': (context) {
          final name = ModalRoute.of(context)?.settings.arguments;
          return _buildHome(name is String ? name : 'User');
        },
      },
    );
  }
}
