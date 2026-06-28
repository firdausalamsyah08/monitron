import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'package:device_preview/device_preview.dart';
import 'providers/auth_provider.dart';
import 'providers/alat_provider.dart';
import 'screens/login/login_screen.dart';
import 'screens/home/home_screen.dart';
import 'providers/log_provider.dart';
import 'screens/input_log/input_log_screen.dart';
import 'providers/history_provider.dart';
import 'screens/history/history_screen.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'providers/notifikasi_provider.dart';
import 'screens/notifikasi/notifikasi_screen.dart';
import 'providers/kerusakan_provider.dart';
import 'screens/kerusakan/kerusakan_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');
  runApp(
    DevicePreview(
      enabled: !kReleaseMode,
      builder: (context) => const MonitronApp(),
    ),
  );
}

class MonitronApp extends StatelessWidget {
  const MonitronApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => AlatProvider()),
        ChangeNotifierProvider(create: (_) => HistoryProvider()),
        ChangeNotifierProvider(create: (_) => LogProvider()),
        ChangeNotifierProvider(create: (_) => NotifikasiProvider()),
        ChangeNotifierProvider(create: (_) => KerusakanProvider()),
      ],
      child: MaterialApp(
        title: 'Monitron',
        debugShowCheckedModeBanner: false,
        useInheritedMediaQuery: true,        // ← tambahan device_preview
        locale: DevicePreview.locale(context), // ← tambahan device_preview
        builder: DevicePreview.appBuilder,     // ← tambahan device_preview
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF1A3A6B),
          ),
          useMaterial3: true,
        ),
        home: SplashScreen(),
        routes: {
          '/login': (context) => const LoginScreen(),
          '/home': (context) => const HomeScreen(),
          '/input_log': (context) => const InputLogScreen(),
          '/history': (context) => const HistoryScreen(),
          '/notifikasi': (context) => const NotifikasiScreen(),
          '/kerusakan': (context) => const KerusakanScreen(),
        },
      ),
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkLogin();
  }

  Future<void> _checkLogin() async {
    await Future.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;

    final auth = context.read<AuthProvider>();
    final isLoggedIn = await auth.checkLoginStatus();

    if (!mounted) return;
    Navigator.pushReplacementNamed(context, isLoggedIn ? '/home' : '/login');
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Color(0xFF1A3A6B),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.bar_chart_rounded, size: 64, color: Colors.white),
            SizedBox(height: 16),
            Text(
              'MONITORING ALAT',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.5,
              ),
            ),
            SizedBox(height: 32),
            CircularProgressIndicator(color: Colors.white),
          ],
        ),
      ),
    );
  }
}